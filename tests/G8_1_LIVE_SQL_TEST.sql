-- Disposable database, after all 56 migrations. Not executed here.
CALL ub_org_create('g81test','g81_a','G81 Attacker','gang',30,0,0);
CALL ub_org_create('g81test','g81_v','G81 Rival','mafia',30,0,0);
SET @a=(SELECT id FROM ub_organizations WHERE code='g81_a');
SET @v=(SELECT id FROM ub_organizations WHERE code='g81_v');
UPDATE ub_organizations SET enabled=1,illegal_balance=1000 WHERE id IN(@a,@v);
INSERT INTO ub_players_meta(citizenid,level) VALUES('G81_THIEF',8),('G81_LEADER',8);
INSERT INTO ub_org_members(citizenid,org_id,rank_no,leader_slot) VALUES('G81_THIEF',@a,1,NULL),('G81_LEADER',@v,10,1);
CALL ub_illegal_role_choose('G81_THIEF','obijac_auta',0);
INSERT INTO ub_org_vehicles_config(org_id,model,quantity,min_rank) VALUES(@v,'bison',1,1);
INSERT INTO ub_org_vehicle_slots(org_id,model,slot_no,x,y,z,w) VALUES(@v,'bison',1,200,0,0,0);
SET @slot=LAST_INSERT_ID();
CALL ub_org_ransom_prepare('g81-fixture','G81_THIEF',@a,@v,@slot,600,60);
SET @id=(SELECT id FROM ub_org_ransoms WHERE request_key='g81-fixture');
-- Artificially simulate live entity capture ONLY for database transaction test.
UPDATE ub_org_ransoms SET status='offered',expires_at=UNIX_TIMESTAMP()+600 WHERE id=@id;
-- Run separately: must fail unauthorized.
-- CALL ub_org_ransom_answer(@id,'G81_THIEF',1);
CALL ub_org_ransom_answer(@id,'G81_LEADER',1);
SELECT (SELECT illegal_balance FROM ub_organizations WHERE id=@a)=1600 AND (SELECT illegal_balance FROM ub_organizations WHERE id=@v)=400 AS conserved;
SELECT status='paid' AND active_slot IS NULL AS completed_once FROM ub_org_ransoms WHERE id=@id;
-- Run separately: must fail replay.
-- CALL ub_org_ransom_answer(@id,'G81_LEADER',1);
