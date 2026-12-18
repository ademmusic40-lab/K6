-- Run only on disposable FULL G4-migrated MariaDB copy with FXServer stopped.
-- Fixture leaves organization, membership, mapping and loan records. Uses 2 saved throwaway characters.
DELIMITER //
CREATE PROCEDURE ub_g4_assert(IN p_ok BOOLEAN,IN p_msg VARCHAR(128))
BEGIN IF p_ok IS NULL OR p_ok=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=p_msg;END IF;END//
CREATE PROCEDURE ub_g4_live_test(IN p_a VARCHAR(50),IN p_b VARCHAR(50))
BEGIN
 DECLARE v_org INT;DECLARE v_loan BIGINT;DECLARE v_slot INT;DECLARE v_rev BIGINT;DECLARE v_denied BOOLEAN DEFAULT FALSE;
 CALL ub_g4_assert((SELECT COUNT(*)=2 FROM players WHERE citizenid IN(p_a,p_b)),'Two distinct saved test characters');
 CALL ub_g4_assert(NOT EXISTS(SELECT 1 FROM ub_org_members WHERE citizenid IN(p_a,p_b)),'Fixture users must have no membership');
 CALL ub_g4_assert(NOT EXISTS(SELECT 1 FROM ub_organizations WHERE code='g4_sql_fixture'),'Fixture exists');
 CALL ub_org_create('fixture','g4_sql_fixture','G4 fixture','legal',5,0,0);
 SELECT id,revision INTO v_org,v_rev FROM ub_organizations WHERE code='g4_sql_fixture';
 CALL ub_org_configure('fixture',v_org,v_rev,'G4 fixture','legal',5,0,0,1); SET v_rev=v_rev+1;
 CALL ub_org_rank('fixture',v_org,v_rev,1,'Član',0,8,0); SET v_rev=v_rev+1;
 CALL ub_org_member('fixture',v_org,v_rev,p_a,1,'add',2); SET v_rev=v_rev+1;
 CALL ub_org_member('fixture',v_org,v_rev,p_b,1,'add',2); SET v_rev=v_rev+1;
 CALL ub_org_vehicle('fixture',v_org,v_rev,'bison',2,1,0,0,0,0,0,0); SET v_rev=v_rev+1;
 CALL ub_org_asset_map('fixture',v_org,v_rev,'vehicle','bison',1,9000,9000,30,90); SET v_rev=v_rev+1;
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_denied=TRUE;
  CALL ub_org_asset_map('fixture',v_org,v_rev,'vehicle','bison',2,9001,9000,30,90);
 END;
 CALL ub_g4_assert(v_denied,'Overlapping parking accepted');
 CALL ub_org_asset_map('fixture',v_org,v_rev,'vehicle','bison',2,9010,9000,30,90); SET v_rev=v_rev+1;
 CALL ub_g4_assert((SELECT COUNT(*)=2 FROM ub_org_vehicle_slots WHERE org_id=v_org),'Two parking rows expected');
 CALL ub_org_vehicle('fixture',v_org,v_rev,'bison',1,1,0,0,0,0,0,0); SET v_rev=v_rev+1;
 CALL ub_g4_assert((SELECT COUNT(*)=1 FROM ub_org_vehicle_slots WHERE org_id=v_org),'Reduced template not retired');
 SELECT id INTO v_slot FROM ub_org_vehicle_slots WHERE org_id=v_org;
 CALL ub_org_slot_remove('fixture',v_org,v_rev,v_slot); SET v_rev=v_rev+1;
 CALL ub_org_asset_map('fixture',v_org,v_rev,'equipment','',0,9000,9000,30,0); SET v_rev=v_rev+1;
 CALL ub_org_equipment('fixture',v_org,v_rev,'radio',1,1,0); SET v_rev=v_rev+1;
 CALL ub_org_loan_begin(v_org,p_a,'radio');
 SELECT id INTO v_loan FROM ub_org_equipment_loans WHERE citizenid=p_a AND item_name='radio' AND active_slot=1;
 CALL ub_org_loan_step(v_loan,p_a,'pending','issued');
 SET v_denied=FALSE;
 BEGIN DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_denied=TRUE;CALL ub_org_loan_begin(v_org,p_b,'radio');END;
 CALL ub_g4_assert(v_denied,'Out-of-stock issuance accepted');
 SET v_denied=FALSE;
 BEGIN DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_denied=TRUE;CALL ub_org_equipment('fixture',v_org,v_rev,'radio',1,1,1);END;
 CALL ub_g4_assert(v_denied,'Loaned equipment template deleted');
 CALL ub_org_loan_step(v_loan,p_a,'issued','returning');
 CALL ub_org_loan_step(v_loan,p_a,'returning','returned');
 CALL ub_org_loan_begin(v_org,p_b,'radio');
 SELECT id INTO v_loan FROM ub_org_equipment_loans WHERE citizenid=p_b AND item_name='radio' AND active_slot=1;
 CALL ub_org_loan_step(v_loan,p_b,'pending','review');
 SET v_denied=FALSE;
 BEGIN DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_denied=TRUE;CALL ub_org_loan_begin(v_org,p_a,'radio');END;
 CALL ub_g4_assert(v_denied,'Review reservation not held');
 CALL ub_org_uniform_set('fixture',v_org,v_rev,0,'Test uniform','male',1,'{"components":[{"slot":3,"drawable":0,"texture":0},{"slot":4,"drawable":0,"texture":0},{"slot":5,"drawable":0,"texture":0},{"slot":6,"drawable":0,"texture":0},{"slot":7,"drawable":0,"texture":0},{"slot":8,"drawable":0,"texture":0},{"slot":9,"drawable":0,"texture":0},{"slot":10,"drawable":0,"texture":0},{"slot":11,"drawable":0,"texture":0}],"props":[{"slot":0,"drawable":-1,"texture":0},{"slot":1,"drawable":-1,"texture":0},{"slot":2,"drawable":-1,"texture":0},{"slot":6,"drawable":-1,"texture":0},{"slot":7,"drawable":-1,"texture":0}]}',0);
 CALL ub_g4_assert((SELECT COUNT(*)=1 FROM ub_org_uniforms WHERE org_id=v_org),'Uniform row missing');
 SELECT 'G4 SQL asset fixture passed' AS result;
END//
DELIMITER ;
-- CALL ub_g4_live_test('TEST_CID_A','TEST_CID_B');
