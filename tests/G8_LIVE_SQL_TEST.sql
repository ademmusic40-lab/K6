-- DISPOSABLE MariaDB after all 54 migrations. No live execution performed here.
-- Fake receipts simulate completion for SQL quota checks ONLY (no wallet credit).
INSERT INTO ub_players_meta(citizenid,level) VALUES('G8_TEST_ATM',10);
CALL ub_illegal_role_choose('G8_TEST_ATM','haker',0);
INSERT INTO ub_illegal_sites(role,label,x,y,z,w,enabled) VALUES('haker','G8 SQL fixture, not a real location',0,0,0,0,1);
SET @site=LAST_INSERT_ID();
CALL ub_illegal_job_prepare('G8-fixture-1','G8_TEST_ATM','haker',@site,1,'',0,'');
SELECT amount BETWEEN 1200 AND 2000 AND status='pending' AS first_ok FROM ub_illegal_job_receipts WHERE task_key='G8-fixture-1';
-- Run separately at this point; must fail (pending receipt):
-- CALL ub_illegal_job_prepare('G8-fixture-pending','G8_TEST_ATM','haker',@site,1,'',0,'');
UPDATE ub_illegal_job_receipts SET status='completed',completed_at=UNIX_TIMESTAMP() WHERE task_key='G8-fixture-1';
CALL ub_illegal_job_prepare('G8-fixture-2','G8_TEST_ATM','haker',@site,1,'',0,'');
UPDATE ub_illegal_job_receipts SET status='completed',completed_at=UNIX_TIMESTAMP() WHERE task_key='G8-fixture-2';
SELECT COUNT(*)=2 AND SUM(amount) BETWEEN 2400 AND 4000 AS quota_ok FROM ub_illegal_job_receipts WHERE citizenid='G8_TEST_ATM' AND payday_key=-1;
-- Run separately; must fail, even if the dollar total is below $4000:
-- CALL ub_illegal_job_prepare('G8-fixture-3','G8_TEST_ATM','haker',@site,1,'',0,'');
INSERT INTO ub_payday_runs(citizenid,hour_id,status,stage) VALUES('G8_TEST_ATM',1,'completed','completed');
CALL ub_illegal_job_prepare('G8-fixture-4','G8_TEST_ATM','haker',@site,1,'',0,'');
SELECT payday_key=1 AND amount BETWEEN 1200 AND 2000 AS new_payday_ok FROM ub_illegal_job_receipts WHERE task_key='G8-fixture-4';
-- Wrong role and stale revision must fail on a clean state (separate tests):
-- CALL ub_illegal_job_prepare('G8-fixture-role','G8_TEST_ATM','dzeparos',@site,1,'',0,'');
-- CALL ub_illegal_job_prepare('G8-fixture-stale','G8_TEST_ATM','haker',@site,99,'',0,'');
