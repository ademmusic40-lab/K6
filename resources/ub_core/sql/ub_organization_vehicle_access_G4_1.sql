-- G4.1: 30 default members, main-admin override, exact rank access and MUP automatic floors.
ALTER TABLE ub_organizations ALTER COLUMN member_limit SET DEFAULT 30;
ALTER TABLE ub_org_vehicles_config ADD COLUMN rank_mask SMALLINT UNSIGNED NULL,
 ADD CONSTRAINT ub_org_vehicle_mask_rule CHECK(rank_mask IS NULL OR rank_mask<=1023);

-- Preserve existing memberships. Over-limit rosters cannot add members until below the cap.
START TRANSACTION;
INSERT INTO ub_org_audit(org_id,actor,action,detail)
 SELECT id,'migration_g4_1','member_limit',CONCAT(member_limit,' -> 30') FROM ub_organizations WHERE member_limit<>30;
UPDATE ub_organizations SET member_limit=30,revision=revision+1 WHERE member_limit<>30;
INSERT INTO ub_org_audit(org_id,actor,action,detail)
 SELECT o.id,'migration_g4_1','police_ranks','Default police vehicle hierarchy; existing ranks unchanged' FROM ub_organizations o WHERE o.kind='police';
UPDATE ub_organizations SET revision=revision+1 WHERE kind='police';
INSERT INTO ub_org_ranks(org_id,rank_no,label,salary,permissions)
 SELECT o.id,r.rank_no,r.label,base.salary,4 FROM ub_organizations o JOIN ub_org_ranks base ON base.org_id=o.id AND base.rank_no=1
 CROSS JOIN (SELECT 2 AS rank_no,'Patrola' AS label UNION ALL SELECT 3,'Saobraćajac' UNION ALL SELECT 4,'Kriminalistička policija' UNION ALL SELECT 5,'Specijalna jedinica') r
 WHERE o.kind='police' AND NOT EXISTS(SELECT 1 FROM ub_org_ranks x WHERE x.org_id=o.id AND x.rank_no=r.rank_no);
COMMIT;

DELIMITER //
DROP PROCEDURE ub_org_create//
CREATE PROCEDURE ub_org_create(IN p_actor VARCHAR(50),IN p_code VARCHAR(32),IN p_label VARCHAR(80),IN p_kind VARCHAR(20),IN p_limit INT,IN p_level INT,IN p_cap INT)
BEGIN
 DECLARE v_id INT UNSIGNED;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 INSERT INTO ub_organizations(code,label,kind,member_limit,min_level,payroll_cap) VALUES(p_code,p_label,p_kind,p_limit,p_level,p_cap);
 SET v_id=LAST_INSERT_ID();
 INSERT INTO ub_org_ranks(org_id,rank_no,label,salary,permissions) VALUES(v_id,1,'Član',0,0),(v_id,10,'Lider',0,31);
 IF p_kind='police' THEN
  INSERT INTO ub_org_ranks(org_id,rank_no,label,salary,permissions) VALUES(v_id,2,'Patrola',0,4),(v_id,3,'Saobraćajac',0,4),(v_id,4,'Kriminalistička policija',0,4),(v_id,5,'Specijalna jedinica',0,4);
 END IF;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(v_id,p_actor,'create',CONCAT(p_code,' / ',p_kind));
 COMMIT;
END//
DROP PROCEDURE ub_org_configure//
CREATE PROCEDURE ub_org_configure(IN p_actor VARCHAR(50),IN p_id INT,IN p_rev BIGINT,IN p_label VARCHAR(80),IN p_kind VARCHAR(20),IN p_limit INT,IN p_level INT,IN p_cap INT,IN p_enabled INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_kind VARCHAR(20);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision,kind INTO v_rev,v_kind FROM ub_organizations WHERE id=p_id FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization changed'; END IF;
 IF v_kind<>p_kind AND EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=p_id) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Occupied category'; END IF;
 UPDATE ub_organizations SET label=p_label,kind=p_kind,member_limit=p_limit,min_level=p_level,payroll_cap=p_cap,enabled=p_enabled,revision=revision+1 WHERE id=p_id;
 IF p_kind='police' THEN
  INSERT INTO ub_org_ranks(org_id,rank_no,label,salary,permissions)
   SELECT p_id,r.rank_no,r.label,COALESCE((SELECT salary FROM ub_org_ranks WHERE org_id=p_id AND rank_no=1),0),4
   FROM (SELECT 2 AS rank_no,'Patrola' AS label UNION ALL SELECT 3,'Saobraćajac' UNION ALL SELECT 4,'Kriminalistička policija' UNION ALL SELECT 5,'Specijalna jedinica') r
   WHERE NOT EXISTS(SELECT 1 FROM ub_org_ranks WHERE org_id=p_id AND rank_no=r.rank_no);
 END IF;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_id,p_actor,'configure',CONCAT(p_label,' / ',p_kind,' / limit ',p_limit,' / level ',p_level,' / payroll cap ',p_cap,' / enabled ',p_enabled));
 COMMIT;
END//
-- A custom exact rank mask cannot leak to a subsequently recreated rank.
CREATE TRIGGER ub_org_rank_vehicle_guard BEFORE DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 IF OLD.rank_no BETWEEN 2 AND 5 AND EXISTS(SELECT 1 FROM ub_organizations WHERE id=OLD.org_id AND kind='police') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='MUP mandatory vehicle rank'; END IF;
END//
CREATE TRIGGER ub_org_rank_vehicle_cleanup AFTER DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 UPDATE ub_org_vehicles_config SET rank_mask=rank_mask & (1023 ^ (1 << (OLD.rank_no-1))) WHERE org_id=OLD.org_id AND rank_mask IS NOT NULL;
END//
CREATE PROCEDURE ub_org_vehicle_rank_set(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_model VARCHAR(32),IN p_mask INT,IN p_reset INT,IN p_role INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL;DECLARE v_kind VARCHAR(20);DECLARE v_enabled INT;DECLARE v_authority VARCHAR(50);DECLARE v_mask INT;DECLARE v_valid INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision,kind,enabled,authority_cid INTO v_rev,v_kind,v_enabled,v_authority FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR v_kind='police' OR p_role IS NULL OR p_role NOT IN(1,2,3,4) OR p_mask IS NULL OR p_mask NOT BETWEEN 0 AND 1023 OR p_reset NOT IN(0,1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or automatic rank policy';END IF;
 IF (p_role=1 AND v_authority IS NOT NULL) OR (p_role=3 AND (v_authority IS NULL OR v_authority<>p_actor)) OR (p_role=4 AND (v_enabled<>1 OR NOT EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=p_org AND citizenid=p_actor AND rank_no=10 AND leader_slot=1))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Vehicle access not authorized';END IF;
 IF NOT EXISTS(SELECT 1 FROM ub_org_vehicles_config WHERE org_id=p_org AND model=p_model) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Template missing';END IF;
 SELECT COALESCE(SUM(1 << (rank_no-1)),0) INTO v_valid FROM ub_org_ranks WHERE org_id=p_org;
 IF p_reset=0 AND (p_mask & v_valid)<>p_mask THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown rank';END IF;
 SET v_mask=IF(p_reset=1,NULL,p_mask);
 UPDATE ub_org_vehicles_config SET rank_mask=v_mask WHERE org_id=p_org AND model=p_model;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'vehicle_rank_access',CONCAT(p_model,' / mask ',COALESCE(CAST(v_mask AS CHAR),'default')));
 COMMIT;
END//
DELIMITER ;
