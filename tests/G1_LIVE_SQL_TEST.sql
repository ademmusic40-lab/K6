-- Updated for G3.1 head-only leader policy; run only on latest disposable migrated DB.
-- Run ONLY in a disposable migrated G1 MariaDB copy with FXServer stopped.
-- Requires two saved throwaway characters without UB membership; call procedure with their actual citizenids.
-- Leaves audit and test organization rows for inspection. Never use real players. Not run in workspace.
DELIMITER //
CREATE PROCEDURE ub_g1_assert(IN p_ok BOOLEAN,IN p_msg VARCHAR(128))
BEGIN IF p_ok IS NULL OR p_ok=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=p_msg; END IF; END//
CREATE PROCEDURE ub_g1_live_test(IN p_a VARCHAR(50),IN p_b VARCHAR(50))
BEGIN
 DECLARE v_org INT; DECLARE v_other INT; DECLARE v_rev BIGINT; DECLARE v_denied BOOLEAN DEFAULT FALSE;
 CALL ub_g1_assert(p_a<>p_b AND (SELECT COUNT(*) FROM players WHERE citizenid IN(p_a,p_b))=2,'Two distinct saved throwaway characters required');
 CALL ub_g1_assert(NOT EXISTS(SELECT 1 FROM ub_org_members WHERE citizenid IN(p_a,p_b)),'Characters must not be in organizations');
 CALL ub_g1_assert(NOT EXISTS(SELECT 1 FROM ub_organizations WHERE code IN('g1_sql_fixture','g1_sql_other')),'Test fixture already exists');
 CALL ub_org_create('fixture','g1_sql_fixture','G1 SQL fixture','gang',2,0,0);
 CALL ub_org_create('fixture','g1_sql_other','G1 SQL other','legal',2,0,0);
 SELECT id,revision INTO v_org,v_rev FROM ub_organizations WHERE code='g1_sql_fixture';
 SELECT id INTO v_other FROM ub_organizations WHERE code='g1_sql_other';
 CALL ub_g1_assert((SELECT enabled=0 AND balance=0 FROM ub_organizations WHERE id=v_org),'Must be disabled and un-funded');
 CALL ub_org_configure('fixture',v_org,v_rev,'G1 SQL fixture','gang',2,0,0,1);
 SET v_rev=v_rev+1;
 CALL ub_org_rank('fixture',v_org,v_rev,2,'Test rank',10,1,0);
 SET v_rev=v_rev+1;
 CALL ub_org_member('fixture',v_org,v_rev,p_a,10,'leader',2);
 SET v_rev=v_rev+1;
 CALL ub_org_member(p_a,v_org,v_rev,p_b,1,'invite',0);
 SET v_rev=v_rev+1;
 CALL ub_g1_assert((SELECT COUNT(*)=2 FROM ub_org_members WHERE org_id=v_org),'Leader plus invited member');
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_denied=TRUE;
  CALL ub_org_member('fixture',v_other,1,p_a,1,'add',1);
 END;
 CALL ub_g1_assert(v_denied,'Cross-organization duplicate must fail');
 SET v_denied=FALSE;
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_denied=TRUE;
  CALL ub_org_configure('fixture',v_org,v_rev,'G1 SQL fixture','legal',2,0,0,1);
 END;
 CALL ub_g1_assert(v_denied,'Occupied category cannot change');
 SET v_denied=FALSE;
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_denied=TRUE;
  CALL ub_org_configure('fixture',v_org,v_rev-1,'Stale','gang',2,0,0,1);
 END;
 CALL ub_g1_assert(v_denied,'Stale revision must fail');
 CALL ub_org_member('fixture',v_org,v_rev,p_b,10,'leader',2);
 SET v_rev=v_rev+1;
 CALL ub_g1_assert((SELECT rank_no=1 AND leader_slot IS NULL FROM ub_org_members WHERE citizenid=p_a),'Previous leader must be demoted');
 CALL ub_g1_assert((SELECT rank_no=10 AND leader_slot=1 FROM ub_org_members WHERE citizenid=p_b),'New leader must occupy unique leader slot');
 CALL ub_org_hq('fixture',v_org,v_rev,12,34,56,90);
 SET v_rev=v_rev+1;
 CALL ub_org_vehicle('fixture',v_org,v_rev,'bobcatxl',2,2,0,0,0,0,0,0);
 SET v_rev=v_rev+1;
 CALL ub_org_vehicle('fixture',v_org,v_rev,'bobcatxl',1,1,0,1,10,20,30,45);
 SET v_rev=v_rev+1;
 CALL ub_g1_assert((SELECT quantity=2 AND min_rank=2 AND spawn_x=10 FROM ub_org_vehicles_config WHERE org_id=v_org AND model='bobcatxl'),'Mapping must retain quantity and rank');
 SET v_denied=FALSE;
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_denied=TRUE;
  CALL ub_org_rank('fixture',v_org,v_rev,2,'',0,0,1);
 END;
 CALL ub_g1_assert(v_denied,'Rank used by fleet must not be removed');
 CALL ub_g1_assert((SELECT revision=v_rev AND balance=0 FROM ub_organizations WHERE id=v_org),'Rejected actions do not mutate revision or balance');
 CALL ub_g1_assert((SELECT COUNT(*)=v_rev FROM ub_org_audit WHERE org_id=v_org),'One audit per revision including creation');
 SELECT 'G1 SQL registry fixture passed' AS result;
END//
DELIMITER ;
-- Then run manually after replacing placeholders with your test characters:
-- CALL ub_g1_live_test('TEST_CID_A','TEST_CID_B');
