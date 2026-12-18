-- Updated for G3.1 head-only leader policy; run only on latest disposable migrated DB.
-- Disposable G2-migrated MariaDB database only. FXServer stopped. Four saved throwaway characters
-- without memberships required. DO NOT run on a production DB or real players. Fixture leaves rows.
-- Game Lua tests validate invitation consent; direct calls here validate the SQL operation independently.
DELIMITER //
CREATE PROCEDURE ub_g2_assert(IN p_ok BOOLEAN,IN p_msg VARCHAR(128))
BEGIN IF p_ok IS NULL OR p_ok=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=p_msg; END IF; END//
CREATE PROCEDURE ub_g2_expect_denied(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_target VARCHAR(50),IN p_rank INT,IN p_action VARCHAR(16))
BEGIN
 DECLARE v_denied BOOLEAN DEFAULT FALSE; DECLARE v_before BIGINT; DECLARE v_audit BIGINT;
 SELECT revision INTO v_before FROM ub_organizations WHERE id=p_org;
 SELECT COUNT(*) INTO v_audit FROM ub_org_audit WHERE org_id=p_org;
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_denied=TRUE;
  CALL ub_org_member_manage(p_actor,p_org,p_rev,p_target,p_rank,p_action);
 END;
 CALL ub_g2_assert(v_denied,'Forbidden action was accepted');
 CALL ub_g2_assert((SELECT revision=v_before FROM ub_organizations WHERE id=p_org),'Denied action changed revision');
 CALL ub_g2_assert((SELECT COUNT(*)=v_audit FROM ub_org_audit WHERE org_id=p_org),'Denied action changed audit');
END//
CREATE PROCEDURE ub_g2_live_test(IN p_leader VARCHAR(50),IN p_officer VARCHAR(50),IN p_member VARCHAR(50),IN p_other VARCHAR(50))
BEGIN
 DECLARE v_id INT; DECLARE v_other INT; DECLARE v_rev BIGINT;
 CALL ub_g2_assert((SELECT COUNT(*)=4 FROM players WHERE citizenid IN(p_leader,p_officer,p_member,p_other)),'Four distinct saved fixture characters required');
 CALL ub_g2_assert(NOT EXISTS(SELECT 1 FROM ub_org_members WHERE citizenid IN(p_leader,p_officer,p_member,p_other)),'Fixture characters must not have organizations');
 CALL ub_g2_assert(NOT EXISTS(SELECT 1 FROM ub_organizations WHERE code IN('g2_sql_fixture','g2_sql_other')),'Fixture already exists');
 CALL ub_org_create('fixture','g2_sql_fixture','G2 SQL fixture','police',3,0,0);
 CALL ub_org_create('fixture','g2_sql_other','G2 SQL other','gang',2,0,0);
 SELECT id,revision INTO v_id,v_rev FROM ub_organizations WHERE code='g2_sql_fixture';
 SELECT id INTO v_other FROM ub_organizations WHERE code='g2_sql_other';
 CALL ub_org_configure('fixture',v_id,v_rev,'G2 SQL fixture','police',3,0,0,1); SET v_rev=v_rev+1;
 CALL ub_org_rank('fixture',v_id,v_rev,5,'Oficir',0,3,0); SET v_rev=v_rev+1;
 CALL ub_org_rank('fixture',v_id,v_rev,2,'Stariji',0,1,0); SET v_rev=v_rev+1;
 CALL ub_org_rank('fixture',v_id,v_rev,3,'Oprema',0,8,0); SET v_rev=v_rev+1;
 CALL ub_org_member('fixture',v_id,v_rev,p_leader,10,'leader',2); SET v_rev=v_rev+1;
 CALL ub_org_member_manage(p_leader,v_id,v_rev,p_officer,1,'invite'); SET v_rev=v_rev+1;
 CALL ub_org_member_manage(p_leader,v_id,v_rev,p_officer,5,'rank'); SET v_rev=v_rev+1;
 CALL ub_org_member_manage(p_officer,v_id,v_rev,p_member,1,'invite'); SET v_rev=v_rev+1;
 CALL ub_g2_expect_denied(p_member,v_id,v_rev,p_officer,1,'remove');
 CALL ub_g2_expect_denied(p_officer,v_id,v_rev,p_officer,2,'rank');
 CALL ub_g2_expect_denied(p_officer,v_id,v_rev,p_member,5,'rank');
 CALL ub_g2_expect_denied(p_officer,v_id,v_rev,p_member,3,'rank');
 CALL ub_g2_expect_denied(p_officer,v_id,v_rev,p_leader,1,'remove');
 CALL ub_g2_expect_denied(p_leader,v_id,v_rev,p_other,1,'invite'); -- full
 CALL ub_g2_expect_denied(p_leader,v_id,v_rev-1,p_member,2,'rank'); -- stale
 CALL ub_g2_expect_denied(p_leader,v_id,v_rev,p_leader,1,'leave');
 CALL ub_g2_expect_denied(p_leader,v_id,v_rev,p_member,10,'rank');
 CALL ub_org_member_manage(p_officer,v_id,v_rev,p_member,2,'rank'); SET v_rev=v_rev+1;
 CALL ub_g2_assert((SELECT rank_no=2 FROM ub_org_members WHERE citizenid=p_member),'Promotion failed');
 CALL ub_org_member_manage(p_leader,v_id,v_rev,p_member,3,'rank'); SET v_rev=v_rev+1;
 CALL ub_g2_expect_denied(p_officer,v_id,v_rev,p_member,1,'remove'); -- protected extra permissions
 CALL ub_org_member('fixture',v_other,1,p_other,10,'leader',2);
 CALL ub_g2_expect_denied(p_leader,v_id,v_rev,p_other,10,'transfer');
 CALL ub_g2_expect_denied(p_leader,v_id,v_rev,p_other,1,'remove');
 CALL ub_g2_expect_denied(p_leader,v_id,v_rev,p_member,10,'transfer');
 CALL ub_org_member('fixture',v_id,v_rev,p_member,10,'leader',2); SET v_rev=v_rev+1;
 CALL ub_g2_assert((SELECT rank_no=1 AND leader_slot IS NULL FROM ub_org_members WHERE citizenid=p_leader),'Old leader demotion failed');
 CALL ub_g2_assert((SELECT rank_no=10 AND leader_slot=1 FROM ub_org_members WHERE citizenid=p_member),'New leader not assigned');
 CALL ub_g2_expect_denied(p_leader,v_id,v_rev,p_officer,1,'remove'); -- former leader
 CALL ub_org_member_manage(p_member,v_id,v_rev,p_officer,1,'remove'); SET v_rev=v_rev+1;
 CALL ub_g2_assert(NOT EXISTS(SELECT 1 FROM ub_org_members WHERE citizenid=p_officer),'Removal failed');
 CALL ub_org_configure('fixture',v_id,v_rev,'G2 SQL fixture','police',3,0,0,0); SET v_rev=v_rev+1;
 CALL ub_g2_expect_denied(p_member,v_id,v_rev,p_leader,2,'rank');
 CALL ub_org_member_manage(p_leader,v_id,v_rev,p_leader,1,'leave'); SET v_rev=v_rev+1;
 CALL ub_g2_assert(NOT EXISTS(SELECT 1 FROM ub_org_members WHERE citizenid=p_leader),'Inactive voluntary leave failed');
 CALL ub_g2_assert((SELECT revision=v_rev AND balance=0 FROM ub_organizations WHERE id=v_id),'Final revision or balance invalid');
 CALL ub_g2_assert((SELECT COUNT(*)=v_rev FROM ub_org_audit WHERE org_id=v_id),'Every revision needs one audit entry');
 SELECT 'G2 SQL fixture passed' AS result;
END//
DELIMITER ;
-- Run with four actual disposable saved citizenids, not real characters:
-- CALL ub_g2_live_test('TEST_A','TEST_B','TEST_C','TEST_D');
