-- F8 domestic wholesale: use delivered raw stock, not virtual NPC freight.
-- Apply only after F7.1, once, with UB writers stopped.
CREATE TABLE ub_domestic_recipes (
 sku VARCHAR(40) PRIMARY KEY, node_key VARCHAR(32) NOT NULL, cargo VARCHAR(16) NOT NULL,
 units_per_raw INT UNSIGNED NOT NULL, discount_percent INT UNSIGNED NOT NULL DEFAULT 10,
 CONSTRAINT ub_domestic_recipe_rule CHECK(units_per_raw BETWEEN 1 AND 100 AND discount_percent<=30)
) ENGINE=InnoDB;
-- Domestic contribution to processing/assembly; other ingredients and labor included in wholesale cost.
INSERT INTO ub_domestic_recipes(sku,node_key,cargo,units_per_raw) VALUES
 ('juice','food_warehouse','produce',10),('sandwich','food_warehouse','produce',10),
 ('burger','food_warehouse','produce',10),('pizza','food_warehouse','produce',8),('meal','food_warehouse','produce',8),
 ('umbrella','sawmill','wood',10),('watch','factory','ore',5),('glasses','factory','ore',5),
 ('sunglasses','factory','ore',5),('premium_glasses','factory','ore',3),
 ('shirt','city_depot','goods',10),('jacket','city_depot','goods',5),('trousers','city_depot','goods',5),
 ('cap','city_depot','goods',10),('shoes','city_depot','goods',5),
 ('bandage','city_depot','goods',10),('firstaid','city_depot','goods',5),('water','city_depot','goods',10),
 ('energy','city_depot','goods',10),('cigarettes','city_depot','goods',10);
ALTER TABLE ub_business_orders ADD COLUMN supply_source ENUM('import','domestic') NOT NULL DEFAULT 'import',
 ADD COLUMN raw_node VARCHAR(32) NULL, ADD COLUMN raw_cargo VARCHAR(16) NULL, ADD COLUMN raw_qty INT UNSIGNED NULL,
 ADD CONSTRAINT ub_supply_source_rule CHECK((supply_source='import' AND raw_node IS NULL AND raw_cargo IS NULL AND raw_qty IS NULL)
 OR (supply_source='domestic' AND raw_node IS NOT NULL AND raw_cargo IS NOT NULL AND raw_qty IS NOT NULL AND raw_qty>0));
DELIMITER //
CREATE PROCEDURE ub_supply_create_local(IN p_request CHAR(36),IN p_property INT,IN p_cid VARCHAR(50),IN p_rev BIGINT UNSIGNED,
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
 DECLARE v_node VARCHAR(32) DEFAULT NULL; DECLARE v_cargo VARCHAR(16); DECLARE v_ratio INT UNSIGNED; DECLARE v_raw INT UNSIGNED;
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
 SELECT node_key,cargo,units_per_raw INTO v_node,v_cargo,v_ratio FROM ub_domestic_recipes WHERE sku=p_sku FOR UPDATE;
 IF v_node IS NULL OR v_ratio<1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No domestic recipe'; END IF;
 SET v_raw=CEIL(p_qty/v_ratio);
 UPDATE ub_freight_nodes SET stock=stock-v_raw,reserved=reserved+v_raw WHERE node_key=v_node AND cargo=v_cargo AND stock>=v_raw;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Domestic raw stock unavailable'; END IF;
 INSERT INTO ub_business_finance(property_id,citizenid,ownership_revision,kind,amount,balance_before,balance_after,status)
 VALUES(p_property,p_cid,p_rev,'expense',v_cost,v_balance,v_balance-v_cost,'complete');
 SET v_fin=LAST_INSERT_ID();
 INSERT INTO ub_business_orders(request_key,property_id,ownership_revision,citizenid,sku,item_label,quantity,unit_cents,cost,capacity,depot_id,depot_label,pickup_x,pickup_y,pickup_z,finance_id,status,active_slot,supply_source,raw_node,raw_cargo,raw_qty)
 VALUES(p_request,p_property,p_rev,p_cid,p_sku,p_label,p_qty,p_unit,v_cost,p_cap,p_depot,v_depot,v_x,v_y,v_z,v_fin,'ordered',1,'domestic',v_node,v_cargo,v_raw);
 UPDATE ub_properties SET ub_business_balance=v_balance-v_cost WHERE id=p_property;
 COMMIT;
END//

-- F3 transitions keep the same API and transaction. Release only the raw reservation
-- on actual pickup (consume it) or cancellation before pickup (restore it).
CREATE TRIGGER ub_domestic_release BEFORE UPDATE ON ub_business_orders FOR EACH ROW
BEGIN
 IF OLD.supply_source='domestic' THEN
  IF NEW.supply_source<>OLD.supply_source OR NOT(NEW.raw_node<=>OLD.raw_node) OR NOT(NEW.raw_cargo<=>OLD.raw_cargo) OR NOT(NEW.raw_qty<=>OLD.raw_qty) THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Domestic receipt immutable';
  END IF;
  IF OLD.status='ordered' AND NEW.status IN ('in_transit','cancelled') THEN
   IF NEW.status='cancelled' THEN
    UPDATE ub_freight_nodes SET stock=stock+OLD.raw_qty,reserved=reserved-OLD.raw_qty WHERE node_key=OLD.raw_node AND cargo=OLD.raw_cargo AND reserved>=OLD.raw_qty;
    IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Domestic reservation missing'; END IF;
   ELSE
    UPDATE ub_freight_nodes SET reserved=reserved-OLD.raw_qty WHERE node_key=OLD.raw_node AND cargo=OLD.raw_cargo AND reserved>=OLD.raw_qty;
    IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Domestic reservation missing'; END IF;
   END IF;
  END IF;
 END IF;
END//
DELIMITER ;
