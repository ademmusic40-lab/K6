-- F3 after complete F2. Stop all UB writers; back up first.
DROP PROCEDURE IF EXISTS ub_f3_preflight;
DELIMITER //
CREATE PROCEDURE ub_f3_preflight()
BEGIN
 IF NOT EXISTS (SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_finance')
 OR NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_properties' AND COLUMN_NAME='ub_business_balance') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Complete F2 first';
 END IF;
 IF EXISTS (SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN ('ub_wholesale_depots','ub_business_stock','ub_business_orders','ub_business_stock_moves'))
 OR EXISTS (SELECT 1 FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN ('ub_supply_create','ub_supply_transition','ub_supply_writeoff')) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='F3 exists or partial; inspect manually';
 END IF;
END//
DELIMITER ;
CALL ub_f3_preflight();
DROP PROCEDURE ub_f3_preflight;

CREATE TABLE ub_wholesale_depots (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 label VARCHAR(80) NOT NULL,
 x DOUBLE NOT NULL,
 y DOUBLE NOT NULL,
 z DOUBLE NOT NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 1,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;
CREATE TABLE ub_business_stock (
 property_id INT NOT NULL,
 ownership_revision BIGINT UNSIGNED NOT NULL,
 sku VARCHAR(40) NOT NULL,
 quantity INT UNSIGNED NOT NULL DEFAULT 0,
 updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 PRIMARY KEY(property_id,ownership_revision,sku),
 CONSTRAINT ub_stock_quantity_rule CHECK(quantity<=10000)
) ENGINE=InnoDB;
CREATE TABLE ub_business_orders (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 request_key CHAR(36) NOT NULL,
 property_id INT NOT NULL,
 ownership_revision BIGINT UNSIGNED NOT NULL,
 citizenid VARCHAR(50) NOT NULL,
 sku VARCHAR(40) NOT NULL,
 item_label VARCHAR(100) NOT NULL,
 quantity INT UNSIGNED NOT NULL,
 unit_cents INT UNSIGNED NOT NULL,
 cost INT UNSIGNED NOT NULL,
 capacity INT UNSIGNED NOT NULL,
 depot_id INT UNSIGNED NOT NULL,
 depot_label VARCHAR(80) NOT NULL,
 pickup_x DOUBLE NOT NULL,
 pickup_y DOUBLE NOT NULL,
 pickup_z DOUBLE NOT NULL,
 finance_id BIGINT UNSIGNED NOT NULL,
 refund_finance_id BIGINT UNSIGNED NULL,
 status VARCHAR(16) NOT NULL,
 active_slot TINYINT UNSIGNED NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 picked_at TIMESTAMP NULL,
 completed_at TIMESTAMP NULL,
 UNIQUE KEY ub_order_request(request_key),
 UNIQUE KEY ub_order_active(property_id,active_slot),
 UNIQUE KEY ub_order_finance(finance_id),
 UNIQUE KEY ub_order_refund(refund_finance_id),
 INDEX ub_order_history(property_id,ownership_revision,id),
 CONSTRAINT ub_order_active_rule CHECK(
  ((status IN ('ordered','in_transit') AND active_slot IS NOT NULL AND active_slot=1)
   OR (status IN ('delivered','cancelled') AND active_slot IS NULL))
  AND quantity>0 AND quantity<=capacity AND capacity<=10000 AND cost>0 AND cost<=1000000 AND unit_cents>0
 )
) ENGINE=InnoDB;
CREATE TABLE ub_business_stock_moves (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 property_id INT NOT NULL,
 ownership_revision BIGINT UNSIGNED NOT NULL,
 citizenid VARCHAR(50) NOT NULL,
 sku VARCHAR(40) NOT NULL,
 delta INT NOT NULL,
 quantity_before INT UNSIGNED NOT NULL,
 quantity_after INT UNSIGNED NOT NULL,
 kind VARCHAR(24) NOT NULL,
 order_id BIGINT UNSIGNED NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 UNIQUE KEY ub_stock_order_once(order_id),
 INDEX ub_stock_history(property_id,ownership_revision,id)
) ENGINE=InnoDB;

DELIMITER //
-- All stock mutations lock the canonical property row first; future checkout must do the same.
CREATE PROCEDURE ub_supply_create(IN p_request CHAR(36),IN p_property INT,IN p_cid VARCHAR(50),IN p_rev BIGINT UNSIGNED,
 IN p_sku VARCHAR(40),IN p_label VARCHAR(100),IN p_qty INT UNSIGNED,IN p_unit INT UNSIGNED,IN p_cap INT UNSIGNED,IN p_depot INT UNSIGNED)
BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_balance BIGINT UNSIGNED;
 DECLARE v_stock INT UNSIGNED DEFAULT 0;
 DECLARE v_cost BIGINT UNSIGNED;
 DECLARE v_fin BIGINT UNSIGNED;
 DECLARE v_depot VARCHAR(80) DEFAULT NULL;
 DECLARE v_x DOUBLE; DECLARE v_y DOUBLE; DECLARE v_z DOUBLE;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,ub_business_revision,ub_business_balance INTO v_owner,v_rev,v_balance FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL OR v_owner<>p_cid OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Business ownership changed'; END IF;
 IF EXISTS(SELECT 1 FROM ub_business_finance WHERE property_id=p_property AND status NOT IN ('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=p_property AND status NOT IN ('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_business_orders WHERE property_id=p_property AND active_slot=1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Business busy'; END IF;
 SELECT label,x,y,z INTO v_depot,v_x,v_y,v_z FROM ub_wholesale_depots WHERE id=p_depot AND enabled=1 FOR UPDATE;
 IF v_depot IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Depot unavailable'; END IF;
 SELECT COALESCE(SUM(quantity),0) INTO v_stock FROM ub_business_stock WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku;
 SET v_cost=CEIL(CAST(p_qty AS DECIMAL(20,0))*p_unit/100);
 IF p_qty<1 OR p_cap<1 OR p_cap>10000 OR v_stock+p_qty>p_cap OR v_cost<1 OR v_cost>1000000 OR v_balance<v_cost THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stock or balance limit';
 END IF;
 INSERT INTO ub_business_finance(property_id,citizenid,ownership_revision,kind,amount,balance_before,balance_after,status)
 VALUES(p_property,p_cid,p_rev,'expense',v_cost,v_balance,v_balance-v_cost,'complete');
 SET v_fin=LAST_INSERT_ID();
 INSERT INTO ub_business_orders(request_key,property_id,ownership_revision,citizenid,sku,item_label,quantity,unit_cents,cost,capacity,depot_id,depot_label,pickup_x,pickup_y,pickup_z,finance_id,status,active_slot)
 VALUES(p_request,p_property,p_rev,p_cid,p_sku,p_label,p_qty,p_unit,v_cost,p_cap,p_depot,v_depot,v_x,v_y,v_z,v_fin,'ordered',1);
 UPDATE ub_properties SET ub_business_balance=v_balance-v_cost WHERE id=p_property;
 COMMIT;
END//

CREATE PROCEDURE ub_supply_transition(IN p_order BIGINT UNSIGNED,IN p_property INT,IN p_cid VARCHAR(50),IN p_rev BIGINT UNSIGNED,IN p_action VARCHAR(16),IN p_cap INT UNSIGNED)
BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_balance BIGINT UNSIGNED;
 DECLARE v_status VARCHAR(16) DEFAULT NULL;
 DECLARE v_sku VARCHAR(40);
 DECLARE v_qty INT UNSIGNED;
 DECLARE v_cost INT UNSIGNED;
 DECLARE v_stock INT UNSIGNED DEFAULT 0;
 DECLARE v_fin BIGINT UNSIGNED;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,ub_business_revision,ub_business_balance INTO v_owner,v_rev,v_balance FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL OR v_owner<>p_cid OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Business ownership changed'; END IF;
 IF EXISTS(SELECT 1 FROM ub_business_finance WHERE property_id=p_property AND status NOT IN ('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=p_property AND status NOT IN ('complete','cancelled')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Business busy'; END IF;
 SELECT status,sku,quantity,cost INTO v_status,v_sku,v_qty,v_cost FROM ub_business_orders WHERE id=p_order AND property_id=p_property AND citizenid=p_cid AND ownership_revision=p_rev AND active_slot=1 FOR UPDATE;
 IF v_status IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Order unavailable'; END IF;
 IF p_action='pickup' AND v_status='ordered' THEN
  UPDATE ub_business_orders SET status='in_transit',picked_at=CURRENT_TIMESTAMP WHERE id=p_order;
 ELSEIF p_action='deliver' AND v_status='in_transit' THEN
  SELECT COALESCE(SUM(quantity),0) INTO v_stock FROM ub_business_stock WHERE property_id=p_property AND ownership_revision=p_rev AND sku=v_sku;
  IF p_cap<1 OR p_cap>10000 OR v_stock+v_qty>p_cap THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stock capacity changed'; END IF;
  INSERT INTO ub_business_stock(property_id,ownership_revision,sku,quantity)
   VALUES(p_property,p_rev,v_sku,v_qty) ON DUPLICATE KEY UPDATE quantity=quantity+VALUES(quantity);
  INSERT INTO ub_business_stock_moves(property_id,ownership_revision,citizenid,sku,delta,quantity_before,quantity_after,kind,order_id)
   VALUES(p_property,p_rev,p_cid,v_sku,v_qty,v_stock,v_stock+v_qty,'delivery',p_order);
  UPDATE ub_business_orders SET status='delivered',active_slot=NULL,completed_at=CURRENT_TIMESTAMP WHERE id=p_order;
 ELSEIF p_action='cancel' AND v_status='ordered' THEN
  IF v_balance+v_cost>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Refund exceeds business balance cap'; END IF;
  INSERT INTO ub_business_finance(property_id,citizenid,ownership_revision,kind,amount,balance_before,balance_after,status)
   VALUES(p_property,p_cid,p_rev,'expense_refund',v_cost,v_balance,v_balance+v_cost,'complete');
  SET v_fin=LAST_INSERT_ID();
  UPDATE ub_properties SET ub_business_balance=v_balance+v_cost WHERE id=p_property;
  UPDATE ub_business_orders SET status='cancelled',active_slot=NULL,refund_finance_id=v_fin,completed_at=CURRENT_TIMESTAMP WHERE id=p_order;
 ELSE
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid order transition';
 END IF;
 COMMIT;
END//

CREATE PROCEDURE ub_supply_writeoff(IN p_property INT,IN p_cid VARCHAR(50),IN p_rev BIGINT UNSIGNED,IN p_sku VARCHAR(40),IN p_qty INT UNSIGNED,IN p_before INT UNSIGNED)
BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_stock INT UNSIGNED DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,ub_business_revision INTO v_owner,v_rev FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL OR v_owner<>p_cid OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Business ownership changed'; END IF;
 IF EXISTS(SELECT 1 FROM ub_business_finance WHERE property_id=p_property AND status NOT IN ('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=p_property AND status NOT IN ('complete','cancelled')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Business busy'; END IF;
 SELECT COALESCE(SUM(quantity),0) INTO v_stock FROM ub_business_stock WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku;
 IF p_qty<1 OR p_qty>v_stock OR v_stock<>p_before THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stock changed'; END IF;
 UPDATE ub_business_stock SET quantity=v_stock-p_qty WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku;
 INSERT INTO ub_business_stock_moves(property_id,ownership_revision,citizenid,sku,delta,quantity_before,quantity_after,kind)
  VALUES(p_property,p_rev,p_cid,p_sku,-CAST(p_qty AS SIGNED),v_stock,v_stock-p_qty,'writeoff');
 COMMIT;
END//

CREATE TRIGGER ub_business_stock_before_transfer BEFORE UPDATE ON ub_properties FOR EACH ROW FOLLOWS ub_business_clear_before_transfer
BEGIN
 IF OLD.slot_cmd='bizz' AND NOT(OLD.owner<=>NEW.owner) THEN
  IF EXISTS(SELECT 1 FROM ub_business_stock WHERE property_id=OLD.id AND quantity>0)
  OR EXISTS(SELECT 1 FROM ub_business_orders WHERE property_id=OLD.id AND active_slot=1) THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Clear stock and finish supply order before transfer';
  END IF;
 END IF;
END//
DELIMITER ;
