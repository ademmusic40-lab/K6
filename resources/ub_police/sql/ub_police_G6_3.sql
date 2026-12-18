-- G6.3: one durable case per check or arrested custody; online-only prison time.
ALTER TABLE ub_org_ops ADD COLUMN fine_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN sentence_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN record_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD CONSTRAINT ub_org_sentence_acl_rule CHECK(fine_mask<=1023 AND sentence_mask<=1023 AND record_mask<=1023);
CREATE TABLE ub_police_cases (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 org_id INT UNSIGNED NOT NULL, officer_cid VARCHAR(50) NOT NULL, subject_cid VARCHAR(50) NOT NULL,
 officer_rank TINYINT UNSIGNED NOT NULL, kind ENUM('fine','criminal') NOT NULL,
 offense_code VARCHAR(40) NOT NULL,offense_label VARCHAR(100) NOT NULL, reason VARCHAR(120) NOT NULL,
 check_id BIGINT UNSIGNED NULL,custody_id BIGINT UNSIGNED NULL,created_at BIGINT UNSIGNED NOT NULL,
 fine_amount INT UNSIGNED NOT NULL DEFAULT 0,
 fine_state ENUM('none','unpaid','debiting','debited','paid','review') NOT NULL DEFAULT 'none',
 paid_at BIGINT UNSIGNED NULL,fine_review_at BIGINT UNSIGNED NULL,fine_review_note VARCHAR(120) NULL,
 license_category VARCHAR(12) NULL,points_code VARCHAR(40) NULL,
 points_state ENUM('none','pending','posted','review') NOT NULL DEFAULT 'none',
 jail_total INT UNSIGNED NOT NULL DEFAULT 0,jail_remaining INT UNSIGNED NOT NULL DEFAULT 0,
 jail_active TINYINT NULL,jail_ended_at BIGINT UNSIGNED NULL,jail_end_reason VARCHAR(120) NULL,jail_exit_at BIGINT UNSIGNED NULL,
 UNIQUE KEY ub_police_case_check(check_id),UNIQUE KEY ub_police_case_custody(custody_id),
 UNIQUE KEY ub_police_case_active(subject_cid,jail_active),INDEX ub_police_case_subject(subject_cid,id),
 INDEX ub_police_case_release(jail_active,jail_exit_at),INDEX ub_police_case_fine(fine_state,id),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),FOREIGN KEY(check_id) REFERENCES ub_police_checks(id),FOREIGN KEY(custody_id) REFERENCES ub_police_custody(id),
 CONSTRAINT ub_police_case_rule CHECK(officer_cid<>subject_cid AND officer_rank BETWEEN 1 AND 10 AND fine_amount<=100000 AND jail_total<=7200 AND jail_remaining<=jail_total
 AND ((fine_amount=0 AND fine_state='none' AND paid_at IS NULL) OR (fine_amount>0 AND fine_state IN('unpaid','debiting','debited','review') AND paid_at IS NULL) OR (fine_amount>0 AND fine_state='paid' AND paid_at IS NOT NULL AND paid_at>=created_at))
 AND ((points_state='none' AND license_category IS NULL AND points_code IS NULL) OR (points_state<>'none' AND license_category IS NOT NULL AND points_code IS NOT NULL AND kind='fine'))
 AND ((fine_review_at IS NULL AND fine_review_note IS NULL) OR (fine_review_at IS NOT NULL AND fine_review_note IS NOT NULL))
 AND ((kind='fine' AND check_id IS NOT NULL AND custody_id IS NULL AND jail_total=0 AND jail_remaining=0 AND jail_active IS NULL AND jail_ended_at IS NULL AND jail_end_reason IS NULL AND jail_exit_at IS NULL AND fine_amount>0)
 OR (kind='criminal' AND custody_id IS NOT NULL AND check_id IS NULL AND jail_total>0 AND ((jail_active IS NOT NULL AND jail_active=1 AND jail_remaining>0 AND jail_ended_at IS NULL AND jail_end_reason IS NULL AND jail_exit_at IS NULL)
 OR (jail_active IS NULL AND jail_remaining=0 AND jail_ended_at IS NOT NULL AND jail_ended_at>=created_at AND jail_end_reason IS NOT NULL AND (jail_exit_at IS NULL OR jail_exit_at>=jail_ended_at))))))
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_org_sentence_acl_rank_cleanup AFTER DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 UPDATE ub_org_ops SET fine_mask=fine_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 sentence_mask=sentence_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 record_mask=record_mask & (1023 ^ (1 << (OLD.rank_no-1))) WHERE org_id=OLD.org_id;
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
 IF p_feature IS NULL OR p_feature NOT IN('color','duty','radio','shared','gps','panic','notice','history','identify','documents','search','detain','transport','arrest','fine','sentence','record') OR (p_feature='color' AND p_value>7) OR (p_feature IN('gps','panic','identify','documents','search','detain','transport','arrest','fine','sentence','record') AND v_kind<>'police') OR (p_feature='shared' AND v_kind NOT IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid feature';END IF;
 SELECT COALESCE(SUM(1 << (rank_no-1)),0) INTO v_valid FROM ub_org_ranks WHERE org_id=p_org;
 IF p_feature<>'color' AND (p_value & v_valid)<>p_value THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown rank';END IF;
 INSERT IGNORE INTO ub_org_ops(org_id) VALUES(p_org);
 UPDATE ub_org_ops SET chat_color=IF(p_feature='color',p_value,chat_color),duty_mask=IF(p_feature='duty',p_value,duty_mask),
 radio_mask=IF(p_feature='radio',p_value,radio_mask),shared_mask=IF(p_feature='shared',p_value,shared_mask),gps_mask=IF(p_feature='gps',p_value,gps_mask),
 panic_mask=IF(p_feature='panic',p_value,panic_mask),notice_mask=IF(p_feature='notice',p_value,notice_mask),history_mask=IF(p_feature='history',p_value,history_mask),identify_mask=IF(p_feature='identify',p_value,identify_mask),documents_mask=IF(p_feature='documents',p_value,documents_mask),search_mask=IF(p_feature='search',p_value,search_mask),detain_mask=IF(p_feature='detain',p_value,detain_mask),transport_mask=IF(p_feature='transport',p_value,transport_mask),arrest_mask=IF(p_feature='arrest',p_value,arrest_mask),fine_mask=IF(p_feature='fine',p_value,fine_mask),sentence_mask=IF(p_feature='sentence',p_value,sentence_mask),record_mask=IF(p_feature='record',p_value,record_mask) WHERE org_id=p_org;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'ops_config',CONCAT(p_feature,': ',p_value));
 COMMIT;
END//

-- State credit and paid state are one transaction. A Qbox debit must already be confirmed.
CREATE PROCEDURE ub_police_fine_settle(IN p_case BIGINT UNSIGNED,IN p_now BIGINT UNSIGNED)
proc: BEGIN
 DECLARE v_amount BIGINT DEFAULT NULL; DECLARE v_state VARCHAR(20); DECLARE v_budget BIGINT DEFAULT NULL; DECLARE v_ref VARCHAR(120);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT balance INTO v_budget FROM ub_state_budget WHERE id=1 FOR UPDATE;
 SELECT fine_amount,fine_state INTO v_amount,v_state FROM ub_police_cases WHERE id=p_case FOR UPDATE;
 IF v_state='paid' THEN COMMIT;LEAVE proc;END IF;
 IF v_budget IS NULL OR v_amount IS NULL OR v_amount<=0 OR v_state<>'debited' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fine debit not confirmed';END IF;
 SET v_ref=CONCAT('ub_police:fine:',p_case);
 INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(v_ref,'fine',v_amount,0,'ub_police');
 UPDATE ub_state_budget SET balance=balance+v_amount WHERE id=1;
 UPDATE ub_police_cases SET fine_state='paid',paid_at=GREATEST(created_at,p_now) WHERE id=p_case;
 COMMIT;
END//
DELIMITER ;
