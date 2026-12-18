-- DISPOSABLE test database after ALL 49 migrations. Do NOT run on production.
-- First create a disposable Qbox-owned vehicle for citizenid G65_FIXTURE_OWNER;
-- select its VIN here. It must have state=0 and no impound/garage, with no real players using it.
SET @vin=(SELECT ub_vin FROM player_vehicles WHERE citizenid='G65_FIXTURE_OWNER' AND state=0 AND ub_impound_id IS NULL AND stored_garage_id IS NULL LIMIT 1);
SET @plate=(SELECT plate FROM player_vehicles WHERE ub_vin=@vin);
SELECT @vin AS fixture_vin; -- STOP if NULL.
CALL ub_org_create('g65test','g65_test_mup','G6.5 Test MUP','police',30,0,0);
SET @org=(SELECT id FROM ub_organizations WHERE code='g65_test_mup');
SET @rev=(SELECT revision FROM ub_organizations WHERE id=@org);
CALL ub_org_ops_configure('g65test',@org,@rev,2,'radar',512);
SELECT radar_mask=512 AND traffic_mask=1022 AS acl_ok FROM ub_org_ops WHERE org_id=@org;
SET @t=UNIX_TIMESTAMP()-10;
INSERT INTO ub_police_vehicle_reports(vin,owner_cid,plate,reason,created_at)
 VALUES(@vin,'G65_FIXTURE_OWNER',@plate,'Test stolen report',@t);
SET @report=LAST_INSERT_ID();
INSERT INTO ub_police_traffic_log(org_id,officer_cid,vin,plate,action,reason,summary,created_at,driver_cid,speed_kmh,posted_kmh)
 VALUES(@org,'G65_OFFICER',@vin,@plate,'radar','Test radar','major_speed',@t,'G65_FIXTURE_OWNER',90,50);
SET @radar=LAST_INSERT_ID();
INSERT INTO ub_police_tows(vin,owner_cid,plate,org_id,officer_cid,reason,x,y,z,created_at,expires_at)
 VALUES(@vin,'G65_FIXTURE_OWNER',@plate,@org,'G65_OFFICER','Test tow',0,0,0,@t,@t+1200);
SET @tow=LAST_INSERT_ID();
UPDATE ub_police_tows SET status='assigned',worker_cid='G65_WORKER',worker_slot=1,assigned_at=@t+1 WHERE id=@tow;
INSERT INTO ub_job_work(citizenid,job,earnings) VALUES('G65_WORKER','slepa',1000);
INSERT INTO ub_vehicle_impounds(vin,citizenid,officer,reason,fee,status)
 VALUES(@vin,'G65_FIXTURE_OWNER','G65_OFFICER','Test',250,'pending');
SET @imp=LAST_INSERT_ID();
UPDATE player_vehicles v JOIN ub_vehicle_impounds i ON i.vin=v.ub_vin AND i.citizenid=v.citizenid
 JOIN ub_police_tows q ON q.vin=v.ub_vin AND q.owner_cid=v.citizenid
 SET v.ub_impound_id=i.id,v.state=2,i.status='transport',q.status='loaded',q.impound_id=i.id,q.loaded_at=@t+2,q.expires_at=@t+900
 WHERE i.id=@imp AND i.status='pending' AND q.id=@tow AND q.status='assigned' AND v.state=0 AND v.ub_impound_id IS NULL;
SELECT status='active' AS not_recovered_before_depot FROM ub_police_vehicle_reports WHERE id=@report;
CALL ub_police_tow_finish(@tow,'G65_WORKER',1100,220,UNIX_TIMESTAMP());
SELECT earnings=1100 AS cap_ok FROM ub_job_work WHERE citizenid='G65_WORKER';
SELECT status='completed' AND reward=100 AND active_slot IS NULL AND worker_slot IS NULL AS tow_ok FROM ub_police_tows WHERE id=@tow;
SELECT status='held' AS release_ready FROM ub_vehicle_impounds WHERE id=@imp;
SELECT status='recovered' AS report_recovered FROM ub_police_vehicle_reports WHERE id=@report;
-- The following MUST FAIL (run separately):
-- CALL ub_police_tow_finish(@tow,'G65_WORKER',1100,220,UNIX_TIMESTAMP());
-- Verify that earnings remains 1100 and the only completed tow reward is 100.
-- Separately exercise duplicate active report, worker claim, wrong driver/radar case, and expired transport.
