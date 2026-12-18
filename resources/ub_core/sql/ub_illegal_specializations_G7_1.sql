-- G7.1: selection only, not earnings or execution of illegal missions.
CREATE TABLE ub_illegal_specializations (
 citizenid VARCHAR(50) PRIMARY KEY,
 role ENUM('dzeparos','provalnik','obijac_auta','diler_droge','haker') NULL,
 selected_at BIGINT UNSIGNED NOT NULL,revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 CONSTRAINT ub_illegal_role_revision CHECK(revision>=1)
) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE ub_illegal_role_choose(IN p_cid VARCHAR(50),IN p_role VARCHAR(24),IN p_rev BIGINT UNSIGNED)
BEGIN
 DECLARE v_level INT DEFAULT NULL;DECLARE v_rev BIGINT DEFAULT NULL;DECLARE v_last BIGINT DEFAULT NULL;DECLARE v_role VARCHAR(24);
 DECLARE v_orgkind VARCHAR(16) DEFAULT NULL;DECLARE v_enabled INT DEFAULT NULL;DECLARE v_now BIGINT;DECLARE v_min INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SET v_now=UNIX_TIMESTAMP();
 SELECT level INTO v_level FROM ub_players_meta WHERE citizenid=p_cid FOR UPDATE;
 IF v_level IS NULL OR p_rev IS NULL OR p_role IS NULL OR p_role NOT IN('','dzeparos','provalnik','obijac_auta','diler_droge','haker') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid role request';END IF;
 SELECT role,revision,selected_at INTO v_role,v_rev,v_last FROM ub_illegal_specializations WHERE citizenid=p_cid FOR UPDATE;
 IF COALESCE(v_rev,0)<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stale role selection';END IF;
 IF p_role='' THEN
  IF v_role IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No selected role';END IF;
  UPDATE ub_illegal_specializations SET role=NULL,revision=revision+1 WHERE citizenid=p_cid;
 ELSE
  IF v_role=p_role OR (v_last IS NOT NULL AND v_last+3600>v_now) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Role switch cooldown';END IF;
  SET v_min=CASE p_role WHEN 'dzeparos' THEN 4 WHEN 'provalnik' THEN 6 WHEN 'obijac_auta' THEN 8 WHEN 'diler_droge' THEN 6 WHEN 'haker' THEN 10 END;
  SELECT o.kind,o.enabled INTO v_orgkind,v_enabled FROM ub_org_members m JOIN ub_organizations o ON o.id=m.org_id WHERE m.citizenid=p_cid;
  IF v_level<v_min OR v_orgkind IN('police','justice','government','legal') OR (p_role='diler_droge' AND (v_orgkind IS NULL OR v_orgkind<>'gang' OR v_enabled<>1)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Role requirements not fulfilled';END IF;
  INSERT INTO ub_illegal_specializations(citizenid,role,selected_at) VALUES(p_cid,p_role,v_now)
  ON DUPLICATE KEY UPDATE role=VALUES(role),selected_at=VALUES(selected_at),revision=revision+1;
 END IF;
 COMMIT;
END//
-- UB membership transitions invalidate illegal role selections even if client never opens NUI.
CREATE TRIGGER ub_illegal_role_member_join AFTER INSERT ON ub_org_members FOR EACH ROW
BEGIN
 IF EXISTS(SELECT 1 FROM ub_organizations WHERE id=NEW.org_id AND kind IN('police','justice','government','legal')) THEN
  UPDATE ub_illegal_specializations SET role=NULL,revision=revision+1 WHERE citizenid=NEW.citizenid AND role IS NOT NULL;
 END IF;
END//
CREATE TRIGGER ub_illegal_role_member_change AFTER UPDATE ON ub_org_members FOR EACH ROW
BEGIN
 IF NEW.org_id<>OLD.org_id AND EXISTS(SELECT 1 FROM ub_organizations WHERE id=NEW.org_id AND kind IN('police','justice','government','legal')) THEN
  UPDATE ub_illegal_specializations SET role=NULL,revision=revision+1 WHERE citizenid=NEW.citizenid AND role IS NOT NULL;
 END IF;
END//
CREATE TRIGGER ub_illegal_role_org_type AFTER UPDATE ON ub_organizations FOR EACH ROW
BEGIN
 IF NEW.kind<>OLD.kind AND NEW.kind IN('police','justice','government','legal') THEN
  UPDATE ub_illegal_specializations s JOIN ub_org_members m ON m.citizenid=s.citizenid SET s.role=NULL,s.revision=s.revision+1 WHERE m.org_id=NEW.id AND s.role IS NOT NULL;
 END IF;
END//
DELIMITER ;
