-- G8.2: atomic fictional stash raid. Uses the standard shared ox_inventory SQL storage contract.
CREATE TABLE ub_org_raids (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,request_key VARCHAR(100) NOT NULL UNIQUE,
 attacker_org INT UNSIGNED NOT NULL,victim_org INT UNSIGNED NOT NULL,actor VARCHAR(50) NOT NULL,
 weapons INT UNSIGNED NOT NULL,cash INT UNSIGNED NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_org_raid_target(victim_org,created_at),INDEX ub_org_raid_attacker(attacker_org,created_at),
 FOREIGN KEY(attacker_org) REFERENCES ub_organizations(id),FOREIGN KEY(victim_org) REFERENCES ub_organizations(id),
 CONSTRAINT ub_org_raid_rule CHECK(attacker_org<>victim_org AND weapons<=50 AND cash<=50000 AND weapons+cash>0)
) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE ub_org_raid_commit(IN p_key VARCHAR(100),IN p_actor VARCHAR(50),IN p_attacker INT UNSIGNED,IN p_victim INT UNSIGNED,
 IN p_src_before LONGTEXT,IN p_dst_before LONGTEXT,IN p_src_after LONGTEXT,IN p_dst_after LONGTEXT,IN p_qty INT UNSIGNED)
BEGIN
 DECLARE ak VARCHAR(16);DECLARE vk VARCHAR(16);DECLARE ae INT;DECLARE ve INT;DECLARE ab INT;DECLARE vb INT;
 DECLARE n INT;DECLARE ts BIGINT;DECLARE srcname VARCHAR(100);DECLARE dstname VARCHAR(100);
 DECLARE srcdata LONGTEXT;DECLARE dstdata LONGTEXT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_actor IS NULL OR p_attacker IS NULL OR p_victim IS NULL OR p_attacker=p_victim OR p_key IS NULL OR p_qty IS NULL OR p_qty>50
 OR p_src_before IS NULL OR p_dst_before IS NULL OR p_src_after IS NULL OR p_dst_after IS NULL
 OR NOT JSON_VALID(p_src_before) OR NOT JSON_VALID(p_dst_before) OR NOT JSON_VALID(p_src_after) OR NOT JSON_VALID(p_dst_after)
 OR JSON_LENGTH(p_src_after)>50 OR JSON_LENGTH(p_dst_after)>50 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid raid';END IF;
 IF p_attacker<p_victim THEN
  SELECT kind,enabled,illegal_balance INTO ak,ae,ab FROM ub_organizations WHERE id=p_attacker FOR UPDATE;
  SELECT kind,enabled,illegal_balance INTO vk,ve,vb FROM ub_organizations WHERE id=p_victim FOR UPDATE;
 ELSE
  SELECT kind,enabled,illegal_balance INTO vk,ve,vb FROM ub_organizations WHERE id=p_victim FOR UPDATE;
  SELECT kind,enabled,illegal_balance INTO ak,ae,ab FROM ub_organizations WHERE id=p_attacker FOR UPDATE;
 END IF;
 IF ak IS NULL OR vk IS NULL OR ak NOT IN('gang','mafia','mc') OR vk NOT IN('gang','mafia','mc') OR ae<>1 OR ve<>1
 OR NOT EXISTS(SELECT 1 FROM ub_org_members m JOIN ub_illegal_specializations s ON s.citizenid=m.citizenid JOIN ub_players_meta p ON p.citizenid=m.citizenid WHERE m.citizenid=p_actor AND m.org_id=p_attacker AND s.role='provalnik' AND p.level>=6)
 OR NOT EXISTS(SELECT 1 FROM ub_org_asset_points WHERE org_id=p_attacker AND kind='equipment')
 OR NOT EXISTS(SELECT 1 FROM ub_org_asset_points WHERE org_id=p_victim AND kind='equipment') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Rival or specialization invalid';END IF;
 SET ts=UNIX_TIMESTAMP();
 IF EXISTS(SELECT 1 FROM ub_org_raids WHERE (victim_org=p_victim OR attacker_org=p_attacker) AND created_at>ts-3600) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Raid cooldown';END IF;
 SET n=FLOOR(vb/20);
 IF n+p_qty=0 OR ab+n+(SELECT COALESCE(SUM(amount),0) FROM ub_org_finance WHERE org_id=p_attacker AND bucket='illegal' AND kind='deposit' AND status IN('pending','review'))>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No loot or destination capacity';END IF;
 SET srcname=CONCAT('ub_org_shared_',p_victim);SET dstname=CONCAT('ub_org_shared_',p_attacker);
 INSERT IGNORE INTO ox_inventory(owner,name,data) VALUES('',srcname,NULL),('',dstname,NULL);
 IF p_attacker<p_victim THEN
  SELECT COALESCE(data,'[]') INTO dstdata FROM ox_inventory WHERE owner='' AND name=dstname FOR UPDATE;
  SELECT COALESCE(data,'[]') INTO srcdata FROM ox_inventory WHERE owner='' AND name=srcname FOR UPDATE;
 ELSE
  SELECT COALESCE(data,'[]') INTO srcdata FROM ox_inventory WHERE owner='' AND name=srcname FOR UPDATE;
  SELECT COALESCE(data,'[]') INTO dstdata FROM ox_inventory WHERE owner='' AND name=dstname FOR UPDATE;
 END IF;
 IF BINARY srcdata<>BINARY p_src_before OR BINARY dstdata<>BINARY p_dst_before THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stash snapshot changed';END IF;
 UPDATE ox_inventory SET data=p_src_after WHERE owner='' AND name=srcname;
 UPDATE ox_inventory SET data=p_dst_after WHERE owner='' AND name=dstname;
 UPDATE ub_organizations SET illegal_balance=illegal_balance-n WHERE id=p_victim;
 UPDATE ub_organizations SET illegal_balance=illegal_balance+n WHERE id=p_attacker;
 INSERT INTO ub_org_raids(request_key,attacker_org,victim_org,actor,weapons,cash,created_at) VALUES(p_key,p_attacker,p_victim,p_actor,p_qty,n,ts);
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_victim,p_actor,'base_raid_lost',CONCAT(p_qty,' weapons / $',n)),(p_attacker,p_actor,'base_raid_gain',CONCAT(p_qty,' weapons / $',n));
 COMMIT;
END//
DELIMITER ;
