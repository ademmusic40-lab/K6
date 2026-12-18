-- G8: persistent mapped NPC contract sites and durable payout claims.
CREATE TABLE ub_illegal_sites (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,role ENUM('dzeparos','provalnik','obijac_auta','diler_droge','haker') NOT NULL,
 label VARCHAR(80) NOT NULL,x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,w DOUBLE NOT NULL,
 drop_x DOUBLE NULL,drop_y DOUBLE NULL,drop_z DOUBLE NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 0,revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 CONSTRAINT ub_illegal_site_rule CHECK(enabled IN(0,1) AND revision>=1 AND ABS(x)<10000 AND ABS(y)<10000 AND ABS(z)<3000 AND
 ((drop_x IS NULL AND drop_y IS NULL AND drop_z IS NULL) OR (role='obijac_auta' AND drop_x IS NOT NULL AND drop_y IS NOT NULL AND drop_z IS NOT NULL AND ABS(drop_x)<10000 AND ABS(drop_y)<10000 AND ABS(drop_z)<3000)) AND
 (role<>'obijac_auta' OR enabled=0 OR drop_x IS NOT NULL))
) ENGINE=InnoDB;
CREATE TABLE ub_illegal_job_receipts (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,task_key VARCHAR(100) NOT NULL UNIQUE,
 citizenid VARCHAR(50) NOT NULL,role ENUM('dzeparos','provalnik','obijac_auta','diler_droge','haker') NOT NULL,
 site_id INT UNSIGNED NOT NULL,site_label VARCHAR(80) NOT NULL,payday_key BIGINT NOT NULL,
 amount INT UNSIGNED NOT NULL,item_state ENUM('none','required','removing','removed') NOT NULL DEFAULT 'none',
 item_name VARCHAR(80) NULL,item_slot INT UNSIGNED NULL,item_metadata LONGTEXT NULL,
 status ENUM('pending','crediting','completed','review') NOT NULL DEFAULT 'pending',
 restituted INT UNSIGNED NOT NULL DEFAULT 0,created_at BIGINT UNSIGNED NOT NULL,completed_at BIGINT UNSIGNED NULL,
 INDEX ub_illegal_receipt_period(citizenid,role,payday_key),INDEX ub_illegal_receipt_status(citizenid,status),
 FOREIGN KEY(site_id) REFERENCES ub_illegal_sites(id),
 CONSTRAINT ub_illegal_receipt_rule CHECK(amount BETWEEN 1 AND 2000 AND restituted<=amount AND
 ((role='diler_droge' AND item_state<>'none' AND item_name IS NOT NULL AND item_slot IS NOT NULL AND item_metadata IS NOT NULL)
 OR (role<>'diler_droge' AND item_state='none' AND item_name IS NULL AND item_slot IS NULL AND item_metadata IS NULL))
 AND ((status='completed' AND completed_at IS NOT NULL) OR (status<>'completed' AND completed_at IS NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_illegal_restitution_batches (
 custody_id BIGINT UNSIGNED PRIMARY KEY,subject_cid VARCHAR(50) NOT NULL,seized INT UNSIGNED NOT NULL,allocated INT UNSIGNED NOT NULL DEFAULT 0,
 created_at BIGINT UNSIGNED NOT NULL,
 FOREIGN KEY(custody_id) REFERENCES ub_police_custody(id),
 CONSTRAINT ub_illegal_restitution_batch_rule CHECK(allocated<=seized)
) ENGINE=InnoDB;
CREATE TABLE ub_illegal_restitution_lines (
 custody_id BIGINT UNSIGNED NOT NULL,receipt_id BIGINT UNSIGNED NOT NULL,amount INT UNSIGNED NOT NULL,
 PRIMARY KEY(custody_id,receipt_id),FOREIGN KEY(custody_id) REFERENCES ub_illegal_restitution_batches(custody_id),FOREIGN KEY(receipt_id) REFERENCES ub_illegal_job_receipts(id),
 CONSTRAINT ub_illegal_restitution_line_rule CHECK(amount>0)
) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE ub_illegal_job_prepare(IN p_key VARCHAR(100),IN p_actor VARCHAR(50),IN p_role VARCHAR(24),IN p_site INT UNSIGNED,IN p_revision BIGINT UNSIGNED,
 IN p_item VARCHAR(80),IN p_slot INT UNSIGNED,IN p_meta LONGTEXT)
BEGIN
 DECLARE v_level INT DEFAULT NULL;DECLARE v_role VARCHAR(24) DEFAULT NULL;DECLARE v_orgkind VARCHAR(16) DEFAULT NULL;DECLARE v_enabled INT DEFAULT NULL;
 DECLARE v_label VARCHAR(80) DEFAULT NULL;DECLARE v_period BIGINT;DECLARE v_minLevel INT;DECLARE v_cap INT;DECLARE v_low INT;DECLARE v_high INT;DECLARE v_count INT;DECLARE v_used INT;DECLARE v_amount INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT level INTO v_level FROM ub_players_meta WHERE citizenid=p_actor FOR UPDATE;
 SELECT role INTO v_role FROM ub_illegal_specializations WHERE citizenid=p_actor FOR UPDATE;
 IF v_level IS NULL OR v_role IS NULL OR p_role IS NULL OR v_role<>p_role OR p_key IS NULL OR p_revision IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid specialization or task';END IF;
 SELECT label INTO v_label FROM ub_illegal_sites WHERE id=p_site AND role=p_role AND revision=p_revision AND enabled=1 FOR UPDATE;
 IF v_label IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Site unavailable';END IF;
 SELECT o.kind,o.enabled INTO v_orgkind,v_enabled FROM ub_org_members m JOIN ub_organizations o ON o.id=m.org_id WHERE m.citizenid=p_actor;
 IF v_orgkind IN('police','justice','government','legal') OR (p_role='diler_droge' AND (v_orgkind IS NULL OR v_orgkind<>'gang' OR v_enabled<>1)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization ineligible';END IF;
 IF EXISTS(SELECT 1 FROM ub_illegal_job_receipts WHERE citizenid=p_actor AND status IN('pending','crediting','review')) OR EXISTS(SELECT 1 FROM ub_payday_runs WHERE citizenid=p_actor AND status='pending') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Pending receipt or payday';END IF;
 SELECT COALESCE(MAX(hour_id),-1) INTO v_period FROM ub_payday_runs WHERE citizenid=p_actor AND status='completed';
 SET v_minLevel=CASE p_role WHEN 'dzeparos' THEN 4 WHEN 'provalnik' THEN 6 WHEN 'obijac_auta' THEN 8 WHEN 'diler_droge' THEN 6 WHEN 'haker' THEN 10 END;
 SET v_cap=CASE p_role WHEN 'dzeparos' THEN 2000 WHEN 'provalnik' THEN 2500 WHEN 'obijac_auta' THEN 3500 WHEN 'diler_droge' THEN 2500 WHEN 'haker' THEN 4000 END;
 SET v_low=CASE p_role WHEN 'dzeparos' THEN 80 WHEN 'provalnik' THEN 150 WHEN 'obijac_auta' THEN 250 WHEN 'diler_droge' THEN 100 WHEN 'haker' THEN 1200 END;
 SET v_high=CASE p_role WHEN 'dzeparos' THEN 160 WHEN 'provalnik' THEN 275 WHEN 'obijac_auta' THEN 450 WHEN 'diler_droge' THEN 180 WHEN 'haker' THEN 2000 END;
 IF v_minLevel IS NULL OR v_level<v_minLevel THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Level ineligible';END IF;
 SELECT COUNT(*),COALESCE(SUM(amount),0) INTO v_count,v_used FROM ub_illegal_job_receipts WHERE citizenid=p_actor AND role=p_role AND payday_key=v_period;
 IF v_used>=v_cap OR (p_role='haker' AND (v_count>=2 OR v_cap-v_used<1200)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Payday limit';END IF;
 SET v_amount=LEAST(v_cap-v_used,v_low+FLOOR(RAND()*(v_high-v_low+1)));
 IF p_role='diler_droge' THEN
  IF p_item IS NULL OR p_item NOT IN('weed_bag','weed_pooch','coke_bag','cocaine_bag','coke_pooch','meth_bag','meth_pooch','heroin_bag') OR p_slot IS NULL OR p_slot<1 OR p_meta IS NULL OR CHAR_LENGTH(p_meta)>16000 OR NOT JSON_VALID(p_meta) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid contraband snapshot';END IF;
  INSERT INTO ub_illegal_job_receipts(task_key,citizenid,role,site_id,site_label,payday_key,amount,item_state,item_name,item_slot,item_metadata,created_at)
  VALUES(p_key,p_actor,p_role,p_site,v_label,v_period,v_amount,'required',p_item,p_slot,p_meta,UNIX_TIMESTAMP());
 ELSE
  INSERT INTO ub_illegal_job_receipts(task_key,citizenid,role,site_id,site_label,payday_key,amount,created_at)
  VALUES(p_key,p_actor,p_role,p_site,v_label,v_period,v_amount,UNIX_TIMESTAMP());
 END IF;
 COMMIT;
END//
-- Virtual NPC restitution accounting only: allocates already-confiscated classified cash, never mints funds.
CREATE PROCEDURE ub_illegal_npc_restitution(IN p_custody BIGINT UNSIGNED)
proc: BEGIN
 DECLARE v_actor VARCHAR(50) DEFAULT NULL;DECLARE v_arrest BIGINT;DECLARE v_seized BIGINT DEFAULT NULL;DECLARE v_remaining BIGINT;DECLARE v_id BIGINT;DECLARE v_left INT;DECLARE v_n INT;DECLARE v_sum INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT c.subject_cid,c.arrested_at INTO v_actor,v_arrest FROM ub_police_custody c WHERE c.id=p_custody AND c.arrest_state='completed' FOR UPDATE;
 IF v_actor IS NULL OR EXISTS(SELECT 1 FROM ub_illegal_restitution_batches WHERE custody_id=p_custody) THEN ROLLBACK;LEAVE proc;END IF;
 SELECT quantity INTO v_seized FROM ub_police_evidence WHERE custody_id=p_custody AND evidence_key='cash' AND status='completed' AND kind='cash';
 IF v_seized IS NULL OR v_seized=0 OR v_seized>4294967295 THEN ROLLBACK;LEAVE proc;END IF;
 INSERT INTO ub_illegal_restitution_batches(custody_id,subject_cid,seized,created_at) VALUES(p_custody,v_actor,v_seized,UNIX_TIMESTAMP());
 SET v_remaining=v_seized;
 WHILE v_remaining>0 DO
  SET v_id=NULL;
  SELECT id,amount-restituted INTO v_id,v_left FROM ub_illegal_job_receipts
   WHERE citizenid=v_actor AND role IN('dzeparos','provalnik','obijac_auta') AND status='completed' AND completed_at<=v_arrest AND restituted<amount ORDER BY id LIMIT 1 FOR UPDATE;
  IF v_id IS NULL THEN SET v_remaining=0;
  ELSE
   SET v_n=LEAST(v_left,v_remaining);
   UPDATE ub_illegal_job_receipts SET restituted=restituted+v_n WHERE id=v_id;
   INSERT INTO ub_illegal_restitution_lines(custody_id,receipt_id,amount) VALUES(p_custody,v_id,v_n);
   SET v_remaining=v_remaining-v_n;SET v_sum=v_sum+v_n;
  END IF;
 END WHILE;
 UPDATE ub_illegal_restitution_batches SET allocated=v_sum WHERE custody_id=p_custody;
 COMMIT;
END//
DELIMITER ;
