-- Updated for G3.1 head-only leader policy; run only on latest disposable migrated DB.
-- Disposable G3 MariaDB copy ONLY, FXServer stopped. Uses actual transactions but NO
-- Qbox cash movements. Requires 3 actual saved test characters with no membership/payday/finance pending.
-- Changes state budget on the disposable copy and leaves fixture rows. Never run on real server.
DELIMITER //
CREATE PROCEDURE ub_g3_assert(IN p_ok BOOLEAN,IN p_msg VARCHAR(128))
BEGIN IF p_ok IS NULL OR p_ok=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=p_msg; END IF; END//
CREATE PROCEDURE ub_g3_denied(IN p_ref VARCHAR(100),IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_kind VARCHAR(20),IN p_bucket VARCHAR(10),IN p_amount INT,IN p_hour BIGINT,IN p_admin INT)
BEGIN
 DECLARE v_denied BOOLEAN DEFAULT FALSE; DECLARE v_before BIGINT;
 SELECT revision INTO v_before FROM ub_organizations WHERE id=p_org;
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_denied=TRUE;
  CALL ub_org_finance_prepare(p_ref,p_actor,p_org,p_rev,p_kind,p_bucket,p_amount,p_hour,p_admin);
 END;
 CALL ub_g3_assert(v_denied,'Forbidden finance action accepted');
 CALL ub_g3_assert((SELECT revision=v_before FROM ub_organizations WHERE id=p_org),'Denied action changed org');
END//
CREATE PROCEDURE ub_g3_live_test(IN p_public VARCHAR(50),IN p_gang VARCHAR(50),IN p_private VARCHAR(50))
BEGIN
 DECLARE v_public INT; DECLARE v_gang INT; DECLARE v_private INT; DECLARE v_rev BIGINT; DECLARE v_id BIGINT;
 DECLARE v_hour BIGINT DEFAULT 987654321; DECLARE v_denied BOOLEAN DEFAULT FALSE;
 CALL ub_g3_assert((SELECT COUNT(*)=3 FROM players WHERE citizenid IN(p_public,p_gang,p_private)),'Three distinct fixture characters required');
 CALL ub_g3_assert(NOT EXISTS(SELECT 1 FROM ub_org_members WHERE citizenid IN(p_public,p_gang,p_private)),'Fixture characters must have no memberships');
 CALL ub_g3_assert(NOT EXISTS(SELECT 1 FROM ub_payday_runs WHERE citizenid IN(p_public,p_gang,p_private)),'Fixture characters must have no previous paydays');
 CALL ub_g3_assert(NOT EXISTS(SELECT 1 FROM ub_finance_operations WHERE citizenid IN(p_public,p_gang,p_private) AND status='pending'),'Fixture character finance pending');
 CALL ub_g3_assert(NOT EXISTS(SELECT 1 FROM ub_organizations WHERE code IN('g3_public_fixture','g3_gang_fixture','g3_private_fixture')),'Fixture already exists');
 CALL ub_org_create('fixture','g3_public_fixture','G3 MUP test','police',10,0,300);
 CALL ub_org_create('fixture','g3_gang_fixture','G3 gang test','gang',10,0,100);
 CALL ub_org_create('fixture','g3_private_fixture','G3 private test','legal',10,0,100);
 SELECT id INTO v_public FROM ub_organizations WHERE code='g3_public_fixture';
 SELECT id INTO v_gang FROM ub_organizations WHERE code='g3_gang_fixture';
 SELECT id INTO v_private FROM ub_organizations WHERE code='g3_private_fixture';
 CALL ub_org_configure('fixture',v_public,1,'G3 MUP test','police',10,0,300,1);
 CALL ub_org_rank('fixture',v_public,2,10,'Lider',150,31,0);
 CALL ub_org_member('fixture',v_public,3,p_public,10,'leader',2);
 CALL ub_org_configure('fixture',v_gang,1,'G3 gang test','gang',10,0,100,1);
 CALL ub_org_rank('fixture',v_gang,2,10,'Lider',100,31,0);
 CALL ub_org_member('fixture',v_gang,3,p_gang,10,'leader',2);
 CALL ub_org_configure('fixture',v_private,1,'G3 private test','legal',10,0,100,1);
 CALL ub_org_rank('fixture',v_private,2,10,'Lider',80,31,0);
 CALL ub_org_member('fixture',v_private,3,p_private,10,'leader',2);
 UPDATE ub_state_budget SET balance=200,reserve_total=0 WHERE id=1; -- disposable fixture only
 CALL ub_g3_denied('g3-deny-grant',p_public,v_public,4,'state_grant','legal',100,v_hour,0);
 CALL ub_g3_denied('g3-deny-gang',p_public,v_gang,4,'state_grant','legal',100,v_hour,1);
 CALL ub_org_finance_prepare('g3-grant',p_public,v_public,4,'state_grant','legal',100,v_hour,1);
 CALL ub_g3_assert((SELECT balance=100 FROM ub_organizations WHERE id=v_public) AND (SELECT balance=100 FROM ub_state_budget WHERE id=1),'State grant not conserved');
 CALL ub_g3_denied('g3-public-withdraw',p_public,v_public,5,'withdraw','legal',10,v_hour,0);
 CALL ub_g3_denied('g3-public-dirty',p_public,v_public,5,'deposit','illegal',10,v_hour,0);
 CALL ub_org_finance_prepare('g3-return',p_public,v_public,5,'state_return','legal',50,v_hour,1);
 CALL ub_g3_assert((SELECT balance=50 FROM ub_organizations WHERE id=v_public) AND (SELECT balance=150 FROM ub_state_budget WHERE id=1),'State return not conserved');
 CALL ub_org_finance_prepare('g3-deposit-legal',p_gang,v_gang,4,'deposit','legal',120,v_hour,0);
 SELECT id INTO v_id FROM ub_org_finance WHERE request_key='g3-deposit-legal';
 CALL ub_g3_assert((SELECT balance=0 FROM ub_organizations WHERE id=v_gang),'Deposit posted before external debit confirmed');
 CALL ub_g3_denied('g3-second-pending',p_gang,v_gang,5,'deposit','illegal',10,v_hour,0);
 CALL ub_org_finance_finish(v_id,p_gang,1);
 CALL ub_g3_assert((SELECT balance=120 FROM ub_organizations WHERE id=v_gang),'Legal deposit not posted');
 SET v_denied=FALSE;
 BEGIN DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_denied=TRUE; CALL ub_org_finance_finish(v_id,p_gang,1); END;
 CALL ub_g3_assert(v_denied AND (SELECT balance=120 FROM ub_organizations WHERE id=v_gang),'Deposit replay changed funds');
 CALL ub_org_finance_prepare('g3-deposit-illegal',p_gang,v_gang,6,'deposit','illegal',80,v_hour,0);
 SELECT id INTO v_id FROM ub_org_finance WHERE request_key='g3-deposit-illegal';CALL ub_org_finance_finish(v_id,p_gang,1);
 CALL ub_g3_assert((SELECT balance=120 AND illegal_balance=80 FROM ub_organizations WHERE id=v_gang),'Source balances not separated');
 SELECT revision INTO v_rev FROM ub_organizations WHERE id=v_gang;
 CALL ub_g3_denied('g3-withdraw-crossorg',p_public,v_gang,v_rev,'withdraw','legal',10,v_hour,0);
 CALL ub_g3_denied('g3-withdraw-over',p_gang,v_gang,v_rev,'withdraw','illegal',81,v_hour,0);
 CALL ub_org_finance_prepare('g3-withdraw-illegal',p_gang,v_gang,v_rev,'withdraw','illegal',30,v_hour,0);
 SELECT id INTO v_id FROM ub_org_finance WHERE request_key='g3-withdraw-illegal';
 CALL ub_g3_assert((SELECT illegal_balance=50 FROM ub_organizations WHERE id=v_gang),'Withdrawal not reserved');
 CALL ub_org_finance_finish(v_id,p_gang,1);
 INSERT INTO ub_payday_runs(citizenid,hour_id,stage) VALUES(p_public,v_hour,'org_started'),(p_gang,v_hour,'org_started'),(p_private,v_hour,'org_started');
 SELECT revision INTO v_rev FROM ub_organizations WHERE id=v_gang;
 CALL ub_org_pay_prepare('g3-pay-gang',p_gang,v_hour,v_gang,v_rev,1);
 SELECT id INTO v_id FROM ub_org_finance WHERE request_key='g3-pay-gang';CALL ub_org_finance_finish(v_id,p_gang,1);
 CALL ub_g3_assert((SELECT balance=20 AND illegal_balance=50 FROM ub_organizations WHERE id=v_gang),'Salary used wrong source');
 SELECT revision INTO v_rev FROM ub_organizations WHERE id=v_private;
 CALL ub_org_pay_prepare('g3-pay-private',p_private,v_hour,v_private,v_rev,1);
 CALL ub_g3_assert(NOT EXISTS(SELECT 1 FROM ub_org_finance WHERE request_key='g3-pay-private'),'Private entity got state subsidy');
 SELECT revision INTO v_rev FROM ub_organizations WHERE id=v_public;
 CALL ub_org_pay_prepare('g3-pay-public',p_public,v_hour,v_public,v_rev,1);
 SELECT id INTO v_id FROM ub_org_finance WHERE request_key='g3-pay-public';CALL ub_org_finance_finish(v_id,p_public,1);
 CALL ub_g3_assert((SELECT balance=0 FROM ub_organizations WHERE id=v_public) AND (SELECT balance=50 AND reserve_total=0 FROM ub_state_budget WHERE id=1),'Public salary state draw incorrect');
 INSERT INTO ub_payday_runs(citizenid,hour_id,stage) VALUES(p_public,v_hour+1,'org_started');
 SELECT revision INTO v_rev FROM ub_organizations WHERE id=v_public;
 CALL ub_org_pay_prepare('g3-pay-reserve',p_public,v_hour+1,v_public,v_rev,1);
 SELECT id INTO v_id FROM ub_org_finance WHERE request_key='g3-pay-reserve';CALL ub_org_finance_finish(v_id,p_public,1);
 CALL ub_g3_assert((SELECT balance=0 AND reserve_total=100 FROM ub_state_budget WHERE id=1),'Reserve funding incorrect');
 SET v_denied=FALSE;SELECT revision INTO v_rev FROM ub_organizations WHERE id=v_public;
 BEGIN DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_denied=TRUE; CALL ub_org_pay_prepare('g3-pay-duplicate',p_public,v_hour+1,v_public,v_rev,1); END;
 CALL ub_g3_assert(v_denied,'Duplicate salary accepted');
 UPDATE ub_payday_runs SET status='completed',stage='completed' WHERE citizenid IN(p_public,p_gang,p_private) AND hour_id IN(v_hour,v_hour+1);
 SELECT revision INTO v_rev FROM ub_organizations WHERE id=v_gang;
 CALL ub_org_finance_prepare('g3-review',p_gang,v_gang,v_rev,'withdraw','illegal',10,v_hour,0);
 SELECT id INTO v_id FROM ub_org_finance WHERE request_key='g3-review';CALL ub_org_finance_finish(v_id,p_gang,0);
 CALL ub_g3_assert((SELECT status='review' FROM ub_org_finance WHERE id=v_id) AND (SELECT illegal_balance=40 FROM ub_organizations WHERE id=v_gang),'Uncertain withdrawal not held for review');
 SELECT revision INTO v_rev FROM ub_organizations WHERE id=v_gang;
 CALL ub_g3_denied('g3-review-blocked',p_gang,v_gang,v_rev,'deposit','legal',1,v_hour,0);
 SELECT 'G3 SQL fixture passed (wallet side effects intentionally simulated)' AS result;
END//
DELIMITER ;
-- CALL ub_g3_live_test('TEST_PUBLIC','TEST_GANG','TEST_PRIVATE');
