-- Disposable DB only! All 51 migrations; DO NOT run on production. Mock funds and characters.
-- Not executed in this environment.
CALL ub_org_create('g7test','g7_test_gang','G7 Test Gang','gang',30,0,0);
SET @org=(SELECT id FROM ub_organizations WHERE code='g7_test_gang');
UPDATE ub_organizations SET enabled=1,balance=100,illegal_balance=9000 WHERE id=@org;
INSERT INTO ub_org_members(citizenid,org_id,rank_no,leader_slot) VALUES('G7_LEADER',@org,10,1);
INSERT INTO ub_players_meta(citizenid,level) VALUES('G7_LEADER',8);
SET @t=UNIX_TIMESTAMP();
INSERT INTO ub_org_duty_shifts(citizenid,org_id,started_at,last_seen_at,active_slot) VALUES('G7_LEADER',@org,@t-5,@t,1);
CALL ub_crime_zone_admin('g7test',0,0,'create','G7 Fixture Zone',100,200,30,40,0,'Fixture mapping');
SET @zone=(SELECT id FROM ub_crime_zones WHERE label='G7 Fixture Zone');
SELECT enabled=0 AND revision=1 AND owner_org IS NULL AS new_zone_ok FROM ub_crime_zones WHERE id=@zone;
CALL ub_crime_zone_admin('g7test',@zone,1,'configure','G7 Fixture Zone',0,0,0,0,1,'Fixture activation');
CALL ub_crime_zone_capture(@zone,2,@org,'G7_LEADER',600,2);
SELECT owner_org=@org AND revision=3 AS capture_ok FROM ub_crime_zones WHERE id=@zone;
-- Following calls must fail if tested individually:
-- CALL ub_crime_zone_capture(@zone,2,@org,'G7_LEADER',600,2);
-- CALL ub_crime_zone_admin('g7test',0,0,'create','Overlap',101,201,30,40,0,'Overlap test');
SET @rev=(SELECT revision FROM ub_organizations WHERE id=@org);
CALL ub_crime_wash_funds('g7-fixture-transfer',@org,@rev,'G7_LEADER',101,5000);
SELECT balance=170 AND illegal_balance=8899 AND revision=@rev+1 AS transfer_ok FROM ub_organizations WHERE id=@org;
SELECT amount=101 AND fee=31 AND net=70 AS fee_ok FROM ub_crime_wash WHERE request_key='g7-fixture-transfer';
-- Must fail separately (replay, stale revision, limit):
-- CALL ub_crime_wash_funds('g7-fixture-transfer',@org,@rev+1,'G7_LEADER',101,5000);
-- CALL ub_crime_wash_funds('g7-fixture-stale',@org,@rev,'G7_LEADER',100,5000);
-- CALL ub_crime_wash_funds('g7-fixture-limit',@org,@rev+1,'G7_LEADER',5000,5000);
CALL ub_crime_zone_admin('g7test',@zone,3,'neutralize','',0,0,0,0,0,'Fixture neutralization');
SELECT owner_org IS NULL AND captured_at=0 AND revision=4 AS neutralized FROM ub_crime_zones WHERE id=@zone;
SELECT COUNT(*)=4 AS audit_ok FROM ub_crime_zone_history WHERE zone_id=@zone;
-- Test role, shift, level and org kind rejection separately. SQL does not simulate the live 90/120-second path.
