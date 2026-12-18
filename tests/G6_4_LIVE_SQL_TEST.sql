-- DISPOSABLE test database only after all 48 migrations. Must be executed on a real MariaDB.
CALL ub_org_create('g64test','g64_test_mup','G6.4 Test MUP','police',30,0,0);
SET @org=(SELECT id FROM ub_organizations WHERE code='g64_test_mup');
SET @rev=(SELECT revision FROM ub_organizations WHERE id=@org);
CALL ub_org_ops_configure('g64test',@org,@rev,2,'warrant',512);
SELECT warrant_mask=512 AND dispatch_mask=1022 AS acl_ok FROM ub_org_ops WHERE org_id=@org;
SET @t=UNIX_TIMESTAMP()-10;
INSERT INTO ub_police_checks(org_id,officer_cid,subject_cid,officer_rank,action,reason,started_at)
 VALUES(@org,'G64_OFFICER','G64_SUBJECT',10,'identify','Test fixture',@t);
SET @check=LAST_INSERT_ID();
UPDATE ub_police_checks SET status='completed',active_slot=NULL,finished_at=@t+1,result_summary='identity_verified=true; documents=1; unverified=0' WHERE id=@check;
INSERT INTO ub_police_warrants(org_id,officer_cid,subject_cid,check_id,subject_name,severity,reason,created_at,expires_at)
 VALUES(@org,'G64_OFFICER','G64_SUBJECT',@check,'Test Subject',2,'Test warrant',@t+2,@t+3600);
SET @warrant=LAST_INSERT_ID();
INSERT INTO ub_police_custody(org_id,officer_cid,subject_cid,officer_rank,reason,started_at)
 VALUES(@org,'G64_OFFICER','G64_SUBJECT',10,'Test fixture',@t+3);
SET @custody=LAST_INSERT_ID();
SELECT status='active' AS cuffs_not_served FROM ub_police_warrants WHERE id=@warrant;
UPDATE ub_police_custody SET arrested_at=@t+4,arrest_reason='Test warrant',arrest_state='pending' WHERE id=@custody;
SELECT status='active' AS pending_not_served FROM ub_police_warrants WHERE id=@warrant;
UPDATE ub_police_custody SET arrest_state='completed' WHERE id=@custody;
SELECT status='served' AND active_slot IS NULL AND served_custody_id=@custody AND closed_by='G64_OFFICER' AS served_ok FROM ub_police_warrants WHERE id=@warrant;
UPDATE ub_police_custody SET arrest_state='completed' WHERE id=@custody;
SELECT COUNT(*)=1 AS served_once FROM ub_police_warrants WHERE served_custody_id=@custody;
INSERT INTO ub_police_dispatch(caller_cid,message,x,y,z,created_at,expires_at)
 VALUES('G64_CALLER','Test call',100,200,30,@t,@t+900);
SET @call=LAST_INSERT_ID();
UPDATE ub_police_dispatch SET status='assigned',assigned_cid='G64_OFFICER',assigned_org=@org,assignment_slot=1,assigned_at=@t+5 WHERE id=@call;
UPDATE ub_police_dispatch SET status='open',assigned_cid=NULL,assigned_org=NULL,assignment_slot=NULL,assigned_at=NULL WHERE id=@call;
UPDATE ub_police_dispatch SET status='assigned',assigned_cid='G64_OFFICER',assigned_org=@org,assignment_slot=1,assigned_at=@t+6 WHERE id=@call;
UPDATE ub_police_dispatch SET status='resolved',active_slot=NULL,assignment_slot=NULL,closed_at=@t+7,close_reason='Test outcome' WHERE id=@call;
SELECT status='resolved' AND assignment_slot IS NULL AND active_slot IS NULL AS dispatch_ok FROM ub_police_dispatch WHERE id=@call;
SELECT COUNT(*)=4 AS all_transitions_recorded FROM ub_police_dispatch_history WHERE dispatch_id=@call;
-- Independently test duplicate active warrant/check, double caller/assignee, invalid transitions,
-- future arrest/warrant, expired warrant, cancellation and rank deletion on a disposable fixture.
