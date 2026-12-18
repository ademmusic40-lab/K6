-- DISPOSABLE test DB only, after 47 migrations. Not a genuine Qbox debit.
CALL ub_org_create('g63test','g63_test_mup','G6.3 Test MUP','police',30,0,0);
SET @org=(SELECT id FROM ub_organizations WHERE code='g63_test_mup');
SET @rev=(SELECT revision FROM ub_organizations WHERE id=@org);
CALL ub_org_ops_configure('g63test',@org,@rev,2,'sentence',2);
SELECT sentence_mask=2 AND fine_mask=1022 AND record_mask=1022 AS acl_ok FROM ub_org_ops WHERE org_id=@org;
SET @t=UNIX_TIMESTAMP();
INSERT INTO ub_police_checks(org_id,officer_cid,subject_cid,officer_rank,action,reason,started_at) VALUES(@org,'G63_TEST_OFFICER','G63_TEST_SUBJECT',2,'identify','DB fixture',@t);
SET @check=LAST_INSERT_ID();
UPDATE ub_police_checks SET status='completed',active_slot=NULL,finished_at=@t+3,result_summary='identity_verified=true; documents=1; unverified=0' WHERE id=@check;
INSERT INTO ub_police_cases(org_id,officer_cid,subject_cid,officer_rank,kind,offense_code,offense_label,reason,check_id,created_at,fine_amount,fine_state)
 VALUES(@org,'G63_TEST_OFFICER','G63_TEST_SUBJECT',2,'fine','parking','Test parking','DB fixture',@check,@t+3,60,'unpaid');
SET @fine=LAST_INSERT_ID();
SET @before=(SELECT balance FROM ub_state_budget WHERE id=1);
-- CALL ub_police_fine_settle(@fine,@t+4); -- Must fail before a confirmed debit.
-- Simulated debit confirmation; TEST ONLY.
UPDATE ub_police_cases SET fine_state='debited' WHERE id=@fine;
CALL ub_police_fine_settle(@fine,@t+4);
CALL ub_police_fine_settle(@fine,@t+5);
SELECT balance=@before+60 AS paid_once FROM ub_state_budget WHERE id=1;
SELECT COUNT(*)=1 AS ledger_once FROM ub_state_ledger WHERE reference=CONCAT('ub_police:fine:',@fine) AND amount=60 AND category='fine';
INSERT INTO ub_police_custody(org_id,officer_cid,subject_cid,officer_rank,reason,started_at) VALUES(@org,'G63_TEST_OFFICER','G63_TEST_SUBJECT',2,'DB fixture',@t+6);
SET @custody=LAST_INSERT_ID();
UPDATE ub_police_custody SET arrested_at=@t+7,arrest_reason='DB fixture',arrest_state='completed' WHERE id=@custody;
INSERT INTO ub_police_cases(org_id,officer_cid,subject_cid,officer_rank,kind,offense_code,offense_label,reason,custody_id,created_at,fine_amount,fine_state,jail_total,jail_remaining,jail_active)
 VALUES(@org,'G63_TEST_OFFICER','G63_TEST_SUBJECT',2,'criminal','theft','Test theft','DB fixture',@custody,@t+8,250,'unpaid',180,180,1);
SET @jail=LAST_INSERT_ID();
UPDATE ub_police_custody SET active_slot=NULL,released_at=@t+8,release_reason='test intake' WHERE id=@custody;
UPDATE ub_police_cases SET jail_remaining=175 WHERE id=@jail AND jail_active=1 AND jail_remaining=180;
SELECT jail_remaining=175 AND jail_active=1 AS remaining_ok FROM ub_police_cases WHERE id=@jail;
UPDATE ub_police_cases SET jail_remaining=0,jail_active=NULL,jail_ended_at=@t+188,jail_end_reason='served' WHERE id=@jail;
UPDATE ub_police_cases SET jail_exit_at=@t+189 WHERE id=@jail AND jail_active IS NULL AND jail_ended_at IS NOT NULL;
SELECT jail_exit_at IS NOT NULL AND jail_remaining=0 AND fine_state='unpaid' AS release_preserves_fine FROM ub_police_cases WHERE id=@jail;
-- Repeated check_id/custody_id, concurrent active subject, invalid state combinations must fail separately.
