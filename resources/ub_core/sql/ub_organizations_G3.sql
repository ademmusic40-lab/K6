-- G3: organization treasury and crash-safe wallet journal. Apply once after G2.
ALTER TABLE ub_organizations ADD COLUMN illegal_balance INT UNSIGNED NOT NULL DEFAULT 0,
 ADD CONSTRAINT ub_org_illegal_balance_rule CHECK(illegal_balance<=1000000);
ALTER TABLE ub_payday_runs ADD COLUMN org_pay INT UNSIGNED NULL;
CREATE TABLE ub_org_finance (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 request_key VARCHAR(100) NOT NULL UNIQUE,
 org_id INT UNSIGNED NOT NULL, citizenid VARCHAR(50) NOT NULL,
 hour_id BIGINT UNSIGNED NOT NULL, salary_hour BIGINT UNSIGNED NULL,
 kind ENUM('deposit','withdraw','salary','state_grant','state_return') NOT NULL,
 bucket ENUM('legal','illegal') NOT NULL,
 amount INT UNSIGNED NOT NULL,
 org_delta INT NOT NULL DEFAULT 0, state_delta INT NOT NULL DEFAULT 0,
 reserve_amount INT UNSIGNED NOT NULL DEFAULT 0,
 status ENUM('pending','completed','review') NOT NULL DEFAULT 'pending',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, completed_at TIMESTAMP NULL,
 UNIQUE KEY ub_org_salary_once(citizenid,salary_hour),
 INDEX ub_org_finance_org(org_id,status,id), INDEX ub_org_finance_actor(citizenid,status,id),
 INDEX ub_org_finance_payroll(org_id,salary_hour,status),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_org_finance_amount_rule CHECK(amount BETWEEN 1 AND 50000 AND reserve_amount<=amount),
 CONSTRAINT ub_org_finance_salary_rule CHECK((kind='salary' AND salary_hour IS NOT NULL AND bucket='legal' AND hour_id=salary_hour) OR (kind<>'salary' AND salary_hour IS NULL)),
 CONSTRAINT ub_org_finance_state_rule CHECK((kind IN('state_grant','state_return','salary') AND bucket='legal') OR (kind IN('deposit','withdraw') AND state_delta=0 AND reserve_amount=0))
) ENGINE=InnoDB;

DELIMITER //
CREATE TRIGGER ub_org_finance_type_guard BEFORE UPDATE ON ub_organizations FOR EACH ROW
BEGIN
 IF NEW.kind<>OLD.kind AND (OLD.balance<>0 OR OLD.illegal_balance<>0 OR EXISTS(SELECT 1 FROM ub_org_finance WHERE org_id=OLD.id AND status IN('pending','review'))) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization has funds or unresolved finance';
 END IF;
 IF NEW.kind IN('police','justice','government','legal') AND NEW.illegal_balance<>0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Legal organization cannot hold illegal cash'; END IF;
END//
CREATE PROCEDURE ub_org_finance_prepare(IN p_ref VARCHAR(100),IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_kind VARCHAR(20),IN p_bucket VARCHAR(10),IN p_amount INT,IN p_hour BIGINT,IN p_admin TINYINT)
proc: BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_type VARCHAR(20); DECLARE v_enabled INT;
 DECLARE v_legal BIGINT; DECLARE v_illegal BIGINT; DECLARE v_flags INT DEFAULT NULL; DECLARE v_amount BIGINT;
 DECLARE v_state BIGINT DEFAULT NULL; DECLARE v_reserved BIGINT DEFAULT 0; DECLARE v_id BIGINT; DECLARE v_delta INT DEFAULT 0; DECLARE v_state_delta INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision,kind,enabled,balance,illegal_balance INTO v_rev,v_type,v_enabled,v_legal,v_illegal FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_ref IS NULL OR p_hour IS NULL OR p_amount IS NULL OR p_amount<1 OR p_bucket NOT IN('legal','illegal') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale finance request'; END IF;
 IF EXISTS(SELECT 1 FROM ub_org_finance WHERE request_key=p_ref OR (citizenid=p_actor AND status IN('pending','review'))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Finance review or duplicate request'; END IF;
 IF p_bucket='illegal' AND v_type NOT IN('gang','mafia','mc') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Illegal fund access denied'; END IF;
 SET v_amount=IF(p_bucket='legal',v_legal,v_illegal);
 SELECT COALESCE(SUM(amount),0) INTO v_reserved FROM ub_org_finance WHERE org_id=p_org AND bucket=p_bucket AND kind='deposit' AND status IN('pending','review');
 IF p_kind IN('state_grant','state_return') THEN
  IF p_admin<>1 OR p_bucket<>'legal' OR v_type NOT IN('police','justice','government') OR p_amount>50000 OR (p_kind='state_grant' AND v_enabled<>1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State transfer not authorized'; END IF;
  SET v_delta=IF(p_kind='state_grant',p_amount,-p_amount);SET v_state_delta=-v_delta;
  IF v_legal+v_delta<0 OR v_legal+v_delta+v_reserved>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization balance limit'; END IF;
  SELECT balance INTO v_state FROM ub_state_budget WHERE id=1 FOR UPDATE;
  IF v_state IS NULL OR v_state+v_state_delta<0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State funds unavailable'; END IF;
  INSERT INTO ub_org_finance(request_key,org_id,citizenid,hour_id,kind,bucket,amount,org_delta,state_delta,status,completed_at)
   VALUES(p_ref,p_org,p_actor,p_hour,p_kind,'legal',p_amount,v_delta,v_state_delta,'completed',CURRENT_TIMESTAMP);
  SET v_id=LAST_INSERT_ID();
  UPDATE ub_state_budget SET balance=balance+v_state_delta WHERE id=1;
  INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(CONCAT('ub_core:org:',v_id),p_kind,v_state_delta,0,'ub_core');
  UPDATE ub_organizations SET balance=balance+v_delta,revision=revision+1 WHERE id=p_org;
  INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,p_kind,CONCAT('finance #',v_id,' / $',p_amount));
 ELSEIF p_kind IN('deposit','withdraw') THEN
  IF p_admin<>0 OR v_enabled<>1 OR p_amount>10000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Member transfer not authorized'; END IF;
  SELECT r.permissions INTO v_flags FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no WHERE m.citizenid=p_actor AND m.org_id=p_org;
  IF v_flags IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership required'; END IF;
  IF EXISTS(SELECT 1 FROM ub_payday_runs WHERE citizenid=p_actor AND status='pending') OR EXISTS(SELECT 1 FROM ub_finance_operations WHERE citizenid=p_actor AND status='pending') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Player finance pending'; END IF;
  IF p_kind='deposit' THEN
   IF v_amount+v_reserved+p_amount>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization balance limit'; END IF;
  ELSE
   IF (v_flags & 16)=0 OR v_type IN('police','justice','government') OR v_amount<p_amount THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Withdrawal denied'; END IF;
   IF COALESCE((SELECT SUM(amount) FROM ub_org_finance WHERE org_id=p_org AND hour_id=p_hour AND kind='withdraw'),0)+p_amount>20000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Hourly withdrawal limit'; END IF;
   SET v_delta=-p_amount;
  END IF;
  INSERT INTO ub_org_finance(request_key,org_id,citizenid,hour_id,kind,bucket,amount,org_delta)
   VALUES(p_ref,p_org,p_actor,p_hour,p_kind,p_bucket,p_amount,v_delta);
  SET v_id=LAST_INSERT_ID();
  UPDATE ub_organizations SET balance=balance+IF(p_bucket='legal',v_delta,0),illegal_balance=illegal_balance+IF(p_bucket='illegal',v_delta,0),revision=revision+1 WHERE id=p_org;
  INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'finance_pending',CONCAT('finance #',v_id,' / ',p_kind,' / ',p_bucket,' / $',p_amount));
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown finance operation'; END IF;
 COMMIT;
END//
CREATE PROCEDURE ub_org_pay_prepare(IN p_ref VARCHAR(100),IN p_actor VARCHAR(50),IN p_hour BIGINT,IN p_org INT,IN p_rev BIGINT,IN p_reserve TINYINT)
proc: BEGIN
 DECLARE v_org INT DEFAULT NULL; DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_type VARCHAR(20); DECLARE v_enabled INT;
 DECLARE v_balance BIGINT; DECLARE v_cap INT; DECLARE v_salary INT DEFAULT NULL;
 DECLARE v_state BIGINT DEFAULT NULL; DECLARE v_short INT DEFAULT 0; DECLARE v_extra INT DEFAULT 0; DECLARE v_id BIGINT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SET v_org=p_org;
 SELECT revision,kind,enabled,balance,payroll_cap INTO v_rev,v_type,v_enabled,v_balance,v_cap FROM ub_organizations WHERE id=v_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN ROLLBACK;LEAVE proc; END IF;
 -- Only a claimed, eligible core payday can prepare a salary.
 IF NOT EXISTS(SELECT 1 FROM ub_payday_runs WHERE citizenid=p_actor AND hour_id=p_hour AND status='pending' AND stage='org_started') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No claimed payday'; END IF;
 IF EXISTS(SELECT 1 FROM ub_org_finance WHERE citizenid=p_actor AND salary_hour=p_hour) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Salary already claimed'; END IF;
 SELECT r.salary INTO v_salary FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no WHERE m.citizenid=p_actor AND m.org_id=v_org;
 IF v_enabled<>1 OR v_salary IS NULL OR v_salary<=0 OR v_cap<=0 THEN ROLLBACK;LEAVE proc; END IF;
 IF EXISTS(SELECT 1 FROM ub_org_finance WHERE citizenid=p_actor AND status IN('pending','review')) THEN ROLLBACK;LEAVE proc; END IF;
 IF COALESCE((SELECT SUM(amount) FROM ub_org_finance WHERE org_id=v_org AND salary_hour=p_hour),0)+v_salary>v_cap THEN ROLLBACK;LEAVE proc; END IF;
 -- Criminal and private legal salaries are paid solely by their legal contributed funds.
 SET v_short=GREATEST(0,v_salary-v_balance);
 IF v_short>0 THEN
  IF v_type NOT IN('police','justice','government') THEN ROLLBACK;LEAVE proc; END IF;
  SELECT balance INTO v_state FROM ub_state_budget WHERE id=1 FOR UPDATE;
  IF v_state IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State budget missing'; END IF;
  IF v_state<v_short THEN
   IF v_type<>'police' OR p_reserve<>1 THEN ROLLBACK;LEAVE proc; END IF;
   SET v_extra=v_short-v_state;
  END IF;
 END IF;
 INSERT INTO ub_org_finance(request_key,org_id,citizenid,hour_id,salary_hour,kind,bucket,amount,org_delta,state_delta,reserve_amount)
  VALUES(p_ref,v_org,p_actor,p_hour,p_hour,'salary','legal',v_salary,v_short-v_salary,-v_short,v_extra);
 SET v_id=LAST_INSERT_ID();
 IF v_short>0 THEN
  UPDATE ub_state_budget SET balance=balance+v_extra-v_short,reserve_total=reserve_total+v_extra WHERE id=1;
  INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(CONCAT('ub_core:org:',v_id),'org_salary',-v_short,v_extra,'ub_core');
 END IF;
 UPDATE ub_organizations SET balance=balance+v_short-v_salary,revision=revision+1 WHERE id=v_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(v_org,p_actor,'finance_pending',CONCAT('salary #',v_id,' / $',v_salary));
 COMMIT;
END//
CREATE PROCEDURE ub_org_finance_finish(IN p_id BIGINT,IN p_actor VARCHAR(50),IN p_success TINYINT)
BEGIN
 DECLARE v_org INT DEFAULT NULL; DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_kind VARCHAR(20); DECLARE v_bucket VARCHAR(10); DECLARE v_amount INT; DECLARE v_status VARCHAR(16) DEFAULT NULL; DECLARE v_delta INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT org_id INTO v_org FROM ub_org_finance WHERE id=p_id AND citizenid=p_actor;
 IF v_org IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Finance row missing'; END IF;
 SELECT revision INTO v_rev FROM ub_organizations WHERE id=v_org FOR UPDATE;
 SELECT kind,bucket,amount,status INTO v_kind,v_bucket,v_amount,v_status FROM ub_org_finance WHERE id=p_id AND citizenid=p_actor FOR UPDATE;
 IF v_rev IS NULL OR v_status IS NULL OR v_status<>'pending' OR v_kind NOT IN('deposit','withdraw','salary') OR p_success NOT IN(0,1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Finance row not pending'; END IF;
 -- Deposit is only posted once confirmed wallet debit and framework save returned.
 IF p_success=1 AND v_kind='deposit' THEN
  SET v_delta=v_amount;
  UPDATE ub_organizations SET balance=balance+IF(v_bucket='legal',v_delta,0),illegal_balance=illegal_balance+IF(v_bucket='illegal',v_delta,0),revision=revision+1 WHERE id=v_org;
  UPDATE ub_org_finance SET org_delta=v_delta WHERE id=p_id;
 ELSE
  UPDATE ub_organizations SET revision=revision+1 WHERE id=v_org;
 END IF;
 UPDATE ub_org_finance SET status=IF(p_success=1,'completed','review'),completed_at=IF(p_success=1,CURRENT_TIMESTAMP,NULL) WHERE id=p_id;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(v_org,p_actor,IF(p_success=1,'finance_completed','finance_review'),CONCAT('finance #',p_id,' / ',v_kind,' / $',v_amount));
 COMMIT;
END//
DELIMITER ;

-- Initial balance proposal ONLY for untouched, inactive G1 seeds. No cash is created.
-- Administrators can change these salaries/caps ingame before activation.
DELIMITER //
CREATE PROCEDURE ub_org_g3_seed(IN p_code VARCHAR(32),IN p_base INT,IN p_leader INT,IN p_cap INT)
BEGIN
 DECLARE v_id INT DEFAULT NULL; DECLARE v_label VARCHAR(80); DECLARE v_kind VARCHAR(20); DECLARE v_limit INT; DECLARE v_level INT;
 SELECT id,label,kind,member_limit,min_level INTO v_id,v_label,v_kind,v_limit,v_level FROM ub_organizations
 WHERE code=p_code AND revision=1 AND enabled=0 AND balance=0 AND illegal_balance=0 AND kind IN('police','justice','government');
 IF v_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=v_id) THEN
  CALL ub_org_configure('migration_g3',v_id,1,v_label,v_kind,v_limit,v_level,p_cap,0);
  CALL ub_org_rank('migration_g3',v_id,2,1,'Član',p_base,0,0);
  CALL ub_org_rank('migration_g3',v_id,3,10,'Lider',p_leader,31,0);
 END IF;
END//
DELIMITER ;
CALL ub_org_g3_seed('mup',155,230,6500);
CALL ub_org_g3_seed('pravda',140,210,2600);
CALL ub_org_g3_seed('vlada',125,195,2200);
DROP PROCEDURE ub_org_g3_seed;
