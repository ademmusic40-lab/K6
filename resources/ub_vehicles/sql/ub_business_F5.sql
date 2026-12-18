-- F5: NPC retail is entirely SQL-atomic. Apply once after F4, with writers stopped.
DROP PROCEDURE IF EXISTS ub_f5_preflight;
DELIMITER //
CREATE PROCEDURE ub_f5_preflight()
BEGIN
 IF NOT EXISTS(SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_retail')
 OR NOT EXISTS(SELECT 1 FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_retail_finalize')
 OR NOT EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_stock_moves' AND COLUMN_NAME='retail_id') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Complete F4 first';
 END IF;
 IF EXISTS(SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_npc_sales')
 OR EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_stock_moves' AND COLUMN_NAME='npc_id')
 OR EXISTS(SELECT 1 FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_npc_sale') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='F5 exists or partial; inspect manually';
 END IF;
END//
DELIMITER ;
CALL ub_f5_preflight();
DROP PROCEDURE ub_f5_preflight;

CREATE TABLE ub_business_npc_sales (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 property_id INT NOT NULL,
 ownership_revision BIGINT UNSIGNED NOT NULL,
 seller VARCHAR(50) NOT NULL,
 slot_id BIGINT UNSIGNED NOT NULL,
 owner_online TINYINT UNSIGNED NOT NULL,
 sku VARCHAR(40) NOT NULL,
 item_label VARCHAR(100) NOT NULL,
 quantity INT UNSIGNED NOT NULL,
 unit_cents INT UNSIGNED NOT NULL,
 subtotal INT UNSIGNED NOT NULL,
 tax INT UNSIGNED NOT NULL,
 stock_before INT UNSIGNED NOT NULL,
 stock_after INT UNSIGNED NOT NULL,
 finance_id BIGINT UNSIGNED NOT NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 UNIQUE KEY ub_npc_property_slot(property_id,slot_id),
 UNIQUE KEY ub_npc_finance(finance_id),
 INDEX ub_npc_history(property_id,ownership_revision,id),
 CONSTRAINT ub_npc_sale_rule CHECK(
  owner_online IN (0,1) AND (owner_online=1 OR MOD(slot_id,5)=MOD(property_id,5))
  AND quantity BETWEEN 1 AND 3 AND unit_cents BETWEEN 1 AND 30000
  AND subtotal BETWEEN 1 AND 300 AND subtotal=CEIL(CAST(unit_cents AS DECIMAL(20,0))*quantity/100)
  AND tax<=subtotal AND stock_before=stock_after+quantity
 )
) ENGINE=InnoDB;
ALTER TABLE ub_business_stock_moves
 ADD COLUMN npc_id BIGINT UNSIGNED NULL,
 ADD UNIQUE KEY ub_stock_npc_once(npc_id);

DELIMITER //
-- One sale per PROPERTY per current 12-minute epoch slot (also across transfers/restarts).
-- No backfill and no external cash or inventory path. Off-hours slot rotates across properties.
CREATE PROCEDURE ub_npc_sale(IN p_property INT,IN p_owner VARCHAR(50),IN p_rev BIGINT UNSIGNED,
 IN p_slot BIGINT UNSIGNED,IN p_online TINYINT UNSIGNED,IN p_sku VARCHAR(40),IN p_label VARCHAR(100),
 IN p_qty INT UNSIGNED,IN p_unit INT UNSIGNED,IN p_tax INT UNSIGNED)
proc: BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_kind VARCHAR(30);
 DECLARE v_open TINYINT;
 DECLARE v_locked TINYINT;
 DECLARE v_balance BIGINT UNSIGNED;
 DECLARE v_stock INT UNSIGNED DEFAULT NULL;
 DECLARE v_base INT UNSIGNED DEFAULT 0;
 DECLARE v_price INT UNSIGNED DEFAULT NULL;
 DECLARE v_limit INT UNSIGNED DEFAULT 0;
 DECLARE v_subtotal INT UNSIGNED;
 DECLARE v_fin BIGINT UNSIGNED;
 DECLARE v_sale BIGINT UNSIGNED;
 DECLARE v_state BIGINT UNSIGNED DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 -- Malformed callers fail closed. All prices and items are server-generated.
 IF p_property IS NULL OR p_property<=0 OR p_owner IS NULL OR p_owner='' OR p_rev IS NULL OR p_slot IS NULL
 OR p_online IS NULL OR p_online NOT IN(0,1) OR p_sku IS NULL OR p_label IS NULL OR p_label=''
 OR p_qty IS NULL OR p_qty NOT BETWEEN 1 AND 3 OR p_unit IS NULL OR p_unit NOT BETWEEN 1 AND 30000
 OR p_tax IS NULL THEN LEAVE proc; END IF;
 START TRANSACTION;
 SELECT owner,ub_business_revision,sub_type,ub_business_open,locked,ub_business_balance
 INTO v_owner,v_rev,v_kind,v_open,v_locked,v_balance
 FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL OR v_owner<>p_owner OR v_rev<>p_rev OR v_open<>1 OR v_locked<>0
 OR p_slot<>FLOOR(UNIX_TIMESTAMP()/720) OR (p_online=0 AND MOD(p_slot,5)<>MOD(p_property,5)) THEN
  ROLLBACK; LEAVE proc;
 END IF;
 IF EXISTS(SELECT 1 FROM ub_business_npc_sales WHERE property_id=p_property AND slot_id=p_slot)
 OR EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=p_property AND status NOT IN('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_business_finance WHERE property_id=p_property AND status NOT IN('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_business_retail WHERE property_id=p_property AND active_slot=1) THEN
  ROLLBACK; LEAVE proc;
 END IF;
 -- Hard caps independent of Lua; only supported F4 physical retail SKUs.
 SET v_limit=CASE v_kind WHEN 'market' THEN 75 WHEN 'fastfood' THEN 45 WHEN 'trafika' THEN 35
  WHEN 'butik' THEN 80 WHEN 'optika' THEN 150 WHEN 'juvelirnica' THEN 300 WHEN 'gunshop' THEN 45 ELSE 0 END;
 IF v_limit=0 OR NOT COALESCE(
 CASE v_kind
  WHEN 'market' THEN FIND_IN_SET(p_sku,'water,juice,energy,sandwich,bandage,firstaid')
  WHEN 'fastfood' THEN FIND_IN_SET(p_sku,'burger,pizza,meal,juice,water')
  WHEN 'trafika' THEN FIND_IN_SET(p_sku,'cigarettes,umbrella')
  WHEN 'butik' THEN FIND_IN_SET(p_sku,'shirt,jacket,trousers,cap,shoes')
  WHEN 'optika' THEN FIND_IN_SET(p_sku,'glasses,sunglasses,premium_glasses')
  WHEN 'juvelirnica' THEN FIND_IN_SET(p_sku,'watch,necklace,ring')
  WHEN 'gunshop' THEN FIND_IN_SET(p_sku,'holster') ELSE 0 END,0) THEN
  ROLLBACK; LEAVE proc;
 END IF;
 IF (v_kind IN('optika','juvelirnica','gunshop') AND p_qty<>1) OR
 (p_sku='umbrella' AND p_qty>2) THEN ROLLBACK; LEAVE proc; END IF;
 SET v_base=CASE p_sku WHEN 'water' THEN 300 WHEN 'juice' THEN 500 WHEN 'energy' THEN 800
 WHEN 'sandwich' THEN 600 WHEN 'bandage' THEN 1500 WHEN 'firstaid' THEN 6000
 WHEN 'burger' THEN 900 WHEN 'pizza' THEN 1500 WHEN 'meal' THEN 2000
 WHEN 'cigarettes' THEN 1200 WHEN 'umbrella' THEN 2000 WHEN 'shirt' THEN 2500 WHEN 'jacket' THEN 6500
 WHEN 'trousers' THEN 4000 WHEN 'cap' THEN 1500 WHEN 'shoes' THEN 5000 WHEN 'glasses' THEN 4500
 WHEN 'sunglasses' THEN 6500 WHEN 'premium_glasses' THEN 12000 WHEN 'watch' THEN 18000
 WHEN 'necklace' THEN 25000 WHEN 'ring' THEN 15000 WHEN 'holster' THEN 3500 ELSE 0 END;
 SELECT price_cents INTO v_price FROM ub_business_prices WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku FOR UPDATE;
 SET v_price=COALESCE(v_price,v_base);
 SET v_subtotal=CEIL(CAST(p_unit AS DECIMAL(20,0))*p_qty/100);
 IF v_base=0 OR p_unit<>v_price OR p_unit<CEIL(v_base*0.8) OR p_unit>FLOOR(v_base*1.2)
 OR v_subtotal>v_limit OR p_tax<>FLOOR(v_subtotal*0.05+0.5) OR v_balance+v_subtotal>1000000 THEN
  ROLLBACK; LEAVE proc;
 END IF;
 SELECT quantity INTO v_stock FROM ub_business_stock WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku FOR UPDATE;
 IF v_stock IS NULL OR v_stock<p_qty THEN ROLLBACK; LEAVE proc; END IF;
 IF p_tax>0 THEN
  SELECT balance INTO v_state FROM ub_state_budget WHERE id=1 FOR UPDATE;
  IF v_state IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State budget missing'; END IF;
 END IF;
 INSERT INTO ub_business_finance(property_id,citizenid,ownership_revision,kind,amount,balance_before,balance_after,status)
 VALUES(p_property,p_owner,p_rev,'revenue',v_subtotal,v_balance,v_balance+v_subtotal,'complete');
 SET v_fin=LAST_INSERT_ID();
 INSERT INTO ub_business_npc_sales(property_id,ownership_revision,seller,slot_id,owner_online,sku,item_label,quantity,unit_cents,subtotal,tax,stock_before,stock_after,finance_id)
 VALUES(p_property,p_rev,p_owner,p_slot,p_online,p_sku,p_label,p_qty,p_unit,v_subtotal,p_tax,v_stock,v_stock-p_qty,v_fin);
 SET v_sale=LAST_INSERT_ID();
 UPDATE ub_business_stock SET quantity=v_stock-p_qty WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku;
 INSERT INTO ub_business_stock_moves(property_id,ownership_revision,citizenid,sku,delta,quantity_before,quantity_after,kind,npc_id)
 VALUES(p_property,p_rev,p_owner,p_sku,-CAST(p_qty AS SIGNED),v_stock,v_stock-p_qty,'npc_sale',v_sale);
 UPDATE ub_properties SET ub_business_balance=v_balance+v_subtotal WHERE id=p_property;
 IF p_tax>0 THEN
  INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name)
  VALUES(CONCAT('ub_vehicles:npc_',v_sale),'business_tax',p_tax,0,'ub_vehicles');
  UPDATE ub_state_budget SET balance=v_state+p_tax WHERE id=1;
 END IF;
 COMMIT;
END//
DELIMITER ;
