-- G8.3 fictional bank mission sites. No real-world security systems or data.
CREATE TABLE ub_bank_heist_sites (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,label VARCHAR(80) NOT NULL,
 entry_x DOUBLE NOT NULL,entry_y DOUBLE NOT NULL,entry_z DOUBLE NOT NULL,
 panel_x DOUBLE NULL,panel_y DOUBLE NULL,panel_z DOUBLE NULL,
 vault_x DOUBLE NULL,vault_y DOUBLE NULL,vault_z DOUBLE NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 0,revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 CONSTRAINT ub_bank_heist_site_rule CHECK(enabled IN(0,1) AND revision>=1 AND (enabled=0 OR (panel_x IS NOT NULL AND panel_y IS NOT NULL AND panel_z IS NOT NULL AND vault_x IS NOT NULL AND vault_y IS NOT NULL AND vault_z IS NOT NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_bank_heists (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,request_key VARCHAR(100) NOT NULL UNIQUE,site_id INT UNSIGNED NOT NULL,site_revision BIGINT UNSIGNED NOT NULL,
 org_id INT UNSIGNED NOT NULL,actor VARCHAR(50) NOT NULL,hacker VARCHAR(50) NULL,
 amount INT UNSIGNED NOT NULL DEFAULT 0,alert_phase ENUM('entry','vault') NOT NULL,
 created_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_bank_heist_org(org_id,created_at),INDEX ub_bank_heist_site(site_id,created_at),
 FOREIGN KEY(site_id) REFERENCES ub_bank_heist_sites(id),FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_bank_heist_rule CHECK(amount BETWEEN 1 AND 10000 AND ((alert_phase='vault' AND hacker IS NOT NULL) OR (alert_phase='entry' AND hacker IS NULL)))
) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE ub_bank_heist_settle(IN p_key VARCHAR(100),IN p_org INT UNSIGNED,IN p_actor VARCHAR(50),IN p_hacker VARCHAR(50),
 IN p_site INT UNSIGNED,IN p_revision BIGINT UNSIGNED,IN p_min INT UNSIGNED,IN p_max INT UNSIGNED)
BEGIN
 DECLARE k VARCHAR(16);DECLARE e INT;DECLARE b INT;DECLARE treasury BIGINT;DECLARE rev BIGINT DEFAULT NULL;DECLARE n INT;DECLARE ts BIGINT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_key IS NULL OR p_org IS NULL OR p_actor IS NULL OR p_hacker IS NULL OR p_min IS NULL OR p_max IS NULL OR p_min<1 OR p_max<p_min OR p_max>10000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid bank reward';END IF;
 SELECT kind,enabled,illegal_balance INTO k,e,b FROM ub_organizations WHERE id=p_org FOR UPDATE;
 SELECT revision INTO rev FROM ub_bank_heist_sites WHERE id=p_site AND enabled=1 FOR UPDATE;
 SELECT balance INTO treasury FROM ub_state_budget WHERE id=1 FOR UPDATE;
 IF k IS NULL OR k NOT IN('gang','mafia','mc') OR e<>1 OR rev IS NULL OR rev<>p_revision OR treasury IS NULL
 OR NOT EXISTS(SELECT 1 FROM ub_org_members WHERE citizenid=p_actor AND org_id=p_org) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Bank mission eligibility';END IF;
 IF p_hacker<>'' AND NOT EXISTS(SELECT 1 FROM ub_org_members m JOIN ub_illegal_specializations s ON s.citizenid=m.citizenid JOIN ub_players_meta p ON p.citizenid=m.citizenid WHERE m.citizenid=p_hacker AND m.org_id=p_org AND s.role='haker' AND p.level>=10) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Hack actor invalid';END IF;
 SET ts=UNIX_TIMESTAMP();
 IF EXISTS(SELECT 1 FROM ub_bank_heists WHERE (org_id=p_org OR site_id=p_site) AND created_at>ts-3600) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Bank cooldown';END IF;
 SET n=p_min+FLOOR(RAND()*(p_max-p_min+1));
 IF treasury<n+50000 OR b+n+(SELECT COALESCE(SUM(amount),0) FROM ub_org_finance WHERE org_id=p_org AND bucket='illegal' AND kind='deposit' AND status IN('pending','review'))>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Insufficient protected treasury or capacity';END IF;
 INSERT INTO ub_bank_heists(request_key,site_id,site_revision,org_id,actor,hacker,amount,alert_phase,created_at) VALUES(p_key,p_site,p_revision,p_org,p_actor,NULLIF(p_hacker,''),n,IF(p_hacker='','entry','vault'),ts);
 UPDATE ub_state_budget SET balance=balance-n WHERE id=1;
 UPDATE ub_organizations SET illegal_balance=illegal_balance+n WHERE id=p_org;
 INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(CONCAT('ub_core:heist:',p_key),'bank_robbery',-n,0,'ub_core');
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'bank_heist',CONCAT('$',n,' / ',IF(p_hacker='','entry','vault')));
 COMMIT;
END//
DELIMITER ;
