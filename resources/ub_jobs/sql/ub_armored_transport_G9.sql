-- G9: fictional in-game cargo; DB chooses cargo and settlement, never client.
CREATE TABLE ub_armored_routes (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,label VARCHAR(80) NOT NULL,
 x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,
 cash_chance TINYINT UNSIGNED NOT NULL DEFAULT 35,
 min_value INT UNSIGNED NOT NULL DEFAULT 3000,max_value INT UNSIGNED NOT NULL DEFAULT 6000,
 cooldown INT UNSIGNED NOT NULL DEFAULT 300,enabled TINYINT UNSIGNED NOT NULL DEFAULT 0,
 revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 CONSTRAINT ub_armored_route_rule CHECK(cash_chance<=100 AND min_value BETWEEN 1000 AND 15000 AND max_value BETWEEN min_value AND 15000 AND cooldown BETWEEN 60 AND 3600 AND enabled IN(0,1) AND revision>=1)
) ENGINE=InnoDB;
-- Prior generic destinations kept as inactive draft candidates, not verified GTA parking points.
INSERT INTO ub_armored_routes(label,x,y,z) VALUES
 ('Nacrt: gradsko odredište 1',-1212,-330,37.7),('Nacrt: gradsko odredište 2',149,-1040,29.3),
 ('Nacrt: ruralno odredište 1',-2962,482,15.3),('Nacrt: ruralno odredište 2',1175,2706,38.1);
CREATE TABLE ub_armored_shipments (
 request_key VARCHAR(36) PRIMARY KEY,route_id INT UNSIGNED NOT NULL,route_revision BIGINT UNSIGNED NOT NULL,
 driver_cid VARCHAR(50) NOT NULL,cargo ENUM('cash','gold','jewelry') NOT NULL,value_amount INT UNSIGNED NOT NULL,
 status ENUM('in_transit','delivered','robbed','cancelled') NOT NULL DEFAULT 'in_transit',
 crew_size TINYINT UNSIGNED NOT NULL,pay_rate INT UNSIGNED NOT NULL,driver_pay INT UNSIGNED NOT NULL DEFAULT 0,robber_org INT UNSIGNED NULL,robber_cid VARCHAR(50) NULL,
 created_at BIGINT UNSIGNED NOT NULL,finished_at BIGINT UNSIGNED NULL,
 active_driver VARCHAR(50) AS (IF(status='in_transit',driver_cid,NULL)) PERSISTENT,
 active_route INT UNSIGNED AS (IF(status='in_transit',route_id,NULL)) PERSISTENT,
 UNIQUE KEY ub_armored_driver_active(active_driver),UNIQUE KEY ub_armored_route_active(active_route),
 INDEX ub_armored_route_history(route_id,created_at),INDEX ub_armored_driver_history(driver_cid,created_at),
 INDEX ub_armored_robber_history(robber_org,finished_at),
 FOREIGN KEY(route_id) REFERENCES ub_armored_routes(id),FOREIGN KEY(robber_org) REFERENCES ub_organizations(id),
 CONSTRAINT ub_armored_shipment_rule CHECK(value_amount BETWEEN 1000 AND 15000 AND crew_size BETWEEN 1 AND 3 AND pay_rate=CASE crew_size WHEN 1 THEN 525 WHEN 2 THEN 438 ELSE 350 END AND driver_pay<=pay_rate AND
 ((status='in_transit' AND finished_at IS NULL AND driver_pay=0 AND robber_org IS NULL AND robber_cid IS NULL)
 OR (status='delivered' AND finished_at IS NOT NULL AND robber_org IS NULL AND robber_cid IS NULL)
 OR (status='robbed' AND cargo='cash' AND finished_at IS NOT NULL AND driver_pay=0 AND robber_org IS NOT NULL AND robber_cid IS NOT NULL)
 OR (status='cancelled' AND finished_at IS NOT NULL AND driver_pay=0 AND robber_org IS NULL AND robber_cid IS NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_armored_crew (
 request_key VARCHAR(36) NOT NULL,citizenid VARCHAR(50) NOT NULL,seat_no TINYINT UNSIGNED NOT NULL,
 active_slot TINYINT NULL DEFAULT 1,qualified TINYINT UNSIGNED NOT NULL DEFAULT 0,pay_amount INT UNSIGNED NOT NULL DEFAULT 0,
 PRIMARY KEY(request_key,citizenid),UNIQUE KEY ub_armored_crew_seat(request_key,seat_no),
 UNIQUE KEY ub_armored_crew_active(citizenid,active_slot),
 FOREIGN KEY(request_key) REFERENCES ub_armored_shipments(request_key),
 CONSTRAINT ub_armored_crew_rule CHECK(seat_no BETWEEN 1 AND 3 AND (active_slot IS NULL OR active_slot=1) AND qualified IN(0,1) AND pay_amount<=525 AND (qualified=1 OR pay_amount=0))
) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE ub_armored_start(IN p_key VARCHAR(36),IN p_driver VARCHAR(50),IN p_route INT UNSIGNED,IN p_revision BIGINT UNSIGNED,IN p_two VARCHAR(50),IN p_three VARCHAR(50))
BEGIN
 DECLARE rev BIGINT DEFAULT NULL;DECLARE en INT;DECLARE rate INT;DECLARE lo INT;DECLARE hi INT;DECLARE cd INT;
 DECLARE j VARCHAR(40) DEFAULT NULL;DECLARE crew_n INT;DECLARE j2 VARCHAR(40) DEFAULT NULL;DECLARE j3 VARCHAR(40) DEFAULT NULL;DECLARE wage INT;DECLARE n INT;DECLARE kind VARCHAR(8);DECLARE now_s BIGINT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_key IS NULL OR CHAR_LENGTH(p_key)<>36 OR p_driver IS NULL OR p_route IS NULL OR p_revision IS NULL OR p_two IS NULL OR p_three IS NULL OR p_driver='' OR p_two=p_driver OR p_three=p_driver OR (p_three<>'' AND (p_two='' OR p_three=p_two)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid shipment';END IF;
 SELECT revision,enabled,cash_chance,min_value,max_value,cooldown INTO rev,en,rate,lo,hi,cd FROM ub_armored_routes WHERE id=p_route FOR UPDATE;
 SELECT job INTO j FROM ub_job_work WHERE citizenid=p_driver FOR UPDATE;
 SET now_s=UNIX_TIMESTAMP();
 SET crew_n=1+IF(p_two='',0,1)+IF(p_three='',0,1);
 SET wage=CASE crew_n WHEN 1 THEN 525 WHEN 2 THEN 438 ELSE 350 END;
 IF p_two<>'' THEN SELECT job INTO j2 FROM ub_job_work WHERE citizenid=p_two FOR UPDATE;END IF;
 IF p_three<>'' THEN SELECT job INTO j3 FROM ub_job_work WHERE citizenid=p_three FOR UPDATE;END IF;
 IF rev IS NULL OR rev<>p_revision OR en<>1 OR j IS NULL OR j<>'bankar_transport'
 OR (p_two<>'' AND (j2 IS NULL OR j2<>'bankar_transport')) OR (p_three<>'' AND (j3 IS NULL OR j3<>'bankar_transport'))
 OR EXISTS(SELECT 1 FROM ub_armored_crew c JOIN ub_armored_shipments s ON s.request_key=c.request_key WHERE c.citizenid IN(p_driver,p_two,p_three) AND (c.active_slot=1 OR s.created_at+60>now_s))
 OR EXISTS(SELECT 1 FROM ub_armored_shipments WHERE (route_id=p_route AND (status='in_transit' OR created_at+cd>now_s)) OR (driver_cid=p_driver AND (status='in_transit' OR created_at+60>now_s)))
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Shipment unavailable';END IF;
 SET kind=IF(FLOOR(RAND()*100)<rate,'cash',IF(RAND()<0.5,'gold','jewelry'));
 SET n=lo+FLOOR(RAND()*(hi-lo+1));
 INSERT INTO ub_armored_shipments(request_key,route_id,route_revision,driver_cid,cargo,value_amount,created_at,crew_size,pay_rate) VALUES(p_key,p_route,p_revision,p_driver,kind,n,now_s,crew_n,wage);
 INSERT INTO ub_armored_crew(request_key,citizenid,seat_no) VALUES(p_key,p_driver,1);
 IF p_two<>'' THEN INSERT INTO ub_armored_crew(request_key,citizenid,seat_no) VALUES(p_key,p_two,2);END IF;
 IF p_three<>'' THEN INSERT INTO ub_armored_crew(request_key,citizenid,seat_no) VALUES(p_key,p_three,3);END IF;
 COMMIT;
END//
CREATE PROCEDURE ub_armored_deliver(IN p_key VARCHAR(36),IN p_driver VARCHAR(50),IN p_two VARCHAR(50),IN p_three VARCHAR(50))
BEGIN
 DECLARE st VARCHAR(12) DEFAULT NULL;DECLARE driver VARCHAR(50);DECLARE born BIGINT;DECLARE j VARCHAR(40) DEFAULT NULL;DECLARE wage INT;DECLARE n INT;DECLARE j2 VARCHAR(40) DEFAULT NULL;DECLARE j3 VARCHAR(40) DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_driver IS NULL OR p_key IS NULL OR p_two IS NULL OR p_three IS NULL OR p_driver='' OR p_two=p_driver OR p_three=p_driver OR (p_three<>'' AND p_three=p_two) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid crew';END IF;
 SELECT status,driver_cid,created_at,pay_rate INTO st,driver,born,wage FROM ub_armored_shipments WHERE request_key=p_key FOR UPDATE;
 SELECT job INTO j FROM ub_job_work WHERE citizenid=p_driver FOR UPDATE;
 IF p_two<>'' THEN SELECT job INTO j2 FROM ub_job_work WHERE citizenid=p_two FOR UPDATE;END IF;
 IF p_three<>'' THEN SELECT job INTO j3 FROM ub_job_work WHERE citizenid=p_three FOR UPDATE;END IF;
 IF st IS NULL OR st<>'in_transit' OR driver<>p_driver OR j IS NULL OR j<>'bankar_transport' OR born+1200<UNIX_TIMESTAMP()
 OR NOT EXISTS(SELECT 1 FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_driver AND seat_no=1 AND active_slot=1)
 OR (p_two<>'' AND NOT EXISTS(SELECT 1 FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_two AND seat_no=2 AND active_slot=1))
 OR (p_three<>'' AND NOT EXISTS(SELECT 1 FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_three AND seat_no=3 AND active_slot=1))
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Delivery unavailable';END IF;
 -- Lock/update each eligible crew member's job row; snapshot amounts first, then credit once.
 UPDATE ub_armored_crew c JOIN ub_job_work w ON w.citizenid=c.citizenid
 SET c.qualified=1,c.pay_amount=LEAST(wage,GREATEST(0,1900-w.earnings))
 WHERE c.request_key=p_key AND c.active_slot=1 AND c.citizenid IN(p_driver,p_two,p_three) AND w.job='bankar_transport';
 UPDATE ub_job_work w JOIN ub_armored_crew c ON c.citizenid=w.citizenid
 SET w.earnings=w.earnings+c.pay_amount WHERE c.request_key=p_key AND c.qualified=1 AND c.active_slot=1 AND w.job='bankar_transport';
 SELECT pay_amount INTO n FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_driver;
 UPDATE ub_armored_crew SET active_slot=NULL WHERE request_key=p_key;
 UPDATE ub_armored_shipments SET status='delivered',driver_pay=n,finished_at=UNIX_TIMESTAMP() WHERE request_key=p_key;
 COMMIT;
END//
CREATE PROCEDURE ub_armored_rob(IN p_key VARCHAR(36),IN p_org INT UNSIGNED,IN p_actor VARCHAR(50))
BEGIN
 DECLARE st VARCHAR(12) DEFAULT NULL;DECLARE driver VARCHAR(50);DECLARE cargo_kind VARCHAR(8);DECLARE n INT;DECLARE born BIGINT;
 DECLARE j VARCHAR(40) DEFAULT NULL;DECLARE k VARCHAR(16) DEFAULT NULL;DECLARE en INT;DECLARE bal BIGINT;DECLARE treasury BIGINT DEFAULT NULL;DECLARE now_s BIGINT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_key IS NULL OR p_org IS NULL OR p_actor IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid robbery';END IF;
 SELECT status,driver_cid,cargo,value_amount,created_at INTO st,driver,cargo_kind,n,born FROM ub_armored_shipments WHERE request_key=p_key FOR UPDATE;
 SELECT job INTO j FROM ub_job_work WHERE citizenid=driver FOR UPDATE;
 SELECT kind,enabled,illegal_balance INTO k,en,bal FROM ub_organizations WHERE id=p_org FOR UPDATE;
 SELECT balance INTO treasury FROM ub_state_budget WHERE id=1 FOR UPDATE;
 SET now_s=UNIX_TIMESTAMP();
 IF st IS NULL OR st<>'in_transit' OR cargo_kind<>'cash' OR driver=p_actor OR born+1200<now_s OR j IS NULL OR j<>'bankar_transport' OR k IS NULL OR k NOT IN('gang','mafia','mc') OR en<>1
 OR NOT EXISTS(SELECT 1 FROM ub_org_members m JOIN ub_org_duty_shifts d ON d.org_id=m.org_id AND d.citizenid=m.citizenid AND d.active_slot=1 JOIN ub_players_meta p ON p.citizenid=m.citizenid WHERE m.org_id=p_org AND m.citizenid=p_actor AND p.level>=5 AND d.last_seen_at>=GREATEST(0,now_s-25))
 OR EXISTS(SELECT 1 FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_actor)
 OR EXISTS(SELECT 1 FROM ub_armored_crew c JOIN ub_org_members m ON m.citizenid=c.citizenid WHERE c.request_key=p_key AND m.org_id=p_org)
 OR EXISTS(SELECT 1 FROM ub_armored_shipments WHERE robber_org=p_org AND finished_at>now_s-3600)
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Robbery unavailable';END IF;
 IF treasury IS NULL OR treasury<n+50000 OR bal+n+(SELECT COALESCE(SUM(amount),0) FROM ub_org_finance WHERE org_id=p_org AND bucket='illegal' AND kind='deposit' AND status IN('pending','review'))>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Insufficient protected funds';END IF;
 UPDATE ub_state_budget SET balance=balance-n WHERE id=1;
 UPDATE ub_organizations SET illegal_balance=illegal_balance+n WHERE id=p_org;
 UPDATE ub_armored_crew SET active_slot=NULL WHERE request_key=p_key;
 UPDATE ub_armored_shipments SET status='robbed',robber_org=p_org,robber_cid=p_actor,finished_at=now_s WHERE request_key=p_key;
 INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(CONCAT('ub_jobs:armored:',p_key),'armored_robbery',-n,0,'ub_jobs');
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'armored_robbery',CONCAT('$',n,' / ',p_key));
 COMMIT;
END//
DELIMITER ;
