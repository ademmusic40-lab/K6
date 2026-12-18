-- G8.1 fictional rival-organization vehicle ransom. Ownership never changes.
CREATE TABLE ub_org_ransoms (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, request_key VARCHAR(100) NOT NULL UNIQUE,
 slot_id INT UNSIGNED NOT NULL, attacker_org INT UNSIGNED NOT NULL,victim_org INT UNSIGNED NOT NULL,actor VARCHAR(50) NOT NULL,
 model VARCHAR(32) NOT NULL,amount INT UNSIGNED NOT NULL,
 status ENUM('reserved','driving','offered','paid','declined','expired','cancelled') NOT NULL DEFAULT 'reserved',
 active_slot TINYINT NULL DEFAULT 1,created_at BIGINT UNSIGNED NOT NULL,expires_at BIGINT UNSIGNED NOT NULL,
 answered_by VARCHAR(50) NULL,finished_at BIGINT UNSIGNED NULL,
 UNIQUE KEY ub_ransom_vehicle_active(slot_id,active_slot), UNIQUE KEY ub_ransom_attacker_active(attacker_org,active_slot),
 UNIQUE KEY ub_ransom_victim_active(victim_org,active_slot),
 INDEX ub_ransom_victim_history(victim_org,created_at),
 FOREIGN KEY(attacker_org) REFERENCES ub_organizations(id),FOREIGN KEY(victim_org) REFERENCES ub_organizations(id),
 CONSTRAINT ub_ransom_rule CHECK(attacker_org<>victim_org AND amount BETWEEN 1 AND 10000 AND expires_at>=created_at
 AND ((status IN('reserved','driving','offered') AND active_slot IS NOT NULL AND active_slot=1 AND finished_at IS NULL)
 OR (status IN('paid','declined','expired','cancelled') AND active_slot IS NULL AND finished_at IS NOT NULL)))
) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE ub_org_ransom_prepare(IN p_key VARCHAR(100),IN p_actor VARCHAR(50),IN p_attacker INT UNSIGNED,IN p_victim INT UNSIGNED,
 IN p_slot INT UNSIGNED,IN p_amount INT UNSIGNED,IN p_seconds INT UNSIGNED)
BEGIN
 DECLARE ak VARCHAR(16);DECLARE vk VARCHAR(16);DECLARE ae INT;DECLARE ve INT;DECLARE m VARCHAR(32) DEFAULT NULL;DECLARE n BIGINT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_attacker IS NULL OR p_victim IS NULL OR p_actor IS NULL OR p_slot IS NULL OR p_amount IS NULL OR p_seconds IS NULL OR p_attacker=p_victim OR p_amount NOT BETWEEN 1 AND 10000 OR p_seconds NOT BETWEEN 20 AND 1800 OR p_key IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid ransom';END IF;
 IF p_attacker<p_victim THEN
  SELECT kind,enabled INTO ak,ae FROM ub_organizations WHERE id=p_attacker FOR UPDATE;
  SELECT kind,enabled INTO vk,ve FROM ub_organizations WHERE id=p_victim FOR UPDATE;
 ELSE
  SELECT kind,enabled INTO vk,ve FROM ub_organizations WHERE id=p_victim FOR UPDATE;
  SELECT kind,enabled INTO ak,ae FROM ub_organizations WHERE id=p_attacker FOR UPDATE;
 END IF;
 IF ak IS NULL OR vk IS NULL OR ak NOT IN('gang','mafia','mc') OR vk NOT IN('gang','mafia','mc') OR ae<>1 OR ve<>1
 OR NOT EXISTS(SELECT 1 FROM ub_org_members a JOIN ub_illegal_specializations s ON s.citizenid=a.citizenid JOIN ub_players_meta p ON p.citizenid=a.citizenid WHERE a.citizenid=p_actor AND a.org_id=p_attacker AND s.role='obijac_auta' AND p.level>=8)
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Rivals required';END IF;
 SELECT s.model INTO m FROM ub_org_vehicle_slots s JOIN ub_org_vehicles_config v ON v.org_id=s.org_id AND v.model=s.model WHERE s.id=p_slot AND s.org_id=p_victim AND s.slot_no<=v.quantity FOR UPDATE;
 IF m IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid fleet slot';END IF;
 SET n=UNIX_TIMESTAMP();
 IF EXISTS(SELECT 1 FROM ub_org_ransoms WHERE victim_org=p_victim AND (active_slot=1 OR created_at>n-3600)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Target cooldown';END IF;
 INSERT INTO ub_org_ransoms(request_key,slot_id,attacker_org,victim_org,actor,model,amount,created_at,expires_at)
 VALUES(p_key,p_slot,p_attacker,p_victim,p_actor,m,p_amount,n,n+p_seconds);
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_attacker,p_actor,'ransom_start',CONCAT('slot ',p_slot));
 COMMIT;
END//
CREATE PROCEDURE ub_org_ransom_answer(IN p_id BIGINT UNSIGNED,IN p_payer VARCHAR(50),IN p_pay TINYINT)
BEGIN
 DECLARE a INT UNSIGNED;DECLARE v INT UNSIGNED;DECLARE ak VARCHAR(16);DECLARE vk VARCHAR(16);DECLARE ae INT;DECLARE ve INT;
 DECLARE ab INT;DECLARE vb INT;DECLARE authority VARCHAR(50);DECLARE am VARCHAR(16);DECLARE st VARCHAR(16);DECLARE n INT;
 DECLARE deadline BIGINT;DECLARE thief VARCHAR(50);DECLARE slotid INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT attacker_org,victim_org INTO a,v FROM ub_org_ransoms WHERE id=p_id;
 IF a IS NULL OR v IS NULL OR p_payer IS NULL OR p_pay IS NULL OR p_pay NOT IN(0,1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown ransom';END IF;
 IF a<v THEN
  SELECT kind,enabled,illegal_balance INTO ak,ae,ab FROM ub_organizations WHERE id=a FOR UPDATE;
  SELECT kind,enabled,illegal_balance,authority_cid,authority_mode INTO vk,ve,vb,authority,am FROM ub_organizations WHERE id=v FOR UPDATE;
 ELSE
  SELECT kind,enabled,illegal_balance,authority_cid,authority_mode INTO vk,ve,vb,authority,am FROM ub_organizations WHERE id=v FOR UPDATE;
  SELECT kind,enabled,illegal_balance INTO ak,ae,ab FROM ub_organizations WHERE id=a FOR UPDATE;
 END IF;
 SELECT status,amount,expires_at,actor,slot_id INTO st,n,deadline,thief,slotid FROM ub_org_ransoms WHERE id=p_id FOR UPDATE;
 IF st IS NULL OR st<>'offered' OR deadline<=UNIX_TIMESTAMP() OR ae<>1 OR ve<>1 OR ak NOT IN('gang','mafia','mc') OR vk NOT IN('gang','mafia','mc')
 OR NOT EXISTS(SELECT 1 FROM ub_org_members WHERE citizenid=thief AND org_id=a)
 OR NOT EXISTS(SELECT 1 FROM ub_org_vehicle_slots WHERE id=slotid AND org_id=v)
 OR NOT (COALESCE(authority=p_payer AND am IN('private','delegate'),0) OR EXISTS(SELECT 1 FROM ub_org_members WHERE citizenid=p_payer AND org_id=v AND rank_no=10 AND leader_slot=1))
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Offer expired or authority unavailable';END IF;
 IF p_pay=1 THEN
  IF vb<n OR ab+n>1000000 OR ab+n+(SELECT COALESCE(SUM(amount),0) FROM ub_org_finance WHERE org_id=a AND bucket='illegal' AND kind='deposit' AND status IN('pending','review'))>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Insufficient treasury or destination capacity';END IF;
  UPDATE ub_organizations SET illegal_balance=illegal_balance-n WHERE id=v;
  UPDATE ub_organizations SET illegal_balance=illegal_balance+n WHERE id=a;
 END IF;
 UPDATE ub_org_ransoms SET status=IF(p_pay=1,'paid','declined'),active_slot=NULL,answered_by=p_payer,finished_at=UNIX_TIMESTAMP() WHERE id=p_id;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(v,p_payer,IF(p_pay=1,'ransom_paid','ransom_declined'),CONCAT('#',p_id,' / $',n)),(a,p_payer,IF(p_pay=1,'ransom_received','ransom_declined'),CONCAT('#',p_id,' / $',n));
 COMMIT;
END//
DELIMITER ;
