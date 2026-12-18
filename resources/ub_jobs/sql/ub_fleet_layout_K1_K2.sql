-- K1/K2: one persistent revision per canonical civil job parking slot, with transactional history.
CREATE TABLE ub_job_fleet_control (
 id TINYINT UNSIGNED PRIMARY KEY,
 CONSTRAINT ub_fleet_control_rule CHECK(id=1)
) ENGINE=InnoDB;
INSERT INTO ub_job_fleet_control(id) VALUES(1);
CREATE TABLE ub_job_fleet_layout (
 job VARCHAR(32) NOT NULL,slot_no TINYINT UNSIGNED NOT NULL,
 mode ENUM('mapped','disabled','draft') NOT NULL,
 x DOUBLE NULL,y DOUBLE NULL,z DOUBLE NULL,w DOUBLE NULL,
 revision BIGINT UNSIGNED NOT NULL,updated_by VARCHAR(50) NOT NULL,updated_at BIGINT UNSIGNED NOT NULL,
 PRIMARY KEY(job,slot_no),
 CONSTRAINT ub_fleet_layout_rule CHECK(slot_no BETWEEN 1 AND 20 AND revision>=1 AND (
  (mode='mapped' AND x IS NOT NULL AND y IS NOT NULL AND z IS NOT NULL AND w IS NOT NULL AND x BETWEEN -10000 AND 10000 AND y BETWEEN -10000 AND 10000 AND z BETWEEN -3000 AND 3000 AND w>=0 AND w<360)
  OR (mode IN('disabled','draft') AND x IS NULL AND y IS NULL AND z IS NULL AND w IS NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_job_fleet_history (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,job VARCHAR(32) NOT NULL,slot_no TINYINT UNSIGNED NOT NULL,revision BIGINT UNSIGNED NOT NULL,
 actor VARCHAR(50) NOT NULL,reason VARCHAR(180) NOT NULL,mode ENUM('mapped','disabled','draft') NOT NULL,
 x DOUBLE NULL,y DOUBLE NULL,z DOUBLE NULL,w DOUBLE NULL,created_at BIGINT UNSIGNED NOT NULL,
 UNIQUE KEY ub_fleet_history_revision(job,slot_no,revision),
 FOREIGN KEY(job,slot_no) REFERENCES ub_job_fleet_layout(job,slot_no)
) ENGINE=InnoDB;

DELIMITER //
CREATE PROCEDURE ub_job_fleet_map(IN p_job VARCHAR(32),IN p_slot INT,IN p_expected BIGINT UNSIGNED,IN p_mode VARCHAR(12),IN p_x DOUBLE,IN p_y DOUBLE,IN p_z DOUBLE,IN p_w DOUBLE,IN p_actor VARCHAR(50),IN p_reason VARCHAR(180),IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_lock INT DEFAULT NULL;DECLARE v_rev BIGINT UNSIGNED DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT id INTO v_lock FROM ub_job_fleet_control WHERE id=1 FOR UPDATE;
 IF v_lock IS NULL OR p_job IS NULL OR p_job NOT REGEXP '^[a-z_]{1,32}$' OR p_slot IS NULL OR p_slot NOT BETWEEN 1 AND 20 OR p_expected IS NULL OR p_expected>=9007199254740991 OR p_mode IS NULL OR p_mode NOT IN('mapped','disabled','draft') OR p_actor IS NULL OR CHAR_LENGTH(p_actor)<1 OR p_reason IS NULL OR CHAR_LENGTH(p_reason)<3 OR p_now IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid fleet mapping';END IF;
 SELECT COALESCE(MAX(revision),0) INTO v_rev FROM ub_job_fleet_layout WHERE job=p_job AND slot_no=p_slot;
 IF p_expected<>v_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stale fleet mapping';END IF;
 IF p_mode='mapped' THEN
  IF p_x IS NULL OR p_y IS NULL OR p_z IS NULL OR p_w IS NULL OR ABS(p_x)>10000 OR ABS(p_y)>10000 OR ABS(p_z)>3000 OR p_w<0 OR p_w>=360 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid location';END IF;
  IF EXISTS(SELECT 1 FROM ub_job_fleet_layout WHERE mode='mapped' AND NOT(job=p_job AND slot_no=p_slot) AND POW(x-p_x,2)+POW(y-p_y,2)+POW(z-p_z,2)<16)
   OR EXISTS(SELECT 1 FROM ub_org_vehicle_slots WHERE POW(x-p_x,2)+POW(y-p_y,2)+POW(z-p_z,2)<16) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Parking overlap';END IF;
 ELSE SET p_x=NULL;SET p_y=NULL;SET p_z=NULL;SET p_w=NULL;END IF;
 INSERT INTO ub_job_fleet_layout(job,slot_no,mode,x,y,z,w,revision,updated_by,updated_at) VALUES(p_job,p_slot,p_mode,p_x,p_y,p_z,p_w,v_rev+1,p_actor,p_now)
 ON DUPLICATE KEY UPDATE mode=VALUES(mode),x=VALUES(x),y=VALUES(y),z=VALUES(z),w=VALUES(w),revision=VALUES(revision),updated_by=VALUES(updated_by),updated_at=VALUES(updated_at);
 INSERT INTO ub_job_fleet_history(job,slot_no,revision,actor,reason,mode,x,y,z,w,created_at) VALUES(p_job,p_slot,v_rev+1,p_actor,p_reason,p_mode,p_x,p_y,p_z,p_w,p_now);
 COMMIT;
END//
-- Organization mapping also respects verified civil parking, even via the existing owner/admin menu.
CREATE TRIGGER ub_org_slot_civil_insert BEFORE INSERT ON ub_org_vehicle_slots FOR EACH ROW
BEGIN
 DECLARE v_lock INT;
 SELECT id INTO v_lock FROM ub_job_fleet_control WHERE id=1 FOR UPDATE;
 IF EXISTS(SELECT 1 FROM ub_job_fleet_layout WHERE mode='mapped' AND POW(x-NEW.x,2)+POW(y-NEW.y,2)+POW(z-NEW.z,2)<16) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Civil parking overlap';END IF;
END//
CREATE TRIGGER ub_org_slot_civil_update BEFORE UPDATE ON ub_org_vehicle_slots FOR EACH ROW
BEGIN
 DECLARE v_lock INT;
 SELECT id INTO v_lock FROM ub_job_fleet_control WHERE id=1 FOR UPDATE;
 IF EXISTS(SELECT 1 FROM ub_job_fleet_layout WHERE mode='mapped' AND POW(x-NEW.x,2)+POW(y-NEW.y,2)+POW(z-NEW.z,2)<16) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Civil parking overlap';END IF;
END//
DELIMITER ;
