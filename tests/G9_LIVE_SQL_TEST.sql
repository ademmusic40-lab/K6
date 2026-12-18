-- Run only on a disposable DB after standard framework tables and all 61 UB migrations.
-- Accounting fixtures only; no game entities or real-world systems.
CALL ub_org_create('g9fixture','g9_a','G9 RP org A','gang',30,0,0);
CALL ub_org_create('g9fixture','g9_b','G9 RP org B','mafia',30,0,0);
SET @a=(SELECT id FROM ub_organizations WHERE code='g9_a');
SET @b=(SELECT id FROM ub_organizations WHERE code='g9_b');
UPDATE ub_organizations SET enabled=1,illegal_balance=0 WHERE id IN(@a,@b);
INSERT INTO ub_players_meta(citizenid,level) VALUES('G9_RA',5),('G9_RB',5);
INSERT INTO ub_org_members(citizenid,org_id,rank_no,leader_slot) VALUES('G9_RA',@a,1,NULL),('G9_RB',@b,1,NULL),('G9_DCASH',@a,1,NULL);
INSERT INTO ub_org_duty_shifts(citizenid,org_id,started_at,last_seen_at,active_slot)
 VALUES('G9_RA',@a,UNIX_TIMESTAMP(),UNIX_TIMESTAMP(),1),('G9_RB',@b,UNIX_TIMESTAMP(),UNIX_TIMESTAMP(),1);
INSERT INTO ub_job_work(citizenid,job,earnings) VALUES('G9_DCASH','bankar_transport',0),('G9_DSAFE','bankar_transport',1800),('G9_DLOW','bankar_transport',1900);
INSERT INTO ub_armored_routes(label,x,y,z,cash_chance,min_value,max_value,cooldown,enabled)
 VALUES('G9 test cash',100,0,0,100,3000,6000,60,1);
SET @r1=LAST_INSERT_ID();
INSERT INTO ub_armored_routes(label,x,y,z,cash_chance,min_value,max_value,cooldown,enabled)
 VALUES('G9 test safe',200,0,0,0,3000,6000,60,1);
SET @r2=LAST_INSERT_ID();
INSERT INTO ub_armored_routes(label,x,y,z,cash_chance,min_value,max_value,cooldown,enabled)
 VALUES('G9 test protected budget',300,0,0,100,3000,6000,60,1);
SET @r3=LAST_INSERT_ID();
SET @k1=UUID();SET @k2=UUID();SET @k3=UUID();
CALL ub_armored_start(@k1,'G9_DCASH',@r1,1,'','');
CALL ub_armored_start(@k2,'G9_DSAFE',@r2,1,'','');
CALL ub_armored_start(@k3,'G9_DLOW',@r3,1,'','');
SELECT cargo='cash' AND value_amount BETWEEN 3000 AND 6000 AS cash_roll FROM ub_armored_shipments WHERE request_key=@k1;
SELECT cargo IN('gold','jewelry') AS protected_roll FROM ub_armored_shipments WHERE request_key=@k2;
-- Negative case helper: must produce 1 for expected rejections.
DELIMITER //
CREATE PROCEDURE ub_g9_expect_reject(IN p_op VARCHAR(12),IN p_key VARCHAR(36),IN p_org INT,IN p_actor VARCHAR(50))
BEGIN
 DECLARE failed INT DEFAULT 0;
 BEGIN
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET failed=1;
  IF p_op='rob' THEN CALL ub_armored_rob(p_key,p_org,p_actor);
  ELSEIF p_op='deliver' THEN CALL ub_armored_deliver(p_key,p_actor,'','');END IF;
 END;
 IF failed<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='G9 expected rejection missing';END IF;
 SELECT failed AS expected_rejection;
END//
DELIMITER ;
CALL ub_g9_expect_reject('rob',@k1,@a,'G9_RA'); -- same organization
DELETE FROM ub_org_members WHERE citizenid='G9_DCASH';
CALL ub_g9_expect_reject('rob',@k2,@a,'G9_RA'); -- gold/jewelry
SET @before=(SELECT balance FROM ub_state_budget WHERE id=1);
UPDATE ub_org_duty_shifts SET last_seen_at=UNIX_TIMESTAMP() WHERE citizenid='G9_RA' AND active_slot=1;
CALL ub_armored_rob(@k1,@a,'G9_RA');
SET @loot=(SELECT value_amount FROM ub_armored_shipments WHERE request_key=@k1);
SELECT status='robbed' AND driver_pay=0 AS cash_robbed FROM ub_armored_shipments WHERE request_key=@k1;
SELECT (SELECT illegal_balance FROM ub_organizations WHERE id=@a)=@loot AND (SELECT balance FROM ub_state_budget WHERE id=1)=@before-@loot AND (SELECT earnings FROM ub_job_work WHERE citizenid='G9_DCASH')=0 AS conserved_no_driver_pay;
CALL ub_g9_expect_reject('deliver',@k1,NULL,'G9_DCASH');
CALL ub_g9_expect_reject('rob',@k1,@a,'G9_RA');
CALL ub_armored_deliver(@k2,'G9_DSAFE','','');
SELECT status='delivered' AND driver_pay=100 AS cap_partial FROM ub_armored_shipments WHERE request_key=@k2;
SELECT earnings=1900 AS capped FROM ub_job_work WHERE citizenid='G9_DSAFE';
CALL ub_g9_expect_reject('deliver',@k2,NULL,'G9_DSAFE');
SET @remaining=(SELECT balance FROM ub_state_budget WHERE id=1);
UPDATE ub_state_budget SET balance=50000 WHERE id=1; -- disposable fixture exclusively
UPDATE ub_org_duty_shifts SET last_seen_at=UNIX_TIMESTAMP() WHERE citizenid='G9_RB' AND active_slot=1;
CALL ub_g9_expect_reject('rob',@k3,@b,'G9_RB');
SELECT status='in_transit' AS rejected_robbery_preserved FROM ub_armored_shipments WHERE request_key=@k3;
SELECT balance=50000 AS treasury_floor FROM ub_state_budget WHERE id=1;
UPDATE ub_state_budget SET balance=@remaining WHERE id=1;
CALL ub_armored_deliver(@k3,'G9_DLOW','','');
SELECT status='delivered' AND driver_pay=0 AS limit_reached FROM ub_armored_shipments WHERE request_key=@k3;
-- Explicit team-size payout fixtures, all independent route/citizen pairs.
INSERT INTO ub_job_work(citizenid,job,earnings) VALUES('G9_DSOLO','bankar_transport',0),('G9_D2','bankar_transport',0),('G9_C2','bankar_transport',0),('G9_D3','bankar_transport',0),('G9_C3','bankar_transport',1800),('G9_C4','bankar_transport',0);
INSERT INTO ub_armored_routes(label,x,y,z,cash_chance,min_value,max_value,cooldown,enabled) VALUES('G9 solo fixture',400,0,0,0,3000,6000,60,1);
SET @solo=LAST_INSERT_ID();SET @ks=UUID();
CALL ub_armored_start(@ks,'G9_DSOLO',@solo,1,'','');
CALL ub_armored_deliver(@ks,'G9_DSOLO','','');
SELECT crew_size=1 AND pay_rate=525 AND driver_pay=525 AS solo_bonus FROM ub_armored_shipments WHERE request_key=@ks;
INSERT INTO ub_armored_routes(label,x,y,z,cash_chance,min_value,max_value,cooldown,enabled) VALUES('G9 duo fixture',500,0,0,0,3000,6000,60,1);
SET @duo=LAST_INSERT_ID();SET @kd=UUID();
CALL ub_armored_start(@kd,'G9_D2',@duo,1,'G9_C2','');
CALL ub_armored_deliver(@kd,'G9_D2','G9_C2','');
SELECT COUNT(*)=2 AND SUM(pay_amount)=876 AS duo_each_438 FROM ub_armored_crew WHERE request_key=@kd;
INSERT INTO ub_armored_routes(label,x,y,z,cash_chance,min_value,max_value,cooldown,enabled) VALUES('G9 trio fixture',600,0,0,0,3000,6000,60,1);
SET @trio=LAST_INSERT_ID();SET @kt=UUID();
CALL ub_armored_start(@kt,'G9_D3',@trio,1,'G9_C3','G9_C4');
CALL ub_armored_deliver(@kt,'G9_D3','G9_C3','G9_C4');
SELECT COUNT(*)=3 AND SUM(pay_amount)=800 AS trio_individual_cap FROM ub_armored_crew WHERE request_key=@kt;
SELECT COUNT(*)=0 AS no_open_crew_slots FROM ub_armored_crew WHERE request_key IN(@ks,@kd,@kt,@k1,@k2,@k3) AND active_slot=1;
DROP PROCEDURE ub_g9_expect_reject;
