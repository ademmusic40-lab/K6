-- Disposable CLEAN F8 test DB only, stopped FXServer. Creates fixtures; leaves rows.
-- Not executed in this environment (MariaDB server binary missing).
DELIMITER //
CREATE PROCEDURE ub_f8_assert(IN p_ok BOOLEAN,IN p_msg VARCHAR(128))
BEGIN IF p_ok IS NULL OR p_ok=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=p_msg; END IF; END//
DELIMITER ;
CALL ub_f8_assert((SELECT COUNT(*)=0 FROM ub_properties),'Use a clean disposable DB');
INSERT INTO ub_properties(slot_cmd,sub_type,label,owner,ub_business_slot,locked) VALUES('bizz','market','F8 Market','F8_OWNER',1,1);
SET @f8prop=LAST_INSERT_ID();
SET @f8rev=(SELECT ub_business_revision FROM ub_properties WHERE id=@f8prop);
UPDATE ub_properties SET ub_business_balance=1000 WHERE id=@f8prop;
INSERT INTO ub_wholesale_depots(label,x,y,z) VALUES('F8 depot',500,0,0);
SET @f8depot=LAST_INSERT_ID();
UPDATE ub_freight_nodes SET stock=6,reserved=0 WHERE node_key='city_depot' AND cargo='goods';
SET @f8req1=UUID();
CALL ub_supply_create_local(@f8req1,@f8prop,'F8_OWNER',@f8rev,'water','Voda',20,162,300,@f8depot);
SET @f8id1=(SELECT id FROM ub_business_orders WHERE request_key=@f8req1);
CALL ub_f8_assert((SELECT stock=4 AND reserved=2 FROM ub_freight_nodes WHERE node_key='city_depot' AND cargo='goods'),'Missing local reservation');
CALL ub_f8_assert((SELECT ub_business_balance=967 FROM ub_properties WHERE id=@f8prop),'Incorrect expense');
CALL ub_supply_transition(@f8id1,@f8prop,'F8_OWNER',@f8rev,'cancel',0);
CALL ub_f8_assert((SELECT stock=6 AND reserved=0 FROM ub_freight_nodes WHERE node_key='city_depot' AND cargo='goods'),'Cancel failed to return raw input');
CALL ub_f8_assert((SELECT ub_business_balance=1000 FROM ub_properties WHERE id=@f8prop),'Refund failed');
SET @f8req2=UUID();
CALL ub_supply_create_local(@f8req2,@f8prop,'F8_OWNER',@f8rev,'water','Voda',30,162,300,@f8depot);
SET @f8id2=(SELECT id FROM ub_business_orders WHERE request_key=@f8req2);
CALL ub_supply_transition(@f8id2,@f8prop,'F8_OWNER',@f8rev,'pickup',300);
CALL ub_f8_assert((SELECT stock=3 AND reserved=0 FROM ub_freight_nodes WHERE node_key='city_depot' AND cargo='goods'),'Pickup must consume reservation');
CALL ub_supply_transition(@f8id2,@f8prop,'F8_OWNER',@f8rev,'deliver',300);
CALL ub_f8_assert((SELECT quantity=30 FROM ub_business_stock WHERE property_id=@f8prop AND ownership_revision=@f8rev AND sku='water'),'Retail stock not delivered');
CALL ub_f8_assert((SELECT ub_business_balance=951 FROM ub_properties WHERE id=@f8prop),'Local invoice incorrect');
-- Import still works with separate sourcing and must not affect the domestic stock.
SET @f8req3=UUID();
CALL ub_supply_create(@f8req3,@f8prop,'F8_OWNER',@f8rev,'water','Voda',10,180,300,@f8depot);
SET @f8id3=(SELECT id FROM ub_business_orders WHERE request_key=@f8req3);
CALL ub_supply_transition(@f8id3,@f8prop,'F8_OWNER',@f8rev,'pickup',300);
CALL ub_supply_transition(@f8id3,@f8prop,'F8_OWNER',@f8rev,'deliver',300);
CALL ub_f8_assert((SELECT stock=3 AND reserved=0 FROM ub_freight_nodes WHERE node_key='city_depot' AND cargo='goods'),'Import changed domestic raw material');
CALL ub_f8_assert((SELECT quantity=40 FROM ub_business_stock WHERE property_id=@f8prop AND ownership_revision=@f8rev AND sku='water'),'Import stock wrong');
DROP PROCEDURE ub_f8_assert;
SELECT 'F8 LIVE FIXTURE PASSED' AS result;
