-- J: account-level staff, durable moderation, private reports, immutable action intents.
CREATE TABLE ub_admin_staff (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,license VARCHAR(80) NOT NULL UNIQUE,rank_no TINYINT UNSIGNED NOT NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 1,display_name VARCHAR(100) NOT NULL,assigned_by VARCHAR(80) NOT NULL,updated_at BIGINT UNSIGNED NOT NULL,
 CONSTRAINT ub_admin_staff_rule CHECK(rank_no BETWEEN 1 AND 4 AND enabled IN(0,1))
) ENGINE=InnoDB;
CREATE TABLE ub_admin_duty (
 session_key VARCHAR(36) PRIMARY KEY,license VARCHAR(80) NOT NULL,citizenid VARCHAR(50) NOT NULL,rank_no TINYINT UNSIGNED NOT NULL,
 started_at BIGINT UNSIGNED NOT NULL,ended_at BIGINT UNSIGNED NULL,end_reason VARCHAR(80) NULL,active_slot TINYINT NULL DEFAULT 1,
 UNIQUE KEY ub_admin_duty_active(license,active_slot),INDEX ub_admin_duty_history(license,started_at),
 CONSTRAINT ub_admin_duty_rule CHECK(rank_no BETWEEN 1 AND 5 AND ((active_slot IS NOT NULL AND active_slot=1 AND ended_at IS NULL AND end_reason IS NULL) OR (active_slot IS NULL AND ended_at IS NOT NULL AND end_reason IS NOT NULL AND ended_at>=started_at)))
) ENGINE=InnoDB;
CREATE TABLE ub_admin_actions (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,request_key VARCHAR(36) NOT NULL UNIQUE,
 actor_license VARCHAR(80) NOT NULL,actor_cid VARCHAR(50) NOT NULL,actor_rank TINYINT UNSIGNED NOT NULL,duty_key VARCHAR(36) NOT NULL,
 actor_name VARCHAR(100) NOT NULL,action VARCHAR(32) NOT NULL,target_license VARCHAR(80) NULL,target_cid VARCHAR(50) NULL,target_name VARCHAR(100) NULL,
 reason VARCHAR(240) NOT NULL,details VARCHAR(240) NULL,status ENUM('prepared','executing','completed','failed','review') NOT NULL DEFAULT 'prepared',
 duration_seconds INT UNSIGNED NOT NULL DEFAULT 0,delta_amount INT NOT NULL DEFAULT 0,before_amount BIGINT NULL,after_amount BIGINT NULL,
 created_at BIGINT UNSIGNED NOT NULL,updated_at BIGINT UNSIGNED NOT NULL,review_note VARCHAR(240) NULL,
 INDEX ub_admin_action_target(target_license,id),INDEX ub_admin_action_actor(actor_license,id),INDEX ub_admin_action_state(status,id),
 FOREIGN KEY(duty_key) REFERENCES ub_admin_duty(session_key),
 CONSTRAINT ub_admin_action_rule CHECK(actor_rank BETWEEN 1 AND 5 AND delta_amount BETWEEN -5000 AND 5000 AND updated_at>=created_at)
) ENGINE=InnoDB;
CREATE TABLE ub_admin_sanctions (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,action_id BIGINT UNSIGNED NOT NULL UNIQUE,
 target_license VARCHAR(80) NOT NULL,target_cid VARCHAR(50) NOT NULL,target_name VARCHAR(100) NOT NULL,issuer_rank TINYINT UNSIGNED NOT NULL,
 kind ENUM('warn','ban') NOT NULL,reason VARCHAR(240) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,expires_at BIGINT UNSIGNED NULL,
 status ENUM('active','revoked','expired') NOT NULL DEFAULT 'active',active_ban TINYINT NULL,
 closed_at BIGINT UNSIGNED NULL,closed_by VARCHAR(80) NULL,close_reason VARCHAR(240) NULL,
 UNIQUE KEY ub_admin_one_ban(target_license,active_ban),INDEX ub_admin_sanction_active(target_license,kind,status,expires_at),
 FOREIGN KEY(action_id) REFERENCES ub_admin_actions(id),
 CONSTRAINT ub_admin_sanction_rule CHECK(issuer_rank BETWEEN 2 AND 5 AND (expires_at IS NULL OR expires_at>created_at)
 AND (kind<>'warn' OR (expires_at IS NOT NULL AND active_ban IS NULL))
 AND ((status='active' AND closed_at IS NULL AND closed_by IS NULL AND close_reason IS NULL AND (kind='warn' OR (active_ban IS NOT NULL AND active_ban=1)))
 OR (status<>'active' AND active_ban IS NULL AND closed_at IS NOT NULL AND closed_by IS NOT NULL AND close_reason IS NOT NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_admin_reports (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,reporter_license VARCHAR(80) NOT NULL,reporter_cid VARCHAR(50) NOT NULL,reporter_name VARCHAR(100) NOT NULL,
 category ENUM('question','rule','bug','other') NOT NULL,body VARCHAR(500) NOT NULL,
 subject_license VARCHAR(80) NULL,subject_cid VARCHAR(50) NULL,subject_name VARCHAR(100) NULL,
 status ENUM('open','claimed','closed') NOT NULL DEFAULT 'open',revision BIGINT UNSIGNED NOT NULL DEFAULT 1,active_slot TINYINT NULL DEFAULT 1,
 assigned_license VARCHAR(80) NULL,assigned_name VARCHAR(100) NULL,created_at BIGINT UNSIGNED NOT NULL,updated_at BIGINT UNSIGNED NOT NULL,closed_at BIGINT UNSIGNED NULL,
 UNIQUE KEY ub_admin_one_report(reporter_license,active_slot),INDEX ub_admin_report_queue(status,updated_at),
 CONSTRAINT ub_admin_report_rule CHECK(revision>=1 AND updated_at>=created_at AND
 ((status='open' AND active_slot IS NOT NULL AND active_slot=1 AND assigned_license IS NULL AND assigned_name IS NULL AND closed_at IS NULL)
 OR (status='claimed' AND active_slot IS NOT NULL AND active_slot=1 AND assigned_license IS NOT NULL AND assigned_name IS NOT NULL AND closed_at IS NULL)
 OR (status='closed' AND active_slot IS NULL AND closed_at IS NOT NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_admin_report_events (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,report_id BIGINT UNSIGNED NOT NULL,revision BIGINT UNSIGNED NOT NULL,
 actor_license VARCHAR(80) NOT NULL,actor_name VARCHAR(100) NOT NULL,actor_role ENUM('player','staff','system') NOT NULL,
 action ENUM('claim','message','close','requeue') NOT NULL,body VARCHAR(500) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 UNIQUE KEY ub_admin_report_revision(report_id,revision),FOREIGN KEY(report_id) REFERENCES ub_admin_reports(id)
) ENGINE=InnoDB;

DELIMITER //
-- Caller creates the complete, authenticated audit intent first. No client amount or account enters a procedure.
CREATE PROCEDURE ub_admin_sanction(IN p_action BIGINT UNSIGNED,IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_actor VARCHAR(80) DEFAULT NULL;DECLARE v_rank INT;DECLARE v_duty VARCHAR(36);DECLARE v_target VARCHAR(80);DECLARE v_cid VARCHAR(50);DECLARE v_name VARCHAR(100);
 DECLARE v_action VARCHAR(32);DECLARE v_reason VARCHAR(240);DECLARE v_state VARCHAR(20);DECLARE v_seconds INT;DECLARE v_exp BIGINT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT actor_license,actor_rank,duty_key,target_license,target_cid,target_name,action,reason,status,duration_seconds INTO v_actor,v_rank,v_duty,v_target,v_cid,v_name,v_action,v_reason,v_state,v_seconds FROM ub_admin_actions WHERE id=p_action FOR UPDATE;
 IF v_actor IS NULL OR v_target IS NULL OR v_actor=v_target OR v_cid IS NULL OR v_state<>'prepared' OR v_action NOT IN('warn','ban') OR v_rank<2 OR NOT EXISTS(SELECT 1 FROM ub_admin_duty WHERE session_key=v_duty AND license=v_actor AND rank_no=v_rank AND active_slot=1) OR (v_rank<5 AND NOT EXISTS(SELECT 1 FROM ub_admin_staff WHERE license=v_actor AND rank_no=v_rank AND enabled=1)) OR EXISTS(SELECT 1 FROM ub_admin_staff WHERE license=v_target AND enabled=1 AND rank_no>=v_rank) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid staff sanction';END IF;
 IF v_action='warn' THEN SET v_exp=p_now+2592000;
 ELSE
  IF v_rank<3 OR (v_seconds=0 AND v_rank<>5) OR (v_rank=3 AND v_seconds>604800) OR (v_rank=4 AND v_seconds>2592000) OR (v_rank=5 AND v_seconds>315360000) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid ban duration';END IF;
  UPDATE ub_admin_sanctions SET status='expired',active_ban=NULL,closed_at=p_now,closed_by='system',close_reason='expired' WHERE target_license=v_target AND kind='ban' AND status='active' AND expires_at IS NOT NULL AND expires_at<=p_now;
  IF v_seconds>0 THEN SET v_exp=p_now+v_seconds;END IF;
 END IF;
 INSERT INTO ub_admin_sanctions(action_id,target_license,target_cid,target_name,issuer_rank,kind,reason,created_at,expires_at,active_ban)
 VALUES(p_action,v_target,v_cid,v_name,v_rank,v_action,v_reason,p_now,v_exp,IF(v_action='ban',1,NULL));
 IF v_action='warn' THEN UPDATE ub_players_meta SET warns=warns+1 WHERE citizenid=v_cid;END IF;
 UPDATE ub_admin_actions SET status='completed',updated_at=p_now WHERE id=p_action;
 COMMIT;
END//
CREATE PROCEDURE ub_admin_revoke_sanction(IN p_action BIGINT UNSIGNED,IN p_sanction BIGINT UNSIGNED,IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_actor VARCHAR(80) DEFAULT NULL;DECLARE v_rank INT;DECLARE v_duty VARCHAR(36);DECLARE v_target VARCHAR(80);DECLARE v_action VARCHAR(32);DECLARE v_reason VARCHAR(240);DECLARE v_state VARCHAR(20);
 DECLARE s_target VARCHAR(80);DECLARE s_kind VARCHAR(10);DECLARE s_rank INT;DECLARE s_state VARCHAR(20);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT actor_license,actor_rank,duty_key,target_license,action,reason,status INTO v_actor,v_rank,v_duty,v_target,v_action,v_reason,v_state FROM ub_admin_actions WHERE id=p_action FOR UPDATE;
 SELECT target_license,kind,issuer_rank,status INTO s_target,s_kind,s_rank,s_state FROM ub_admin_sanctions WHERE id=p_sanction FOR UPDATE;
 IF v_actor IS NULL OR v_target IS NULL OR s_target IS NULL OR v_target<>s_target OR v_actor=v_target OR v_state<>'prepared' OR s_state<>'active' OR v_action NOT IN('unban','voidWarn') OR v_rank<s_rank OR (v_action='unban' AND (v_rank<3 OR s_kind<>'ban')) OR (v_action='voidWarn' AND (v_rank<4 OR s_kind<>'warn')) OR NOT EXISTS(SELECT 1 FROM ub_admin_duty WHERE session_key=v_duty AND license=v_actor AND rank_no=v_rank AND active_slot=1) OR (v_rank<5 AND NOT EXISTS(SELECT 1 FROM ub_admin_staff WHERE license=v_actor AND rank_no=v_rank AND enabled=1)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Not authorized to revoke';END IF;
 UPDATE ub_admin_sanctions SET status='revoked',active_ban=NULL,closed_at=p_now,closed_by=v_actor,close_reason=v_reason WHERE id=p_sanction;
 UPDATE ub_admin_actions SET status='completed',updated_at=p_now WHERE id=p_action;
 COMMIT;
END//
CREATE PROCEDURE ub_admin_staff_set(IN p_action BIGINT UNSIGNED,IN p_rank INT,IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_actor VARCHAR(80) DEFAULT NULL;DECLARE v_rank INT;DECLARE v_duty VARCHAR(36);DECLARE v_target VARCHAR(80);DECLARE v_name VARCHAR(100);DECLARE v_action VARCHAR(32);DECLARE v_state VARCHAR(20);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT actor_license,actor_rank,duty_key,target_license,target_name,action,status INTO v_actor,v_rank,v_duty,v_target,v_name,v_action,v_state FROM ub_admin_actions WHERE id=p_action FOR UPDATE;
 IF v_actor IS NULL OR v_target IS NULL OR v_actor=v_target OR v_rank<>5 OR v_action<>'staffSet' OR v_state<>'prepared' OR p_rank IS NULL OR p_rank NOT BETWEEN 0 AND 4 OR NOT EXISTS(SELECT 1 FROM ub_admin_duty WHERE session_key=v_duty AND license=v_actor AND rank_no=5 AND active_slot=1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Head only';END IF;
 IF p_rank=0 THEN
  UPDATE ub_admin_staff SET enabled=0,assigned_by=v_actor,updated_at=p_now WHERE license=v_target AND enabled=1;
 ELSE
  INSERT INTO ub_admin_staff(license,rank_no,enabled,display_name,assigned_by,updated_at) VALUES(v_target,p_rank,1,v_name,v_actor,p_now)
  ON DUPLICATE KEY UPDATE rank_no=VALUES(rank_no),enabled=1,display_name=VALUES(display_name),assigned_by=VALUES(assigned_by),updated_at=VALUES(updated_at);
 END IF;
 UPDATE ub_admin_actions SET status='completed',updated_at=p_now WHERE id=p_action;
 COMMIT;
END//
CREATE PROCEDURE ub_admin_report_action(IN p_id BIGINT UNSIGNED,IN p_rev BIGINT UNSIGNED,IN p_actor VARCHAR(80),IN p_name VARCHAR(100),IN p_rank INT,IN p_duty VARCHAR(36),IN p_action VARCHAR(12),IN p_body VARCHAR(500),IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_reporter VARCHAR(80) DEFAULT NULL;DECLARE v_assigned VARCHAR(80);DECLARE v_status VARCHAR(16);DECLARE v_rev BIGINT;DECLARE v_role VARCHAR(10);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT reporter_license,assigned_license,status,revision INTO v_reporter,v_assigned,v_status,v_rev FROM ub_admin_reports WHERE id=p_id FOR UPDATE;
 IF v_reporter IS NULL OR v_status='closed' OR v_rev<>p_rev OR p_actor IS NULL OR p_body IS NULL OR CHAR_LENGTH(p_body)<2 OR p_action NOT IN('claim','message','close','requeue') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid report revision';END IF;
 IF p_actor=v_reporter THEN
  SET v_role='player';IF p_action NOT IN('message','close') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Reporter action forbidden';END IF;
 ELSEIF p_actor='system' AND p_rank=0 AND p_action='requeue' THEN
  SET v_role='system';IF v_status<>'claimed' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Nothing to requeue';END IF;
 ELSE
  IF p_rank<1 OR p_rank>5 OR NOT EXISTS(SELECT 1 FROM ub_admin_duty WHERE session_key=p_duty AND license=p_actor AND rank_no=p_rank AND active_slot=1) OR (p_rank<5 AND NOT EXISTS(SELECT 1 FROM ub_admin_staff WHERE license=p_actor AND rank_no=p_rank AND enabled=1)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Not on staff duty';END IF;
  SET v_role='staff';
  IF p_action='claim' THEN IF v_status<>'open' OR v_assigned IS NOT NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Already claimed';END IF;
  ELSEIF v_status<>'claimed' OR (NOT (p_actor<=>v_assigned) AND p_rank<4) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Not assigned';END IF;
 END IF;
 IF p_action='claim' THEN UPDATE ub_admin_reports SET status='claimed',assigned_license=p_actor,assigned_name=p_name,revision=revision+1,updated_at=p_now WHERE id=p_id;
 ELSEIF p_action='requeue' THEN UPDATE ub_admin_reports SET status='open',assigned_license=NULL,assigned_name=NULL,revision=revision+1,updated_at=p_now WHERE id=p_id;
 ELSEIF p_action='close' THEN UPDATE ub_admin_reports SET status='closed',active_slot=NULL,closed_at=p_now,revision=revision+1,updated_at=p_now WHERE id=p_id;
 ELSE UPDATE ub_admin_reports SET revision=revision+1,updated_at=p_now WHERE id=p_id;END IF;
 INSERT INTO ub_admin_report_events(report_id,revision,actor_license,actor_name,actor_role,action,body,created_at) VALUES(p_id,v_rev+1,p_actor,p_name,v_role,p_action,p_body,p_now);
 COMMIT;
END//
DELIMITER ;
