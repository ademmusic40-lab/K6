-- ONLY disposable K3 validation database, after migration 66. Never production.
-- Unmapped test keys should not already be present; run with stop-on-error.
CALL ub_job_map_save('drvosjeca','tree',1,0,'mapped',-150,5460,32,90,'K3-test','SQL test',UNIX_TIMESTAMP());
SELECT job,point_kind,slot_no,mode,revision,x,y,z,w FROM ub_job_map_points WHERE job='drvosjeca' AND point_kind='tree' AND slot_no=1;
CALL ub_job_map_save('drvosjeca','tree',1,1,'default',0,0,0,0,'K3-test','Reset test',UNIX_TIMESTAMP());
SELECT job,point_kind,slot_no,mode,revision,x,y,z,w FROM ub_job_map_points WHERE job='drvosjeca' AND point_kind='tree' AND slot_no=1;
SELECT job,point_kind,slot_no,mode,revision,reason FROM ub_job_map_history WHERE job='drvosjeca' AND point_kind='tree' AND slot_no=1 ORDER BY revision;
-- The next statement must fail with Stale job mapping (run separately):
-- CALL ub_job_map_save('drvosjeca','tree',1,1,'mapped',123,456,30,90,'K3-test','Stale test',UNIX_TIMESTAMP());
-- The next statement must fail with Invalid job location (run separately):
-- CALL ub_job_map_save('drvosjeca','tree',1,2,'mapped',10001,456,30,90,'K3-test','Bounds test',UNIX_TIMESTAMP());
