-- DISPOSABLE MariaDB test database only, after migration 63. Never run on production.
-- The simulated debited bond below is NOT a real wallet movement.
CALL ub_org_create('itest','i_test_mup','I Test MUP','police',30,0,0);
CALL ub_org_create('itest','i_test_court','I Test Court','justice',30,0,0);
SET @org=(SELECT id FROM ub_organizations WHERE code='i_test_mup');
SET @court=(SELECT id FROM ub_organizations WHERE code='i_test_court');
UPDATE ub_organizations SET enabled=1 WHERE id IN(@org,@court);
SET @t=UNIX_TIMESTAMP();
INSERT INTO ub_org_members(citizenid,org_id,rank_no) VALUES('I_TEST_JUDGE',@court,1);
INSERT INTO ub_org_duty_shifts(citizenid,org_id,started_at,last_seen_at,active_slot) VALUES('I_TEST_JUDGE',@court,@t,@t,1);
INSERT INTO ub_court_staff(citizenid,org_id,role,appointed_by,updated_at) VALUES('I_TEST_JUDGE',@court,'judge','itest',@t);
SELECT COUNT(*)=1 AS appointment_record FROM ub_court_staff_history WHERE citizenid='I_TEST_JUDGE';
INSERT INTO ub_police_custody(org_id,officer_cid,subject_cid,officer_rank,reason,started_at) VALUES(@org,'I_TEST_COP','I_TEST_SUBJECT',2,'DB fixture',@t);
SET @custody=LAST_INSERT_ID();
UPDATE ub_police_custody SET arrested_at=@t,arrest_reason='DB fixture',arrest_state='completed' WHERE id=@custody;
INSERT INTO ub_police_cases(org_id,officer_cid,subject_cid,officer_rank,kind,offense_code,offense_label,reason,custody_id,created_at,fine_amount,fine_state,jail_total,jail_remaining,jail_active)
 VALUES(@org,'I_TEST_COP','I_TEST_SUBJECT',2,'criminal','theft','Test theft','DB fixture',@custody,@t,250,'unpaid',180,180,1);
SET @case=LAST_INSERT_ID();
UPDATE ub_police_custody SET active_slot=NULL,released_at=@t,release_reason='test intake' WHERE id=@custody;
SET @work=UUID();
CALL ub_prison_work_finish(@work,@case,'I_TEST_SUBJECT','clean',@t);
SELECT jail_remaining=165 AND prison_work_credit=15 AS work_ok FROM ub_police_cases WHERE id=@case;
-- CALL ub_prison_work_finish(@work,@case,'I_TEST_SUBJECT','clean',@t); -- duplicate must fail/rollback
CALL ub_court_open(@case,'I_TEST_SUBJECT','Test appeal',@t);
SELECT court_state='pending' AS appeal_ok FROM ub_police_cases WHERE id=@case;
UPDATE ub_court_reviews SET judge_cid='I_TEST_JUDGE',bond_amount=250,bond_state='debited',revision=revision+1 WHERE case_id=@case;
CALL ub_court_bond_settle(@case,'I_TEST_SUBJECT',@t);
CALL ub_court_bond_settle(@case,'I_TEST_SUBJECT',@t);
SELECT bond_state='held' AND bond_suspended=165 AS bail_ok FROM ub_court_reviews WHERE case_id=@case;
SELECT jail_active IS NULL AND jail_remaining=0 AS bail_released FROM ub_police_cases WHERE id=@case;
UPDATE ub_police_cases SET jail_exit_at=@t WHERE id=@case;
UPDATE ub_court_reviews SET status='hearing',hearing_at=@t,attended_at=@t,revision=revision+1 WHERE case_id=@case;
SET @rev=(SELECT revision FROM ub_court_reviews WHERE case_id=@case);
CALL ub_court_decide(@case,'I_TEST_JUDGE',@rev,'conditional',0,'Test probation',@t);
SELECT court_state='conditional' AND fine_amount=250 AS conditional_ok FROM ub_police_cases WHERE id=@case;
SELECT status='active' AND suspended_seconds=165 AS probation_ok FROM ub_court_probation WHERE case_id=@case;
SELECT bond_state='refundable' AS refund_ok FROM ub_court_reviews WHERE case_id=@case;
SET @hour=FLOOR(@t/3600);
INSERT INTO ub_payday_runs(citizenid,hour_id,status,stage) VALUES('I_TEST_SUBJECT',@hour+1,'completed','completed'),('I_TEST_SUBJECT',@hour+2,'completed','completed');
CALL ub_court_probation_update(@case,'system','refresh','test',@t);
SELECT status='active' AS two_not_enough FROM ub_court_probation WHERE case_id=@case;
INSERT INTO ub_payday_runs(citizenid,hour_id,status,stage) VALUES('I_TEST_SUBJECT',@hour+3,'completed','completed');
CALL ub_court_probation_update(@case,'system','refresh','test',@t);
SELECT status='completed' AND active_slot IS NULL AS three_complete FROM ub_court_probation WHERE case_id=@case;
-- Run separate negative tests for unauthorized judge, no attendance, paid fine, bond during no active sentence,
-- duplicate request/review, new alleged crime vs court-confirmed breach, existing active jail and pending exit.
