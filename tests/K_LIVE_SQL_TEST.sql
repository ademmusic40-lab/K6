-- DISPOSABLE MariaDB database ONLY, after migration 65. Not executed in this environment.
-- Synthetic key and locations; no actual GTA entities created by SQL.
SET @now=UNIX_TIMESTAMP();
CALL ub_job_fleet_map('k_test',1,0,'mapped',-9800,-9800,50,90,'K_TEST_HEAD','Test mapping',@now);
SELECT COUNT(*)=1 AS mapped_once FROM ub_job_fleet_layout WHERE job='k_test' AND slot_no=1 AND revision=1 AND mode='mapped' AND w=90;
-- These must SIGNAL if run individually: stale revision and overlap.
-- CALL ub_job_fleet_map('k_test',1,0,'mapped',-9700,-9700,50,90,'K_TEST_HEAD','Stale mapping',@now);
-- CALL ub_job_fleet_map('k_test',2,0,'mapped',-9801,-9800,50,90,'K_TEST_HEAD','Overlap test',@now);
CALL ub_job_fleet_map('k_test',1,1,'disabled',0,0,0,0,'K_TEST_HEAD','Disable slot',@now);
SELECT COUNT(*)=1 AS disabled_clear FROM ub_job_fleet_layout WHERE job='k_test' AND slot_no=1 AND revision=2 AND mode='disabled' AND x IS NULL;
CALL ub_job_fleet_map('k_test',1,2,'draft',0,0,0,0,'K_TEST_HEAD','Restore draft',@now);
SELECT COUNT(*)=3 AS audit_count FROM ub_job_fleet_history WHERE job='k_test' AND slot_no=1;
-- Discard disposable test database afterwards.
