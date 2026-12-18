-- G8.5.1: Bank categories and server-authoritative in-game loot. Old receipts stay unclassified.
ALTER TABLE ub_bank_heist_sites ADD COLUMN bank_type ENUM('rural','urban') NOT NULL DEFAULT 'rural';
ALTER TABLE ub_bank_heists ADD COLUMN bank_type ENUM('rural','urban') NULL DEFAULT NULL;
ALTER TABLE ub_bank_heists DROP CONSTRAINT ub_bank_heist_rule;
ALTER TABLE ub_bank_heists ADD CONSTRAINT ub_bank_heist_rule CHECK(
 ((bank_type IS NULL AND amount BETWEEN 1 AND 10000) OR
  (bank_type IS NOT NULL AND ((bank_type='rural' AND amount BETWEEN 5000 AND 8000) OR (bank_type='urban' AND amount BETWEEN 18000 AND 25000))))
 AND ((alert_phase='vault' AND hacker IS NOT NULL) OR (alert_phase='entry' AND hacker IS NULL))
);
DELIMITER //
DROP PROCEDURE IF EXISTS ub_bank_heist_settle//
CREATE PROCEDURE ub_bank_heist_settle(IN p_key VARCHAR(100),IN p_org INT UNSIGNED,IN p_actor VARCHAR(50),IN p_hacker VARCHAR(50),
 IN p_site INT UNSIGNED,IN p_revision BIGINT UNSIGNED)
BEGIN
 DECLARE k VARCHAR(16);DECLARE e INT;DECLARE b INT;DECLARE treasury BIGINT;DECLARE rev BIGINT DEFAULT NULL;DECLARE n INT;DECLARE ts BIGINT;DECLARE btype VARCHAR(8) DEFAULT NULL;DECLARE lo INT;DECLARE hi INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_key IS NULL OR p_org IS NULL OR p_actor IS NULL OR p_hacker IS NULL OR p_site IS NULL OR p_revision IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid bank reward';END IF;
 SELECT kind,enabled,illegal_balance INTO k,e,b FROM ub_organizations WHERE id=p_org FOR UPDATE;
 SELECT revision,bank_type INTO rev,btype FROM ub_bank_heist_sites WHERE id=p_site AND enabled=1 FOR UPDATE;
 SELECT balance INTO treasury FROM ub_state_budget WHERE id=1 FOR UPDATE;
 IF k IS NULL OR k NOT IN('gang','mafia','mc') OR e<>1 OR rev IS NULL OR rev<>p_revision OR treasury IS NULL
 OR NOT EXISTS(SELECT 1 FROM ub_org_members WHERE citizenid=p_actor AND org_id=p_org) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Bank mission eligibility';END IF;
 IF p_hacker<>'' AND NOT EXISTS(SELECT 1 FROM ub_org_members m JOIN ub_illegal_specializations s ON s.citizenid=m.citizenid JOIN ub_players_meta p ON p.citizenid=m.citizenid WHERE m.citizenid=p_hacker AND m.org_id=p_org AND s.role='haker' AND p.level>=10) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Hack actor invalid';END IF;
 SET ts=UNIX_TIMESTAMP();
 IF EXISTS(SELECT 1 FROM ub_bank_heists WHERE (org_id=p_org OR site_id=p_site) AND created_at>ts-3600) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Bank cooldown';END IF;
 IF btype='rural' THEN SET lo=5000;SET hi=8000;
 ELSEIF btype='urban' THEN SET lo=18000;SET hi=25000;
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid bank type';END IF;
 SET n=lo+FLOOR(RAND()*(hi-lo+1));
 IF treasury<n+50000 OR b+n+(SELECT COALESCE(SUM(amount),0) FROM ub_org_finance WHERE org_id=p_org AND bucket='illegal' AND kind='deposit' AND status IN('pending','review'))>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Insufficient protected treasury or capacity';END IF;
 INSERT INTO ub_bank_heists(request_key,site_id,site_revision,org_id,actor,hacker,amount,alert_phase,created_at,bank_type) VALUES(p_key,p_site,p_revision,p_org,p_actor,NULLIF(p_hacker,''),n,IF(p_hacker='','entry','vault'),ts,btype);
 UPDATE ub_state_budget SET balance=balance-n WHERE id=1;
 UPDATE ub_organizations SET illegal_balance=illegal_balance+n WHERE id=p_org;
 INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(CONCAT('ub_core:heist:',p_key),'bank_robbery',-n,0,'ub_core');
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'bank_heist',CONCAT('$',n,' / ',btype,' / ',IF(p_hacker='','entry','vault')));
 COMMIT;
END//
DELIMITER ;
