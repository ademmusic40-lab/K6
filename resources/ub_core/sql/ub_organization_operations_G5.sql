-- G5: duty, per-rank operational ACL, announcements. Apply once after G4.1 with writers stopped.
CREATE TABLE ub_org_ops (
 org_id INT UNSIGNED PRIMARY KEY, chat_color TINYINT UNSIGNED NOT NULL DEFAULT 0,
 duty_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1023,radio_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1023,
 shared_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1023,gps_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 panic_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,notice_mask SMALLINT UNSIGNED NOT NULL DEFAULT 512,
 history_mask SMALLINT UNSIGNED NOT NULL DEFAULT 512,
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_org_ops_mask_rule CHECK(chat_color<=7 AND duty_mask<=1023 AND radio_mask<=1023 AND shared_mask<=1023 AND gps_mask<=1023 AND panic_mask<=1023 AND notice_mask<=1023 AND history_mask<=1023)
) ENGINE=InnoDB;
CREATE TABLE ub_org_duty_shifts (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,citizenid VARCHAR(50) NOT NULL,
 org_id INT UNSIGNED NULL,service_job ENUM('hitna','vatrogasac') NULL,
 started_at BIGINT UNSIGNED NOT NULL,last_seen_at BIGINT UNSIGNED NOT NULL,ended_at BIGINT UNSIGNED NULL,
 active_slot TINYINT NULL, end_reason VARCHAR(32) NULL,
 UNIQUE KEY ub_org_one_active_shift(citizenid,active_slot),INDEX ub_org_duty_org(org_id,id),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_org_duty_shift_rule CHECK(((org_id IS NOT NULL AND service_job IS NULL) OR (org_id IS NULL AND service_job IS NOT NULL))
 AND last_seen_at>=started_at AND ((active_slot IS NOT NULL AND active_slot=1 AND ended_at IS NULL AND end_reason IS NULL) OR (active_slot IS NULL AND ended_at IS NOT NULL AND ended_at=last_seen_at AND end_reason IS NOT NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_org_notices (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,org_id INT UNSIGNED NOT NULL,author_cid VARCHAR(50) NOT NULL,
 author_name VARCHAR(100) NOT NULL,body VARCHAR(240) NOT NULL,created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 INDEX ub_org_notices_org(org_id,id),FOREIGN KEY(org_id) REFERENCES ub_organizations(id)
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_org_ops_rank_cleanup AFTER DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 UPDATE ub_org_ops SET duty_mask=duty_mask & (1023 ^ (1 << (OLD.rank_no-1))),radio_mask=radio_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 shared_mask=shared_mask & (1023 ^ (1 << (OLD.rank_no-1))),gps_mask=gps_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 panic_mask=panic_mask & (1023 ^ (1 << (OLD.rank_no-1))),notice_mask=notice_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 history_mask=history_mask & (1023 ^ (1 << (OLD.rank_no-1))) WHERE org_id=OLD.org_id;
END//
CREATE PROCEDURE ub_org_ops_configure(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_role INT,IN p_feature VARCHAR(16),IN p_value INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_authority VARCHAR(50);DECLARE v_enabled INT;DECLARE v_kind VARCHAR(20);DECLARE v_valid INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision,authority_cid,enabled,kind INTO v_rev,v_authority,v_enabled,v_kind FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_role IS NULL OR p_role NOT IN(1,2,3,4) OR p_value IS NULL OR p_value NOT BETWEEN 0 AND 1023 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale ops config';END IF;
 IF (p_role=1 AND v_authority IS NOT NULL) OR (p_role=3 AND (v_authority IS NULL OR v_authority<>p_actor)) OR (p_role=4 AND (v_enabled<>1 OR NOT EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=p_org AND citizenid=p_actor AND rank_no=10 AND leader_slot=1))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Ops config not authorized';END IF;
 IF p_feature IS NULL OR p_feature NOT IN('color','duty','radio','shared','gps','panic','notice','history') OR (p_feature='color' AND p_value>7) OR (p_feature IN('gps','panic') AND v_kind<>'police') OR (p_feature='shared' AND v_kind NOT IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid feature';END IF;
 SELECT COALESCE(SUM(1 << (rank_no-1)),0) INTO v_valid FROM ub_org_ranks WHERE org_id=p_org;
 IF p_feature<>'color' AND (p_value & v_valid)<>p_value THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown rank';END IF;
 INSERT IGNORE INTO ub_org_ops(org_id) VALUES(p_org);
 UPDATE ub_org_ops SET chat_color=IF(p_feature='color',p_value,chat_color),duty_mask=IF(p_feature='duty',p_value,duty_mask),
 radio_mask=IF(p_feature='radio',p_value,radio_mask),shared_mask=IF(p_feature='shared',p_value,shared_mask),gps_mask=IF(p_feature='gps',p_value,gps_mask),
 panic_mask=IF(p_feature='panic',p_value,panic_mask),notice_mask=IF(p_feature='notice',p_value,notice_mask),history_mask=IF(p_feature='history',p_value,history_mask) WHERE org_id=p_org;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'ops_config',CONCAT(p_feature,': ',p_value));
 COMMIT;
END//
CREATE PROCEDURE ub_org_duty_begin(IN p_cid VARCHAR(50),IN p_org INT,IN p_job VARCHAR(24),IN p_rev BIGINT,IN p_now BIGINT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL;DECLARE v_enabled INT;DECLARE v_rank INT DEFAULT NULL;DECLARE v_mask INT DEFAULT 1023;DECLARE v_job VARCHAR(24) DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_org>0 AND p_job='' THEN
  SELECT revision,enabled INTO v_rev,v_enabled FROM ub_organizations WHERE id=p_org FOR UPDATE;
  SELECT rank_no INTO v_rank FROM ub_org_members WHERE org_id=p_org AND citizenid=p_cid;
  SELECT COALESCE((SELECT duty_mask FROM ub_org_ops WHERE org_id=p_org),1023) INTO v_mask;
  IF v_rev IS NULL OR v_rev<>p_rev OR v_enabled<>1 OR v_rank IS NULL OR (v_mask & (1 << (v_rank-1)))=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Duty membership denied';END IF;
 ELSEIF p_org=0 AND p_job IN('hitna','vatrogasac') THEN
  SELECT job INTO v_job FROM ub_job_work WHERE citizenid=p_cid FOR UPDATE;
  IF v_job IS NULL OR v_job<>p_job THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Service employment denied';END IF;
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid duty context';END IF;
 INSERT INTO ub_org_duty_shifts(citizenid,org_id,service_job,started_at,last_seen_at,active_slot) VALUES(p_cid,NULLIF(p_org,0),NULLIF(p_job,''),p_now,p_now,1);
 IF p_org>0 THEN INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_cid,'duty_start','On duty');END IF;
 COMMIT;
END//
CREATE PROCEDURE ub_org_notice_post(IN p_cid VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_name VARCHAR(100),IN p_body VARCHAR(240))
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL;DECLARE v_enabled INT;DECLARE v_rank INT DEFAULT NULL;DECLARE v_mask INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision,enabled INTO v_rev,v_enabled FROM ub_organizations WHERE id=p_org FOR UPDATE;
 SELECT rank_no INTO v_rank FROM ub_org_members WHERE org_id=p_org AND citizenid=p_cid;
 SELECT COALESCE((SELECT notice_mask FROM ub_org_ops WHERE org_id=p_org),512) INTO v_mask;
 IF v_rev IS NULL OR v_rev<>p_rev OR v_enabled<>1 OR v_rank IS NULL OR (v_mask & (1 << (v_rank-1)))=0 OR p_body IS NULL OR CHAR_LENGTH(TRIM(p_body)) NOT BETWEEN 1 AND 240 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Notice denied';END IF;
 INSERT INTO ub_org_notices(org_id,author_cid,author_name,body) VALUES(p_org,p_cid,p_name,p_body);
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_cid,'ops_notice',p_body);
 COMMIT;
END//
DELIMITER ;
