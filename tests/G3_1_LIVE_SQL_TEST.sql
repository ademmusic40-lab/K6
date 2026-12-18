-- Disposable FULL G3.1 MariaDB test only, FXServer stopped; requires 3 saved test characters
-- with no memberships. This fixture creates organizations and membership/audit rows. No real players.
DELIMITER //
CREATE PROCEDURE ub_g31_assert(IN p_ok BOOLEAN,IN p_msg VARCHAR(128))
BEGIN IF p_ok IS NULL OR p_ok=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=p_msg; END IF; END//
CREATE PROCEDURE ub_g31_member_denied(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_target VARCHAR(50),IN p_rank INT,IN p_action VARCHAR(16),IN p_role INT)
BEGIN
 DECLARE v_denied BOOLEAN DEFAULT FALSE; DECLARE v_before BIGINT;
 SELECT revision INTO v_before FROM ub_organizations WHERE id=p_org;
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_denied=TRUE;
  CALL ub_org_member(p_actor,p_org,p_rev,p_target,p_rank,p_action,p_role);
 END;
 CALL ub_g31_assert(v_denied,'Forbidden leader/authority action accepted');
 CALL ub_g31_assert((SELECT revision=v_before FROM ub_organizations WHERE id=p_org),'Denied action mutated revision');
END//
CREATE PROCEDURE ub_g31_live_test(IN p_owner VARCHAR(50),IN p_leader VARCHAR(50),IN p_target VARCHAR(50))
BEGIN
 DECLARE v_pub INT; DECLARE v_priv INT; DECLARE v_denied BOOLEAN DEFAULT FALSE;
 CALL ub_g31_assert((SELECT COUNT(*)=3 FROM players WHERE citizenid IN(p_owner,p_leader,p_target)),'Three distinct saved chars required');
 CALL ub_g31_assert(NOT EXISTS(SELECT 1 FROM ub_org_members WHERE citizenid IN(p_owner,p_leader,p_target)),'Fixture chars must have no membership');
 CALL ub_g31_assert(NOT EXISTS(SELECT 1 FROM ub_organizations WHERE code IN('g31_pub_fixture','g31_priv_fixture')),'Fixture exists');
 CALL ub_org_create('fixture','g31_pub_fixture','G31 public','police',10,0,0);
 CALL ub_org_create('fixture','g31_priv_fixture','G31 private','gang',10,0,0);
 SELECT id INTO v_pub FROM ub_organizations WHERE code='g31_pub_fixture';
 SELECT id INTO v_priv FROM ub_organizations WHERE code='g31_priv_fixture';
 CALL ub_org_member('fixture',v_pub,1,p_owner,1,'add',2);
 CALL ub_g31_member_denied('fixture',v_priv,1,p_leader,10,'leader',1);
 CALL ub_org_member('fixture',v_priv,1,p_leader,10,'leader',2);
 CALL ub_g31_member_denied('fixture',v_priv,2,p_leader,1,'remove',1);
 CALL ub_g31_member_denied('fixture',v_priv,2,p_leader,1,'setrank',1);
 CALL ub_g31_member_denied(p_owner,v_priv,2,p_target,10,'leader',3);
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_denied=TRUE;
  CALL ub_org_authority_set('fixture',v_pub,2,p_owner,'private');
 END;
 CALL ub_g31_assert(v_denied,'Public private ownership accepted');
 CALL ub_org_authority_set('fixture',v_priv,2,p_owner,'private');
 CALL ub_g31_assert((SELECT authority_cid=p_owner AND authority_mode='private' FROM ub_organizations WHERE id=v_priv),'Owner not saved');
 CALL ub_g31_assert((SELECT org_id=v_pub AND rank_no=1 FROM ub_org_members WHERE citizenid=p_owner),'Owner changed existing membership');
 CALL ub_g31_member_denied('fixture',v_priv,3,p_target,1,'add',1);
 CALL ub_org_member(p_owner,v_priv,3,p_target,10,'leader',3);
 CALL ub_g31_assert((SELECT rank_no=1 FROM ub_org_members WHERE citizenid=p_leader),'Old leader must be demoted');
 CALL ub_g31_assert((SELECT rank_no=10 FROM ub_org_members WHERE citizenid=p_target),'New leader missing');
 CALL ub_g31_member_denied(p_owner,v_pub,2,p_target,10,'leader',3);
 SET v_denied=FALSE;
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_denied=TRUE;
  CALL ub_org_member_manage(p_target,v_priv,4,p_leader,10,'transfer');
 END;
 CALL ub_g31_assert(v_denied,'Member leader transfer bypass');
 CALL ub_org_member(p_owner,v_priv,4,p_target,1,'unleader',3);
 CALL ub_g31_assert(NOT EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=v_priv AND leader_slot=1),'Leader not removed');
 CALL ub_org_authority_set('fixture',v_priv,5,'','none');
 CALL ub_g31_member_denied(p_owner,v_priv,6,p_leader,10,'leader',3);
 CALL ub_org_member('fixture',v_priv,6,p_leader,10,'leader',2);
 CALL ub_g31_assert((SELECT authority_cid IS NULL AND authority_mode='none' FROM ub_organizations WHERE id=v_priv),'Revocation failed');
 CALL ub_org_authority_set('fixture',v_pub,2,p_target,'delegate');
 CALL ub_g31_assert((SELECT authority_cid=p_target AND authority_mode='delegate' FROM ub_organizations WHERE id=v_pub),'Public delegation failed');
 CALL ub_g31_assert((SELECT org_id=v_priv AND rank_no=1 FROM ub_org_members WHERE citizenid=p_target),'Delegate membership changed');
 SELECT 'G3.1 SQL authority fixture passed' AS result;
END//
DELIMITER ;
-- CALL ub_g31_live_test('TEST_A','TEST_B','TEST_C');
