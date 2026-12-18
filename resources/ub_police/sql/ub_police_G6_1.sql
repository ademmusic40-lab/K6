-- G6.1: police action ACL and auditable read-only encounters. Apply after G5.
ALTER TABLE ub_org_ops ADD COLUMN identify_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN documents_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN search_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD CONSTRAINT ub_org_police_acl_rule CHECK(identify_mask<=1023 AND documents_mask<=1023 AND search_mask<=1023);
CREATE TABLE ub_police_checks (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 org_id INT UNSIGNED NOT NULL,officer_cid VARCHAR(50) NOT NULL,subject_cid VARCHAR(50) NOT NULL,officer_rank TINYINT UNSIGNED NOT NULL,
 action ENUM('identify','documents','search') NOT NULL,reason VARCHAR(120) NOT NULL,
 started_at BIGINT UNSIGNED NOT NULL,finished_at BIGINT UNSIGNED NULL,
 status ENUM('pending','completed','cancelled') NOT NULL DEFAULT 'pending',
 active_slot TINYINT NULL DEFAULT 1,result_summary VARCHAR(240) NULL,
 UNIQUE KEY ub_police_officer_active(officer_cid,active_slot),UNIQUE KEY ub_police_subject_active(subject_cid,active_slot),
 INDEX ub_police_subject_history(subject_cid,id),INDEX ub_police_org_history(org_id,id),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_police_check_rule CHECK(officer_rank BETWEEN 1 AND 10 AND officer_cid<>subject_cid
 AND ((status='pending' AND active_slot IS NOT NULL AND active_slot=1 AND finished_at IS NULL AND result_summary IS NULL)
 OR (status IN('completed','cancelled') AND active_slot IS NULL AND finished_at IS NOT NULL AND finished_at>=started_at AND result_summary IS NOT NULL)))
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_org_police_acl_rank_cleanup AFTER DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 UPDATE ub_org_ops SET identify_mask=identify_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 documents_mask=documents_mask & (1023 ^ (1 << (OLD.rank_no-1))),search_mask=search_mask & (1023 ^ (1 << (OLD.rank_no-1))) WHERE org_id=OLD.org_id;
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
 IF p_feature IS NULL OR p_feature NOT IN('color','duty','radio','shared','gps','panic','notice','history','identify','documents','search') OR (p_feature='color' AND p_value>7) OR (p_feature IN('gps','panic','identify','documents','search') AND v_kind<>'police') OR (p_feature='shared' AND v_kind NOT IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid feature';END IF;
 SELECT COALESCE(SUM(1 << (rank_no-1)),0) INTO v_valid FROM ub_org_ranks WHERE org_id=p_org;
 IF p_feature<>'color' AND (p_value & v_valid)<>p_value THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown rank';END IF;
 INSERT IGNORE INTO ub_org_ops(org_id) VALUES(p_org);
 UPDATE ub_org_ops SET chat_color=IF(p_feature='color',p_value,chat_color),duty_mask=IF(p_feature='duty',p_value,duty_mask),
 radio_mask=IF(p_feature='radio',p_value,radio_mask),shared_mask=IF(p_feature='shared',p_value,shared_mask),gps_mask=IF(p_feature='gps',p_value,gps_mask),
 panic_mask=IF(p_feature='panic',p_value,panic_mask),notice_mask=IF(p_feature='notice',p_value,notice_mask),history_mask=IF(p_feature='history',p_value,history_mask),identify_mask=IF(p_feature='identify',p_value,identify_mask),documents_mask=IF(p_feature='documents',p_value,documents_mask),search_mask=IF(p_feature='search',p_value,search_mask) WHERE org_id=p_org;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'ops_config',CONCAT(p_feature,': ',p_value));
 COMMIT;
END//
DELIMITER ;
