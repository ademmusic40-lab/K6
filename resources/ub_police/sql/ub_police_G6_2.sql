-- G6.2 custody and evidence journal. No external mutation replay.
ALTER TABLE ub_org_ops ADD COLUMN detain_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN transport_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN arrest_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD CONSTRAINT ub_org_custody_acl_rule CHECK(detain_mask<=1023 AND transport_mask<=1023 AND arrest_mask<=1023);
CREATE TABLE ub_police_custody (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 org_id INT UNSIGNED NOT NULL, officer_cid VARCHAR(50) NOT NULL, subject_cid VARCHAR(50) NOT NULL,
 officer_rank TINYINT UNSIGNED NOT NULL, reason VARCHAR(120) NOT NULL,
 started_at BIGINT UNSIGNED NOT NULL, active_slot TINYINT NULL DEFAULT 1,
 arrested_at BIGINT UNSIGNED NULL, arrest_reason VARCHAR(120) NULL,
 arrest_state ENUM('none','pending','completed','review') NOT NULL DEFAULT 'none',
 released_at BIGINT UNSIGNED NULL, release_reason VARCHAR(100) NULL,
 reviewed_at BIGINT UNSIGNED NULL, review_note VARCHAR(120) NULL,
 UNIQUE KEY ub_custody_subject_active(subject_cid,active_slot),
 UNIQUE KEY ub_custody_officer_active(officer_cid,active_slot),
 INDEX ub_custody_org_history(org_id,id),INDEX ub_custody_subject_history(subject_cid,id),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_custody_state_rule CHECK(officer_cid<>subject_cid AND officer_rank BETWEEN 1 AND 10
 AND ((active_slot IS NOT NULL AND active_slot=1 AND released_at IS NULL AND release_reason IS NULL)
 OR (active_slot IS NULL AND released_at IS NOT NULL AND release_reason IS NOT NULL AND released_at>=started_at))
 AND ((reviewed_at IS NULL AND review_note IS NULL) OR (arrest_state='review' AND active_slot IS NULL AND reviewed_at IS NOT NULL AND review_note IS NOT NULL AND reviewed_at>=released_at))
 AND ((arrest_state='none' AND arrested_at IS NULL AND arrest_reason IS NULL)
 OR (arrest_state<>'none' AND arrested_at IS NOT NULL AND arrested_at>=started_at AND arrest_reason IS NOT NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_police_evidence (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 custody_id BIGINT UNSIGNED NOT NULL, evidence_key VARCHAR(40) NOT NULL,
 kind ENUM('cash','item') NOT NULL, item_name VARCHAR(80) NOT NULL,
 quantity BIGINT UNSIGNED NOT NULL, before_count BIGINT UNSIGNED NOT NULL,
 item_slot INT UNSIGNED NULL, item_metadata LONGTEXT NULL,
 status ENUM('pending','completed','rejected','review') NOT NULL DEFAULT 'pending',
 created_at BIGINT UNSIGNED NOT NULL, finished_at BIGINT UNSIGNED NULL,
 UNIQUE KEY ub_evidence_once(custody_id,evidence_key),
 FOREIGN KEY(custody_id) REFERENCES ub_police_custody(id),
 CONSTRAINT ub_evidence_state_rule CHECK(quantity>0 AND before_count>=quantity
 AND ((kind='cash' AND item_slot IS NULL AND item_metadata IS NULL AND item_name='cash') OR (kind='item' AND item_slot IS NOT NULL AND item_slot>0))
 AND ((status='pending' AND finished_at IS NULL) OR (status<>'pending' AND finished_at IS NOT NULL AND finished_at>=created_at)))
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_org_custody_acl_rank_cleanup AFTER DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 UPDATE ub_org_ops SET detain_mask=detain_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 transport_mask=transport_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 arrest_mask=arrest_mask & (1023 ^ (1 << (OLD.rank_no-1))) WHERE org_id=OLD.org_id;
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
 IF p_feature IS NULL OR p_feature NOT IN('color','duty','radio','shared','gps','panic','notice','history','identify','documents','search','detain','transport','arrest') OR (p_feature='color' AND p_value>7) OR (p_feature IN('gps','panic','identify','documents','search','detain','transport','arrest') AND v_kind<>'police') OR (p_feature='shared' AND v_kind NOT IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid feature';END IF;
 SELECT COALESCE(SUM(1 << (rank_no-1)),0) INTO v_valid FROM ub_org_ranks WHERE org_id=p_org;
 IF p_feature<>'color' AND (p_value & v_valid)<>p_value THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown rank';END IF;
 INSERT IGNORE INTO ub_org_ops(org_id) VALUES(p_org);
 UPDATE ub_org_ops SET chat_color=IF(p_feature='color',p_value,chat_color),duty_mask=IF(p_feature='duty',p_value,duty_mask),
 radio_mask=IF(p_feature='radio',p_value,radio_mask),shared_mask=IF(p_feature='shared',p_value,shared_mask),gps_mask=IF(p_feature='gps',p_value,gps_mask),
 panic_mask=IF(p_feature='panic',p_value,panic_mask),notice_mask=IF(p_feature='notice',p_value,notice_mask),history_mask=IF(p_feature='history',p_value,history_mask),identify_mask=IF(p_feature='identify',p_value,identify_mask),documents_mask=IF(p_feature='documents',p_value,documents_mask),search_mask=IF(p_feature='search',p_value,search_mask),detain_mask=IF(p_feature='detain',p_value,detain_mask),transport_mask=IF(p_feature='transport',p_value,transport_mask),arrest_mask=IF(p_feature='arrest',p_value,arrest_mask) WHERE org_id=p_org;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'ops_config',CONCAT(p_feature,': ',p_value));
 COMMIT;
END//
DELIMITER ;
