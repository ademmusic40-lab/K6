-- F4 after complete F3. Stop all UB writers and back up.
DROP PROCEDURE IF EXISTS ub_f4_preflight;
DELIMITER //
CREATE PROCEDURE ub_f4_preflight()
BEGIN
 IF NOT EXISTS(SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_stock_moves')
 OR NOT EXISTS(SELECT 1 FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_supply_transition') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Complete F3 first';
 END IF;
 IF EXISTS(SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_retail')
 OR EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_stock_moves' AND COLUMN_NAME='retail_id')
 OR EXISTS(SELECT 1 FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN ('ub_retail_reserve','ub_retail_cancel','ub_retail_finalize')) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='F4 exists or partial; inspect manually';
 END IF;
END//
DELIMITER ;
CALL ub_f4_preflight();
DROP PROCEDURE ub_f4_preflight;

CREATE TABLE ub_business_retail (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 request_key CHAR(36) NOT NULL,
 property_id INT NOT NULL,
 ownership_revision BIGINT UNSIGNED NOT NULL,
 seller VARCHAR(50) NOT NULL,
 buyer VARCHAR(50) NOT NULL,
 sku VARCHAR(40) NOT NULL,
 item_name VARCHAR(60) NOT NULL,
 item_label VARCHAR(100) NOT NULL,
 quantity INT UNSIGNED NOT NULL,
 unit_cents INT UNSIGNED NOT NULL,
 subtotal INT UNSIGNED NOT NULL,
 tax INT UNSIGNED NOT NULL,
 total INT UNSIGNED NOT NULL,
 stock_before INT UNSIGNED NOT NULL,
 stock_after INT UNSIGNED NOT NULL,
 finance_id BIGINT UNSIGNED NULL,
 status VARCHAR(24) NOT NULL,
 active_slot TINYINT UNSIGNED NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 UNIQUE KEY ub_retail_request(request_key),
 UNIQUE KEY ub_retail_property_active(property_id,active_slot),
 UNIQUE KEY ub_retail_buyer_active(buyer,active_slot),
 UNIQUE KEY ub_retail_finance(finance_id),
 INDEX ub_retail_history(property_id,ownership_revision,id),
 INDEX ub_retail_buyer_history(buyer,id),
 CONSTRAINT ub_retail_state_rule CHECK(
  ((status IN ('reserved','debiting','debit_review','paid','granting','grant_review','granted') AND active_slot IS NOT NULL AND active_slot=1 AND finance_id IS NULL)
   OR (status='complete' AND active_slot IS NULL AND finance_id IS NOT NULL)
   OR (status='cancelled' AND active_slot IS NULL AND finance_id IS NULL))
  AND buyer<>seller AND quantity BETWEEN 1 AND 10 AND unit_cents BETWEEN 1 AND 1000000
  AND subtotal>0 AND tax<=subtotal AND total=subtotal+tax AND total<=1000000 AND stock_before=stock_after+quantity
 )
) ENGINE=InnoDB;
ALTER TABLE ub_business_stock_moves
 ADD COLUMN retail_id BIGINT UNSIGNED NULL,
 ADD UNIQUE KEY ub_stock_retail_once(retail_id,kind);

DELIMITER //
-- The server owns the catalog/price/tax quote. SQL reserves the actual stock,
-- before any Qbox debit or ox_inventory grant. Always lock the property first.
CREATE PROCEDURE ub_retail_reserve(IN p_request CHAR(36),IN p_property INT,IN p_seller VARCHAR(50),IN p_rev BIGINT UNSIGNED,
 IN p_buyer VARCHAR(50),IN p_sku VARCHAR(40),IN p_item VARCHAR(60),IN p_label VARCHAR(100),IN p_qty INT UNSIGNED,
 IN p_unit INT UNSIGNED,IN p_subtotal INT UNSIGNED,IN p_tax INT UNSIGNED)
BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_balance BIGINT UNSIGNED;
 DECLARE v_open TINYINT;
 DECLARE v_locked TINYINT;
 DECLARE v_stock INT UNSIGNED DEFAULT NULL;
 DECLARE v_id BIGINT UNSIGNED;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,ub_business_revision,ub_business_balance,ub_business_open,locked INTO v_owner,v_rev,v_balance,v_open,v_locked
 FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL OR v_owner<>p_seller OR v_owner=p_buyer OR v_rev<>p_rev OR v_open<>1 OR v_locked<>0 THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Shop closed or ownership changed';
 END IF;
 IF EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=p_property AND status NOT IN ('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_business_finance WHERE property_id=p_property AND status NOT IN ('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_business_retail WHERE property_id=p_property AND active_slot=1)
 OR EXISTS(SELECT 1 FROM ub_business_retail WHERE buyer=p_buyer AND active_slot=1) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Retail operation pending';
 END IF;
 IF EXISTS(SELECT 1 FROM ub_business_prices WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku AND price_cents<>p_unit) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Price changed';
 END IF;
 SELECT quantity INTO v_stock FROM ub_business_stock WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku FOR UPDATE;
 IF v_stock IS NULL OR p_qty<1 OR p_qty>10 OR v_stock<p_qty OR p_unit<1 OR p_unit>1000000
 OR p_subtotal<>CEIL(CAST(p_unit AS DECIMAL(20,0))*p_qty/100) OR p_tax>p_subtotal OR p_subtotal+p_tax>1000000 OR v_balance+p_subtotal>1000000 THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid retail amount, stock or capacity';
 END IF;
 INSERT INTO ub_business_retail(request_key,property_id,ownership_revision,seller,buyer,sku,item_name,item_label,quantity,unit_cents,subtotal,tax,total,stock_before,stock_after,status,active_slot)
 VALUES(p_request,p_property,p_rev,p_seller,p_buyer,p_sku,p_item,p_label,p_qty,p_unit,p_subtotal,p_tax,p_subtotal+p_tax,v_stock,v_stock-p_qty,'reserved',1);
 SET v_id=LAST_INSERT_ID();
 UPDATE ub_business_stock SET quantity=v_stock-p_qty WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku;
 INSERT INTO ub_business_stock_moves(property_id,ownership_revision,citizenid,sku,delta,quantity_before,quantity_after,kind,retail_id)
 VALUES(p_property,p_rev,p_seller,p_sku,-CAST(p_qty AS SIGNED),v_stock,v_stock-p_qty,'retail_reserve',v_id);
 COMMIT;
END//

-- Automatic cancellation is allowed ONLY before the durable debiting stage.
CREATE PROCEDURE ub_retail_cancel(IN p_id BIGINT UNSIGNED,IN p_property INT,IN p_buyer VARCHAR(50))
BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_sku VARCHAR(40) DEFAULT NULL;
 DECLARE v_qty INT UNSIGNED;
 DECLARE v_after INT UNSIGNED;
 DECLARE v_stock INT UNSIGNED DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,ub_business_revision INTO v_owner,v_rev FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Shop unavailable'; END IF;
 SELECT sku,quantity,stock_after INTO v_sku,v_qty,v_after FROM ub_business_retail
 WHERE id=p_id AND property_id=p_property AND seller=v_owner AND ownership_revision=v_rev AND buyer=p_buyer AND status='reserved' AND active_slot=1 FOR UPDATE;
 IF v_sku IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Order not safely cancellable'; END IF;
 SELECT quantity INTO v_stock FROM ub_business_stock WHERE property_id=p_property AND ownership_revision=v_rev AND sku=v_sku FOR UPDATE;
 IF v_stock IS NULL OR v_stock<>v_after OR v_stock+v_qty>10000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Reservation changed'; END IF;
 UPDATE ub_business_stock SET quantity=v_stock+v_qty WHERE property_id=p_property AND ownership_revision=v_rev AND sku=v_sku;
 INSERT INTO ub_business_stock_moves(property_id,ownership_revision,citizenid,sku,delta,quantity_before,quantity_after,kind,retail_id)
 VALUES(p_property,v_rev,v_owner,v_sku,v_qty,v_stock,v_stock+v_qty,'retail_release',p_id);
 UPDATE ub_business_retail SET status='cancelled',active_slot=NULL WHERE id=p_id;
 COMMIT;
END//

-- Inventory grant is external; caller marks it 'granted' only after success.
-- Revenue + governmental tax + completed receipt are committed together.
CREATE PROCEDURE ub_retail_finalize(IN p_id BIGINT UNSIGNED,IN p_property INT,IN p_buyer VARCHAR(50))
BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_balance BIGINT UNSIGNED;
 DECLARE v_subtotal INT UNSIGNED DEFAULT NULL;
 DECLARE v_tax INT UNSIGNED;
 DECLARE v_state BIGINT UNSIGNED DEFAULT NULL;
 DECLARE v_fin BIGINT UNSIGNED;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,ub_business_revision,ub_business_balance INTO v_owner,v_rev,v_balance FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Shop unavailable'; END IF;
 SELECT subtotal,tax INTO v_subtotal,v_tax FROM ub_business_retail
 WHERE id=p_id AND property_id=p_property AND seller=v_owner AND ownership_revision=v_rev AND buyer=p_buyer AND status='granted' AND active_slot=1 FOR UPDATE;
 IF v_subtotal IS NULL OR v_balance+v_subtotal>1000000 OR NOT EXISTS(SELECT 1 FROM ub_business_stock_moves WHERE retail_id=p_id AND kind='retail_reserve') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Receipt not ready or business balance limit';
 END IF;
 IF v_tax>0 THEN
  SELECT balance INTO v_state FROM ub_state_budget WHERE id=1 FOR UPDATE;
  IF v_state IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State budget missing'; END IF;
  INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name)
   VALUES(CONCAT('ub_vehicles:retail_',p_id),'business_tax',v_tax,0,'ub_vehicles');
  UPDATE ub_state_budget SET balance=v_state+v_tax WHERE id=1;
 END IF;
 INSERT INTO ub_business_finance(property_id,citizenid,ownership_revision,kind,amount,balance_before,balance_after,status)
 VALUES(p_property,v_owner,v_rev,'revenue',v_subtotal,v_balance,v_balance+v_subtotal,'complete');
 SET v_fin=LAST_INSERT_ID();
 UPDATE ub_properties SET ub_business_balance=v_balance+v_subtotal WHERE id=p_property;
 UPDATE ub_business_retail SET status='complete',active_slot=NULL,finance_id=v_fin WHERE id=p_id;
 COMMIT;
END//

CREATE TRIGGER ub_business_retail_before_transfer BEFORE UPDATE ON ub_properties FOR EACH ROW FOLLOWS ub_business_stock_before_transfer
BEGIN
 IF OLD.slot_cmd='bizz' AND NOT(OLD.owner<=>NEW.owner) AND EXISTS(SELECT 1 FROM ub_business_retail WHERE property_id=OLD.id AND active_slot=1) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Resolve retail checkout before transfer';
 END IF;
END//
DELIMITER ;
