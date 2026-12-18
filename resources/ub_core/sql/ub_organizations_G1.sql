-- G1 organization registry. Apply once after F8 with UB writers stopped.
CREATE TABLE ub_organizations (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 code VARCHAR(32) NOT NULL UNIQUE, label VARCHAR(80) NOT NULL,
 kind ENUM('police','justice','government','legal','gang','mafia','mc') NOT NULL,
 enabled TINYINT NOT NULL DEFAULT 0, member_limit INT UNSIGNED NOT NULL DEFAULT 20,
 min_level INT UNSIGNED NOT NULL DEFAULT 0, payroll_cap INT UNSIGNED NOT NULL DEFAULT 0,
 balance INT UNSIGNED NOT NULL DEFAULT 0, revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 hq_x DOUBLE NULL,hq_y DOUBLE NULL,hq_z DOUBLE NULL,hq_w DOUBLE NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 CONSTRAINT ub_org_limits CHECK(member_limit BETWEEN 1 AND 100 AND min_level<=100 AND payroll_cap<=100000 AND balance<=1000000 AND enabled IN (0,1))
) ENGINE=InnoDB;
CREATE TABLE ub_org_ranks (
 org_id INT UNSIGNED NOT NULL, rank_no TINYINT UNSIGNED NOT NULL,
 label VARCHAR(60) NOT NULL, salary INT UNSIGNED NOT NULL DEFAULT 0, permissions INT UNSIGNED NOT NULL DEFAULT 0,
 PRIMARY KEY(org_id,rank_no), FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_org_rank_rule CHECK(rank_no BETWEEN 1 AND 10 AND salary<=5000 AND permissions<=31)
) ENGINE=InnoDB;
CREATE TABLE ub_org_members (
 citizenid VARCHAR(50) PRIMARY KEY, org_id INT UNSIGNED NOT NULL, rank_no TINYINT UNSIGNED NOT NULL,
 leader_slot TINYINT NULL, joined_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 UNIQUE KEY ub_org_one_leader(org_id,leader_slot), INDEX ub_org_membership(org_id,rank_no),
 FOREIGN KEY(org_id,rank_no) REFERENCES ub_org_ranks(org_id,rank_no),
 CONSTRAINT ub_org_member_rule CHECK((rank_no=10 AND leader_slot IS NOT NULL AND leader_slot=1) OR (rank_no<>10 AND leader_slot IS NULL))
) ENGINE=InnoDB;
CREATE TABLE ub_org_vehicles_config (
 org_id INT UNSIGNED NOT NULL, model VARCHAR(32) NOT NULL, quantity INT UNSIGNED NOT NULL,
 min_rank TINYINT UNSIGNED NOT NULL, spawn_x DOUBLE NULL,spawn_y DOUBLE NULL,spawn_z DOUBLE NULL,spawn_w DOUBLE NULL,
 PRIMARY KEY(org_id,model), FOREIGN KEY(org_id,min_rank) REFERENCES ub_org_ranks(org_id,rank_no),
 CONSTRAINT ub_org_vehicle_rule CHECK(quantity BETWEEN 1 AND 20)
) ENGINE=InnoDB;
CREATE TABLE ub_org_equipment_config (
 org_id INT UNSIGNED NOT NULL, item_name VARCHAR(64) NOT NULL, quantity INT UNSIGNED NOT NULL, min_rank TINYINT UNSIGNED NOT NULL,
 PRIMARY KEY(org_id,item_name), FOREIGN KEY(org_id,min_rank) REFERENCES ub_org_ranks(org_id,rank_no),
 CONSTRAINT ub_org_equipment_rule CHECK(quantity BETWEEN 1 AND 1000)
) ENGINE=InnoDB;
CREATE TABLE ub_org_audit (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, org_id INT UNSIGNED NOT NULL,
 actor VARCHAR(50) NOT NULL, action VARCHAR(32) NOT NULL, detail TEXT NOT NULL, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 INDEX ub_org_audit_history(org_id,id), FOREIGN KEY(org_id) REFERENCES ub_organizations(id)
) ENGINE=InnoDB;

DELIMITER //
CREATE PROCEDURE ub_org_create(IN p_actor VARCHAR(50),IN p_code VARCHAR(32),IN p_label VARCHAR(80),IN p_kind VARCHAR(20),IN p_limit INT,IN p_level INT,IN p_cap INT)
BEGIN
 DECLARE v_id INT UNSIGNED;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 INSERT INTO ub_organizations(code,label,kind,member_limit,min_level,payroll_cap) VALUES(p_code,p_label,p_kind,p_limit,p_level,p_cap);
 SET v_id=LAST_INSERT_ID();
 INSERT INTO ub_org_ranks(org_id,rank_no,label,salary,permissions) VALUES(v_id,1,'Član',0,0),(v_id,10,'Lider',0,31);
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(v_id,p_actor,'create',CONCAT(p_code,' / ',p_kind));
 COMMIT;
END//
CREATE PROCEDURE ub_org_configure(IN p_actor VARCHAR(50),IN p_id INT,IN p_rev BIGINT,IN p_label VARCHAR(80),IN p_kind VARCHAR(20),IN p_limit INT,IN p_level INT,IN p_cap INT,IN p_enabled INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_kind VARCHAR(20);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision,kind INTO v_rev,v_kind FROM ub_organizations WHERE id=p_id FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization changed'; END IF;
 IF p_limit<(SELECT COUNT(*) FROM ub_org_members WHERE org_id=p_id) OR (v_kind<>p_kind AND EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=p_id)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Member limit or occupied category'; END IF;
 UPDATE ub_organizations SET label=p_label,kind=p_kind,member_limit=p_limit,min_level=p_level,payroll_cap=p_cap,enabled=p_enabled,revision=revision+1 WHERE id=p_id;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_id,p_actor,'configure',CONCAT(p_label,' / ',p_kind,' / limit ',p_limit,' / level ',p_level,' / payroll cap ',p_cap,' / enabled ',p_enabled));
 COMMIT;
END//
CREATE PROCEDURE ub_org_hq(IN p_actor VARCHAR(50),IN p_id INT,IN p_rev BIGINT,IN p_x DOUBLE,IN p_y DOUBLE,IN p_z DOUBLE,IN p_w DOUBLE)
BEGIN
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 UPDATE ub_organizations SET hq_x=p_x,hq_y=p_y,hq_z=p_z,hq_w=p_w,revision=revision+1 WHERE id=p_id AND revision=p_rev;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization changed'; END IF;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_id,p_actor,'map_hq',CONCAT(p_x,',',p_y,',',p_z,',',p_w));
 COMMIT;
END//
CREATE PROCEDURE ub_org_rank(IN p_actor VARCHAR(50),IN p_id INT,IN p_rev BIGINT,IN p_rank INT,IN p_label VARCHAR(60),IN p_salary INT,IN p_flags INT,IN p_remove INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision INTO v_rev FROM ub_organizations WHERE id=p_id FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization changed'; END IF;
 IF p_remove=1 THEN
  IF p_rank IN(1,10) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Member/leader ranks mandatory'; END IF;
  DELETE FROM ub_org_ranks WHERE org_id=p_id AND rank_no=p_rank;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Rank not found'; END IF;
 ELSE
  INSERT INTO ub_org_ranks(org_id,rank_no,label,salary,permissions) VALUES(p_id,p_rank,p_label,p_salary,IF(p_rank=10,31,p_flags))
  ON DUPLICATE KEY UPDATE label=VALUES(label),salary=VALUES(salary),permissions=VALUES(permissions);
 END IF;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_id;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_id,p_actor,IF(p_remove=1,'rank_remove','rank_set'),CONCAT(p_rank,' / ',p_label,' / salary ',p_salary,' / permissions ',p_flags));
 COMMIT;
END//
CREATE PROCEDURE ub_org_member(IN p_actor VARCHAR(50),IN p_id INT,IN p_rev BIGINT,IN p_target VARCHAR(50),IN p_rank INT,IN p_action VARCHAR(16),IN p_admin TINYINT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_limit INT; DECLARE v_level INT; DECLARE v_enabled INT;
 DECLARE v_target_org INT DEFAULT NULL; DECLARE v_target_rank INT DEFAULT NULL; DECLARE v_actor_role INT DEFAULT NULL; DECLARE v_actor_flags INT DEFAULT NULL;
 DECLARE v_old_leader VARCHAR(50) DEFAULT '';
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision,member_limit,min_level,enabled INTO v_rev,v_limit,v_level,v_enabled FROM ub_organizations WHERE id=p_id FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization changed'; END IF;
 IF p_admin<>1 THEN
  SELECT m.rank_no,r.permissions INTO v_actor_role,v_actor_flags FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no WHERE m.citizenid=p_actor AND m.org_id=p_id;
  IF v_enabled<>1 OR v_actor_role IS NULL OR p_action<>'invite' OR (v_actor_flags & 1)=0 OR p_rank<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invitation not authorized'; END IF;
 END IF;
 IF NOT EXISTS(SELECT 1 FROM players WHERE citizenid=p_target) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Character missing'; END IF;
 SELECT org_id,rank_no INTO v_target_org,v_target_rank FROM ub_org_members WHERE citizenid=p_target FOR UPDATE;
 IF v_target_org IS NOT NULL AND v_target_org<>p_id THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Member of another organization'; END IF;
 IF p_action='remove' THEN
  IF p_admin<>1 OR v_target_org IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No member'; END IF;
  DELETE FROM ub_org_members WHERE citizenid=p_target AND org_id=p_id;
 ELSEIF p_action IN('add','invite','setrank','leader') THEN
  IF NOT EXISTS(SELECT 1 FROM ub_org_ranks WHERE org_id=p_id AND rank_no=p_rank) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Rank missing'; END IF;
  IF (p_action='leader')<>(p_rank=10) OR (p_action='setrank' AND v_target_org IS NULL)
   OR (p_action IN('add','invite') AND v_target_org IS NOT NULL) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid membership action'; END IF;
  IF v_target_rank=10 AND p_action='setrank' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Use leader transfer or removal'; END IF;
  IF v_target_org IS NULL THEN
   IF (SELECT COUNT(*) FROM ub_org_members WHERE org_id=p_id)>=v_limit OR COALESCE((SELECT level FROM ub_players_meta WHERE citizenid=p_target),0)<v_level THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Member or level limit'; END IF;
  END IF;
  IF p_action='leader' THEN
   SELECT citizenid INTO v_old_leader FROM ub_org_members WHERE org_id=p_id AND leader_slot=1;
   UPDATE ub_org_members SET rank_no=1,leader_slot=NULL WHERE org_id=p_id AND leader_slot=1 AND citizenid<>p_target;
  END IF;
  IF v_target_org IS NULL THEN
   INSERT INTO ub_org_members(citizenid,org_id,rank_no,leader_slot) VALUES(p_target,p_id,p_rank,IF(p_rank=10,1,NULL));
  ELSE
   UPDATE ub_org_members SET rank_no=p_rank,leader_slot=IF(p_rank=10,1,NULL) WHERE citizenid=p_target AND org_id=p_id;
  END IF;
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown membership action'; END IF;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_id;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_id,p_actor,CONCAT('member_',p_action),CONCAT(p_target,' / rank ',p_rank,' / old leader ',v_old_leader));
 COMMIT;
END//
CREATE PROCEDURE ub_org_vehicle(IN p_actor VARCHAR(50),IN p_id INT,IN p_rev BIGINT,IN p_model VARCHAR(32),IN p_qty INT,IN p_rank INT,IN p_remove INT,IN p_map INT,IN p_x DOUBLE,IN p_y DOUBLE,IN p_z DOUBLE,IN p_w DOUBLE)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision INTO v_rev FROM ub_organizations WHERE id=p_id FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization changed'; END IF;
 IF p_remove=1 THEN DELETE FROM ub_org_vehicles_config WHERE org_id=p_id AND model=p_model;
 ELSEIF p_map=1 THEN
  UPDATE ub_org_vehicles_config SET spawn_x=p_x,spawn_y=p_y,spawn_z=p_z,spawn_w=p_w WHERE org_id=p_id AND model=p_model;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Vehicle template missing or point unchanged'; END IF;
 ELSE
  INSERT INTO ub_org_vehicles_config(org_id,model,quantity,min_rank) VALUES(p_id,p_model,p_qty,p_rank)
   ON DUPLICATE KEY UPDATE quantity=VALUES(quantity),min_rank=VALUES(min_rank);
 END IF;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_id;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_id,p_actor,IF(p_remove=1,'vehicle_remove',IF(p_map=1,'vehicle_map','vehicle_set')),CONCAT(p_model,' / ',p_qty,' / rank ',p_rank));
 COMMIT;
END//
CREATE PROCEDURE ub_org_equipment(IN p_actor VARCHAR(50),IN p_id INT,IN p_rev BIGINT,IN p_item VARCHAR(64),IN p_qty INT,IN p_rank INT,IN p_remove INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision INTO v_rev FROM ub_organizations WHERE id=p_id FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization changed'; END IF;
 IF p_remove=1 THEN DELETE FROM ub_org_equipment_config WHERE org_id=p_id AND item_name=p_item;
 ELSE
  INSERT INTO ub_org_equipment_config(org_id,item_name,quantity,min_rank) VALUES(p_id,p_item,p_qty,p_rank)
   ON DUPLICATE KEY UPDATE quantity=VALUES(quantity),min_rank=VALUES(min_rank);
 END IF;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_id;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_id,p_actor,IF(p_remove=1,'equipment_remove','equipment_set'),CONCAT(p_item,' / ',p_qty,' / rank ',p_rank));
 COMMIT;
END//
DELIMITER ;
-- Templates, disabled until admin maps and configures them. No Qbox permissions granted.
CALL ub_org_create('migration','mup','MUP','police',40,0,0);
CALL ub_org_create('migration','pravda','Ministarstvo pravde','justice',15,0,0);
CALL ub_org_create('migration','vlada','Vlada','government',15,0,0);
