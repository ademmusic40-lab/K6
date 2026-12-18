-- G6.4: police warrants and emergency dispatch. Apply after G6.3.
ALTER TABLE ub_org_ops ADD COLUMN warrant_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1016,
 ADD COLUMN dispatch_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD CONSTRAINT ub_org_dispatch_acl_rule CHECK(warrant_mask<=1023 AND dispatch_mask<=1023);
CREATE TABLE ub_police_warrants (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 org_id INT UNSIGNED NOT NULL, officer_cid VARCHAR(50) NOT NULL, subject_cid VARCHAR(50) NOT NULL,
 check_id BIGINT UNSIGNED NOT NULL, subject_name VARCHAR(100) NOT NULL,
 severity TINYINT UNSIGNED NOT NULL, reason VARCHAR(120) NOT NULL,
 created_at BIGINT UNSIGNED NOT NULL, expires_at BIGINT UNSIGNED NOT NULL,
 status ENUM('active','served','cancelled','expired') NOT NULL DEFAULT 'active',
 active_slot TINYINT NULL DEFAULT 1, closed_at BIGINT UNSIGNED NULL, closed_by VARCHAR(50) NULL,
 close_reason VARCHAR(120) NULL, served_custody_id BIGINT UNSIGNED NULL,
 UNIQUE KEY ub_warrant_subject_active(subject_cid,active_slot),
 UNIQUE KEY ub_warrant_check_once(check_id), INDEX ub_warrant_expiry(status,expires_at),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 FOREIGN KEY(check_id) REFERENCES ub_police_checks(id), FOREIGN KEY(served_custody_id) REFERENCES ub_police_custody(id),
 CONSTRAINT ub_warrant_rule CHECK(officer_cid<>subject_cid AND severity BETWEEN 1 AND 5 AND expires_at>created_at
 AND ((status='active' AND active_slot IS NOT NULL AND active_slot=1 AND closed_at IS NULL AND closed_by IS NULL AND close_reason IS NULL AND served_custody_id IS NULL)
 OR (status<>'active' AND active_slot IS NULL AND closed_at IS NOT NULL AND closed_at>=created_at AND close_reason IS NOT NULL
 AND ((status='served' AND served_custody_id IS NOT NULL AND closed_by IS NOT NULL)
 OR (status='cancelled' AND served_custody_id IS NULL AND closed_by IS NOT NULL)
 OR (status='expired' AND served_custody_id IS NULL AND closed_by IS NULL)))))
) ENGINE=InnoDB;
CREATE TABLE ub_police_dispatch (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 caller_cid VARCHAR(50) NULL, crime_ref VARCHAR(120) NULL, message VARCHAR(160) NOT NULL,
 x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,
 created_at BIGINT UNSIGNED NOT NULL,expires_at BIGINT UNSIGNED NOT NULL,
 status ENUM('open','assigned','resolved','cancelled','expired') NOT NULL DEFAULT 'open',
 active_slot TINYINT NULL DEFAULT 1, assigned_cid VARCHAR(50) NULL,assigned_org INT UNSIGNED NULL,
 assignment_slot TINYINT NULL,assigned_at BIGINT UNSIGNED NULL,closed_at BIGINT UNSIGNED NULL,close_reason VARCHAR(120) NULL,
 UNIQUE KEY ub_dispatch_caller_active(caller_cid,active_slot),UNIQUE KEY ub_dispatch_crime_once(crime_ref),
 UNIQUE KEY ub_dispatch_officer_active(assigned_cid,assignment_slot),
 INDEX ub_dispatch_expiry(status,expires_at), INDEX ub_dispatch_caller_history(caller_cid,id),
 FOREIGN KEY(assigned_org) REFERENCES ub_organizations(id),
 CONSTRAINT ub_dispatch_rule CHECK((caller_cid IS NULL)<>(crime_ref IS NULL) AND expires_at>created_at
 AND ((status IN('open','assigned') AND active_slot IS NOT NULL AND active_slot=1 AND closed_at IS NULL AND close_reason IS NULL)
 OR (status IN('resolved','cancelled','expired') AND active_slot IS NULL AND closed_at IS NOT NULL AND closed_at>=created_at AND close_reason IS NOT NULL))
 AND ((status='open' AND assigned_cid IS NULL AND assigned_org IS NULL AND assigned_at IS NULL AND assignment_slot IS NULL)
 OR (status='assigned' AND assigned_cid IS NOT NULL AND assigned_org IS NOT NULL AND assigned_at IS NOT NULL AND assignment_slot IS NOT NULL AND assignment_slot=1)
 OR (status='resolved' AND assigned_cid IS NOT NULL AND assigned_org IS NOT NULL AND assigned_at IS NOT NULL AND assignment_slot IS NULL)
 OR (status IN('expired','cancelled') AND assignment_slot IS NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_police_dispatch_history (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, dispatch_id BIGINT UNSIGNED NOT NULL,
 old_status VARCHAR(12) NOT NULL,new_status VARCHAR(12) NOT NULL,
 officer_cid VARCHAR(50) NULL,org_id INT UNSIGNED NULL,changed_at BIGINT UNSIGNED NOT NULL,
 reason VARCHAR(120) NULL,INDEX ub_dispatch_history_call(dispatch_id,id),
 FOREIGN KEY(dispatch_id) REFERENCES ub_police_dispatch(id)
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_org_dispatch_acl_rank_cleanup AFTER DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 UPDATE ub_org_ops SET warrant_mask=warrant_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 dispatch_mask=dispatch_mask & (1023 ^ (1 << (OLD.rank_no-1))) WHERE org_id=OLD.org_id;
END//
-- Same transaction as confirmed G6.2 arrest; handcuffs/partial seizure cannot serve a warrant.
-- A warrant timestamp must strictly precede the arrest start (seconds precision).
CREATE TRIGGER ub_warrant_serve_arrest AFTER UPDATE ON ub_police_custody FOR EACH ROW
BEGIN
 IF NEW.arrest_state='completed' AND OLD.arrest_state<>'completed' THEN
  UPDATE ub_police_warrants SET status='served',active_slot=NULL,closed_at=GREATEST(created_at,UNIX_TIMESTAMP()),
   closed_by=NEW.officer_cid,close_reason='Potvrđeno hapšenje',served_custody_id=NEW.id
  WHERE subject_cid=NEW.subject_cid AND status='active' AND active_slot=1 AND created_at<NEW.arrested_at AND expires_at>NEW.arrested_at;
 END IF;
END//
CREATE TRIGGER ub_dispatch_history_update AFTER UPDATE ON ub_police_dispatch FOR EACH ROW
BEGIN
 IF OLD.status<>NEW.status THEN
  INSERT INTO ub_police_dispatch_history(dispatch_id,old_status,new_status,officer_cid,org_id,changed_at,reason)
  VALUES(NEW.id,OLD.status,NEW.status,COALESCE(NEW.assigned_cid,OLD.assigned_cid),
   COALESCE(NEW.assigned_org,OLD.assigned_org),UNIX_TIMESTAMP(),NEW.close_reason);
 END IF;
END//
DROP PROCEDURE ub_org_ops_configure//
CREATE PROCEDURE ub_org_ops_configure(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_role INT,IN p_feature VARCHAR(16),IN p_value INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_authority VARCHAR(50);DECLARE v_enabled INT;DECLARE v_kind VARCHAR(20);DECLARE v_valid INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision,authority_cid,enabled,kind INTO v_rev,v_authority,v_enabled,v_kind FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_role IS NULL OR p_role NOT IN(1,2,3,4) OR p_value IS NULL OR p_value NOT BETWEEN 0 AND 1023 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale ops config';END IF;
 IF (p_role=1 AND v_authority IS NOT NULL) OR (p_role=3 AND (v_authority IS NULL OR v_authority<>p_actor)) OR (p_role=4 AND (v_enabled<>1 OR NOT EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=p_org AND citizenid=p_actor AND rank_no=10 AND leader_slot=1))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Ops config not authorized';END IF;
 IF p_feature IS NULL OR p_feature NOT IN('color','duty','radio','shared','gps','panic','notice','history','identify','documents','search','detain','transport','arrest','fine','sentence','record','warrant','dispatch') OR (p_feature='color' AND p_value>7) OR (p_feature IN('gps','panic','identify','documents','search','detain','transport','arrest','fine','sentence','record','warrant','dispatch') AND v_kind<>'police') OR (p_feature='shared' AND v_kind NOT IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid feature';END IF;
 SELECT COALESCE(SUM(1 << (rank_no-1)),0) INTO v_valid FROM ub_org_ranks WHERE org_id=p_org;
 IF p_feature<>'color' AND (p_value & v_valid)<>p_value THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown rank';END IF;
 INSERT IGNORE INTO ub_org_ops(org_id) VALUES(p_org);
 UPDATE ub_org_ops SET chat_color=IF(p_feature='color',p_value,chat_color),duty_mask=IF(p_feature='duty',p_value,duty_mask),
 radio_mask=IF(p_feature='radio',p_value,radio_mask),shared_mask=IF(p_feature='shared',p_value,shared_mask),gps_mask=IF(p_feature='gps',p_value,gps_mask),
 panic_mask=IF(p_feature='panic',p_value,panic_mask),notice_mask=IF(p_feature='notice',p_value,notice_mask),history_mask=IF(p_feature='history',p_value,history_mask),identify_mask=IF(p_feature='identify',p_value,identify_mask),documents_mask=IF(p_feature='documents',p_value,documents_mask),search_mask=IF(p_feature='search',p_value,search_mask),detain_mask=IF(p_feature='detain',p_value,detain_mask),transport_mask=IF(p_feature='transport',p_value,transport_mask),arrest_mask=IF(p_feature='arrest',p_value,arrest_mask),fine_mask=IF(p_feature='fine',p_value,fine_mask),sentence_mask=IF(p_feature='sentence',p_value,sentence_mask),record_mask=IF(p_feature='record',p_value,record_mask),warrant_mask=IF(p_feature='warrant',p_value,warrant_mask),dispatch_mask=IF(p_feature='dispatch',p_value,dispatch_mask) WHERE org_id=p_org;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'ops_config',CONCAT(p_feature,': ',p_value));
 COMMIT;
END//
DELIMITER ;
