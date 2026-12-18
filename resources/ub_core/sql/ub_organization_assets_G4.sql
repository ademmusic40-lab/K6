-- G4: individually mapped parking slots, secured storage and uniform layouts.
CREATE TABLE ub_org_asset_points(
 org_id INT UNSIGNED NOT NULL, kind ENUM('equipment','uniform') NOT NULL,
 x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,w DOUBLE NOT NULL,
 PRIMARY KEY(org_id,kind), FOREIGN KEY(org_id) REFERENCES ub_organizations(id)
) ENGINE=InnoDB;
CREATE TABLE ub_org_vehicle_slots(
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,org_id INT UNSIGNED NOT NULL,model VARCHAR(32) NOT NULL,slot_no TINYINT UNSIGNED NOT NULL,
 x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,w DOUBLE NOT NULL,
 UNIQUE KEY ub_org_slot_number(org_id,model,slot_no), FOREIGN KEY(org_id,model) REFERENCES ub_org_vehicles_config(org_id,model) ON DELETE CASCADE,
 CONSTRAINT ub_org_slot_rule CHECK(slot_no BETWEEN 1 AND 20)
) ENGINE=InnoDB;
CREATE TABLE ub_org_uniforms(
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,org_id INT UNSIGNED NOT NULL,label VARCHAR(60) NOT NULL,
 model ENUM('male','female') NOT NULL,min_rank TINYINT UNSIGNED NOT NULL,appearance LONGTEXT NOT NULL,
 FOREIGN KEY(org_id,min_rank) REFERENCES ub_org_ranks(org_id,rank_no),
 CONSTRAINT ub_org_uniform_json CHECK(JSON_VALID(appearance))
) ENGINE=InnoDB;
CREATE TABLE ub_org_equipment_loans(
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,org_id INT UNSIGNED NOT NULL,citizenid VARCHAR(50) NOT NULL,item_name VARCHAR(64) NOT NULL,
 status ENUM('pending','issued','returning','returned','review') NOT NULL DEFAULT 'pending',
 active_slot TINYINT NULL DEFAULT 1,created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 UNIQUE KEY ub_org_loan_active(citizenid,item_name,active_slot),INDEX ub_org_loan_stock(org_id,item_name,active_slot),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_org_loan_state CHECK((status='returned' AND active_slot IS NULL) OR (status<>'returned' AND active_slot IS NOT NULL AND active_slot=1))
) ENGINE=InnoDB;

DELIMITER //
CREATE PROCEDURE ub_org_asset_map(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_kind VARCHAR(12),IN p_model VARCHAR(32),IN p_slot INT,IN p_x DOUBLE,IN p_y DOUBLE,IN p_z DOUBLE,IN p_w DOUBLE)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL;DECLARE v_qty INT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision INTO v_rev FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR ABS(p_x)>10000 OR ABS(p_y)>10000 OR ABS(p_z)>3000 OR p_w<0 OR p_w>360 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale mapping'; END IF;
 IF p_kind='vehicle' THEN
  SELECT quantity INTO v_qty FROM ub_org_vehicles_config WHERE org_id=p_org AND model=p_model;
  IF v_qty IS NULL OR p_slot<1 OR p_slot>v_qty OR p_slot>20 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid parking slot'; END IF;
  IF NOT EXISTS(SELECT 1 FROM ub_org_vehicle_slots WHERE org_id=p_org AND model=p_model AND slot_no=p_slot) AND ((SELECT COUNT(*) FROM ub_org_vehicle_slots WHERE org_id=p_org)>=20 OR (SELECT COUNT(*) FROM ub_org_vehicle_slots)>=200) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization or server parking limit'; END IF;
  IF EXISTS(SELECT 1 FROM ub_org_vehicle_slots WHERE NOT(org_id=p_org AND model=p_model AND slot_no=p_slot) AND (x-p_x)*(x-p_x)+(y-p_y)*(y-p_y)+(z-p_z)*(z-p_z)<16) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Parking slots overlap'; END IF;
  INSERT INTO ub_org_vehicle_slots(org_id,model,slot_no,x,y,z,w) VALUES(p_org,p_model,p_slot,p_x,p_y,p_z,p_w) ON DUPLICATE KEY UPDATE x=VALUES(x),y=VALUES(y),z=VALUES(z),w=VALUES(w);
 ELSEIF p_kind IN('equipment','uniform') THEN
  INSERT INTO ub_org_asset_points(org_id,kind,x,y,z,w) VALUES(p_org,p_kind,p_x,p_y,p_z,p_w) ON DUPLICATE KEY UPDATE x=VALUES(x),y=VALUES(y),z=VALUES(z),w=VALUES(w);
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid point'; END IF;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'asset_map',CONCAT(p_kind,' / ',p_model,' / ',p_slot,' / ',p_x,',',p_y,',',p_z));
 COMMIT;
END//
CREATE PROCEDURE ub_org_slot_remove(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_slot INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision INTO v_rev FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stale mapping'; END IF;
 DELETE FROM ub_org_vehicle_slots WHERE org_id=p_org AND id=p_slot;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Parking slot missing'; END IF;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'asset_slot_remove',p_slot);
 COMMIT;
END//
CREATE PROCEDURE ub_org_uniform_set(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_id INT,IN p_label VARCHAR(60),IN p_model VARCHAR(6),IN p_rank INT,IN p_data LONGTEXT,IN p_remove INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision INTO v_rev FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stale uniform'; END IF;
 IF p_remove=1 THEN
  DELETE FROM ub_org_uniforms WHERE id=p_id AND org_id=p_org;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Uniform missing'; END IF;
 ELSE
  IF p_model NOT IN('male','female') OR NOT JSON_VALID(p_data) OR p_rank NOT BETWEEN 1 AND 10 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid uniform'; END IF;
  IF p_id=0 THEN
   IF (SELECT COUNT(*) FROM ub_org_uniforms WHERE org_id=p_org)>=30 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Uniform limit'; END IF;
   INSERT INTO ub_org_uniforms(org_id,label,model,min_rank,appearance) VALUES(p_org,p_label,p_model,p_rank,p_data);
  ELSE
   UPDATE ub_org_uniforms SET label=p_label,min_rank=p_rank,appearance=p_data WHERE id=p_id AND org_id=p_org AND model=p_model;
   IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Uniform missing or unchanged'; END IF;
  END IF;
 END IF;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,IF(p_remove=1,'uniform_remove','uniform_set'),CONCAT(p_id,' / ',p_label));
 COMMIT;
END//
CREATE TRIGGER ub_org_gear_qty_guard BEFORE UPDATE ON ub_org_equipment_config FOR EACH ROW
BEGIN
 IF NEW.quantity<(SELECT COUNT(*) FROM ub_org_equipment_loans WHERE org_id=OLD.org_id AND item_name=OLD.item_name AND active_slot=1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Equipment still on loan'; END IF;
END//
CREATE TRIGGER ub_org_gear_delete_guard BEFORE DELETE ON ub_org_equipment_config FOR EACH ROW
BEGIN
 IF EXISTS(SELECT 1 FROM ub_org_equipment_loans WHERE org_id=OLD.org_id AND item_name=OLD.item_name AND active_slot=1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Equipment still on loan'; END IF;
END//
CREATE TRIGGER ub_org_vehicle_qty_guard AFTER UPDATE ON ub_org_vehicles_config FOR EACH ROW
BEGIN
 IF NEW.quantity<OLD.quantity THEN DELETE FROM ub_org_vehicle_slots WHERE org_id=OLD.org_id AND model=OLD.model AND slot_no>NEW.quantity;END IF;
END//
CREATE PROCEDURE ub_org_loan_begin(IN p_org INT,IN p_cid VARCHAR(50),IN p_item VARCHAR(64))
BEGIN
 DECLARE v_enabled INT DEFAULT NULL;DECLARE v_rank INT DEFAULT NULL;DECLARE v_flags INT DEFAULT NULL;DECLARE v_qty INT DEFAULT NULL;DECLARE v_min INT;DECLARE v_id BIGINT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT enabled INTO v_enabled FROM ub_organizations WHERE id=p_org FOR UPDATE;
 SELECT m.rank_no,r.permissions INTO v_rank,v_flags FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no WHERE m.org_id=p_org AND m.citizenid=p_cid;
 SELECT quantity,min_rank INTO v_qty,v_min FROM ub_org_equipment_config WHERE org_id=p_org AND item_name=p_item;
 IF v_enabled IS NULL OR v_enabled<>1 OR v_rank IS NULL OR v_flags IS NULL OR (v_flags & 8)=0 OR v_qty IS NULL OR v_rank<v_min OR NOT EXISTS(SELECT 1 FROM ub_org_asset_points WHERE org_id=p_org AND kind='equipment') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Equipment not authorized'; END IF;
 IF (SELECT COUNT(*) FROM ub_org_equipment_loans WHERE org_id=p_org AND item_name=p_item AND active_slot=1)>=v_qty OR (SELECT COUNT(*) FROM ub_org_equipment_loans WHERE citizenid=p_cid AND active_slot=1)>=12 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Equipment stock exhausted'; END IF;
 INSERT INTO ub_org_equipment_loans(org_id,citizenid,item_name) VALUES(p_org,p_cid,p_item);
 SET v_id=LAST_INSERT_ID();
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_cid,'equipment_pending',CONCAT(v_id,' / ',p_item));
 COMMIT;
END//
CREATE PROCEDURE ub_org_loan_step(IN p_id BIGINT,IN p_cid VARCHAR(50),IN p_old VARCHAR(10),IN p_new VARCHAR(10))
BEGIN
 DECLARE v_org INT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT org_id INTO v_org FROM ub_org_equipment_loans WHERE id=p_id AND citizenid=p_cid FOR UPDATE;
 IF v_org IS NULL OR NOT ((p_old='pending' AND p_new IN('issued','review')) OR (p_old='issued' AND p_new IN('returning','review')) OR (p_old='returning' AND p_new IN('returned','review'))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid loan transition'; END IF;
 UPDATE ub_org_equipment_loans SET status=p_new,active_slot=IF(p_new='returned',NULL,1) WHERE id=p_id AND citizenid=p_cid AND status=p_old;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Loan changed'; END IF;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(v_org,p_cid,CONCAT('equipment_',p_new),p_id);
 COMMIT;
END//
DELIMITER ;
