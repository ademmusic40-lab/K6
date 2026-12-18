-- G7: persist territory ownership and RP transfers between existing criminal organization ledgers.
-- SQL is authoritative; no physical weapons/items, cash issuance, or passive income.
CREATE TABLE ub_crime_zone_mutex (
 id TINYINT UNSIGNED PRIMARY KEY,
 CONSTRAINT ub_crime_zone_mutex_rule CHECK(id=1)
) ENGINE=InnoDB;
INSERT INTO ub_crime_zone_mutex(id) VALUES(1);
CREATE TABLE ub_crime_zones (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 label VARCHAR(80) NOT NULL,
 x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,radius SMALLINT UNSIGNED NOT NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 0,owner_org INT UNSIGNED NULL,
 captured_at BIGINT UNSIGNED NOT NULL DEFAULT 0,revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 FOREIGN KEY(owner_org) REFERENCES ub_organizations(id),
 CONSTRAINT ub_crime_zone_rule CHECK(enabled IN(0,1) AND radius BETWEEN 25 AND 100 AND ABS(x)<10000 AND ABS(y)<10000 AND ABS(z)<3000 AND revision>=1)
) ENGINE=InnoDB;
CREATE TABLE ub_crime_zone_history (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,zone_id INT UNSIGNED NOT NULL,revision BIGINT UNSIGNED NOT NULL,
 actor VARCHAR(50) NOT NULL,action ENUM('create','map','configure','neutralize','capture') NOT NULL,
 previous_org INT UNSIGNED NULL,new_org INT UNSIGNED NULL,
 reason VARCHAR(160) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 UNIQUE KEY ub_crime_zone_revision(zone_id,revision),FOREIGN KEY(zone_id) REFERENCES ub_crime_zones(id)
) ENGINE=InnoDB;
CREATE TABLE ub_crime_wash (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,request_key VARCHAR(100) NOT NULL UNIQUE,
 org_id INT UNSIGNED NOT NULL,citizenid VARCHAR(50) NOT NULL,hour_id BIGINT UNSIGNED NOT NULL,
 amount INT UNSIGNED NOT NULL,fee INT UNSIGNED NOT NULL,net INT UNSIGNED NOT NULL,
 created_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_crime_wash_hour(org_id,hour_id),FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_crime_wash_rule CHECK(amount BETWEEN 100 AND 5000 AND fee=CEIL(amount*30/100) AND net=amount-fee)
) ENGINE=InnoDB;
DELIMITER //
-- Explicit admin neutralization keeps disabled/converted organizations from silently owning territory.
CREATE TRIGGER ub_crime_org_kind_guard BEFORE UPDATE ON ub_organizations FOR EACH ROW
BEGIN
 IF NEW.kind<>OLD.kind AND NEW.kind NOT IN('gang','mafia','mc') AND EXISTS(SELECT 1 FROM ub_crime_zones WHERE owner_org=OLD.id) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Neutralize territories before changing organization type';
 END IF;
END//
CREATE PROCEDURE ub_crime_zone_admin(IN p_actor VARCHAR(50),IN p_zone INT UNSIGNED,IN p_rev BIGINT UNSIGNED,
 IN p_action VARCHAR(16),IN p_label VARCHAR(80),IN p_x DOUBLE,IN p_y DOUBLE,IN p_z DOUBLE,IN p_radius INT,IN p_enabled INT,IN p_reason VARCHAR(160))
BEGIN
 DECLARE v_lock INT;DECLARE v_rev BIGINT DEFAULT NULL;DECLARE v_owner INT UNSIGNED DEFAULT NULL;
 DECLARE v_x DOUBLE;DECLARE v_y DOUBLE;DECLARE v_z DOUBLE;DECLARE v_radius INT;DECLARE v_enabled INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT id INTO v_lock FROM ub_crime_zone_mutex WHERE id=1 FOR UPDATE;
 IF v_lock IS NULL OR p_actor IS NULL OR p_reason IS NULL OR CHAR_LENGTH(TRIM(p_reason))<5 OR p_action IS NULL OR p_action NOT IN('create','map','configure','neutralize') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid territory admin request';END IF;
 IF p_action='create' THEN
  IF p_zone<>0 OR p_rev<>0 OR (SELECT COUNT(*) FROM ub_crime_zones)>=40 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Zone limit';END IF;
  SET v_x=p_x;SET v_y=p_y;SET v_z=p_z;SET v_radius=p_radius;
 ELSE
  SELECT revision,owner_org,x,y,z,radius,enabled INTO v_rev,v_owner,v_x,v_y,v_z,v_radius,v_enabled FROM ub_crime_zones WHERE id=p_zone FOR UPDATE;
  IF v_rev IS NULL OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stale zone';END IF;
  IF p_action='map' THEN
   IF v_enabled<>0 OR v_owner IS NOT NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Disable and neutralize before mapping';END IF;
   SET v_x=p_x;SET v_y=p_y;SET v_z=p_z;SET v_radius=p_radius;
  ELSEIF p_action='configure' THEN
   IF p_enabled IS NULL OR p_enabled NOT IN(0,1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid enabled flag';END IF;
  ELSEIF v_owner IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Already neutral';END IF;
 END IF;
 IF p_action IN('create','map') THEN
  IF v_x IS NULL OR v_y IS NULL OR v_z IS NULL OR v_radius IS NULL OR v_radius NOT BETWEEN 25 AND 100 OR ABS(v_x)>=10000 OR ABS(v_y)>=10000 OR ABS(v_z)>=3000 OR EXISTS(SELECT 1 FROM ub_crime_zones WHERE id<>p_zone AND POW(x-v_x,2)+POW(y-v_y,2)<POW(radius+v_radius+10,2)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or overlapping territory';END IF;
 END IF;
 IF p_action IN('create','configure') AND (p_label IS NULL OR CHAR_LENGTH(TRIM(p_label))<3) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid label';END IF;
 IF p_action='create' THEN
  INSERT INTO ub_crime_zones(label,x,y,z,radius) VALUES(p_label,v_x,v_y,v_z,v_radius);
  SET p_zone=LAST_INSERT_ID();SET v_rev=0;
 ELSEIF p_action='map' THEN UPDATE ub_crime_zones SET x=v_x,y=v_y,z=v_z,radius=v_radius,revision=revision+1 WHERE id=p_zone;
 ELSEIF p_action='configure' THEN UPDATE ub_crime_zones SET label=p_label,enabled=p_enabled,revision=revision+1 WHERE id=p_zone;
 ELSE UPDATE ub_crime_zones SET owner_org=NULL,captured_at=0,revision=revision+1 WHERE id=p_zone;
 END IF;
 INSERT INTO ub_crime_zone_history(zone_id,revision,actor,action,previous_org,new_org,reason,created_at)
 VALUES(p_zone,v_rev+1,p_actor,p_action,v_owner,IF(p_action='neutralize',NULL,v_owner),p_reason,UNIX_TIMESTAMP());
 COMMIT;
END//
CREATE PROCEDURE ub_crime_zone_capture(IN p_zone INT UNSIGNED,IN p_rev BIGINT UNSIGNED,IN p_org INT UNSIGNED,IN p_actor VARCHAR(50),IN p_cooldown INT,IN p_rank INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL;DECLARE v_owner INT UNSIGNED;DECLARE v_at BIGINT;DECLARE v_enabled INT;DECLARE v_now BIGINT;DECLARE v_org INT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SET v_now=UNIX_TIMESTAMP();
 SELECT revision,owner_org,captured_at,enabled INTO v_rev,v_owner,v_at,v_enabled FROM ub_crime_zones WHERE id=p_zone FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR v_enabled<>1 OR p_org IS NULL OR (v_owner <=> p_org) OR p_cooldown IS NULL OR p_cooldown NOT BETWEEN 60 AND 86400 OR p_rank IS NULL OR p_rank NOT BETWEEN 1 AND 10 OR v_at+p_cooldown>v_now THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Capture unavailable or stale';END IF;
 SELECT id INTO v_org FROM ub_organizations WHERE id=p_org AND enabled=1 AND kind IN('gang','mafia','mc') FOR UPDATE;
 IF v_org IS NULL OR NOT EXISTS(SELECT 1 FROM ub_org_members m JOIN ub_org_duty_shifts d ON d.org_id=m.org_id AND d.citizenid=m.citizenid AND d.active_slot=1 LEFT JOIN ub_org_ops h ON h.org_id=m.org_id WHERE m.org_id=p_org AND m.citizenid=p_actor AND m.rank_no>=p_rank AND (COALESCE(h.duty_mask,1023) & (1 << (m.rank_no-1)))<>0 AND d.last_seen_at>=GREATEST(0,v_now-25)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Capture requires active eligible member';END IF;
 UPDATE ub_crime_zones SET owner_org=p_org,captured_at=v_now,revision=revision+1 WHERE id=p_zone;
 INSERT INTO ub_crime_zone_history(zone_id,revision,actor,action,previous_org,new_org,reason,created_at) VALUES(p_zone,p_rev+1,p_actor,'capture',v_owner,p_org,'Završen serverski izazov',v_now);
 COMMIT;
END//
CREATE PROCEDURE ub_crime_wash_funds(IN p_ref VARCHAR(100),IN p_org INT UNSIGNED,IN p_rev BIGINT UNSIGNED,IN p_actor VARCHAR(50),IN p_amount INT,IN p_hourly INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL;DECLARE v_kind VARCHAR(16);DECLARE v_enabled INT;DECLARE v_legal BIGINT;DECLARE v_illegal BIGINT;
 DECLARE v_now BIGINT;DECLARE v_hour BIGINT;DECLARE v_fee INT;DECLARE v_net INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SET v_now=UNIX_TIMESTAMP();SET v_hour=FLOOR(v_now/3600);
 SELECT revision,kind,enabled,balance,illegal_balance INTO v_rev,v_kind,v_enabled,v_legal,v_illegal FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR v_kind<>'gang' OR v_enabled<>1 OR p_ref IS NULL OR p_amount IS NULL OR p_amount NOT BETWEEN 100 AND 5000 OR p_hourly IS NULL OR p_hourly NOT BETWEEN 100 AND 5000 OR v_illegal<p_amount THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Wash unavailable';END IF;
 IF NOT EXISTS(SELECT 1 FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no JOIN ub_players_meta l ON l.citizenid=m.citizenid JOIN ub_org_duty_shifts d ON d.org_id=m.org_id AND d.citizenid=m.citizenid AND d.active_slot=1 LEFT JOIN ub_org_ops h ON h.org_id=m.org_id WHERE m.org_id=p_org AND m.citizenid=p_actor AND (COALESCE(h.duty_mask,1023) & (1 << (m.rank_no-1)))<>0 AND (r.permissions & 16)<>0 AND l.level>=8 AND d.last_seen_at>=GREATEST(0,v_now-25)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Gang member level 8 and finance permission required';END IF;
 IF EXISTS(SELECT 1 FROM ub_org_finance WHERE org_id=p_org AND status IN('pending','review')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Resolve pending organization finance first';END IF;
 IF COALESCE((SELECT SUM(amount) FROM ub_crime_wash WHERE org_id=p_org AND hour_id=v_hour),0)+p_amount>p_hourly THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Hourly limit';END IF;
 SET v_fee=CEIL(p_amount*30/100);SET v_net=p_amount-v_fee;
 IF v_legal+v_net>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Legal treasury capacity';END IF;
 INSERT INTO ub_crime_wash(request_key,org_id,citizenid,hour_id,amount,fee,net,created_at) VALUES(p_ref,p_org,p_actor,v_hour,p_amount,v_fee,v_net,v_now);
 UPDATE ub_organizations SET balance=balance+v_net,illegal_balance=illegal_balance-p_amount,revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'rp_wash',CONCAT('RP transfer #',LAST_INSERT_ID(),' / $',p_amount,' / fee $',v_fee));
 COMMIT;
END//
DELIMITER ;
