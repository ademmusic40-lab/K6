-- DISPOSABLE CLEAN TEST DB ONLY, FXServer STOPPED. Creates fixtures and leaves test rows.
-- Do NOT run on production even if the assertions pass. Runs against real F1-F5 triggers/procedure.
-- This fixture was authored, not executed in the coding environment.
DELIMITER //
CREATE PROCEDURE ub_f5_fixture_assert(IN p_ok BOOLEAN, IN p_message VARCHAR(128))
BEGIN
 IF p_ok IS NULL OR p_ok=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=p_message; END IF;
END//
DELIMITER ;
CALL ub_f5_fixture_assert((SELECT COUNT(*)=0 FROM ub_properties),'Use a disposable empty property database');
CALL ub_f5_fixture_assert((SELECT COUNT(*)=0 FROM ub_business_npc_sales),'NPC fixture requires empty receipts');
CALL ub_f5_fixture_assert(MOD(UNIX_TIMESTAMP(),720)<690,'Slot about to change: wait for next slot before running');
SET @slot=FLOOR(UNIX_TIMESTAMP()/720);
SET @id1=100000+MOD(@slot,5);
SET @id2=@id1+1;
SET @state_before=(SELECT balance FROM ub_state_budget WHERE id=1);
INSERT INTO ub_properties(id,slot_cmd,sub_type,label,owner,ub_business_slot,ub_business_open,locked)
VALUES(@id1,'bizz','market','NPC fixture 1','F5_TEST_OWNER_1',1,1,0),
 (@id2,'bizz','market','NPC fixture 2','F5_TEST_OWNER_2',1,1,0);
INSERT INTO ub_business_stock(property_id,ownership_revision,sku,quantity)
VALUES(@id1,1,'water',10),(@id2,1,'water',10);

-- stale, wrong offline slot, wrong price, wrong tax and closed firms must not mutate.
CALL ub_npc_sale(@id1,'F5_TEST_OWNER_1',1,@slot-1,1,'water','Voda',3,300,0);
CALL ub_npc_sale(@id2,'F5_TEST_OWNER_2',1,@slot,0,'water','Voda',3,300,0);
CALL ub_npc_sale(@id1,'F5_TEST_OWNER_1',1,@slot,0,'water','Voda',3,301,0);
CALL ub_npc_sale(@id1,'F5_TEST_OWNER_1',1,@slot,0,'water','Voda',3,300,1);
UPDATE ub_properties SET ub_business_open=0,locked=1 WHERE id=@id1;
CALL ub_npc_sale(@id1,'F5_TEST_OWNER_1',1,@slot,0,'water','Voda',3,300,0);
UPDATE ub_properties SET ub_business_open=1,locked=0 WHERE id=@id1;
CALL ub_f5_fixture_assert((SELECT COUNT(*)=0 FROM ub_business_npc_sales),'Invalid NPC call created sale');
CALL ub_f5_fixture_assert((SELECT SUM(quantity)=20 FROM ub_business_stock WHERE property_id IN(@id1,@id2)),'Invalid NPC call moved stock');

-- Valid offline 3x water: $9, rounded $0 tax. Repeat exact slot as online is also blocked.
CALL ub_npc_sale(@id1,'F5_TEST_OWNER_1',1,@slot,0,'water','Voda',3,300,0);
CALL ub_npc_sale(@id1,'F5_TEST_OWNER_1',1,@slot,1,'water','Voda',3,300,0);
CALL ub_f5_fixture_assert((SELECT COUNT(*)=1 FROM ub_business_npc_sales WHERE property_id=@id1),'Offline sale or duplicate failed');
CALL ub_f5_fixture_assert((SELECT quantity=7 FROM ub_business_stock WHERE property_id=@id1 AND sku='water'),'Wrong stock after sale');
CALL ub_f5_fixture_assert((SELECT ub_business_balance=9 FROM ub_properties WHERE id=@id1),'Wrong owner balance');

-- Force error after finance + receipt inserts, before stock journal completes: everything must roll back.
DELIMITER //
CREATE TRIGGER ub_f5_test_rollback BEFORE INSERT ON ub_business_stock_moves FOR EACH ROW
BEGIN
 IF NEW.kind='npc_sale' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='intentional F5 fixture rollback'; END IF;
END//
CREATE PROCEDURE ub_f5_fixture_rollback(IN p_id INT, IN p_slot BIGINT)
BEGIN
 DECLARE failed BOOLEAN DEFAULT FALSE;
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET failed=TRUE;
  CALL ub_npc_sale(p_id,'F5_TEST_OWNER_2',1,p_slot,1,'water','Voda',3,300,0);
 END;
 CALL ub_f5_fixture_assert(failed,'Expected injected rollback error');
END//
DELIMITER ;
CALL ub_f5_fixture_rollback(@id2,@slot);
DROP TRIGGER ub_f5_test_rollback;
DROP PROCEDURE ub_f5_fixture_rollback;
CALL ub_f5_fixture_assert((SELECT COUNT(*)=0 FROM ub_business_npc_sales WHERE property_id=@id2),'Rollback left receipt');
CALL ub_f5_fixture_assert((SELECT COUNT(*)=0 FROM ub_business_finance WHERE property_id=@id2),'Rollback left revenue');
CALL ub_f5_fixture_assert((SELECT quantity=10 FROM ub_business_stock WHERE property_id=@id2 AND sku='water'),'Rollback changed stock');
CALL ub_f5_fixture_assert((SELECT ub_business_balance=0 FROM ub_properties WHERE id=@id2),'Rollback changed balance');
-- Price override: 3 x $3.60 rounds to $11, plus $1 tax.
INSERT INTO ub_business_prices(property_id,ownership_revision,sku,price_cents) VALUES(@id2,1,'water',360);
CALL ub_npc_sale(@id2,'F5_TEST_OWNER_2',1,@slot,1,'water','Voda',3,360,1);
CALL ub_f5_fixture_assert((SELECT ub_business_balance=11 FROM ub_properties WHERE id=@id2),'Online revenue missing');
CALL ub_f5_fixture_assert((SELECT balance=@state_before+1 FROM ub_state_budget WHERE id=1),'NPC state tax incorrect');
CALL ub_f5_fixture_assert((SELECT COUNT(*)=2 FROM ub_business_stock_moves WHERE npc_id IS NOT NULL),'Unexpected NPC stock movement count');
CALL ub_f5_fixture_assert((SELECT COUNT(*)=2 FROM ub_business_npc_sales),'Unexpected NPC receipt count');
CALL ub_f5_fixture_assert((SELECT COUNT(*)=2 FROM ub_business_finance WHERE property_id IN(@id1,@id2) AND kind='revenue' AND status='complete'),'Unexpected revenue journal count');
DROP PROCEDURE ub_f5_fixture_assert;
SELECT 'F5 LIVE SQL FIXTURE PASSED' AS result;
