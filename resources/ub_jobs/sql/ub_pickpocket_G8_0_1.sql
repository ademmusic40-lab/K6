-- G8.0.1: fictional player pickpocketing and claim-based restitution.
CREATE TABLE ub_player_pickpockets (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, task_key VARCHAR(100) NOT NULL UNIQUE,
 attacker VARCHAR(50) NOT NULL, victim VARCHAR(50) NOT NULL, payday_key BIGINT NOT NULL,
 amount INT UNSIGNED NOT NULL, victim_before BIGINT UNSIGNED NOT NULL, attacker_before BIGINT UNSIGNED NOT NULL,
 legal_part INT UNSIGNED NOT NULL, illegal_part INT UNSIGNED NOT NULL, restituted INT UNSIGNED NOT NULL DEFAULT 0,
 status ENUM('reserved','debiting','debited','crediting','completed','rejected','review') NOT NULL DEFAULT 'reserved',
 created_at BIGINT UNSIGNED NOT NULL, completed_at BIGINT UNSIGNED NULL,
 INDEX ub_pickpocket_period(attacker,payday_key), INDEX ub_pickpocket_victim(victim,completed_at),
 CONSTRAINT ub_pickpocket_rule CHECK(attacker<>victim AND amount BETWEEN 1 AND 2000 AND amount=FLOOR(victim_before/4)
 AND legal_part+illegal_part<=amount AND restituted<=amount
 AND ((status='completed' AND completed_at IS NOT NULL) OR (status<>'completed' AND completed_at IS NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_player_pickpocket_returns (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, custody_id BIGINT UNSIGNED NOT NULL, pickpocket_id BIGINT UNSIGNED NOT NULL,
 victim VARCHAR(50) NOT NULL, amount INT UNSIGNED NOT NULL, legal_part INT UNSIGNED NOT NULL, illegal_part INT UNSIGNED NOT NULL,
 status ENUM('pending','crediting','completed','review') NOT NULL DEFAULT 'pending',
 created_at BIGINT UNSIGNED NOT NULL, completed_at BIGINT UNSIGNED NULL,
 UNIQUE KEY ub_pickpocket_return_once(custody_id,pickpocket_id), INDEX ub_pickpocket_return_victim(victim,status),
 FOREIGN KEY(custody_id) REFERENCES ub_illegal_restitution_batches(custody_id), FOREIGN KEY(pickpocket_id) REFERENCES ub_player_pickpockets(id),
 CONSTRAINT ub_pickpocket_return_rule CHECK(amount>0 AND legal_part+illegal_part<=amount AND
 ((status='completed' AND completed_at IS NOT NULL) OR (status<>'completed' AND completed_at IS NULL)))
) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE ub_player_pickpocket_prepare(IN p_key VARCHAR(100),IN p_actor VARCHAR(50),IN p_victim VARCHAR(50),
 IN p_before BIGINT UNSIGNED,IN p_dest BIGINT UNSIGNED,IN p_legal INT UNSIGNED,IN p_illegal INT UNSIGNED)
BEGIN
 DECLARE v_actor INT DEFAULT NULL;DECLARE v_victim INT DEFAULT NULL;DECLARE v_role VARCHAR(24) DEFAULT NULL;
 DECLARE v_period BIGINT;DECLARE v_amount BIGINT;DECLARE v_used BIGINT;DECLARE v_player_used BIGINT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 -- Lock character rows in canonical order; NPC claims also hold attacker's meta row.
 IF p_actor IS NULL OR p_victim IS NULL OR p_actor=p_victim OR p_key IS NULL OR p_before IS NULL OR p_dest IS NULL OR p_legal IS NULL OR p_illegal IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid player pickpocket';END IF;
 IF p_actor<p_victim THEN
  SELECT level INTO v_actor FROM ub_players_meta WHERE citizenid=p_actor FOR UPDATE;
  SELECT level INTO v_victim FROM ub_players_meta WHERE citizenid=p_victim FOR UPDATE;
 ELSE
  SELECT level INTO v_victim FROM ub_players_meta WHERE citizenid=p_victim FOR UPDATE;
  SELECT level INTO v_actor FROM ub_players_meta WHERE citizenid=p_actor FOR UPDATE;
 END IF;
 SELECT role INTO v_role FROM ub_illegal_specializations WHERE citizenid=p_actor FOR UPDATE;
 IF v_actor IS NULL OR v_actor<5 OR v_victim IS NULL OR v_victim<3 OR v_role IS NULL OR v_role<>'dzeparos'
 OR EXISTS(SELECT 1 FROM ub_org_members m JOIN ub_organizations o ON o.id=m.org_id WHERE m.citizenid=p_actor AND o.kind IN('police','justice','government','legal')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Ineligible characters';END IF;
 SET v_amount=FLOOR(p_before/4);
 IF v_amount<1 OR v_amount>2000 OR p_legal+p_illegal>v_amount THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Exact quarter outside budget';END IF;
 IF EXISTS(SELECT 1 FROM ub_player_pickpockets WHERE (attacker IN(p_actor,p_victim) OR victim IN(p_actor,p_victim)) AND status IN('reserved','debiting','debited','crediting','review'))
 OR EXISTS(SELECT 1 FROM ub_player_pickpockets WHERE victim=p_victim AND status='completed' AND completed_at>UNIX_TIMESTAMP()-3600)
 OR EXISTS(SELECT 1 FROM ub_illegal_job_receipts WHERE citizenid=p_actor AND status IN('pending','crediting','review'))
 OR EXISTS(SELECT 1 FROM ub_payday_runs WHERE citizenid=p_actor AND status='pending') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cooldown or unresolved payment';END IF;
 SELECT COALESCE(MAX(hour_id),-1) INTO v_period FROM ub_payday_runs WHERE citizenid=p_actor AND status='completed';
 SELECT COALESCE(SUM(amount),0) INTO v_used FROM ub_illegal_job_receipts WHERE citizenid=p_actor AND role='dzeparos' AND payday_key=v_period;
 SELECT COALESCE(SUM(amount),0) INTO v_player_used FROM ub_player_pickpockets WHERE attacker=p_actor AND payday_key=v_period AND status<>'rejected';
 IF v_used+v_player_used+v_amount>2000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Exact quarter exceeds remaining payday limit';END IF;
 INSERT INTO ub_player_pickpockets(task_key,attacker,victim,payday_key,amount,victim_before,attacker_before,legal_part,illegal_part,created_at)
 VALUES(p_key,p_actor,p_victim,v_period,v_amount,p_before,p_dest,p_legal,p_illegal,UNIX_TIMESTAMP());
 COMMIT;
END//
DROP PROCEDURE ub_illegal_job_prepare//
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
 IF EXISTS(SELECT 1 FROM ub_player_pickpockets WHERE (attacker=p_actor OR victim=p_actor) AND status IN('reserved','debiting','debited','crediting','review')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unresolved player theft';END IF;
 IF p_role='dzeparos' THEN
  SELECT v_used+COALESCE(SUM(amount),0) INTO v_used FROM ub_player_pickpockets WHERE attacker=p_actor AND payday_key=v_period AND status<>'rejected';
 END IF;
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
DROP PROCEDURE ub_illegal_npc_restitution//
CREATE PROCEDURE ub_illegal_npc_restitution(IN p_custody BIGINT UNSIGNED)
proc: BEGIN
 DECLARE v_actor VARCHAR(50) DEFAULT NULL;DECLARE v_arrest BIGINT;DECLARE v_seized BIGINT DEFAULT NULL;DECLARE v_remaining BIGINT;DECLARE v_id BIGINT;DECLARE v_left INT;DECLARE v_n INT;DECLARE v_sum BIGINT DEFAULT 0;
 DECLARE v_victim VARCHAR(50);DECLARE v_old INT;DECLARE v_legal INT;DECLARE v_illegal INT;DECLARE v_rl INT;DECLARE v_ri INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT c.subject_cid,c.arrested_at INTO v_actor,v_arrest FROM ub_police_custody c WHERE c.id=p_custody AND c.arrest_state='completed' FOR UPDATE;
 IF v_actor IS NULL OR EXISTS(SELECT 1 FROM ub_illegal_restitution_batches WHERE custody_id=p_custody) THEN ROLLBACK;LEAVE proc;END IF;
 SELECT quantity INTO v_seized FROM ub_police_evidence WHERE custody_id=p_custody AND evidence_key='cash' AND status='completed' AND kind='cash';
 IF v_seized IS NULL OR v_seized=0 OR v_seized>4294967295 THEN ROLLBACK;LEAVE proc;END IF;
 INSERT INTO ub_illegal_restitution_batches(custody_id,subject_cid,seized,created_at) VALUES(p_custody,v_actor,v_seized,UNIX_TIMESTAMP());
 SET v_remaining=v_seized;
 -- Priority: actual player victims, then the existing virtual NPC ledger, sharing one seizure batch.
 player_return_loop: WHILE v_remaining>0 DO
  SET v_id=NULL;
  SELECT id,victim,amount-restituted,restituted,legal_part,illegal_part INTO v_id,v_victim,v_left,v_old,v_legal,v_illegal
  FROM ub_player_pickpockets WHERE attacker=v_actor AND status='completed' AND completed_at<=v_arrest AND restituted<amount ORDER BY id LIMIT 1 FOR UPDATE;
  IF v_id IS NULL THEN LEAVE player_return_loop;
  ELSE
   SET v_n=LEAST(v_left,v_remaining);
   SET v_rl=LEAST(v_old+v_n,v_legal)-LEAST(v_old,v_legal);
   SET v_ri=LEAST(GREATEST(0,v_old+v_n-v_legal),v_illegal)-LEAST(GREATEST(0,v_old-v_legal),v_illegal);
   UPDATE ub_player_pickpockets SET restituted=restituted+v_n WHERE id=v_id;
   INSERT INTO ub_player_pickpocket_returns(custody_id,pickpocket_id,victim,amount,legal_part,illegal_part,created_at)
    VALUES(p_custody,v_id,v_victim,v_n,v_rl,v_ri,UNIX_TIMESTAMP());
   SET v_remaining=v_remaining-v_n;SET v_sum=v_sum+v_n;
  END IF;
 END WHILE;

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
