-- G6.6: persistent, organization-scoped criminal investigations and evidence register.
-- No inventory/cash mutation occurs in this migration or its procedures.
ALTER TABLE ub_org_ops ADD COLUMN investigate_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1020,
 ADD COLUMN case_manage_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1016,
 ADD COLUMN evidence_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1020,
 ADD CONSTRAINT ub_org_investigation_acl_rule CHECK(investigate_mask<=1023 AND case_manage_mask<=1023 AND evidence_mask<=1023);
CREATE TABLE ub_police_investigations (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,org_id INT UNSIGNED NOT NULL,
 title VARCHAR(90) NOT NULL,description VARCHAR(240) NOT NULL,offense_code VARCHAR(40) NOT NULL,
 offense_label VARCHAR(100) NOT NULL,priority TINYINT UNSIGNED NOT NULL,
 status ENUM('open','review','closed') NOT NULL DEFAULT 'open',
 created_by VARCHAR(50) NOT NULL,assigned_cid VARCHAR(50) NOT NULL,assigned_name VARCHAR(100) NOT NULL,
 created_at BIGINT UNSIGNED NOT NULL,updated_at BIGINT UNSIGNED NOT NULL,revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 outcome ENUM('resolved','insufficient','referred') NULL,closed_at BIGINT UNSIGNED NULL,closed_by VARCHAR(50) NULL,
 close_reason VARCHAR(240) NULL,
 INDEX ub_investigation_org(org_id,status,id),INDEX ub_investigation_assignee(assigned_cid,status,id),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_investigation_rule CHECK(priority BETWEEN 1 AND 3 AND updated_at>=created_at AND revision>=1
 AND ((status='closed' AND outcome IS NOT NULL AND closed_at IS NOT NULL AND closed_at>=created_at AND closed_by IS NOT NULL AND close_reason IS NOT NULL)
 OR (status IN('open','review') AND outcome IS NULL AND closed_at IS NULL AND closed_by IS NULL AND close_reason IS NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_police_investigation_events (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,investigation_id BIGINT UNSIGNED NOT NULL,revision BIGINT UNSIGNED NOT NULL,
 actor_cid VARCHAR(50) NOT NULL,action VARCHAR(24) NOT NULL,reference_id BIGINT UNSIGNED NULL,
 category VARCHAR(24) NULL,detail VARCHAR(240) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 UNIQUE KEY ub_investigation_event_once(investigation_id,revision),
 FOREIGN KEY(investigation_id) REFERENCES ub_police_investigations(id)
) ENGINE=InnoDB;
CREATE TABLE ub_police_investigation_notes (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,investigation_id BIGINT UNSIGNED NOT NULL,author_cid VARCHAR(50) NOT NULL,
 kind ENUM('observation','interview','scene','lead') NOT NULL,body VARCHAR(240) NOT NULL,
 x DOUBLE NULL,y DOUBLE NULL,z DOUBLE NULL,created_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_investigation_note_case(investigation_id,id),FOREIGN KEY(investigation_id) REFERENCES ub_police_investigations(id),
 CONSTRAINT ub_investigation_note_rule CHECK((kind='scene' AND x IS NOT NULL AND y IS NOT NULL AND z IS NOT NULL AND ABS(x)<10000 AND ABS(y)<10000 AND ABS(z)<3000)
 OR (kind<>'scene' AND x IS NULL AND y IS NULL AND z IS NULL))
) ENGINE=InnoDB;
CREATE TABLE ub_police_investigation_subjects (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,investigation_id BIGINT UNSIGNED NOT NULL,
 subject_cid VARCHAR(50) NOT NULL,subject_name VARCHAR(100) NOT NULL,check_id BIGINT UNSIGNED NOT NULL,
 role ENUM('suspect','witness','victim','interest') NOT NULL,
 reason VARCHAR(240) NOT NULL,added_by VARCHAR(50) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 active_slot TINYINT NULL DEFAULT 1,withdrawn_at BIGINT UNSIGNED NULL,withdrawn_by VARCHAR(50) NULL,withdraw_reason VARCHAR(240) NULL,
 UNIQUE KEY ub_inv_subject_role(investigation_id,subject_cid,role,active_slot),
 INDEX ub_inv_subject_lookup(subject_cid,active_slot,investigation_id),
 FOREIGN KEY(investigation_id) REFERENCES ub_police_investigations(id),FOREIGN KEY(check_id) REFERENCES ub_police_checks(id),
 CONSTRAINT ub_inv_subject_rule CHECK((active_slot IS NOT NULL AND active_slot=1 AND withdrawn_at IS NULL AND withdrawn_by IS NULL AND withdraw_reason IS NULL)
 OR (active_slot IS NULL AND withdrawn_at IS NOT NULL AND withdrawn_at>=created_at AND withdrawn_by IS NOT NULL AND withdraw_reason IS NOT NULL))
) ENGINE=InnoDB;
CREATE TABLE ub_police_investigation_links (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,investigation_id BIGINT UNSIGNED NOT NULL,
 source_kind ENUM('check','custody','sentence','warrant','dispatch','traffic','tow') NOT NULL,source_id BIGINT UNSIGNED NOT NULL,
 summary VARCHAR(240) NOT NULL,reason VARCHAR(240) NOT NULL,linked_by VARCHAR(50) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 UNIQUE KEY ub_inv_link_once(investigation_id,source_kind,source_id),
 FOREIGN KEY(investigation_id) REFERENCES ub_police_investigations(id)
) ENGINE=InnoDB;
CREATE TABLE ub_police_investigation_evidence (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,investigation_id BIGINT UNSIGNED NOT NULL,evidence_id BIGINT UNSIGNED NOT NULL,
 kind ENUM('item','cash') NOT NULL,item_name VARCHAR(80) NOT NULL,quantity BIGINT UNSIGNED NOT NULL,
 status ENUM('secured','archived','disposal_recorded') NOT NULL DEFAULT 'secured',
 registered_by VARCHAR(50) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,last_by VARCHAR(50) NOT NULL,
 updated_at BIGINT UNSIGNED NOT NULL,last_reason VARCHAR(240) NOT NULL,
 UNIQUE KEY ub_inv_evidence_once(evidence_id),INDEX ub_inv_evidence_case(investigation_id,id),
 FOREIGN KEY(investigation_id) REFERENCES ub_police_investigations(id),FOREIGN KEY(evidence_id) REFERENCES ub_police_evidence(id),
 CONSTRAINT ub_inv_evidence_rule CHECK(quantity>0 AND updated_at>=created_at AND (kind='item' OR (kind='cash' AND item_name='cash' AND status<>'disposal_recorded')))
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_org_investigation_acl_rank_cleanup AFTER DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 UPDATE ub_org_ops SET investigate_mask=investigate_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 case_manage_mask=case_manage_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 evidence_mask=evidence_mask & (1023 ^ (1 << (OLD.rank_no-1))) WHERE org_id=OLD.org_id;
END//
CREATE TRIGGER ub_investigation_created AFTER INSERT ON ub_police_investigations FOR EACH ROW
BEGIN
 INSERT INTO ub_police_investigation_events(investigation_id,revision,actor_cid,action,detail,created_at)
 VALUES(NEW.id,NEW.revision,NEW.created_by,'create',NEW.title,NEW.created_at);
END//
-- All case writes serialize on the case revision. No stale menu can mutate it.
CREATE PROCEDURE ub_inv_write(IN p_case BIGINT UNSIGNED,IN p_rev BIGINT UNSIGNED,IN p_org INT UNSIGNED,IN p_actor VARCHAR(50),
 IN p_action VARCHAR(24),IN p_ref BIGINT UNSIGNED,IN p_kind VARCHAR(24),IN p_note VARCHAR(240),IN p_name VARCHAR(100),IN p_target VARCHAR(50),
 IN p_x DOUBLE,IN p_y DOUBLE,IN p_z DOUBLE,IN p_now BIGINT UNSIGNED,IN p_check_age INT)
BEGIN
 DECLARE v_org INT UNSIGNED DEFAULT NULL;DECLARE v_rev BIGINT UNSIGNED DEFAULT NULL;DECLARE v_status VARCHAR(12);DECLARE v_assignee VARCHAR(50);
 DECLARE v_i INT DEFAULT 0;DECLARE v_m INT DEFAULT 0;DECLARE v_e INT DEFAULT 0;DECLARE v_write INT DEFAULT 0;
 DECLARE v_summary VARCHAR(240) DEFAULT NULL;DECLARE v_ref BIGINT UNSIGNED DEFAULT NULL;DECLARE v_count INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT org_id,revision,status,assigned_cid INTO v_org,v_rev,v_status,v_assignee FROM ub_police_investigations WHERE id=p_case FOR UPDATE;
 IF v_org IS NULL OR v_org<>p_org OR v_rev<>p_rev OR p_actor IS NULL OR p_note IS NULL OR CHAR_LENGTH(TRIM(p_note))<5 OR p_now IS NULL OR p_action IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale investigation';END IF;
 SELECT (COALESCE(h.investigate_mask,1020) & (1 << (m.rank_no-1)))<>0,
 (COALESCE(h.case_manage_mask,1016) & (1 << (m.rank_no-1)))<>0,
 (COALESCE(h.evidence_mask,1020) & (1 << (m.rank_no-1)))<>0
 INTO v_i,v_m,v_e FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no
 JOIN ub_organizations o ON o.id=m.org_id JOIN ub_org_duty_shifts d ON d.org_id=m.org_id AND d.citizenid=m.citizenid AND d.active_slot=1
 LEFT JOIN ub_org_ops h ON h.org_id=o.id
 WHERE o.id=p_org AND o.enabled=1 AND o.kind='police' AND m.citizenid=p_actor AND d.last_seen_at>=GREATEST(0,p_now-25);
 SET v_write=(v_m=1 OR (v_i=1 AND v_assignee=p_actor));
 IF v_write<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Investigation not assigned or authorized';END IF;
 IF p_action IN('note','subject','withdraw_subject','link','evidence_attach','submit') AND v_status<>'open' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Investigation must be open';END IF;
 SET v_ref=NULLIF(p_ref,0);
 IF p_action='note' THEN
  IF p_kind NOT IN('observation','interview','scene','lead') OR (SELECT COUNT(*) FROM ub_police_investigation_notes WHERE investigation_id=p_case)>=200 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid note or limit';END IF;
  INSERT INTO ub_police_investigation_notes(investigation_id,author_cid,kind,body,x,y,z,created_at)
  VALUES(p_case,p_actor,p_kind,p_note,IF(p_kind='scene',p_x,NULL),IF(p_kind='scene',p_y,NULL),IF(p_kind='scene',p_z,NULL),p_now);
  SET v_ref=LAST_INSERT_ID();
 ELSEIF p_action='subject' THEN
  IF p_kind NOT IN('suspect','witness','victim','interest') OR p_name IS NULL OR CHAR_LENGTH(TRIM(p_name))<2 OR p_check_age IS NULL OR p_check_age NOT BETWEEN 60 AND 604800 OR (SELECT COUNT(*) FROM ub_police_investigation_subjects WHERE investigation_id=p_case)>=100 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid subject';END IF;
  INSERT INTO ub_police_investigation_subjects(investigation_id,subject_cid,subject_name,check_id,role,reason,added_by,created_at)
  SELECT p_case,c.subject_cid,p_name,c.id,p_kind,p_note,p_actor,p_now FROM ub_police_checks c
  WHERE c.id=p_ref AND c.org_id=p_org AND c.status='completed' AND c.action IN('identify','documents') AND c.result_summary LIKE 'identity_verified=true;%' AND c.finished_at BETWEEN GREATEST(0,p_now-p_check_age) AND p_now;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Verified identity required';END IF;
  SET v_ref=LAST_INSERT_ID();
 ELSEIF p_action='withdraw_subject' THEN
  UPDATE ub_police_investigation_subjects SET active_slot=NULL,withdrawn_at=GREATEST(created_at,p_now),withdrawn_by=p_actor,withdraw_reason=p_note WHERE id=p_ref AND investigation_id=p_case AND active_slot=1;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid subject correction';END IF;
 ELSEIF p_action='link' THEN
  IF (SELECT COUNT(*) FROM ub_police_investigation_links WHERE investigation_id=p_case)>=200 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Link limit';END IF;
  IF p_kind='check' THEN
   SELECT LEFT(CONCAT(action,' | ',reason,' | ',COALESCE(result_summary,'')),240) INTO v_summary FROM ub_police_checks WHERE id=p_ref AND org_id=p_org AND status='completed';
  ELSEIF p_kind='custody' THEN
   SELECT LEFT(CONCAT('Potvrđeno hapšenje | ',arrest_reason),240) INTO v_summary FROM ub_police_custody WHERE id=p_ref AND org_id=p_org AND arrest_state='completed';
  ELSEIF p_kind='sentence' THEN
   SELECT LEFT(CONCAT(offense_label,' | $',fine_amount,' | ',reason),240) INTO v_summary FROM ub_police_cases WHERE id=p_ref AND org_id=p_org;
  ELSEIF p_kind='warrant' THEN
   SELECT LEFT(CONCAT('Prioritet ',severity,' | ',status,' | ',reason),240) INTO v_summary FROM ub_police_warrants WHERE id=p_ref AND org_id=p_org;
  ELSEIF p_kind='dispatch' THEN
   SELECT LEFT(CONCAT(message,' | ',COALESCE(close_reason,'')),240) INTO v_summary FROM ub_police_dispatch WHERE id=p_ref AND assigned_org=p_org AND status='resolved';
  ELSEIF p_kind='traffic' THEN
   SELECT LEFT(CONCAT(action,' | ',plate,' | ',summary),240) INTO v_summary FROM ub_police_traffic_log WHERE id=p_ref AND org_id=p_org;
  ELSEIF p_kind='tow' THEN
   SELECT LEFT(CONCAT('Predato u depo | ',plate,' | ',reason),240) INTO v_summary FROM ub_police_tows WHERE id=p_ref AND org_id=p_org AND status='completed';
  END IF;
  IF v_summary IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Source unavailable or wrong organization';END IF;
  INSERT INTO ub_police_investigation_links(investigation_id,source_kind,source_id,summary,reason,linked_by,created_at)
  VALUES(p_case,p_kind,p_ref,v_summary,p_note,p_actor,p_now);
 ELSEIF p_action='evidence_attach' THEN
  IF v_e<>1 OR (SELECT COUNT(*) FROM ub_police_investigation_evidence WHERE investigation_id=p_case)>=200 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Evidence access or limit';END IF;
  INSERT INTO ub_police_investigation_evidence(investigation_id,evidence_id,kind,item_name,quantity,registered_by,created_at,last_by,updated_at,last_reason)
  SELECT p_case,e.id,e.kind,e.item_name,e.quantity,p_actor,p_now,p_actor,p_now,p_note
  FROM ub_police_evidence e JOIN ub_police_custody c ON c.id=e.custody_id
  WHERE e.id=p_ref AND e.status='completed' AND c.arrest_state='completed' AND c.org_id=p_org;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Evidence not confirmed';END IF;
 ELSEIF p_action='evidence_state' THEN
  IF v_e<>1 OR v_status='closed' OR p_kind NOT IN('secured','archived','disposal_recorded') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Evidence action denied';END IF;
  UPDATE ub_police_investigation_evidence SET status=p_kind,last_by=p_actor,updated_at=GREATEST(updated_at,p_now),last_reason=p_note
  WHERE evidence_id=p_ref AND investigation_id=p_case AND ((status='secured' AND p_kind='archived')
   OR (status='archived' AND p_kind='secured' AND v_status='open')
   OR (status='archived' AND p_kind='disposal_recorded' AND kind='item' AND v_m=1));
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid evidence transition';END IF;
 ELSEIF p_action='assign' THEN
  IF v_m<>1 OR v_status='closed' OR p_target IS NULL OR p_target=v_assignee OR p_name IS NULL OR CHAR_LENGTH(TRIM(p_name))<2 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Assignment denied';END IF;
  SELECT COUNT(*) INTO v_count FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no
  JOIN ub_org_duty_shifts d ON d.org_id=m.org_id AND d.citizenid=m.citizenid AND d.active_slot=1
  LEFT JOIN ub_org_ops h ON h.org_id=m.org_id
  WHERE m.org_id=p_org AND m.citizenid=p_target AND d.last_seen_at>=GREATEST(0,p_now-25) AND (COALESCE(h.investigate_mask,1020) & (1 << (m.rank_no-1)))<>0;
  IF v_count<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Assignee unavailable';END IF;
  UPDATE ub_police_investigations SET assigned_cid=p_target,assigned_name=p_name WHERE id=p_case;
 ELSEIF p_action='submit' THEN
  IF NOT EXISTS(SELECT 1 FROM ub_police_investigation_notes WHERE investigation_id=p_case) AND NOT EXISTS(SELECT 1 FROM ub_police_investigation_links WHERE investigation_id=p_case)
   AND NOT EXISTS(SELECT 1 FROM ub_police_investigation_evidence WHERE investigation_id=p_case) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Add investigation material before review';END IF;
  UPDATE ub_police_investigations SET status='review' WHERE id=p_case;
 ELSEIF p_action='close' THEN
  IF v_m<>1 OR v_status<>'review' OR p_kind NOT IN('resolved','insufficient','referred') OR EXISTS(SELECT 1 FROM ub_police_investigation_evidence WHERE investigation_id=p_case AND status='secured') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Review or evidence archive required';END IF;
  UPDATE ub_police_investigations SET status='closed',outcome=p_kind,closed_at=GREATEST(created_at,p_now),closed_by=p_actor,close_reason=p_note WHERE id=p_case;
 ELSEIF p_action='reopen' THEN
  IF v_m<>1 OR v_status NOT IN('review','closed') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Reopen denied';END IF;
  UPDATE ub_police_investigations SET status='open',outcome=NULL,closed_at=NULL,closed_by=NULL,close_reason=NULL WHERE id=p_case;
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown investigation action';
 END IF;
 UPDATE ub_police_investigations SET updated_at=GREATEST(updated_at,p_now),revision=revision+1 WHERE id=p_case AND revision=p_rev;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stale investigation';END IF;
 INSERT INTO ub_police_investigation_events(investigation_id,revision,actor_cid,action,reference_id,category,detail,created_at)
 VALUES(p_case,p_rev+1,p_actor,p_action,v_ref,NULLIF(p_kind,''),IF(p_action='assign',LEFT(CONCAT(p_name,' | ',p_note),240),p_note),p_now);
 COMMIT;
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
 IF p_feature IS NULL OR p_feature NOT IN('color','duty','radio','shared','gps','panic','notice','history','identify','documents','search','detain','transport','arrest','fine','sentence','record','warrant','dispatch','traffic','vehicle_search','radar','impound','investigate','case_manage','evidence') OR (p_feature='color' AND p_value>7) OR (p_feature IN('gps','panic','identify','documents','search','detain','transport','arrest','fine','sentence','record','warrant','dispatch','traffic','vehicle_search','radar','impound','investigate','case_manage','evidence') AND v_kind<>'police') OR (p_feature='shared' AND v_kind NOT IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid feature';END IF;
 SELECT COALESCE(SUM(1 << (rank_no-1)),0) INTO v_valid FROM ub_org_ranks WHERE org_id=p_org;
 IF p_feature<>'color' AND (p_value & v_valid)<>p_value THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown rank';END IF;
 INSERT IGNORE INTO ub_org_ops(org_id) VALUES(p_org);
 UPDATE ub_org_ops SET chat_color=IF(p_feature='color',p_value,chat_color),duty_mask=IF(p_feature='duty',p_value,duty_mask),
 radio_mask=IF(p_feature='radio',p_value,radio_mask),shared_mask=IF(p_feature='shared',p_value,shared_mask),gps_mask=IF(p_feature='gps',p_value,gps_mask),
 panic_mask=IF(p_feature='panic',p_value,panic_mask),notice_mask=IF(p_feature='notice',p_value,notice_mask),history_mask=IF(p_feature='history',p_value,history_mask),identify_mask=IF(p_feature='identify',p_value,identify_mask),documents_mask=IF(p_feature='documents',p_value,documents_mask),search_mask=IF(p_feature='search',p_value,search_mask),detain_mask=IF(p_feature='detain',p_value,detain_mask),transport_mask=IF(p_feature='transport',p_value,transport_mask),arrest_mask=IF(p_feature='arrest',p_value,arrest_mask),fine_mask=IF(p_feature='fine',p_value,fine_mask),sentence_mask=IF(p_feature='sentence',p_value,sentence_mask),record_mask=IF(p_feature='record',p_value,record_mask),warrant_mask=IF(p_feature='warrant',p_value,warrant_mask),dispatch_mask=IF(p_feature='dispatch',p_value,dispatch_mask),traffic_mask=IF(p_feature='traffic',p_value,traffic_mask),vehicle_search_mask=IF(p_feature='vehicle_search',p_value,vehicle_search_mask),radar_mask=IF(p_feature='radar',p_value,radar_mask),impound_mask=IF(p_feature='impound',p_value,impound_mask),investigate_mask=IF(p_feature='investigate',p_value,investigate_mask),case_manage_mask=IF(p_feature='case_manage',p_value,case_manage_mask),evidence_mask=IF(p_feature='evidence',p_value,evidence_mask) WHERE org_id=p_org;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'ops_config',CONCAT(p_feature,': ',p_value));
 COMMIT;
END//
DELIMITER ;
