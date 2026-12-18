-- I: judicial review, appointed staff, bail escrow, probation and prison service.
ALTER TABLE ub_police_cases ADD COLUMN court_state ENUM('police','pending','upheld','reduced','dismissed','conditional') NOT NULL DEFAULT 'police',
 ADD COLUMN jail_generation INT UNSIGNED NOT NULL DEFAULT 0,
 ADD COLUMN prison_work_credit INT UNSIGNED NOT NULL DEFAULT 0;
ALTER TABLE ub_police_cases DROP CONSTRAINT ub_police_case_rule;
ALTER TABLE ub_police_cases ADD CONSTRAINT ub_police_case_rule CHECK(officer_cid<>subject_cid AND officer_rank BETWEEN 1 AND 10 AND fine_amount<=100000 AND jail_total<=7200 AND jail_remaining<=jail_total
 AND ((fine_amount=0 AND fine_state='none' AND paid_at IS NULL) OR (fine_amount>0 AND fine_state IN('unpaid','debiting','debited','review') AND paid_at IS NULL) OR (fine_amount>0 AND fine_state='paid' AND paid_at IS NOT NULL AND paid_at>=created_at))
 AND ((points_state='none' AND license_category IS NULL AND points_code IS NULL) OR (points_state<>'none' AND license_category IS NOT NULL AND points_code IS NOT NULL AND kind='fine'))
 AND ((fine_review_at IS NULL AND fine_review_note IS NULL) OR (fine_review_at IS NOT NULL AND fine_review_note IS NOT NULL))
 AND ((kind='fine' AND check_id IS NOT NULL AND custody_id IS NULL AND jail_total=0 AND jail_remaining=0 AND jail_active IS NULL AND jail_ended_at IS NULL AND jail_end_reason IS NULL AND jail_exit_at IS NULL AND (fine_amount>0 OR (fine_amount=0 AND court_state IN('reduced','dismissed'))))
 OR (kind='criminal' AND custody_id IS NOT NULL AND check_id IS NULL AND jail_total>0 AND ((jail_active IS NOT NULL AND jail_active=1 AND jail_remaining>0 AND jail_ended_at IS NULL AND jail_end_reason IS NULL AND jail_exit_at IS NULL)
 OR (jail_active IS NULL AND jail_remaining=0 AND jail_ended_at IS NOT NULL AND jail_ended_at>=created_at AND jail_end_reason IS NOT NULL AND (jail_exit_at IS NULL OR jail_exit_at>=jail_ended_at))))));
CREATE TABLE ub_court_staff (
 citizenid VARCHAR(50) PRIMARY KEY,org_id INT UNSIGNED NOT NULL,role ENUM('judge','lawyer') NOT NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 1,appointed_by VARCHAR(50) NOT NULL,updated_at BIGINT UNSIGNED NOT NULL,
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_court_staff_rule CHECK(enabled IN(0,1))
) ENGINE=InnoDB;
CREATE TABLE ub_court_reviews (
 case_id BIGINT UNSIGNED PRIMARY KEY,subject_cid VARCHAR(50) NOT NULL,requested_by VARCHAR(50) NOT NULL,
 appeal_reason VARCHAR(240) NOT NULL,requested_at BIGINT UNSIGNED NOT NULL,
 judge_cid VARCHAR(50) NULL,lawyer_requested VARCHAR(50) NULL,lawyer_cid VARCHAR(50) NULL,
 status ENUM('open','hearing','final') NOT NULL DEFAULT 'open',revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 hearing_at BIGINT UNSIGNED NULL,attended_at BIGINT UNSIGNED NULL,missed_online INT UNSIGNED NOT NULL DEFAULT 0,
 decision ENUM('upheld','reduced','dismissed','conditional','defaulted','withdrawn') NULL,decision_reason VARCHAR(240) NULL,decided_at BIGINT UNSIGNED NULL,
 original_fine INT UNSIGNED NOT NULL,original_jail INT UNSIGNED NOT NULL,
 bond_amount INT UNSIGNED NOT NULL DEFAULT 0,
 bond_state ENUM('none','offered','debiting','debited','held','refundable','refunding','refunded','forfeited','review_debit','review_refund') NOT NULL DEFAULT 'none',
 bond_suspended INT UNSIGNED NOT NULL DEFAULT 0,bond_before BIGINT NULL,
 INDEX ub_court_subject(subject_cid,status),INDEX ub_court_queue(status,judge_cid),
 FOREIGN KEY(case_id) REFERENCES ub_police_cases(id),
 CONSTRAINT ub_court_review_rule CHECK(revision>=1 AND missed_online<=180 AND bond_suspended<=7200 AND bond_amount<=1500
 AND ((bond_state='none' AND bond_amount=0) OR (bond_state<>'none' AND bond_amount>=200))
 AND ((status='final' AND decision IS NOT NULL AND decision_reason IS NOT NULL AND decided_at IS NOT NULL) OR (status<>'final' AND decision IS NULL AND decision_reason IS NULL AND decided_at IS NULL))
 AND (attended_at IS NULL OR hearing_at IS NOT NULL))
) ENGINE=InnoDB;
CREATE TABLE ub_court_notes (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,case_id BIGINT UNSIGNED NOT NULL,author_cid VARCHAR(50) NOT NULL,
 role ENUM('subject','judge','lawyer','officer','admin') NOT NULL,body VARCHAR(240) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_court_notes_case(case_id,id),FOREIGN KEY(case_id) REFERENCES ub_court_reviews(case_id)
) ENGINE=InnoDB;
CREATE TABLE ub_court_probation (
 case_id BIGINT UNSIGNED PRIMARY KEY,subject_cid VARCHAR(50) NOT NULL,suspended_seconds INT UNSIGNED NOT NULL,
 start_hour BIGINT UNSIGNED NOT NULL,created_at BIGINT UNSIGNED NOT NULL,required_paydays TINYINT UNSIGNED NOT NULL DEFAULT 3,
 status ENUM('active','review','completed','revoked','waived') NOT NULL DEFAULT 'active',active_slot TINYINT NULL DEFAULT 1,
 updated_at BIGINT UNSIGNED NOT NULL,decision_actor VARCHAR(50) NULL,decision_note VARCHAR(240) NULL,
 UNIQUE KEY ub_court_probation_active(subject_cid,active_slot),
 FOREIGN KEY(case_id) REFERENCES ub_police_cases(id),
 CONSTRAINT ub_court_probation_rule CHECK(suspended_seconds BETWEEN 1 AND 7200 AND required_paydays=3 AND ((status IN('active','review') AND active_slot IS NOT NULL AND active_slot=1) OR (status IN('completed','revoked','waived') AND active_slot IS NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_prison_work_receipts (
 request_key VARCHAR(36) PRIMARY KEY,case_id BIGINT UNSIGNED NOT NULL,subject_cid VARCHAR(50) NOT NULL,
 work_kind VARCHAR(20) NOT NULL,reduction INT UNSIGNED NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 FOREIGN KEY(case_id) REFERENCES ub_police_cases(id),
 CONSTRAINT ub_prison_work_rule CHECK(reduction BETWEEN 1 AND 15)
) ENGINE=InnoDB;

DELIMITER //
-- Actor is a real subject or a currently appointed, on-duty justice judge. Head admin is not a judge by default.
CREATE PROCEDURE ub_court_open(IN p_case BIGINT UNSIGNED,IN p_actor VARCHAR(50),IN p_reason VARCHAR(240),IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_subject VARCHAR(50) DEFAULT NULL;DECLARE v_officer VARCHAR(50);DECLARE v_state VARCHAR(20);DECLARE v_fine_state VARCHAR(20);DECLARE v_fine INT;DECLARE v_jail INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT subject_cid,officer_cid,court_state,fine_state,fine_amount,jail_total INTO v_subject,v_officer,v_state,v_fine_state,v_fine,v_jail FROM ub_police_cases WHERE id=p_case FOR UPDATE;
 IF v_subject IS NULL OR v_state<>'police' OR v_fine_state NOT IN('none','unpaid') OR p_actor IS NULL OR p_reason IS NULL OR CHAR_LENGTH(p_reason)<5 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unavailable case';END IF;
 IF p_actor<>v_subject AND (p_actor=v_officer OR NOT EXISTS(SELECT 1 FROM ub_court_staff t JOIN ub_org_members m ON m.citizenid=t.citizenid AND m.org_id=t.org_id JOIN ub_organizations o ON o.id=t.org_id JOIN ub_org_duty_shifts s ON s.org_id=o.id AND s.citizenid=m.citizenid AND s.active_slot=1 WHERE t.citizenid=p_actor AND t.role='judge' AND t.enabled=1 AND o.kind='justice' AND o.enabled=1 AND s.last_seen_at>=p_now-120)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Not a party';END IF;
 INSERT INTO ub_court_reviews(case_id,subject_cid,requested_by,appeal_reason,requested_at,original_fine,original_jail) VALUES(p_case,v_subject,p_actor,p_reason,p_now,v_fine,v_jail);
 UPDATE ub_police_cases SET court_state='pending' WHERE id=p_case;
 COMMIT;
END//
-- Subject may withdraw an unpaid appeal if no deposit is in flight or held.
CREATE PROCEDURE ub_court_withdraw(IN p_case BIGINT UNSIGNED,IN p_actor VARCHAR(50),IN p_revision BIGINT UNSIGNED,IN p_reason VARCHAR(240),IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_state VARCHAR(20) DEFAULT NULL;DECLARE v_bond VARCHAR(20);DECLARE v_status VARCHAR(20);DECLARE v_rev BIGINT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT court_state INTO v_state FROM ub_police_cases WHERE id=p_case AND subject_cid=p_actor FOR UPDATE;
 SELECT status,bond_state,revision INTO v_status,v_bond,v_rev FROM ub_court_reviews WHERE case_id=p_case AND subject_cid=p_actor FOR UPDATE;
 IF v_state IS NULL OR v_state<>'pending' OR v_status='final' OR v_rev<>p_revision OR v_bond NOT IN('none','offered','refunded') OR p_reason IS NULL OR CHAR_LENGTH(p_reason)<5 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cannot withdraw';END IF;
 UPDATE ub_police_cases SET court_state='police' WHERE id=p_case;
 UPDATE ub_court_reviews SET status='final',decision='withdrawn',decision_reason=p_reason,decided_at=p_now,revision=revision+1,bond_amount=IF(v_bond='offered',0,bond_amount),bond_state=IF(v_bond='offered','none',bond_state) WHERE case_id=p_case;
 COMMIT;
END//
-- Bail debit is confirmed by the wallet journal first. Release and escrow status are one SQL commit.
CREATE PROCEDURE ub_court_bond_settle(IN p_case BIGINT UNSIGNED,IN p_cid VARCHAR(50),IN p_now BIGINT UNSIGNED)
proc: BEGIN
 DECLARE v_state VARCHAR(20) DEFAULT NULL;DECLARE v_bond VARCHAR(20);DECLARE v_active INT;DECLARE v_remaining INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT court_state,jail_active,jail_remaining INTO v_state,v_active,v_remaining FROM ub_police_cases WHERE id=p_case AND subject_cid=p_cid FOR UPDATE;
 SELECT bond_state INTO v_bond FROM ub_court_reviews WHERE case_id=p_case AND subject_cid=p_cid FOR UPDATE;
 IF v_bond IN('held','refundable','refunded','forfeited') THEN COMMIT;LEAVE proc;END IF;
 IF v_state IS NULL OR v_state<>'pending' OR v_bond IS NULL OR v_bond<>'debited' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No confirmed deposit';END IF;
 IF v_active=1 AND v_remaining>0 THEN
  UPDATE ub_police_cases SET jail_remaining=0,jail_active=NULL,jail_ended_at=GREATEST(created_at,p_now),jail_end_reason='court bail',jail_exit_at=NULL WHERE id=p_case;
  UPDATE ub_court_reviews SET bond_state='held',bond_suspended=v_remaining,revision=revision+1 WHERE case_id=p_case;
 ELSE
  UPDATE ub_court_reviews SET bond_state='refundable',revision=revision+1 WHERE case_id=p_case;
 END IF;
 COMMIT;
END//
CREATE PROCEDURE ub_court_decide(IN p_case BIGINT UNSIGNED,IN p_actor VARCHAR(50),IN p_revision BIGINT UNSIGNED,IN p_kind VARCHAR(20),IN p_percent INT,IN p_reason VARCHAR(240),IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_cid VARCHAR(50) DEFAULT NULL;DECLARE v_officer VARCHAR(50);DECLARE v_state VARCHAR(20);DECLARE v_fine_state VARCHAR(20);DECLARE v_points VARCHAR(10);DECLARE v_kind VARCHAR(10);DECLARE v_fine INT;DECLARE v_remaining INT;DECLARE v_active INT;
 DECLARE v_judge VARCHAR(50);DECLARE v_lawyer VARCHAR(50);DECLARE v_status VARCHAR(20);DECLARE v_rev BIGINT;DECLARE v_attended BIGINT;DECLARE v_missed INT;DECLARE v_bond VARCHAR(20);DECLARE v_amount INT;DECLARE v_susp INT;DECLARE v_out VARCHAR(20);DECLARE v_budget BIGINT;
 DECLARE v_newfine INT;DECLARE v_newjail INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT balance INTO v_budget FROM ub_state_budget WHERE id=1 FOR UPDATE;
 SELECT subject_cid,officer_cid,court_state,fine_state,points_state,kind,fine_amount,jail_remaining,jail_active INTO v_cid,v_officer,v_state,v_fine_state,v_points,v_kind,v_fine,v_remaining,v_active FROM ub_police_cases WHERE id=p_case FOR UPDATE;
 SELECT judge_cid,lawyer_cid,status,revision,attended_at,missed_online,bond_state,bond_amount,bond_suspended INTO v_judge,v_lawyer,v_status,v_rev,v_attended,v_missed,v_bond,v_amount,v_susp FROM ub_court_reviews WHERE case_id=p_case FOR UPDATE;
 IF v_cid IS NULL OR v_state<>'pending' OR v_fine_state NOT IN('none','unpaid') OR v_status<>'hearing' OR v_rev<>p_revision OR p_actor IS NULL OR v_judge IS NULL OR p_actor<>v_judge OR p_actor IN(v_cid,v_officer) OR p_actor<=>v_lawyer OR p_kind IS NULL OR p_kind NOT IN('upheld','reduced','dismissed','conditional','defaulted') OR p_reason IS NULL OR CHAR_LENGTH(p_reason)<5 OR v_bond IN('debiting','debited','refunding','review_debit','review_refund') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid review';END IF;
 IF NOT EXISTS(SELECT 1 FROM ub_court_staff t JOIN ub_org_members m ON m.citizenid=t.citizenid AND m.org_id=t.org_id JOIN ub_organizations o ON o.id=t.org_id JOIN ub_org_duty_shifts s ON s.org_id=o.id AND s.citizenid=m.citizenid AND s.active_slot=1 WHERE t.citizenid=p_actor AND t.role='judge' AND t.enabled=1 AND o.kind='justice' AND o.enabled=1 AND s.last_seen_at>=p_now-120) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Not appointed';END IF;
 IF p_kind='defaulted' THEN
  IF v_bond<>'held' OR v_attended IS NOT NULL OR v_missed<180 OR v_budget IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No verified missed hearing';END IF;
  INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(CONCAT('ub_police:bond:',p_case),'court_bond',v_amount,0,'ub_police');
  UPDATE ub_state_budget SET balance=balance+v_amount WHERE id=1;
 ELSEIF v_attended IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Defendant has not attended';END IF;
 SET v_newfine=v_fine;SET v_newjail=IF(v_active=1,v_remaining,IF(v_bond='held',v_susp,0));SET v_out=IF(p_kind='defaulted','upheld',p_kind);
 IF p_kind='reduced' THEN
  IF p_percent IS NULL OR p_percent NOT IN(25,50,75) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid reduction';END IF;
  SET v_newfine=FLOOR(v_fine*(100-p_percent)/100);SET v_newjail=FLOOR(v_newjail*(100-p_percent)/100);
 ELSEIF p_kind='dismissed' THEN
  IF v_points<>'none' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='License points require separate review';END IF;
  SET v_newfine=0;SET v_newjail=0;
 ELSEIF p_kind='conditional' THEN
  IF v_kind<>'criminal' OR v_newjail<=0 OR EXISTS(SELECT 1 FROM ub_court_probation WHERE subject_cid=v_cid AND active_slot=1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No eligible active sentence';END IF;
  INSERT INTO ub_court_probation(case_id,subject_cid,suspended_seconds,start_hour,created_at,updated_at) VALUES(p_case,v_cid,v_newjail,FLOOR(p_now/3600),p_now,p_now);
  SET v_newjail=0;
 END IF;
 UPDATE ub_police_cases SET court_state=v_out,fine_amount=v_newfine,fine_state=IF(v_newfine=0,'none',v_fine_state) WHERE id=p_case;
 IF v_active=1 AND v_newjail=0 THEN
  UPDATE ub_police_cases SET jail_remaining=0,jail_active=NULL,jail_ended_at=GREATEST(created_at,p_now),jail_end_reason=CONCAT('court ',p_kind),jail_exit_at=NULL WHERE id=p_case;
 ELSEIF v_active=1 THEN UPDATE ub_police_cases SET jail_remaining=v_newjail WHERE id=p_case;
 ELSEIF v_newjail>0 THEN
  IF EXISTS(SELECT 1 FROM ub_police_cases WHERE subject_cid=v_cid AND (jail_active=1 OR (jail_total>0 AND jail_ended_at IS NOT NULL AND jail_exit_at IS NULL))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Await previous prison exit';END IF;
  UPDATE ub_police_cases SET jail_remaining=v_newjail,jail_active=1,jail_ended_at=NULL,jail_end_reason=NULL,jail_exit_at=NULL,jail_generation=jail_generation+1 WHERE id=p_case;
 END IF;
 UPDATE ub_court_reviews SET status='final',decision=p_kind,decision_reason=p_reason,decided_at=p_now,revision=revision+1,
 bond_state=CASE WHEN p_kind='defaulted' THEN 'forfeited' WHEN bond_state='held' THEN 'refundable' WHEN bond_state='offered' THEN 'none' ELSE bond_state END,
 bond_amount=IF(v_bond='offered',0,bond_amount) WHERE case_id=p_case;
 COMMIT;
END//
-- Probation is only three actual completed later payday hours. New criminal records require judicial review, not automatic imprisonment.
CREATE PROCEDURE ub_court_probation_update(IN p_case BIGINT UNSIGNED,IN p_actor VARCHAR(50),IN p_action VARCHAR(12),IN p_note VARCHAR(240),IN p_now BIGINT UNSIGNED)
proc: BEGIN
 DECLARE v_cid VARCHAR(50) DEFAULT NULL;DECLARE v_started BIGINT;DECLARE v_hour BIGINT;DECLARE v_secs INT;DECLARE v_status VARCHAR(20);DECLARE v_count INT;DECLARE v_new INT;DECLARE v_active INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT subject_cid,jail_active INTO v_cid,v_active FROM ub_police_cases WHERE id=p_case FOR UPDATE;
 SELECT created_at,start_hour,suspended_seconds,status INTO v_started,v_hour,v_secs,v_status FROM ub_court_probation WHERE case_id=p_case FOR UPDATE;
 IF v_cid IS NULL OR v_status IS NULL OR v_status NOT IN('active','review') THEN COMMIT;LEAVE proc;END IF;
 SELECT COUNT(*) INTO v_new FROM ub_police_cases WHERE subject_cid=v_cid AND kind='criminal' AND id<>p_case AND created_at>v_started AND court_state<>'dismissed';
 SELECT COUNT(*) INTO v_count FROM ub_payday_runs WHERE citizenid=v_cid AND status='completed' AND hour_id>v_hour;
 IF p_action='refresh' THEN
  UPDATE ub_court_probation SET status=CASE WHEN v_new>0 THEN 'review' WHEN v_count>=3 THEN 'completed' ELSE 'active' END,active_slot=IF(v_new=0 AND v_count>=3,NULL,1),updated_at=p_now WHERE case_id=p_case;
 ELSE
  IF p_actor IS NULL OR p_actor=v_cid OR EXISTS(SELECT 1 FROM ub_police_cases WHERE id=p_case AND officer_cid=p_actor) OR EXISTS(SELECT 1 FROM ub_court_reviews WHERE case_id=p_case AND lawyer_cid=p_actor) OR p_note IS NULL OR CHAR_LENGTH(p_note)<5 OR p_action NOT IN('waive','revoke') OR v_status<>'review' OR NOT EXISTS(SELECT 1 FROM ub_court_staff t JOIN ub_org_members m ON m.citizenid=t.citizenid AND m.org_id=t.org_id JOIN ub_organizations o ON o.id=t.org_id JOIN ub_org_duty_shifts s ON s.org_id=o.id AND s.citizenid=m.citizenid AND s.active_slot=1 WHERE t.citizenid=p_actor AND t.role='judge' AND t.enabled=1 AND o.kind='justice' AND o.enabled=1 AND s.last_seen_at>=p_now-120) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No judicial authority';END IF;
  IF p_action='revoke' THEN
   IF v_new=0 OR NOT EXISTS(SELECT 1 FROM ub_police_cases WHERE subject_cid=v_cid AND kind='criminal' AND id<>p_case AND created_at>v_started AND court_state IN('upheld','reduced','conditional')) OR EXISTS(SELECT 1 FROM ub_police_cases WHERE subject_cid=v_cid AND (jail_active=1 OR (jail_total>0 AND jail_ended_at IS NOT NULL AND jail_exit_at IS NULL))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No confirmed breach or active prison conflict';END IF;
   UPDATE ub_police_cases SET jail_remaining=v_secs,jail_active=1,jail_ended_at=NULL,jail_end_reason=NULL,jail_exit_at=NULL,jail_generation=jail_generation+1 WHERE id=p_case;
  END IF;
  UPDATE ub_court_probation SET status=IF(p_action='revoke','revoked','waived'),active_slot=NULL,updated_at=p_now,decision_actor=p_actor,decision_note=p_note WHERE case_id=p_case;
 END IF;
 COMMIT;
END//
CREATE PROCEDURE ub_prison_work_finish(IN p_key VARCHAR(36),IN p_case BIGINT UNSIGNED,IN p_cid VARCHAR(50),IN p_kind VARCHAR(20),IN p_now BIGINT UNSIGNED)
proc: BEGIN
 DECLARE v_total INT DEFAULT NULL;DECLARE v_remaining INT;DECLARE v_credit INT;DECLARE v_reduce INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT jail_total,jail_remaining,prison_work_credit INTO v_total,v_remaining,v_credit FROM ub_police_cases WHERE id=p_case AND subject_cid=p_cid AND jail_active=1 FOR UPDATE;
 IF v_total IS NULL OR p_key IS NULL OR CHAR_LENGTH(p_key)<>36 OR p_kind IS NULL OR p_kind NOT IN('clean','laundry','maintenance') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid prison service';END IF;
 SET v_reduce=LEAST(15,GREATEST(0,LEAST(60,FLOOR(v_total/5))-v_credit),GREATEST(0,v_remaining-1));
 IF v_reduce=0 THEN COMMIT;LEAVE proc;END IF;
 INSERT INTO ub_prison_work_receipts(request_key,case_id,subject_cid,work_kind,reduction,created_at) VALUES(p_key,p_case,p_cid,p_kind,v_reduce,p_now);
 UPDATE ub_police_cases SET jail_remaining=jail_remaining-v_reduce,prison_work_credit=prison_work_credit+v_reduce WHERE id=p_case;
 COMMIT;
END//
DELIMITER ;
-- Draft prison work checkpoints, editable only by head admin. All must be enabled to start service.
CREATE TABLE ub_prison_work_points (
 slot TINYINT UNSIGNED PRIMARY KEY,x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 0,revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 CONSTRAINT ub_prison_work_point_rule CHECK(slot BETWEEN 1 AND 3 AND enabled IN(0,1) AND revision>=1)
) ENGINE=InnoDB;
INSERT INTO ub_prison_work_points(slot,x,y,z) VALUES(1,1680.5,2560.5,45.5),(2,1690.5,2575.5,45.5),(3,1705.5,2565.5,45.5);

CREATE TABLE ub_court_staff_history (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,citizenid VARCHAR(50) NOT NULL,org_id INT UNSIGNED NOT NULL,
 role ENUM('judge','lawyer') NOT NULL,enabled TINYINT UNSIGNED NOT NULL,actor VARCHAR(50) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_court_staff_history_cid(citizenid,id)
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_court_staff_created AFTER INSERT ON ub_court_staff FOR EACH ROW
BEGIN
 INSERT INTO ub_court_staff_history(citizenid,org_id,role,enabled,actor,created_at) VALUES(NEW.citizenid,NEW.org_id,NEW.role,NEW.enabled,NEW.appointed_by,NEW.updated_at);
END//
CREATE TRIGGER ub_court_staff_changed AFTER UPDATE ON ub_court_staff FOR EACH ROW
BEGIN
 INSERT INTO ub_court_staff_history(citizenid,org_id,role,enabled,actor,created_at) VALUES(NEW.citizenid,NEW.org_id,NEW.role,NEW.enabled,NEW.appointed_by,NEW.updated_at);
END//
DELIMITER ;
