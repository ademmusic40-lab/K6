-- F6, after F5. Stop UB writers and back up. Settings are live DB values, seeded once.
DROP PROCEDURE IF EXISTS ub_f6_preflight;
DELIMITER //
CREATE PROCEDURE ub_f6_preflight()
BEGIN
 IF NOT EXISTS(SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_npc_sales') THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Complete F5 first'; END IF;
 IF EXISTS(SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN('ub_job_company_settings','ub_job_company_work'))
 OR EXISTS(SELECT 1 FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME IN('ub_job_company_capture','ub_job_company_before_transfer'))
 OR EXISTS(SELECT 1 FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN('ub_job_company_settle','ub_job_company_map','ub_job_company_configure')) THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='F6 exists or partial; inspect manually'; END IF;
END//
DELIMITER ;
CALL ub_f6_preflight();
DROP PROCEDURE ub_f6_preflight;
CREATE TABLE ub_job_company_settings (
 job VARCHAR(40) PRIMARY KEY,
 property_id INT NULL,
 label VARCHAR(100) NOT NULL,
 min_level INT UNSIGNED NOT NULL,
 price INT UNSIGNED NOT NULL,
 share_percent INT UNSIGNED NOT NULL,
 hourly_cap INT UNSIGNED NOT NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 1,
 revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 UNIQUE KEY ub_job_company_property(property_id),
 CONSTRAINT ub_job_company_setting_rule CHECK(min_level BETWEEN 14 AND 100 AND price BETWEEN 1 AND 950000 AND share_percent<=30 AND hourly_cap<=25000 AND enabled IN(0,1))
) ENGINE=InnoDB;
CREATE TABLE ub_job_company_work (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 property_id INT NOT NULL,
 ownership_revision BIGINT UNSIGNED NOT NULL,
 owner VARCHAR(50) NOT NULL,
 worker VARCHAR(50) NOT NULL,
 job VARCHAR(40) NOT NULL,
 hour_id BIGINT UNSIGNED NOT NULL,
 amount INT UNSIGNED NOT NULL,
 share_percent INT UNSIGNED NOT NULL,
 hourly_cap INT UNSIGNED NOT NULL,
 credited INT UNSIGNED NOT NULL DEFAULT 0,
 tax INT UNSIGNED NOT NULL DEFAULT 0,
 finance_id BIGINT UNSIGNED NULL,
 status VARCHAR(16) NOT NULL DEFAULT 'pending',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 UNIQUE KEY ub_job_company_finance(finance_id),
 INDEX ub_job_company_pending(status,id),
 INDEX ub_job_company_hour(property_id,hour_id,status,id),
 INDEX ub_job_company_owner(property_id,ownership_revision,id),
 CONSTRAINT ub_job_company_work_rule CHECK(owner<>worker AND amount BETWEEN 1 AND 5000 AND share_percent<=30 AND hourly_cap<=25000 AND credited<=hourly_cap AND tax<=credited AND
 ((status='pending' AND credited=0 AND tax=0 AND finance_id IS NULL) OR
 (status='complete' AND ((credited=0 AND finance_id IS NULL) OR (credited>0 AND finance_id IS NOT NULL)))))
) ENGINE=InnoDB;
INSERT INTO ub_job_company_settings(job,label,min_level,price,share_percent,hourly_cap) VALUES
('cistac','United Clean',14,100000,12,288),
('farmer','United Agro',14,115000,12,324),
('smecar','Eko Balkan',14,130000,12,360),
('vrtlar','Green Balkan',14,145000,12,396),
('skladistar','United Warehouse',15,165000,12,432),
('dostavljac','Balkan Express',15,185000,12,504),
('mehanicar','Auto Assist',15,195000,12,504),
('gradjevinac','Balkan Gradnja',15,210000,12,540),
('rudar','Balkan Mining',16,235000,12,576),
('ribar','Adriatic Fish',16,260000,12,720),
('postar','Balkan Pošta',16,275000,12,720),
('grobar','Memorijal',16,285000,12,756),
('slepa','United Towing',17,310000,12,792),
('taxi','UnitedTaxi',17,340000,12,864),
('bus','Balkan Bus',17,350000,12,864),
('drvosjeca','Pilana',17,385000,12,972),
('lovac','Balkan Lov',18,420000,12,1080),
('zastitar','United Security',18,465000,12,1152),
('kamiondzija','Balkan Logistics',19,550000,12,1332),
('bankar_transport','United Secure Transport',19,610000,12,1368),
('deejay','Balkan Entertainment',19,625000,12,1404),
('pilot','United Airlines',20,700000,12,1440);
DELIMITER //
-- Existing validated PayJobServer UPDATE is the only normal earnings increment.
-- Capture only actual increases after cap. Payday reset, base pay, tips and wallet income never qualify.
CREATE TRIGGER ub_job_company_capture AFTER UPDATE ON ub_job_work FOR EACH ROW
BEGIN
 DECLARE v_property INT DEFAULT NULL;
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_open TINYINT DEFAULT 0;
 DECLARE v_locked TINYINT DEFAULT 1;
 DECLARE v_enabled TINYINT DEFAULT 0;
 DECLARE v_share INT UNSIGNED DEFAULT 0;
 DECLARE v_cap INT UNSIGNED DEFAULT 0;
 IF NEW.job=OLD.job AND NEW.earnings>OLD.earnings AND NEW.earnings-OLD.earnings<=5000 THEN
  SELECT property_id INTO v_property FROM ub_job_company_settings WHERE job=NEW.job;
  IF v_property IS NOT NULL THEN
   -- Lock the company before capturing. Closure and transfer cannot race a late accrual.
   SELECT owner,ub_business_revision,ub_business_open,locked INTO v_owner,v_rev,v_open,v_locked
    FROM ub_properties WHERE id=v_property AND slot_cmd='bizz' AND sub_type=CONCAT('work_',NEW.job) FOR UPDATE;
   SELECT enabled,share_percent,hourly_cap INTO v_enabled,v_share,v_cap FROM ub_job_company_settings WHERE job=NEW.job AND property_id=v_property FOR UPDATE;
   IF v_enabled=1 AND v_share>0 AND v_cap>0 AND v_owner IS NOT NULL AND v_owner<>'' AND v_owner<>NEW.citizenid AND v_open=1 AND v_locked=0 THEN
    INSERT INTO ub_job_company_work(property_id,ownership_revision,owner,worker,job,hour_id,amount,share_percent,hourly_cap)
    VALUES(v_property,v_rev,v_owner,NEW.citizenid,NEW.job,FLOOR(UNIX_TIMESTAMP()/3600),NEW.earnings-OLD.earnings,v_share,v_cap);
   END IF;
  END IF;
 END IF;
END//
-- Closed company accruals still settle. A transfer cannot bypass pending accruals.
CREATE TRIGGER ub_job_company_before_transfer BEFORE UPDATE ON ub_properties FOR EACH ROW FOLLOWS ub_business_retail_before_transfer
BEGIN
 IF OLD.slot_cmd='bizz' AND NOT(OLD.owner<=>NEW.owner) AND EXISTS(
  SELECT 1 FROM ub_job_company_work WHERE property_id=OLD.id AND status='pending') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Settle company work before transfer';
 END IF;
END//
CREATE PROCEDURE ub_job_company_settle(IN p_id BIGINT UNSIGNED,IN p_property INT)
proc: BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_balance BIGINT UNSIGNED;
 DECLARE v_job VARCHAR(40) DEFAULT NULL;
 DECLARE v_hour BIGINT UNSIGNED;
 DECLARE v_amount INT UNSIGNED;
 DECLARE v_pct INT UNSIGNED;
 DECLARE v_cap INT UNSIGNED;
 DECLARE v_prior BIGINT UNSIGNED;
 DECLARE v_cents BIGINT UNSIGNED;
 DECLARE v_credit INT UNSIGNED;
 DECLARE v_tax INT UNSIGNED;
 DECLARE v_fin BIGINT UNSIGNED DEFAULT NULL;
 DECLARE v_state BIGINT UNSIGNED DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,ub_business_revision,ub_business_balance INTO v_owner,v_rev,v_balance
 FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL THEN ROLLBACK; LEAVE proc; END IF;
 SELECT job,hour_id,amount,share_percent,hourly_cap INTO v_job,v_hour,v_amount,v_pct,v_cap
 FROM ub_job_company_work WHERE id=p_id AND property_id=p_property AND owner=v_owner AND ownership_revision=v_rev AND status='pending' FOR UPDATE;
 IF v_job IS NULL OR EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=p_property AND status NOT IN('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_business_finance WHERE property_id=p_property AND status NOT IN('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_business_retail WHERE property_id=p_property AND active_slot=1)
 OR EXISTS(SELECT 1 FROM ub_job_company_work WHERE property_id=p_property AND status='pending' AND id<p_id) THEN ROLLBACK; LEAVE proc; END IF;
 SELECT COALESCE(SUM(credited),0) INTO v_prior FROM ub_job_company_work WHERE property_id=p_property AND hour_id=v_hour AND status='complete';
 SELECT COALESCE(SUM(CAST(amount AS UNSIGNED)*share_percent),0) INTO v_cents FROM ub_job_company_work
 WHERE property_id=p_property AND hour_id=v_hour AND ownership_revision=v_rev AND status='complete';
 SET v_credit=LEAST(FLOOR((v_cents+v_amount*v_pct)/100)-FLOOR(v_cents/100),GREATEST(0,CAST(v_cap AS SIGNED)-CAST(v_prior AS SIGNED)),GREATEST(0,1000000-CAST(v_balance AS SIGNED)));
 SET v_tax=FLOOR(v_credit*0.05+0.5);
 IF v_credit>0 THEN
  IF v_tax>0 THEN
   SELECT balance INTO v_state FROM ub_state_budget WHERE id=1 FOR UPDATE;
   IF v_state IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State budget missing'; END IF;
   INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name)
   VALUES(CONCAT('ub_vehicles:job_company_',p_id),'business_tax',v_tax,0,'ub_vehicles');
   UPDATE ub_state_budget SET balance=v_state+v_tax WHERE id=1;
  END IF;
  INSERT INTO ub_business_finance(property_id,citizenid,ownership_revision,kind,amount,balance_before,balance_after,status)
  VALUES(p_property,v_owner,v_rev,'revenue',v_credit,v_balance,v_balance+v_credit,'complete');
  SET v_fin=LAST_INSERT_ID();
  UPDATE ub_properties SET ub_business_balance=v_balance+v_credit WHERE id=p_property;
 END IF;
 UPDATE ub_job_company_work SET credited=v_credit,tax=v_tax,finance_id=v_fin,status='complete' WHERE id=p_id;
 COMMIT;
END//
CREATE PROCEDURE ub_job_company_map(IN p_job VARCHAR(40),IN p_x DOUBLE,IN p_y DOUBLE,IN p_z DOUBLE,IN p_h DOUBLE)
proc: BEGIN
 DECLARE v_id INT DEFAULT NULL;
 DECLARE v_level INT DEFAULT NULL;
 DECLARE v_price INT;
 DECLARE v_label VARCHAR(100);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT property_id,min_level,price,label INTO v_id,v_level,v_price,v_label FROM ub_job_company_settings WHERE job=p_job FOR UPDATE;
 IF v_level IS NULL OR v_id IS NOT NULL OR EXISTS(SELECT 1 FROM ub_properties WHERE sub_type=CONCAT('work_',p_job))
 OR EXISTS(SELECT 1 FROM ub_properties WHERE POW(enter_x-p_x,2)+POW(enter_y-p_y,2)+POW(enter_z-p_z,2)<16) THEN ROLLBACK; LEAVE proc; END IF;
 INSERT INTO ub_properties(slot_cmd,sub_type,label,min_level,price,enter_x,enter_y,enter_z,enter_w)
 VALUES('bizz',CONCAT('work_',p_job),v_label,v_level,v_price,p_x,p_y,p_z,p_h);
 SET v_id=LAST_INSERT_ID();
 UPDATE ub_job_company_settings SET property_id=v_id,revision=revision+1 WHERE job=p_job;
 COMMIT;
END//
CREATE PROCEDURE ub_job_company_configure(IN p_job VARCHAR(40),IN p_rev BIGINT UNSIGNED,IN p_level INT UNSIGNED,IN p_price INT UNSIGNED,
 IN p_share INT UNSIGNED,IN p_cap INT UNSIGNED,IN p_enabled TINYINT UNSIGNED)
proc: BEGIN
 DECLARE v_id INT DEFAULT NULL;
 DECLARE v_prop INT DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 IF p_level IS NULL OR p_level NOT BETWEEN 14 AND 100 OR p_price IS NULL OR p_price NOT BETWEEN 1 AND 950000 OR p_share IS NULL OR p_share>30
 OR p_cap IS NULL OR p_cap>25000 OR p_enabled IS NULL OR p_enabled NOT IN(0,1) THEN LEAVE proc; END IF;
 START TRANSACTION;
 SELECT property_id INTO v_id FROM ub_job_company_settings WHERE job=p_job;
 IF v_id IS NOT NULL THEN
  SELECT id INTO v_prop FROM ub_properties WHERE id=v_id AND slot_cmd='bizz' AND sub_type=CONCAT('work_',p_job) FOR UPDATE;
  IF v_prop IS NULL OR EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=v_id AND status NOT IN('complete','cancelled')) THEN ROLLBACK; LEAVE proc; END IF;
 END IF;
 SELECT revision INTO v_rev FROM ub_job_company_settings WHERE job=p_job AND property_id<=>v_id FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN ROLLBACK; LEAVE proc; END IF;
 IF v_id IS NOT NULL THEN UPDATE ub_properties SET min_level=p_level,price=p_price WHERE id=v_id; END IF;
 UPDATE ub_job_company_settings SET min_level=p_level,price=p_price,share_percent=p_share,hourly_cap=p_cap,enabled=p_enabled,revision=revision+1 WHERE job=p_job;
 COMMIT;
END//
DELIMITER ;
