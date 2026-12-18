-- CLEAN Qbox schema only. MariaDB 10.5+; run with a SQL client that stops on errors, NEVER --force.
-- SELECT the correct DB, back up first, stop FXServer. This preflight refuses an existing UB deployment.
DROP PROCEDURE IF EXISTS ub_e53_install_preflight;
DELIMITER //
CREATE PROCEDURE ub_e53_install_preflight()
BEGIN
 IF NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='players' AND COLUMN_NAME='citizenid') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Missing framework column players.citizenid'; END IF;
 IF NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='players' AND COLUMN_NAME='charinfo') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Missing framework column players.charinfo'; END IF;
 IF NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='player_vehicles' AND COLUMN_NAME='id') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Missing framework column player_vehicles.id'; END IF;
 IF NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='player_vehicles' AND COLUMN_NAME='license') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Missing framework column player_vehicles.license'; END IF;
 IF NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='player_vehicles' AND COLUMN_NAME='citizenid') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Missing framework column player_vehicles.citizenid'; END IF;
 IF NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='player_vehicles' AND COLUMN_NAME='vehicle') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Missing framework column player_vehicles.vehicle'; END IF;
 IF NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='player_vehicles' AND COLUMN_NAME='hash') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Missing framework column player_vehicles.hash'; END IF;
 IF NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='player_vehicles' AND COLUMN_NAME='mods') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Missing framework column player_vehicles.mods'; END IF;
 IF NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='player_vehicles' AND COLUMN_NAME='plate') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Missing framework column player_vehicles.plate'; END IF;
 IF NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='player_vehicles' AND COLUMN_NAME='state') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Missing framework column player_vehicles.state'; END IF;
 IF EXISTS (SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND LEFT(TABLE_NAME,3)='ub_') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Existing UB install. Use migration order; do not run clean installer.'; END IF;
 IF EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='player_vehicles' AND (LEFT(COLUMN_NAME,3)='ub_' OR COLUMN_NAME IN ('slot_cmd','stored_garage_id','park_x','park_y','park_z','park_w'))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Existing vehicle migration. Review existing schema.'; END IF;
 IF EXISTS (SELECT UPPER(REPLACE(plate,' ','')) FROM player_vehicles GROUP BY UPPER(REPLACE(plate,' ','')) HAVING COUNT(*)>1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Duplicate normalized plates. Resolve manually.'; END IF;
 IF EXISTS (SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN ('players','player_vehicles') AND ENGINE<>'InnoDB') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Framework tables must use InnoDB.'; END IF;
 IF UPPER(@@default_storage_engine)<>'INNODB' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Default storage engine must be InnoDB'; END IF;
END//
DELIMITER ;
CALL ub_e53_install_preflight();
DROP PROCEDURE ub_e53_install_preflight;


-- === sql/ub_schema.sql ===
-- United Balkan — SQL šema (generisana iz upita u kodu; originalna arhiva nije imala nijednu tabelu)
-- Pokreni jednom u svojoj bazi (HeidiSQL / phpMyAdmin). Preporučeno MariaDB 10.5+.
-- Koristi IF NOT EXISTS, pa je sigurno pokrenuti više puta.

CREATE TABLE IF NOT EXISTS `ub_players_meta` (
  `citizenid` VARCHAR(50) NOT NULL PRIMARY KEY,
  `level` INT NOT NULL DEFAULT 1,
  `respect` INT NOT NULL DEFAULT 0,
  `payday_minutes` INT NOT NULL DEFAULT 0,
  `spawn_type` VARCHAR(20) NOT NULL DEFAULT 'harmony',
  `jail_seconds` INT NOT NULL DEFAULT 0,
  `married_to` VARCHAR(100) DEFAULT NULL,
  `phone_credit` INT NOT NULL DEFAULT 0,
  `has_phonebook` TINYINT(1) NOT NULL DEFAULT 0,
  `gold_grams` INT NOT NULL DEFAULT 0,
  `diamonds` INT NOT NULL DEFAULT 0,
  `casino_chips` INT NOT NULL DEFAULT 0,
  `org_ban_paydays` INT NOT NULL DEFAULT 0,
  `rented_prop_id` INT DEFAULT NULL,
  `warns` INT NOT NULL DEFAULT 0,
  `vip_tier` INT NOT NULL DEFAULT 0,
  `vip_expires` BIGINT NOT NULL DEFAULT 0,
  `vip_plate_used` TINYINT(1) NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `ub_licenses` (
  `citizenid` VARCHAR(50) NOT NULL PRIMARY KEY,
  `cat_a` TINYINT(1) NOT NULL DEFAULT 0,
  `cat_b` TINYINT(1) NOT NULL DEFAULT 0,
  `cat_c` TINYINT(1) NOT NULL DEFAULT 0,
  `boat` TINYINT(1) NOT NULL DEFAULT 0,
  `flight` TINYINT(1) NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `ub_properties` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `slot_cmd` VARCHAR(20) NOT NULL DEFAULT 'kuca',
  `sub_type` VARCHAR(30) DEFAULT NULL,
  `label` VARCHAR(150) NOT NULL DEFAULT '',
  `owner` VARCHAR(50) DEFAULT NULL,
  `min_level` INT NOT NULL DEFAULT 1,
  `price` INT NOT NULL DEFAULT 0,
  `rent_price` INT NOT NULL DEFAULT 0,
  `enter_x` DOUBLE NOT NULL DEFAULT 0, `enter_y` DOUBLE NOT NULL DEFAULT 0,
  `enter_z` DOUBLE NOT NULL DEFAULT 0, `enter_w` DOUBLE NOT NULL DEFAULT 0,
  `locked` TINYINT(1) NOT NULL DEFAULT 1,
  `safe_cash` INT NOT NULL DEFAULT 0,
  `safe_gold` INT NOT NULL DEFAULT 0,
  `safe_diamonds` INT NOT NULL DEFAULT 0,
  `stock` INT NOT NULL DEFAULT 0,
  `has_alarm` TINYINT(1) NOT NULL DEFAULT 0,
  `alarm_active` TINYINT(1) NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `ub_garages` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `label` VARCHAR(150) NOT NULL DEFAULT '',
  `garage_type` VARCHAR(30) DEFAULT NULL,
  `owner` VARCHAR(50) DEFAULT NULL,
  `min_level` INT NOT NULL DEFAULT 1,
  `price` INT NOT NULL DEFAULT 0,
  `linked_prop_id` INT DEFAULT NULL,
  `enter_x` DOUBLE NOT NULL DEFAULT 0, `enter_y` DOUBLE NOT NULL DEFAULT 0,
  `enter_z` DOUBLE NOT NULL DEFAULT 0, `enter_w` DOUBLE NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `ub_jewelry_catalog` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `category` VARCHAR(30) NOT NULL,
  `item_name` VARCHAR(100) NOT NULL,
  `price` INT NOT NULL DEFAULT 0,
  `drawable_id` INT NOT NULL DEFAULT 0,
  `texture_id` INT NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `ub_player_accessories` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `citizenid` VARCHAR(50) NOT NULL,
  `category` VARCHAR(30) NOT NULL,
  `item_name` VARCHAR(100) NOT NULL,
  `price` INT NOT NULL DEFAULT 0,
  `drawable_id` INT NOT NULL DEFAULT 0,
  `texture_id` INT NOT NULL DEFAULT 0,
  `equipped` TINYINT(1) NOT NULL DEFAULT 0,
  `location` VARCHAR(30) NOT NULL DEFAULT 'player',
  `location_id` INT DEFAULT NULL,
  KEY `idx_acc_cid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `ub_player_rever` (
  `citizenid` VARCHAR(50) NOT NULL,
  `slot_id` INT NOT NULL,
  `weapon_name` VARCHAR(60) NOT NULL,
  `ammo` INT NOT NULL DEFAULT 0,
  PRIMARY KEY (`citizenid`, `slot_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `ub_factions_vehicles` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `gang_name` VARCHAR(50) NOT NULL,
  `model` VARCHAR(50) NOT NULL,
  `plate` VARCHAR(12) NOT NULL DEFAULT '',
  `spawn_x` DOUBLE NOT NULL DEFAULT 0, `spawn_y` DOUBLE NOT NULL DEFAULT 0,
  `spawn_z` DOUBLE NOT NULL DEFAULT 0, `spawn_w` DOUBLE NOT NULL DEFAULT 0,
  `engine_health` DOUBLE NOT NULL DEFAULT 1000,
  `body_health` DOUBLE NOT NULL DEFAULT 1000,
  `buy_price` INT NOT NULL DEFAULT 3000,
  `is_starter_van` TINYINT(1) NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `ub_factions_budgets` (
  `gang_name` VARCHAR(50) NOT NULL PRIMARY KEY,
  `budget` BIGINT NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `ub_factions_armory` (
  `gang_name` VARCHAR(50) NOT NULL,
  `weapon_name` VARCHAR(60) NOT NULL,
  `stock` INT NOT NULL DEFAULT 0,
  PRIMARY KEY (`gang_name`, `weapon_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `ub_factions_turfs` (
  `name` VARCHAR(80) NOT NULL PRIMARY KEY,
  `owner` VARCHAR(50) DEFAULT NULL,
  `price` INT NOT NULL DEFAULT 0,
  `points` INT NOT NULL DEFAULT 0,
  `center_x` DOUBLE NOT NULL DEFAULT 0, `center_y` DOUBLE NOT NULL DEFAULT 0, `center_z` DOUBLE NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `ub_dealerships` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `label` VARCHAR(100) NOT NULL DEFAULT '',
  `dealer_type` VARCHAR(30) DEFAULT NULL,
  `menu_x` DOUBLE NOT NULL DEFAULT 0, `menu_y` DOUBLE NOT NULL DEFAULT 0, `menu_z` DOUBLE NOT NULL DEFAULT 0,
  `spawn_x` DOUBLE NOT NULL DEFAULT 0, `spawn_y` DOUBLE NOT NULL DEFAULT 0, `spawn_z` DOUBLE NOT NULL DEFAULT 0, `spawn_w` DOUBLE NOT NULL DEFAULT 0,
  `preview_x` DOUBLE NOT NULL DEFAULT 0, `preview_y` DOUBLE NOT NULL DEFAULT 0, `preview_z` DOUBLE NOT NULL DEFAULT 0, `preview_w` DOUBLE NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `ub_dealership_vehicles` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `dealership_id` INT NOT NULL,
  `model` VARCHAR(50) NOT NULL,
  `display_name` VARCHAR(100) NOT NULL DEFAULT '',
  `price` INT NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Qbox tabela `player_vehicles` mora imati ove dodatne kolone (kod ih koristi).
-- Radi na MariaDB; na MySQL ukloni "IF NOT EXISTS" i pokreni svaku liniju zasebno.
ALTER TABLE `player_vehicles` ADD COLUMN IF NOT EXISTS `slot_cmd` VARCHAR(20) DEFAULT NULL;
ALTER TABLE `player_vehicles` ADD COLUMN IF NOT EXISTS `engine_health` DOUBLE NOT NULL DEFAULT 1000;
ALTER TABLE `player_vehicles` ADD COLUMN IF NOT EXISTS `body_health` DOUBLE NOT NULL DEFAULT 1000;
ALTER TABLE `player_vehicles` ADD COLUMN IF NOT EXISTS `buy_price` INT NOT NULL DEFAULT 0;
ALTER TABLE `player_vehicles` ADD COLUMN IF NOT EXISTS `stored_garage_id` INT DEFAULT NULL;
ALTER TABLE `player_vehicles` ADD COLUMN IF NOT EXISTS `alarm_on` TINYINT(1) NOT NULL DEFAULT 0;
ALTER TABLE `player_vehicles` ADD COLUMN IF NOT EXISTS `park_x` DOUBLE DEFAULT NULL;
ALTER TABLE `player_vehicles` ADD COLUMN IF NOT EXISTS `park_y` DOUBLE DEFAULT NULL;
ALTER TABLE `player_vehicles` ADD COLUMN IF NOT EXISTS `park_z` DOUBLE DEFAULT NULL;
ALTER TABLE `player_vehicles` ADD COLUMN IF NOT EXISTS `park_w` DOUBLE DEFAULT NULL;

CREATE TABLE IF NOT EXISTS ub_job_work (citizenid VARCHAR(50) PRIMARY KEY, job VARCHAR(40) NOT NULL, earnings INT NOT NULL DEFAULT 0, paydays INT NOT NULL DEFAULT 0);

-- === sql/ub_jobs_migration.sql ===
CREATE TABLE IF NOT EXISTS ub_job_work (citizenid VARCHAR(50) PRIMARY KEY, job VARCHAR(40) NOT NULL, earnings INT NOT NULL DEFAULT 0, paydays INT NOT NULL DEFAULT 0);

-- === resources/ub_core/sql/ub_core_stage3.sql ===
-- MariaDB migration; run after ub_schema.sql and ub_jobs_migration.sql.
ALTER TABLE ub_players_meta ALTER COLUMN level SET DEFAULT 0;
ALTER TABLE ub_players_meta ADD COLUMN IF NOT EXISTS extra_car_slots INT NOT NULL DEFAULT 0,
 ADD COLUMN IF NOT EXISTS extra_bike_slots INT NOT NULL DEFAULT 0,
 ADD COLUMN IF NOT EXISTS extra_boat_slots INT NOT NULL DEFAULT 0,
 ADD COLUMN IF NOT EXISTS extra_air_slots INT NOT NULL DEFAULT 0;
CREATE TABLE IF NOT EXISTS ub_character_profile (
 profile_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
 citizenid VARCHAR(50) NOT NULL UNIQUE,
 play_seconds BIGINT UNSIGNED NOT NULL DEFAULT 0,
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 last_seen TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- === resources/ub_core/sql/ub_core_stage4.sql ===
CREATE TABLE IF NOT EXISTS ub_core_audit (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, citizenid VARCHAR(50) NOT NULL,
 category VARCHAR(32) NOT NULL, action VARCHAR(80) NOT NULL, details TEXT NOT NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, INDEX (citizenid, category, id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE IF NOT EXISTS ub_core_money (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, citizenid VARCHAR(50) NOT NULL,
 account VARCHAR(12) NOT NULL, amount BIGINT NOT NULL, reason VARCHAR(120) NOT NULL,
 origin VARCHAR(16) NOT NULL DEFAULT 'unknown', created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 INDEX (citizenid,id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE IF NOT EXISTS ub_core_tutorial (
 citizenid VARCHAR(50) PRIMARY KEY, completed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- === resources/ub_core/sql/ub_core_B2.sql ===
CREATE TABLE IF NOT EXISTS ub_cash_origin (
 citizenid VARCHAR(50) PRIMARY KEY,
 legal BIGINT UNSIGNED NOT NULL DEFAULT 0,
 illegal BIGINT UNSIGNED NOT NULL DEFAULT 0,
 observed BIGINT UNSIGNED NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- === resources/ub_core/sql/ub_core_B3.sql ===
CREATE TABLE IF NOT EXISTS ub_bank_accounts (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 citizenid VARCHAR(50) NOT NULL UNIQUE,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE IF NOT EXISTS ub_bank_transfers (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 sender VARCHAR(50) NOT NULL, recipient VARCHAR(50) NOT NULL,
 amount BIGINT UNSIGNED NOT NULL, fee INT UNSIGNED NOT NULL,
 status ENUM('debiting','pending','crediting','completed','rejected') NOT NULL DEFAULT 'debiting',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 INDEX(recipient,status,id), INDEX(sender,id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
INSERT IGNORE INTO ub_bank_accounts (citizenid) SELECT citizenid FROM players;

-- === resources/ub_core/sql/ub_core_B4.sql ===
CREATE TABLE IF NOT EXISTS ub_credit (
 citizenid VARCHAR(50) PRIMARY KEY, principal INT NOT NULL, remaining INT NOT NULL, installment INT NOT NULL, missed INT NOT NULL DEFAULT 0, status VARCHAR(20) NOT NULL
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS ub_savings (
 citizenid VARCHAR(50) PRIMARY KEY, balance BIGINT NOT NULL DEFAULT 0, week_id INT NOT NULL DEFAULT 0, paydays INT NOT NULL DEFAULT 0, interest_paid TINYINT NOT NULL DEFAULT 0
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS ub_finance_paydays (
 citizenid VARCHAR(50) NOT NULL, hour_id BIGINT NOT NULL, PRIMARY KEY(citizenid,hour_id)
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS ub_finance_operations (
 id BIGINT AUTO_INCREMENT PRIMARY KEY, citizenid VARCHAR(50) NOT NULL, action VARCHAR(30) NOT NULL, amount BIGINT NOT NULL, status VARCHAR(20) NOT NULL DEFAULT 'pending', created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, INDEX(citizenid,status)
) ENGINE=InnoDB;

-- === resources/ub_core/sql/ub_core_B5.sql ===
CREATE TABLE IF NOT EXISTS ub_state_budget (
 id TINYINT UNSIGNED PRIMARY KEY,
 balance BIGINT UNSIGNED NOT NULL,
 reserve_total BIGINT UNSIGNED NOT NULL DEFAULT 0
) ENGINE=InnoDB;
INSERT IGNORE INTO ub_state_budget (id,balance) VALUES (1,500000);
CREATE TABLE IF NOT EXISTS ub_state_ledger (
 reference VARCHAR(120) PRIMARY KEY,
 category VARCHAR(40) NOT NULL,
 amount BIGINT NOT NULL,
 reserve_amount BIGINT UNSIGNED NOT NULL DEFAULT 0,
 resource_name VARCHAR(80) NOT NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;
DROP PROCEDURE IF EXISTS ub_state_post;
DELIMITER $$
CREATE PROCEDURE ub_state_post(IN ref VARCHAR(120), IN cat VARCHAR(40), IN delta BIGINT, IN caller VARCHAR(80), IN allow_reserve BOOLEAN)
proc: BEGIN
 DECLARE bal BIGINT DEFAULT 0;
 DECLARE extra BIGINT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT balance INTO bal FROM ub_state_budget WHERE id=1 FOR UPDATE;
 IF EXISTS (SELECT 1 FROM ub_state_ledger WHERE reference=ref) THEN ROLLBACK; LEAVE proc; END IF;
 IF delta<0 AND bal+delta<0 THEN
  IF NOT allow_reserve THEN ROLLBACK; LEAVE proc; END IF;
  SET extra=-(bal+delta);
 END IF;
 INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(ref,cat,delta,extra,caller);
 UPDATE ub_state_budget SET balance=bal+delta+extra,reserve_total=reserve_total+extra WHERE id=1;
 COMMIT;
END$$
DELIMITER ;

-- === resources/ub_core/sql/ub_core_B7.sql ===
CREATE TABLE IF NOT EXISTS ub_payday_runs (
 citizenid VARCHAR(50) NOT NULL,
 hour_id BIGINT NOT NULL,
 status ENUM('pending','completed') NOT NULL DEFAULT 'pending',
 job_key VARCHAR(64) NULL,
 base_pay INT UNSIGNED NULL,
 task_pay INT UNSIGNED NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY (citizenid,hour_id), KEY pending_lookup (citizenid,status)
) ENGINE=InnoDB;

-- === resources/ub_autoskola/sql/ub_autoskola_D1.sql ===
-- MariaDB: preserve existing licenses and legacy column names.
ALTER TABLE ub_licenses
 ADD COLUMN IF NOT EXISTS cat_am TINYINT(1) NOT NULL DEFAULT 0,
 ADD COLUMN IF NOT EXISTS cat_ce TINYINT(1) NOT NULL DEFAULT 0,
 ADD COLUMN IF NOT EXISTS cat_d TINYINT(1) NOT NULL DEFAULT 0,
 ADD COLUMN IF NOT EXISTS cat_f TINYINT(1) NOT NULL DEFAULT 0,
 ADD COLUMN IF NOT EXISTS heli TINYINT(1) NOT NULL DEFAULT 0;

-- === resources/ub_autoskola/sql/ub_autoskola_D2.sql ===
CREATE TABLE IF NOT EXISTS ub_school_applications (
 citizenid VARCHAR(64) NOT NULL,
 category VARCHAR(12) NOT NULL,
 status VARCHAR(24) NOT NULL DEFAULT 'reserved',
 quoted_price INT UNSIGNED NOT NULL,
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 PRIMARY KEY (citizenid, category)
) ENGINE=InnoDB;

-- === resources/ub_autoskola/sql/ub_autoskola_D3.sql ===
ALTER TABLE ub_school_applications ADD COLUMN IF NOT EXISTS theory_retry_at DATETIME NULL;

-- === resources/ub_autoskola/sql/ub_autoskola_D4.sql ===
ALTER TABLE ub_school_applications ADD COLUMN IF NOT EXISTS practical_retry_at DATETIME NULL;
CREATE TABLE IF NOT EXISTS ub_school_practical_attempts (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, citizenid VARCHAR(64) NOT NULL, category VARCHAR(12) NOT NULL,
 amount INT UNSIGNED NOT NULL, status VARCHAR(24) NOT NULL DEFAULT 'pending', score INT NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- === resources/ub_documents/sql/ub_documents_D5.sql ===
CREATE TABLE IF NOT EXISTS ub_documents (
 id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
 citizenid VARCHAR(64) NOT NULL, kind VARCHAR(20) NOT NULL,
 status VARCHAR(16) NOT NULL DEFAULT 'pending', amount INT UNSIGNED NOT NULL DEFAULT 0,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 INDEX owner_kind (citizenid,kind,status)
) ENGINE=InnoDB;

-- === resources/ub_autoskola/sql/ub_autoskola_D6.sql ===
CREATE TABLE IF NOT EXISTS ub_license_penalties (
 citizenid VARCHAR(64) NOT NULL, category VARCHAR(12) NOT NULL,
 points INT UNSIGNED NOT NULL DEFAULT 0, anchor_paydays BIGINT NOT NULL,
 suspended_until BIGINT NULL, PRIMARY KEY(citizenid,category)
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS ub_license_offences (
 reference VARCHAR(100) PRIMARY KEY, citizenid VARCHAR(64) NOT NULL,
 category VARCHAR(12) NOT NULL, offence VARCHAR(40) NOT NULL,
 points INT NOT NULL, issuer VARCHAR(100) NOT NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- === resources/ub_vehicles/sql/ub_vehicles_E2.sql ===
CREATE TABLE IF NOT EXISTS ub_vehicle_sales (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 kind VARCHAR(20) NOT NULL, buyer VARCHAR(50) NOT NULL, seller VARCHAR(50) NOT NULL,
 plate VARCHAR(12) NOT NULL, price INT UNSIGNED NOT NULL, tax INT UNSIGNED NOT NULL,
 status VARCHAR(30) NOT NULL, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 INDEX (buyer,status), INDEX (seller,status)
) ENGINE=InnoDB;

-- === resources/ub_vehicles/sql/ub_vehicles_E3.sql ===
-- Backup first; stop all vehicle writers. Resolve duplicates manually before running.
SELECT UPPER(REPLACE(plate,' ','')) AS normalized, COUNT(*) AS n FROM player_vehicles GROUP BY normalized HAVING n>1;
ALTER TABLE player_vehicles ADD COLUMN ub_plate_key VARCHAR(32) GENERATED ALWAYS AS (UPPER(REPLACE(plate,' ',''))) STORED, ADD UNIQUE KEY ub_unique_plate (ub_plate_key), ADD COLUMN ub_vin CHAR(36) NULL, ADD COLUMN ub_registered_until BIGINT UNSIGNED NOT NULL DEFAULT 0;
UPDATE player_vehicles SET ub_vin=UUID() WHERE ub_vin IS NULL;
ALTER TABLE player_vehicles ADD UNIQUE KEY ub_unique_vin (ub_vin);
CREATE TABLE ub_vehicle_history (id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, vin CHAR(36) NOT NULL, plate VARCHAR(32), old_owner VARCHAR(50), new_owner VARCHAR(50), action VARCHAR(20) NOT NULL, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, INDEX(vin));
CREATE TABLE ub_registration_payments (id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, vin CHAR(36) NOT NULL, citizenid VARCHAR(50) NOT NULL, amount INT NOT NULL, status VARCHAR(20) NOT NULL DEFAULT 'pending', created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, INDEX(vin,status));
INSERT INTO ub_vehicle_history(vin,plate,new_owner,action) SELECT ub_vin,plate,citizenid,'baseline' FROM player_vehicles;
DELIMITER //
CREATE TRIGGER ub_vehicle_vin BEFORE INSERT ON player_vehicles FOR EACH ROW BEGIN SET NEW.ub_vin=UUID(); END//
CREATE TRIGGER ub_vehicle_created AFTER INSERT ON player_vehicles FOR EACH ROW BEGIN INSERT INTO ub_vehicle_history(vin,plate,new_owner,action) VALUES(NEW.ub_vin,NEW.plate,NEW.citizenid,'created'); END//
CREATE TRIGGER ub_vehicle_changed AFTER UPDATE ON player_vehicles FOR EACH ROW BEGIN IF NOT (OLD.citizenid <=> NEW.citizenid) THEN INSERT INTO ub_vehicle_history(vin,plate,old_owner,new_owner,action) VALUES(OLD.ub_vin,NEW.plate,OLD.citizenid,NEW.citizenid,'transfer'); END IF; END//
CREATE TRIGGER ub_vehicle_deleted AFTER DELETE ON player_vehicles FOR EACH ROW BEGIN INSERT INTO ub_vehicle_history(vin,plate,old_owner,action) VALUES(OLD.ub_vin,OLD.plate,OLD.citizenid,'removed'); END//
DELIMITER ;

-- === resources/ub_vehicles/sql/ub_vehicles_E3_1.sql ===
-- Apply once, after E3 and D5; stop vehicle/document resources first.
ALTER TABLE player_vehicles ADD COLUMN ub_registration_revision BIGINT UNSIGNED NOT NULL DEFAULT 1;
ALTER TABLE ub_registration_payments ADD COLUMN operation VARCHAR(16) NOT NULL DEFAULT 'registration', ADD COLUMN new_plate VARCHAR(32) NULL;
ALTER TABLE ub_documents ADD COLUMN vin CHAR(36) NULL, ADD COLUMN vehicle_plate VARCHAR(32) NULL, ADD COLUMN vehicle_revision BIGINT UNSIGNED NULL, ADD INDEX ub_doc_vin(vin);
DELIMITER //
CREATE TRIGGER ub_vehicle_revision BEFORE UPDATE ON player_vehicles FOR EACH ROW BEGIN
 SET NEW.ub_vin=OLD.ub_vin;
 IF NOT (OLD.citizenid <=> NEW.citizenid) OR NOT (OLD.plate <=> NEW.plate) OR NOT (OLD.ub_registered_until <=> NEW.ub_registered_until) THEN SET NEW.ub_registration_revision=OLD.ub_registration_revision+1; ELSE SET NEW.ub_registration_revision=OLD.ub_registration_revision; END IF;
END//
DELIMITER ;

-- === resources/ub_vehicles/sql/ub_vehicles_E4.sql ===
-- Apply once after E3.1; stop vehicle writers first.
CREATE TABLE ub_vehicle_policies (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 vin CHAR(36) NOT NULL, citizenid VARCHAR(50) NOT NULL,
 amount INT UNSIGNED NOT NULL, status VARCHAR(20) NOT NULL DEFAULT 'pending',
 expires_at BIGINT UNSIGNED NOT NULL DEFAULT 0,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 INDEX ub_policy_lookup(vin,citizenid,status,expires_at)
);
DELIMITER //
CREATE TRIGGER ub_policy_transfer AFTER UPDATE ON player_vehicles FOR EACH ROW BEGIN
 IF NOT (OLD.citizenid <=> NEW.citizenid) THEN
 UPDATE ub_vehicle_policies SET status='revoked' WHERE vin=OLD.ub_vin AND status='active';
 END IF;
END//
CREATE TRIGGER ub_policy_removed AFTER DELETE ON player_vehicles FOR EACH ROW BEGIN
 UPDATE ub_vehicle_policies SET status='revoked' WHERE vin=OLD.ub_vin AND status='active';
END//
DELIMITER ;

-- === resources/ub_vehicles/sql/ub_vehicles_E4_1.sql ===
CREATE TABLE ub_insurance_claims (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 vin CHAR(36) NOT NULL, citizenid VARCHAR(50) NOT NULL, policy_id BIGINT UNSIGNED NOT NULL,
 engine_health INT NOT NULL, body_health INT NOT NULL, cost INT UNSIGNED NOT NULL,
 coverage INT UNSIGNED NOT NULL, status VARCHAR(24) NOT NULL DEFAULT 'pending',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, INDEX(vin,status), INDEX(policy_id,status)
);

-- === resources/ub_vehicles/sql/ub_vehicles_E4_2.sql ===
CREATE TABLE IF NOT EXISTS ub_claim_approvals (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 vin CHAR(36) NOT NULL, citizenid VARCHAR(50) NOT NULL,
 policy_id BIGINT UNSIGNED NOT NULL, engine_health INT NOT NULL, body_health INT NOT NULL,
 reviewer VARCHAR(64) NOT NULL, reason VARCHAR(200) NOT NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, INDEX(vin,created_at)
);

-- === resources/ub_vehicles/sql/ub_vehicles_E5.sql ===
ALTER TABLE player_vehicles ADD COLUMN ub_fuel_litres DECIMAL(10,4) NULL;
CREATE TABLE ub_fuel_purchases (id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, vin CHAR(36) NOT NULL, citizenid VARCHAR(50) NOT NULL, litres DECIMAL(10,4) NOT NULL, amount INT UNSIGNED NOT NULL, status VARCHAR(24) NOT NULL, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, INDEX(vin,status));

-- === resources/ub_vehicles/sql/ub_vehicles_E5_2.sql ===
-- Apply AFTER E5. Stop ub_vehicles and back up the database first.
CREATE TABLE IF NOT EXISTS ub_fuel_stock (
 station VARCHAR(32) NOT NULL, fuel VARCHAR(16) NOT NULL,
 stock DECIMAL(12,4) UNSIGNED NOT NULL, capacity DECIMAL(12,4) UNSIGNED NOT NULL,
 PRIMARY KEY(station,fuel)
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS ub_fuel_cans (
 citizenid VARCHAR(50) NOT NULL PRIMARY KEY, fuel VARCHAR(16) NULL,
 units DECIMAL(8,4) UNSIGNED NOT NULL DEFAULT 0
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS ub_fuel_operations (
 id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
 citizenid VARCHAR(50) NOT NULL, vin CHAR(36) NULL, station VARCHAR(32) NULL,
 fuel VARCHAR(16) NOT NULL, action VARCHAR(16) NOT NULL,
 units DECIMAL(10,4) UNSIGNED NOT NULL, amount INT UNSIGNED NOT NULL,
 status VARCHAR(24) NOT NULL DEFAULT 'pending',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 INDEX(vin,status), INDEX(citizenid,status), INDEX(station,fuel,status)
) ENGINE=InnoDB;
-- INSERT IGNORE intentionally preserves stock after future deployments.
INSERT IGNORE INTO ub_fuel_stock (station,fuel,stock,capacity) VALUES
('route68','petrol',10000,15000),('route68','diesel',10000,15000),('route68','electric',3000,5000),
('davis','petrol',10000,15000),('davis','diesel',10000,15000),('davis','electric',3000,5000),
('little_seoul','petrol',10000,15000),('little_seoul','diesel',10000,15000),('little_seoul','electric',3000,5000),
('el_rancho','petrol',10000,15000),('el_rancho','diesel',10000,15000),
('sandy','petrol',10000,15000),('sandy','diesel',10000,15000),('sandy','electric',3000,5000),
('puerto','petrol',8000,12000),('puerto','diesel',8000,12000),
('alamo','petrol',8000,12000),('alamo','diesel',8000,12000),
('lsia','aviation',20000,30000),('sandy_air','aviation',15000,25000);

-- === resources/ub_vehicles/sql/ub_vehicles_E6.sql ===
-- E6, after E5.2. Stop resources and back up the database.
ALTER TABLE player_vehicles
 ADD COLUMN IF NOT EXISTS ub_mileage_km DECIMAL(13,4) UNSIGNED NOT NULL DEFAULT 0,
 ADD COLUMN IF NOT EXISTS ub_service_km DECIMAL(13,4) UNSIGNED NOT NULL DEFAULT 0,
 ADD COLUMN IF NOT EXISTS ub_mechanical_fault TINYINT UNSIGNED NOT NULL DEFAULT 0,
 ADD COLUMN IF NOT EXISTS ub_tyre_mask TINYINT UNSIGNED NOT NULL DEFAULT 0,
 ADD COLUMN IF NOT EXISTS ub_window_mask TINYINT UNSIGNED NOT NULL DEFAULT 0,
 ADD COLUMN IF NOT EXISTS ub_service_revision INT UNSIGNED NOT NULL DEFAULT 0;
CREATE TABLE IF NOT EXISTS ub_vehicle_service (
 id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
 vin CHAR(36) NOT NULL, citizenid VARCHAR(50) NOT NULL, mechanic VARCHAR(50) NULL,
 amount INT UNSIGNED NOT NULL, mechanic_share INT UNSIGNED NOT NULL DEFAULT 0,
 service_km DECIMAL(13,4) UNSIGNED NOT NULL,
 repair_health TINYINT UNSIGNED NOT NULL DEFAULT 0,
 status VARCHAR(24) NOT NULL DEFAULT 'pending',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 INDEX(vin,status), INDEX(citizenid,status), INDEX(mechanic,status)
) ENGINE=InnoDB;

-- === resources/ub_vehicles/sql/ub_vehicles_E7.sql ===
-- E7 after E6; stop all vehicle resources and back up.
ALTER TABLE ub_garages
 ADD COLUMN IF NOT EXISTS ub_public_key VARCHAR(32) NULL,
 ADD COLUMN IF NOT EXISTS ub_domain VARCHAR(8) NOT NULL DEFAULT 'road',
 ADD COLUMN IF NOT EXISTS ub_spawn_x DOUBLE NULL,
 ADD COLUMN IF NOT EXISTS ub_spawn_y DOUBLE NULL,
 ADD COLUMN IF NOT EXISTS ub_spawn_z DOUBLE NULL,
 ADD COLUMN IF NOT EXISTS ub_spawn_w DOUBLE NULL,
 ADD UNIQUE INDEX IF NOT EXISTS ub_public_key_unique (ub_public_key);
ALTER TABLE player_vehicles
 ADD COLUMN IF NOT EXISTS ub_impound_id BIGINT UNSIGNED NULL,
 ADD INDEX IF NOT EXISTS ub_garage_owner_index (stored_garage_id,citizenid);
CREATE TABLE IF NOT EXISTS ub_vehicle_impounds (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 vin CHAR(36) NOT NULL, citizenid VARCHAR(50) NOT NULL,
 officer VARCHAR(50) NOT NULL, reason VARCHAR(200) NOT NULL,
 fee INT UNSIGNED NOT NULL, status VARCHAR(24) NOT NULL DEFAULT 'pending',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 released_at TIMESTAMP NULL DEFAULT NULL,
 INDEX(vin,status), INDEX(citizenid,status)
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS ub_garage_payments (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 kind VARCHAR(16) NOT NULL, citizenid VARCHAR(50) NOT NULL,
 garage_id INT NOT NULL, vin CHAR(36) NULL, impound_id BIGINT UNSIGNED NULL,
 amount INT UNSIGNED NOT NULL, status VARCHAR(24) NOT NULL DEFAULT 'pending',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 INDEX(garage_id,status), INDEX(vin,status), INDEX(citizenid,status)
) ENGINE=InnoDB;
-- Qbox vehicle states: outside 0, garaged 1, impounded 2.
-- Existing linked garage rows stay intact. Previously stored rows align with Qbox state.
UPDATE player_vehicles SET state=1 WHERE stored_garage_id IS NOT NULL AND ub_impound_id IS NULL;
-- Stable key prevents duplicates; no overwrite of manually corrected coordinates.
-- Draft coordinates: validate each in game before production use.
INSERT IGNORE INTO ub_garages
 (ub_public_key,garage_type,label,ub_domain,min_level,price,enter_x,enter_y,enter_z,enter_w,ub_spawn_x,ub_spawn_y,ub_spawn_z,ub_spawn_w)
 VALUES
 ('legion','public','Legion Square - javna garaza','road',0,0,215.0,-810.0,30.7,0,229.0,-800.0,30.6,157),
 ('delperro','public','Del Perro - javna garaza','road',0,0,-1528.0,-437.0,35.4,0,-1521.0,-442.0,35.4,230),
 ('sandy','public','Sandy Shores - javna garaza','road',0,0,1737.0,3710.0,34.1,0,1745.0,3718.0,34.1,20),
 ('paleto','public','Paleto Bay - javna garaza','road',0,0,105.0,6613.0,31.9,0,113.0,6605.0,31.9,225),
 ('marina','public','Puerto Del Sol - marina','water',0,0,-794.0,-1501.0,1.0,0,-806.0,-1502.0,0.5,110),
 ('hangar','public','LSIA - hangar','air',0,0,-980.0,-2995.0,13.9,0,-1000.0,-3013.0,13.9,60),
 ('impound_release','public','Policijski depo - preuzimanje','road',0,0,408.0,-1625.0,29.3,0,417.0,-1631.0,29.3,230);

-- === resources/ub_vehicles/sql/ub_estates_E7_1.sql ===
-- E7.1: preserve older public storage for collection only; no new public storage.
ALTER TABLE ub_garages ADD COLUMN IF NOT EXISTS ub_locked TINYINT UNSIGNED NOT NULL DEFAULT 1,
 ADD COLUMN IF NOT EXISTS ub_rent_price INT UNSIGNED NOT NULL DEFAULT 0;
CREATE TABLE IF NOT EXISTS ub_asset_operations (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,asset_kind VARCHAR(12) NOT NULL,asset_id INT NOT NULL,
 operation VARCHAR(16) NOT NULL,buyer VARCHAR(50) NOT NULL DEFAULT '',seller VARCHAR(50) NOT NULL DEFAULT '',
 amount INT UNSIGNED NOT NULL,tax INT UNSIGNED NOT NULL DEFAULT 0,status VARCHAR(24) NOT NULL DEFAULT 'pending',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,INDEX(asset_kind,asset_id,status),INDEX(buyer,status),INDEX(seller,status)
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS ub_asset_leases (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,asset_kind VARCHAR(12) NOT NULL,asset_id INT NOT NULL,
 landlord VARCHAR(50) NOT NULL,tenant VARCHAR(50) NOT NULL,price INT UNSIGNED NOT NULL,
 status VARCHAR(16) NOT NULL DEFAULT 'active',created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 INDEX(asset_kind,asset_id,status),INDEX(tenant,status),INDEX(landlord,status)
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS ub_asset_rent_payments (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,lease_id BIGINT UNSIGNED NOT NULL,hour_id BIGINT NOT NULL,
 landlord VARCHAR(50) NOT NULL,tenant VARCHAR(50) NOT NULL,amount INT UNSIGNED NOT NULL,
 status VARCHAR(24) NOT NULL DEFAULT 'pending',created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 UNIQUE KEY lease_hour(lease_id,hour_id),INDEX(landlord,status),INDEX(tenant,status)
) ENGINE=InnoDB;
-- Rental earnings remain claimable by their recorded landlord, even while offline.
CREATE TABLE IF NOT EXISTS ub_asset_rent_credits (
 citizenid VARCHAR(50) PRIMARY KEY,balance BIGINT UNSIGNED NOT NULL DEFAULT 0
) ENGINE=InnoDB;
-- Existing legacy tenants are retained; explicitly migrate active valid residential leases before switching paydays.
INSERT INTO ub_asset_leases(asset_kind,asset_id,landlord,tenant,price,status)
 SELECT 'property',p.id,p.owner,m.citizenid,p.rent_price,'active'
 FROM ub_players_meta m JOIN ub_properties p ON p.id=m.rented_prop_id
 WHERE p.owner IS NOT NULL AND p.owner<>m.citizenid AND p.rent_price>=10
 AND NOT EXISTS(SELECT 1 FROM ub_asset_leases l WHERE l.asset_kind='property' AND l.asset_id=p.id AND l.tenant=m.citizenid);
-- Old public garages are deliberately not deleted; historical stored vehicles may be retrieved.

-- === resources/ub_vehicles/sql/ub_vehicles_E8.sql ===
-- E8 after E7.1; backup and stop relevant resources.
ALTER TABLE player_vehicles
 ADD COLUMN IF NOT EXISTS ub_tuning_json LONGTEXT NULL,
 ADD COLUMN IF NOT EXISTS ub_tuning_revision INT UNSIGNED NOT NULL DEFAULT 0;
CREATE TABLE IF NOT EXISTS ub_vehicle_tuning_operations (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 vin CHAR(36) NOT NULL,citizenid VARCHAR(50) NOT NULL,mechanic VARCHAR(50) NULL,
 shop VARCHAR(24) NOT NULL,amount INT UNSIGNED NOT NULL,mechanic_share INT UNSIGNED NOT NULL DEFAULT 0,
 old_revision INT UNSIGNED NOT NULL,new_tuning LONGTEXT NOT NULL,
 status VARCHAR(24) NOT NULL DEFAULT 'pending',created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 INDEX(vin,status),INDEX(citizenid,status),INDEX(mechanic,status)
) ENGINE=InnoDB;

-- === resources/ub_core/sql/ub_core_E9.sql ===
-- E9: evidence of the last attempted payday phase; existing unresolved claims stay unresolved.
ALTER TABLE ub_payday_runs
 ADD COLUMN IF NOT EXISTS stage VARCHAR(32) NOT NULL DEFAULT 'legacy_unknown',
 ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP;

-- === resources/ub_vehicles/sql/ub_business_F1.sql ===
-- F1 after E9. Stop all UB writers and back up first.
-- Refuse legacy overflow rather than delete a player's company.
DROP PROCEDURE IF EXISTS ub_f1_preflight;
DELIMITER //
CREATE PROCEDURE ub_f1_preflight()
BEGIN
 IF EXISTS (SELECT owner FROM ub_properties WHERE slot_cmd='bizz' AND owner IS NOT NULL AND owner<>'' GROUP BY owner HAVING COUNT(*)>3) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Existing owner has >3 businesses; reconcile manually before F1.';
 END IF;
 IF EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_properties' AND COLUMN_NAME='ub_business_slot') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='F1 schema already exists or is partial; inspect before continuing.';
 END IF;
END//
DELIMITER ;
CALL ub_f1_preflight();
DROP PROCEDURE ub_f1_preflight;
ALTER TABLE ub_properties
 ADD COLUMN ub_business_slot TINYINT UNSIGNED NULL,
 ADD COLUMN ub_business_revision BIGINT UNSIGNED NOT NULL DEFAULT 0;
ALTER TABLE ub_asset_operations
 ADD COLUMN ub_business_slot TINYINT UNSIGNED NULL,
 ADD COLUMN ub_business_revision BIGINT UNSIGNED NULL;
-- Normalize only unowned legacy company markers, then deterministically assign owned slots.
UPDATE ub_properties SET owner=NULL WHERE slot_cmd='bizz' AND owner='';
UPDATE ub_properties p JOIN (
 SELECT id,ROW_NUMBER() OVER (PARTITION BY owner ORDER BY id) AS assigned_slot
 FROM ub_properties WHERE slot_cmd='bizz' AND owner IS NOT NULL
) b ON b.id=p.id SET p.ub_business_slot=b.assigned_slot,p.ub_business_revision=1;
ALTER TABLE ub_properties
 ADD UNIQUE KEY ub_business_owner_slot(owner,ub_business_slot),
 ADD CONSTRAINT ub_business_slot_rule CHECK (
 (slot_cmd='bizz' AND owner IS NOT NULL AND owner<>'' AND ub_business_slot IS NOT NULL AND ub_business_slot BETWEEN 1 AND 3)
 OR ((slot_cmd<>'bizz' OR owner IS NULL OR owner='') AND ub_business_slot IS NULL)
 );
CREATE TABLE ub_business_history (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 property_id INT NOT NULL,
 revision BIGINT UNSIGNED NOT NULL,
 previous_owner VARCHAR(50) NULL,
 new_owner VARCHAR(50) NULL,
 action VARCHAR(16) NOT NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 UNIQUE KEY ub_business_history_revision(property_id,revision)
) ENGINE=InnoDB;
INSERT INTO ub_business_history(property_id,revision,previous_owner,new_owner,action)
 SELECT id,ub_business_revision,NULL,owner,'imported' FROM ub_properties WHERE slot_cmd='bizz' AND owner IS NOT NULL;
DELIMITER //
CREATE TRIGGER ub_business_revision_update BEFORE UPDATE ON ub_properties FOR EACH ROW
BEGIN
 IF OLD.slot_cmd='bizz' AND NEW.slot_cmd<>'bizz' AND OLD.owner IS NOT NULL THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Owned business cannot change asset category';
 END IF;
 IF NEW.slot_cmd='bizz' THEN
  IF NOT (OLD.owner <=> NEW.owner) THEN
   SET NEW.ub_business_revision=OLD.ub_business_revision+1;
  ELSE
   SET NEW.ub_business_revision=OLD.ub_business_revision;
  END IF;
 END IF;
END//
CREATE TRIGGER ub_business_owner_changed AFTER UPDATE ON ub_properties FOR EACH ROW
BEGIN
 IF NEW.slot_cmd='bizz' AND NOT (OLD.owner <=> NEW.owner) THEN
  INSERT INTO ub_business_history(property_id,revision,previous_owner,new_owner,action)
  VALUES(NEW.id,NEW.ub_business_revision,OLD.owner,NEW.owner,IF(NEW.owner IS NULL,'state',IF(OLD.owner IS NULL,'buy','transfer')));
 END IF;
END//
DELIMITER ;
DELIMITER //
CREATE TRIGGER ub_business_revision_insert BEFORE INSERT ON ub_properties FOR EACH ROW
BEGIN
 IF NEW.slot_cmd='bizz' THEN
  SET NEW.ub_business_revision=IF(NEW.owner IS NOT NULL AND NEW.owner<>'',1,0);
 END IF;
END//
CREATE TRIGGER ub_business_owner_created AFTER INSERT ON ub_properties FOR EACH ROW
BEGIN
 IF NEW.slot_cmd='bizz' AND NEW.owner IS NOT NULL AND NEW.owner<>'' THEN
  INSERT INTO ub_business_history(property_id,revision,previous_owner,new_owner,action)
  VALUES(NEW.id,NEW.ub_business_revision,NULL,NEW.owner,'created');
 END IF;
END//
CREATE TRIGGER ub_business_owned_delete BEFORE DELETE ON ub_properties FOR EACH ROW
BEGIN
 IF OLD.slot_cmd='bizz' AND OLD.owner IS NOT NULL AND OLD.owner<>'' THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Sell owned business before deleting it';
 END IF;
END//
DELIMITER ;

-- === resources/ub_vehicles/sql/ub_business_F2.sql ===
-- F2 after a complete F1. Stop all participating resources and back up.
-- Business cash is a new account; pre-existing safe_cash is not imported automatically.
DROP PROCEDURE IF EXISTS ub_f2_preflight;
DELIMITER //
CREATE PROCEDURE ub_f2_preflight()
BEGIN
 IF NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_properties' AND COLUMN_NAME='ub_business_slot') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='F1 schema missing';
 END IF;
 IF EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_properties' AND COLUMN_NAME IN ('ub_business_balance','ub_business_open'))
 OR EXISTS (SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN ('ub_business_finance','ub_business_prices')) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='F2 already exists or partial; inspect manually';
 END IF;
END//
DELIMITER ;
CALL ub_f2_preflight();
DROP PROCEDURE ub_f2_preflight;
ALTER TABLE ub_properties
 ADD COLUMN ub_business_balance BIGINT UNSIGNED NOT NULL DEFAULT 0,
 ADD COLUMN ub_business_open TINYINT UNSIGNED NOT NULL DEFAULT 0,
 ADD CONSTRAINT ub_business_state_rule CHECK (
 ub_business_open IN (0,1) AND ub_business_balance<=1000000 AND
 ((slot_cmd='bizz' AND owner IS NOT NULL AND owner<>'' AND (ub_business_open=0 OR locked=0)) OR (ub_business_open=0 AND ub_business_balance=0))
 );
CREATE TABLE ub_business_prices (
 property_id INT NOT NULL,
 ownership_revision BIGINT UNSIGNED NOT NULL,
 sku VARCHAR(40) NOT NULL,
 price_cents INT UNSIGNED NOT NULL,
 updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 PRIMARY KEY(property_id,ownership_revision,sku)
) ENGINE=InnoDB;
CREATE TABLE ub_business_finance (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 property_id INT NOT NULL,
 citizenid VARCHAR(50) NOT NULL,
 ownership_revision BIGINT UNSIGNED NOT NULL,
 kind VARCHAR(24) NOT NULL,
 amount INT UNSIGNED NOT NULL,
 balance_before BIGINT UNSIGNED NOT NULL,
 balance_after BIGINT UNSIGNED NOT NULL,
 status VARCHAR(24) NOT NULL DEFAULT 'pending',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 INDEX(property_id,status),INDEX(property_id,ownership_revision,id),INDEX(citizenid,status)
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_business_clear_before_transfer BEFORE UPDATE ON ub_properties FOR EACH ROW FOLLOWS ub_business_revision_update
BEGIN
 IF OLD.slot_cmd='bizz' AND NOT (OLD.owner <=> NEW.owner) THEN
  IF OLD.ub_business_balance<>0 OR OLD.ub_business_open<>0 THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Close business and clear balance before transfer';
  END IF;
 END IF;
END//
DELIMITER ;

-- === resources/ub_vehicles/sql/ub_business_F3.sql ===
-- F3 after complete F2. Stop all UB writers; back up first.
DROP PROCEDURE IF EXISTS ub_f3_preflight;
DELIMITER //
CREATE PROCEDURE ub_f3_preflight()
BEGIN
 IF NOT EXISTS (SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_finance')
 OR NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_properties' AND COLUMN_NAME='ub_business_balance') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Complete F2 first';
 END IF;
 IF EXISTS (SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN ('ub_wholesale_depots','ub_business_stock','ub_business_orders','ub_business_stock_moves'))
 OR EXISTS (SELECT 1 FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN ('ub_supply_create','ub_supply_transition','ub_supply_writeoff')) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='F3 exists or partial; inspect manually';
 END IF;
END//
DELIMITER ;
CALL ub_f3_preflight();
DROP PROCEDURE ub_f3_preflight;

CREATE TABLE ub_wholesale_depots (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 label VARCHAR(80) NOT NULL,
 x DOUBLE NOT NULL,
 y DOUBLE NOT NULL,
 z DOUBLE NOT NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 1,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;
CREATE TABLE ub_business_stock (
 property_id INT NOT NULL,
 ownership_revision BIGINT UNSIGNED NOT NULL,
 sku VARCHAR(40) NOT NULL,
 quantity INT UNSIGNED NOT NULL DEFAULT 0,
 updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 PRIMARY KEY(property_id,ownership_revision,sku),
 CONSTRAINT ub_stock_quantity_rule CHECK(quantity<=10000)
) ENGINE=InnoDB;
CREATE TABLE ub_business_orders (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 request_key CHAR(36) NOT NULL,
 property_id INT NOT NULL,
 ownership_revision BIGINT UNSIGNED NOT NULL,
 citizenid VARCHAR(50) NOT NULL,
 sku VARCHAR(40) NOT NULL,
 item_label VARCHAR(100) NOT NULL,
 quantity INT UNSIGNED NOT NULL,
 unit_cents INT UNSIGNED NOT NULL,
 cost INT UNSIGNED NOT NULL,
 capacity INT UNSIGNED NOT NULL,
 depot_id INT UNSIGNED NOT NULL,
 depot_label VARCHAR(80) NOT NULL,
 pickup_x DOUBLE NOT NULL,
 pickup_y DOUBLE NOT NULL,
 pickup_z DOUBLE NOT NULL,
 finance_id BIGINT UNSIGNED NOT NULL,
 refund_finance_id BIGINT UNSIGNED NULL,
 status VARCHAR(16) NOT NULL,
 active_slot TINYINT UNSIGNED NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 picked_at TIMESTAMP NULL,
 completed_at TIMESTAMP NULL,
 UNIQUE KEY ub_order_request(request_key),
 UNIQUE KEY ub_order_active(property_id,active_slot),
 UNIQUE KEY ub_order_finance(finance_id),
 UNIQUE KEY ub_order_refund(refund_finance_id),
 INDEX ub_order_history(property_id,ownership_revision,id),
 CONSTRAINT ub_order_active_rule CHECK(
  ((status IN ('ordered','in_transit') AND active_slot IS NOT NULL AND active_slot=1)
   OR (status IN ('delivered','cancelled') AND active_slot IS NULL))
  AND quantity>0 AND quantity<=capacity AND capacity<=10000 AND cost>0 AND cost<=1000000 AND unit_cents>0
 )
) ENGINE=InnoDB;
CREATE TABLE ub_business_stock_moves (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 property_id INT NOT NULL,
 ownership_revision BIGINT UNSIGNED NOT NULL,
 citizenid VARCHAR(50) NOT NULL,
 sku VARCHAR(40) NOT NULL,
 delta INT NOT NULL,
 quantity_before INT UNSIGNED NOT NULL,
 quantity_after INT UNSIGNED NOT NULL,
 kind VARCHAR(24) NOT NULL,
 order_id BIGINT UNSIGNED NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 UNIQUE KEY ub_stock_order_once(order_id),
 INDEX ub_stock_history(property_id,ownership_revision,id)
) ENGINE=InnoDB;

DELIMITER //
-- All stock mutations lock the canonical property row first; future checkout must do the same.
CREATE PROCEDURE ub_supply_create(IN p_request CHAR(36),IN p_property INT,IN p_cid VARCHAR(50),IN p_rev BIGINT UNSIGNED,
 IN p_sku VARCHAR(40),IN p_label VARCHAR(100),IN p_qty INT UNSIGNED,IN p_unit INT UNSIGNED,IN p_cap INT UNSIGNED,IN p_depot INT UNSIGNED)
BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_balance BIGINT UNSIGNED;
 DECLARE v_stock INT UNSIGNED DEFAULT 0;
 DECLARE v_cost BIGINT UNSIGNED;
 DECLARE v_fin BIGINT UNSIGNED;
 DECLARE v_depot VARCHAR(80) DEFAULT NULL;
 DECLARE v_x DOUBLE; DECLARE v_y DOUBLE; DECLARE v_z DOUBLE;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,ub_business_revision,ub_business_balance INTO v_owner,v_rev,v_balance FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL OR v_owner<>p_cid OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Business ownership changed'; END IF;
 IF EXISTS(SELECT 1 FROM ub_business_finance WHERE property_id=p_property AND status NOT IN ('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=p_property AND status NOT IN ('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_business_orders WHERE property_id=p_property AND active_slot=1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Business busy'; END IF;
 SELECT label,x,y,z INTO v_depot,v_x,v_y,v_z FROM ub_wholesale_depots WHERE id=p_depot AND enabled=1 FOR UPDATE;
 IF v_depot IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Depot unavailable'; END IF;
 SELECT COALESCE(SUM(quantity),0) INTO v_stock FROM ub_business_stock WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku;
 SET v_cost=CEIL(CAST(p_qty AS DECIMAL(20,0))*p_unit/100);
 IF p_qty<1 OR p_cap<1 OR p_cap>10000 OR v_stock+p_qty>p_cap OR v_cost<1 OR v_cost>1000000 OR v_balance<v_cost THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stock or balance limit';
 END IF;
 INSERT INTO ub_business_finance(property_id,citizenid,ownership_revision,kind,amount,balance_before,balance_after,status)
 VALUES(p_property,p_cid,p_rev,'expense',v_cost,v_balance,v_balance-v_cost,'complete');
 SET v_fin=LAST_INSERT_ID();
 INSERT INTO ub_business_orders(request_key,property_id,ownership_revision,citizenid,sku,item_label,quantity,unit_cents,cost,capacity,depot_id,depot_label,pickup_x,pickup_y,pickup_z,finance_id,status,active_slot)
 VALUES(p_request,p_property,p_rev,p_cid,p_sku,p_label,p_qty,p_unit,v_cost,p_cap,p_depot,v_depot,v_x,v_y,v_z,v_fin,'ordered',1);
 UPDATE ub_properties SET ub_business_balance=v_balance-v_cost WHERE id=p_property;
 COMMIT;
END//

CREATE PROCEDURE ub_supply_transition(IN p_order BIGINT UNSIGNED,IN p_property INT,IN p_cid VARCHAR(50),IN p_rev BIGINT UNSIGNED,IN p_action VARCHAR(16),IN p_cap INT UNSIGNED)
BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_balance BIGINT UNSIGNED;
 DECLARE v_status VARCHAR(16) DEFAULT NULL;
 DECLARE v_sku VARCHAR(40);
 DECLARE v_qty INT UNSIGNED;
 DECLARE v_cost INT UNSIGNED;
 DECLARE v_stock INT UNSIGNED DEFAULT 0;
 DECLARE v_fin BIGINT UNSIGNED;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,ub_business_revision,ub_business_balance INTO v_owner,v_rev,v_balance FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL OR v_owner<>p_cid OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Business ownership changed'; END IF;
 IF EXISTS(SELECT 1 FROM ub_business_finance WHERE property_id=p_property AND status NOT IN ('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=p_property AND status NOT IN ('complete','cancelled')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Business busy'; END IF;
 SELECT status,sku,quantity,cost INTO v_status,v_sku,v_qty,v_cost FROM ub_business_orders WHERE id=p_order AND property_id=p_property AND citizenid=p_cid AND ownership_revision=p_rev AND active_slot=1 FOR UPDATE;
 IF v_status IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Order unavailable'; END IF;
 IF p_action='pickup' AND v_status='ordered' THEN
  UPDATE ub_business_orders SET status='in_transit',picked_at=CURRENT_TIMESTAMP WHERE id=p_order;
 ELSEIF p_action='deliver' AND v_status='in_transit' THEN
  SELECT COALESCE(SUM(quantity),0) INTO v_stock FROM ub_business_stock WHERE property_id=p_property AND ownership_revision=p_rev AND sku=v_sku;
  IF p_cap<1 OR p_cap>10000 OR v_stock+v_qty>p_cap THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stock capacity changed'; END IF;
  INSERT INTO ub_business_stock(property_id,ownership_revision,sku,quantity)
   VALUES(p_property,p_rev,v_sku,v_qty) ON DUPLICATE KEY UPDATE quantity=quantity+VALUES(quantity);
  INSERT INTO ub_business_stock_moves(property_id,ownership_revision,citizenid,sku,delta,quantity_before,quantity_after,kind,order_id)
   VALUES(p_property,p_rev,p_cid,v_sku,v_qty,v_stock,v_stock+v_qty,'delivery',p_order);
  UPDATE ub_business_orders SET status='delivered',active_slot=NULL,completed_at=CURRENT_TIMESTAMP WHERE id=p_order;
 ELSEIF p_action='cancel' AND v_status='ordered' THEN
  IF v_balance+v_cost>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Refund exceeds business balance cap'; END IF;
  INSERT INTO ub_business_finance(property_id,citizenid,ownership_revision,kind,amount,balance_before,balance_after,status)
   VALUES(p_property,p_cid,p_rev,'expense_refund',v_cost,v_balance,v_balance+v_cost,'complete');
  SET v_fin=LAST_INSERT_ID();
  UPDATE ub_properties SET ub_business_balance=v_balance+v_cost WHERE id=p_property;
  UPDATE ub_business_orders SET status='cancelled',active_slot=NULL,refund_finance_id=v_fin,completed_at=CURRENT_TIMESTAMP WHERE id=p_order;
 ELSE
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid order transition';
 END IF;
 COMMIT;
END//

CREATE PROCEDURE ub_supply_writeoff(IN p_property INT,IN p_cid VARCHAR(50),IN p_rev BIGINT UNSIGNED,IN p_sku VARCHAR(40),IN p_qty INT UNSIGNED,IN p_before INT UNSIGNED)
BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_stock INT UNSIGNED DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,ub_business_revision INTO v_owner,v_rev FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL OR v_owner<>p_cid OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Business ownership changed'; END IF;
 IF EXISTS(SELECT 1 FROM ub_business_finance WHERE property_id=p_property AND status NOT IN ('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=p_property AND status NOT IN ('complete','cancelled')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Business busy'; END IF;
 SELECT COALESCE(SUM(quantity),0) INTO v_stock FROM ub_business_stock WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku;
 IF p_qty<1 OR p_qty>v_stock OR v_stock<>p_before THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stock changed'; END IF;
 UPDATE ub_business_stock SET quantity=v_stock-p_qty WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku;
 INSERT INTO ub_business_stock_moves(property_id,ownership_revision,citizenid,sku,delta,quantity_before,quantity_after,kind)
  VALUES(p_property,p_rev,p_cid,p_sku,-CAST(p_qty AS SIGNED),v_stock,v_stock-p_qty,'writeoff');
 COMMIT;
END//

CREATE TRIGGER ub_business_stock_before_transfer BEFORE UPDATE ON ub_properties FOR EACH ROW FOLLOWS ub_business_clear_before_transfer
BEGIN
 IF OLD.slot_cmd='bizz' AND NOT(OLD.owner<=>NEW.owner) THEN
  IF EXISTS(SELECT 1 FROM ub_business_stock WHERE property_id=OLD.id AND quantity>0)
  OR EXISTS(SELECT 1 FROM ub_business_orders WHERE property_id=OLD.id AND active_slot=1) THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Clear stock and finish supply order before transfer';
  END IF;
 END IF;
END//
DELIMITER ;

-- === resources/ub_vehicles/sql/ub_business_F4.sql ===
-- F4 after complete F3. Stop all UB writers and back up.
DROP PROCEDURE IF EXISTS ub_f4_preflight;
DELIMITER //
CREATE PROCEDURE ub_f4_preflight()
BEGIN
 IF NOT EXISTS(SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_stock_moves')
 OR NOT EXISTS(SELECT 1 FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_supply_transition') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Complete F3 first';
 END IF;
 IF EXISTS(SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_retail')
 OR EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_stock_moves' AND COLUMN_NAME='retail_id')
 OR EXISTS(SELECT 1 FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN ('ub_retail_reserve','ub_retail_cancel','ub_retail_finalize')) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='F4 exists or partial; inspect manually';
 END IF;
END//
DELIMITER ;
CALL ub_f4_preflight();
DROP PROCEDURE ub_f4_preflight;

CREATE TABLE ub_business_retail (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 request_key CHAR(36) NOT NULL,
 property_id INT NOT NULL,
 ownership_revision BIGINT UNSIGNED NOT NULL,
 seller VARCHAR(50) NOT NULL,
 buyer VARCHAR(50) NOT NULL,
 sku VARCHAR(40) NOT NULL,
 item_name VARCHAR(60) NOT NULL,
 item_label VARCHAR(100) NOT NULL,
 quantity INT UNSIGNED NOT NULL,
 unit_cents INT UNSIGNED NOT NULL,
 subtotal INT UNSIGNED NOT NULL,
 tax INT UNSIGNED NOT NULL,
 total INT UNSIGNED NOT NULL,
 stock_before INT UNSIGNED NOT NULL,
 stock_after INT UNSIGNED NOT NULL,
 finance_id BIGINT UNSIGNED NULL,
 status VARCHAR(24) NOT NULL,
 active_slot TINYINT UNSIGNED NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 UNIQUE KEY ub_retail_request(request_key),
 UNIQUE KEY ub_retail_property_active(property_id,active_slot),
 UNIQUE KEY ub_retail_buyer_active(buyer,active_slot),
 UNIQUE KEY ub_retail_finance(finance_id),
 INDEX ub_retail_history(property_id,ownership_revision,id),
 INDEX ub_retail_buyer_history(buyer,id),
 CONSTRAINT ub_retail_state_rule CHECK(
  ((status IN ('reserved','debiting','debit_review','paid','granting','grant_review','granted') AND active_slot IS NOT NULL AND active_slot=1 AND finance_id IS NULL)
   OR (status='complete' AND active_slot IS NULL AND finance_id IS NOT NULL)
   OR (status='cancelled' AND active_slot IS NULL AND finance_id IS NULL))
  AND buyer<>seller AND quantity BETWEEN 1 AND 10 AND unit_cents BETWEEN 1 AND 1000000
  AND subtotal>0 AND tax<=subtotal AND total=subtotal+tax AND total<=1000000 AND stock_before=stock_after+quantity
 )
) ENGINE=InnoDB;
ALTER TABLE ub_business_stock_moves
 ADD COLUMN retail_id BIGINT UNSIGNED NULL,
 ADD UNIQUE KEY ub_stock_retail_once(retail_id,kind);

DELIMITER //
-- The server owns the catalog/price/tax quote. SQL reserves the actual stock,
-- before any Qbox debit or ox_inventory grant. Always lock the property first.
CREATE PROCEDURE ub_retail_reserve(IN p_request CHAR(36),IN p_property INT,IN p_seller VARCHAR(50),IN p_rev BIGINT UNSIGNED,
 IN p_buyer VARCHAR(50),IN p_sku VARCHAR(40),IN p_item VARCHAR(60),IN p_label VARCHAR(100),IN p_qty INT UNSIGNED,
 IN p_unit INT UNSIGNED,IN p_subtotal INT UNSIGNED,IN p_tax INT UNSIGNED)
BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_balance BIGINT UNSIGNED;
 DECLARE v_open TINYINT;
 DECLARE v_locked TINYINT;
 DECLARE v_stock INT UNSIGNED DEFAULT NULL;
 DECLARE v_id BIGINT UNSIGNED;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,ub_business_revision,ub_business_balance,ub_business_open,locked INTO v_owner,v_rev,v_balance,v_open,v_locked
 FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL OR v_owner<>p_seller OR v_owner=p_buyer OR v_rev<>p_rev OR v_open<>1 OR v_locked<>0 THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Shop closed or ownership changed';
 END IF;
 IF EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=p_property AND status NOT IN ('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_business_finance WHERE property_id=p_property AND status NOT IN ('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_business_retail WHERE property_id=p_property AND active_slot=1)
 OR EXISTS(SELECT 1 FROM ub_business_retail WHERE buyer=p_buyer AND active_slot=1) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Retail operation pending';
 END IF;
 IF EXISTS(SELECT 1 FROM ub_business_prices WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku AND price_cents<>p_unit) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Price changed';
 END IF;
 SELECT quantity INTO v_stock FROM ub_business_stock WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku FOR UPDATE;
 IF v_stock IS NULL OR p_qty<1 OR p_qty>10 OR v_stock<p_qty OR p_unit<1 OR p_unit>1000000
 OR p_subtotal<>CEIL(CAST(p_unit AS DECIMAL(20,0))*p_qty/100) OR p_tax>p_subtotal OR p_subtotal+p_tax>1000000 OR v_balance+p_subtotal>1000000 THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid retail amount, stock or capacity';
 END IF;
 INSERT INTO ub_business_retail(request_key,property_id,ownership_revision,seller,buyer,sku,item_name,item_label,quantity,unit_cents,subtotal,tax,total,stock_before,stock_after,status,active_slot)
 VALUES(p_request,p_property,p_rev,p_seller,p_buyer,p_sku,p_item,p_label,p_qty,p_unit,p_subtotal,p_tax,p_subtotal+p_tax,v_stock,v_stock-p_qty,'reserved',1);
 SET v_id=LAST_INSERT_ID();
 UPDATE ub_business_stock SET quantity=v_stock-p_qty WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku;
 INSERT INTO ub_business_stock_moves(property_id,ownership_revision,citizenid,sku,delta,quantity_before,quantity_after,kind,retail_id)
 VALUES(p_property,p_rev,p_seller,p_sku,-CAST(p_qty AS SIGNED),v_stock,v_stock-p_qty,'retail_reserve',v_id);
 COMMIT;
END//

-- Automatic cancellation is allowed ONLY before the durable debiting stage.
CREATE PROCEDURE ub_retail_cancel(IN p_id BIGINT UNSIGNED,IN p_property INT,IN p_buyer VARCHAR(50))
BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_sku VARCHAR(40) DEFAULT NULL;
 DECLARE v_qty INT UNSIGNED;
 DECLARE v_after INT UNSIGNED;
 DECLARE v_stock INT UNSIGNED DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,ub_business_revision INTO v_owner,v_rev FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Shop unavailable'; END IF;
 SELECT sku,quantity,stock_after INTO v_sku,v_qty,v_after FROM ub_business_retail
 WHERE id=p_id AND property_id=p_property AND seller=v_owner AND ownership_revision=v_rev AND buyer=p_buyer AND status='reserved' AND active_slot=1 FOR UPDATE;
 IF v_sku IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Order not safely cancellable'; END IF;
 SELECT quantity INTO v_stock FROM ub_business_stock WHERE property_id=p_property AND ownership_revision=v_rev AND sku=v_sku FOR UPDATE;
 IF v_stock IS NULL OR v_stock<>v_after OR v_stock+v_qty>10000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Reservation changed'; END IF;
 UPDATE ub_business_stock SET quantity=v_stock+v_qty WHERE property_id=p_property AND ownership_revision=v_rev AND sku=v_sku;
 INSERT INTO ub_business_stock_moves(property_id,ownership_revision,citizenid,sku,delta,quantity_before,quantity_after,kind,retail_id)
 VALUES(p_property,v_rev,v_owner,v_sku,v_qty,v_stock,v_stock+v_qty,'retail_release',p_id);
 UPDATE ub_business_retail SET status='cancelled',active_slot=NULL WHERE id=p_id;
 COMMIT;
END//

-- Inventory grant is external; caller marks it 'granted' only after success.
-- Revenue + governmental tax + completed receipt are committed together.
CREATE PROCEDURE ub_retail_finalize(IN p_id BIGINT UNSIGNED,IN p_property INT,IN p_buyer VARCHAR(50))
BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_balance BIGINT UNSIGNED;
 DECLARE v_subtotal INT UNSIGNED DEFAULT NULL;
 DECLARE v_tax INT UNSIGNED;
 DECLARE v_state BIGINT UNSIGNED DEFAULT NULL;
 DECLARE v_fin BIGINT UNSIGNED;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,ub_business_revision,ub_business_balance INTO v_owner,v_rev,v_balance FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Shop unavailable'; END IF;
 SELECT subtotal,tax INTO v_subtotal,v_tax FROM ub_business_retail
 WHERE id=p_id AND property_id=p_property AND seller=v_owner AND ownership_revision=v_rev AND buyer=p_buyer AND status='granted' AND active_slot=1 FOR UPDATE;
 IF v_subtotal IS NULL OR v_balance+v_subtotal>1000000 OR NOT EXISTS(SELECT 1 FROM ub_business_stock_moves WHERE retail_id=p_id AND kind='retail_reserve') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Receipt not ready or business balance limit';
 END IF;
 IF v_tax>0 THEN
  SELECT balance INTO v_state FROM ub_state_budget WHERE id=1 FOR UPDATE;
  IF v_state IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State budget missing'; END IF;
  INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name)
   VALUES(CONCAT('ub_vehicles:retail_',p_id),'business_tax',v_tax,0,'ub_vehicles');
  UPDATE ub_state_budget SET balance=v_state+v_tax WHERE id=1;
 END IF;
 INSERT INTO ub_business_finance(property_id,citizenid,ownership_revision,kind,amount,balance_before,balance_after,status)
 VALUES(p_property,v_owner,v_rev,'revenue',v_subtotal,v_balance,v_balance+v_subtotal,'complete');
 SET v_fin=LAST_INSERT_ID();
 UPDATE ub_properties SET ub_business_balance=v_balance+v_subtotal WHERE id=p_property;
 UPDATE ub_business_retail SET status='complete',active_slot=NULL,finance_id=v_fin WHERE id=p_id;
 COMMIT;
END//

CREATE TRIGGER ub_business_retail_before_transfer BEFORE UPDATE ON ub_properties FOR EACH ROW FOLLOWS ub_business_stock_before_transfer
BEGIN
 IF OLD.slot_cmd='bizz' AND NOT(OLD.owner<=>NEW.owner) AND EXISTS(SELECT 1 FROM ub_business_retail WHERE property_id=OLD.id AND active_slot=1) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Resolve retail checkout before transfer';
 END IF;
END//
DELIMITER ;

-- === resources/ub_vehicles/sql/ub_business_F5.sql ===
-- F5: NPC retail is entirely SQL-atomic. Apply once after F4, with writers stopped.
DROP PROCEDURE IF EXISTS ub_f5_preflight;
DELIMITER //
CREATE PROCEDURE ub_f5_preflight()
BEGIN
 IF NOT EXISTS(SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_retail')
 OR NOT EXISTS(SELECT 1 FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_retail_finalize')
 OR NOT EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_stock_moves' AND COLUMN_NAME='retail_id') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Complete F4 first';
 END IF;
 IF EXISTS(SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_npc_sales')
 OR EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_stock_moves' AND COLUMN_NAME='npc_id')
 OR EXISTS(SELECT 1 FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_npc_sale') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='F5 exists or partial; inspect manually';
 END IF;
END//
DELIMITER ;
CALL ub_f5_preflight();
DROP PROCEDURE ub_f5_preflight;

CREATE TABLE ub_business_npc_sales (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 property_id INT NOT NULL,
 ownership_revision BIGINT UNSIGNED NOT NULL,
 seller VARCHAR(50) NOT NULL,
 slot_id BIGINT UNSIGNED NOT NULL,
 owner_online TINYINT UNSIGNED NOT NULL,
 sku VARCHAR(40) NOT NULL,
 item_label VARCHAR(100) NOT NULL,
 quantity INT UNSIGNED NOT NULL,
 unit_cents INT UNSIGNED NOT NULL,
 subtotal INT UNSIGNED NOT NULL,
 tax INT UNSIGNED NOT NULL,
 stock_before INT UNSIGNED NOT NULL,
 stock_after INT UNSIGNED NOT NULL,
 finance_id BIGINT UNSIGNED NOT NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 UNIQUE KEY ub_npc_property_slot(property_id,slot_id),
 UNIQUE KEY ub_npc_finance(finance_id),
 INDEX ub_npc_history(property_id,ownership_revision,id),
 CONSTRAINT ub_npc_sale_rule CHECK(
  owner_online IN (0,1) AND (owner_online=1 OR MOD(slot_id,5)=MOD(property_id,5))
  AND quantity BETWEEN 1 AND 3 AND unit_cents BETWEEN 1 AND 30000
  AND subtotal BETWEEN 1 AND 300 AND subtotal=CEIL(CAST(unit_cents AS DECIMAL(20,0))*quantity/100)
  AND tax<=subtotal AND stock_before=stock_after+quantity
 )
) ENGINE=InnoDB;
ALTER TABLE ub_business_stock_moves
 ADD COLUMN npc_id BIGINT UNSIGNED NULL,
 ADD UNIQUE KEY ub_stock_npc_once(npc_id);

DELIMITER //
-- One sale per PROPERTY per current 12-minute epoch slot (also across transfers/restarts).
-- No backfill and no external cash or inventory path. Off-hours slot rotates across properties.
CREATE PROCEDURE ub_npc_sale(IN p_property INT,IN p_owner VARCHAR(50),IN p_rev BIGINT UNSIGNED,
 IN p_slot BIGINT UNSIGNED,IN p_online TINYINT UNSIGNED,IN p_sku VARCHAR(40),IN p_label VARCHAR(100),
 IN p_qty INT UNSIGNED,IN p_unit INT UNSIGNED,IN p_tax INT UNSIGNED)
proc: BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_kind VARCHAR(30);
 DECLARE v_open TINYINT;
 DECLARE v_locked TINYINT;
 DECLARE v_balance BIGINT UNSIGNED;
 DECLARE v_stock INT UNSIGNED DEFAULT NULL;
 DECLARE v_base INT UNSIGNED DEFAULT 0;
 DECLARE v_price INT UNSIGNED DEFAULT NULL;
 DECLARE v_limit INT UNSIGNED DEFAULT 0;
 DECLARE v_subtotal INT UNSIGNED;
 DECLARE v_fin BIGINT UNSIGNED;
 DECLARE v_sale BIGINT UNSIGNED;
 DECLARE v_state BIGINT UNSIGNED DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 -- Malformed callers fail closed. All prices and items are server-generated.
 IF p_property IS NULL OR p_property<=0 OR p_owner IS NULL OR p_owner='' OR p_rev IS NULL OR p_slot IS NULL
 OR p_online IS NULL OR p_online NOT IN(0,1) OR p_sku IS NULL OR p_label IS NULL OR p_label=''
 OR p_qty IS NULL OR p_qty NOT BETWEEN 1 AND 3 OR p_unit IS NULL OR p_unit NOT BETWEEN 1 AND 30000
 OR p_tax IS NULL THEN LEAVE proc; END IF;
 START TRANSACTION;
 SELECT owner,ub_business_revision,sub_type,ub_business_open,locked,ub_business_balance
 INTO v_owner,v_rev,v_kind,v_open,v_locked,v_balance
 FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL OR v_owner<>p_owner OR v_rev<>p_rev OR v_open<>1 OR v_locked<>0
 OR p_slot<>FLOOR(UNIX_TIMESTAMP()/720) OR (p_online=0 AND MOD(p_slot,5)<>MOD(p_property,5)) THEN
  ROLLBACK; LEAVE proc;
 END IF;
 IF EXISTS(SELECT 1 FROM ub_business_npc_sales WHERE property_id=p_property AND slot_id=p_slot)
 OR EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=p_property AND status NOT IN('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_business_finance WHERE property_id=p_property AND status NOT IN('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_business_retail WHERE property_id=p_property AND active_slot=1) THEN
  ROLLBACK; LEAVE proc;
 END IF;
 -- Hard caps independent of Lua; only supported F4 physical retail SKUs.
 SET v_limit=CASE v_kind WHEN 'market' THEN 75 WHEN 'fastfood' THEN 45 WHEN 'trafika' THEN 35
  WHEN 'butik' THEN 80 WHEN 'optika' THEN 150 WHEN 'juvelirnica' THEN 300 WHEN 'gunshop' THEN 45 ELSE 0 END;
 IF v_limit=0 OR NOT COALESCE(
 CASE v_kind
  WHEN 'market' THEN FIND_IN_SET(p_sku,'water,juice,energy,sandwich,bandage,firstaid')
  WHEN 'fastfood' THEN FIND_IN_SET(p_sku,'burger,pizza,meal,juice,water')
  WHEN 'trafika' THEN FIND_IN_SET(p_sku,'cigarettes,umbrella')
  WHEN 'butik' THEN FIND_IN_SET(p_sku,'shirt,jacket,trousers,cap,shoes')
  WHEN 'optika' THEN FIND_IN_SET(p_sku,'glasses,sunglasses,premium_glasses')
  WHEN 'juvelirnica' THEN FIND_IN_SET(p_sku,'watch,necklace,ring')
  WHEN 'gunshop' THEN FIND_IN_SET(p_sku,'holster') ELSE 0 END,0) THEN
  ROLLBACK; LEAVE proc;
 END IF;
 IF (v_kind IN('optika','juvelirnica','gunshop') AND p_qty<>1) OR
 (p_sku='umbrella' AND p_qty>2) THEN ROLLBACK; LEAVE proc; END IF;
 SET v_base=CASE p_sku WHEN 'water' THEN 300 WHEN 'juice' THEN 500 WHEN 'energy' THEN 800
 WHEN 'sandwich' THEN 600 WHEN 'bandage' THEN 1500 WHEN 'firstaid' THEN 6000
 WHEN 'burger' THEN 900 WHEN 'pizza' THEN 1500 WHEN 'meal' THEN 2000
 WHEN 'cigarettes' THEN 1200 WHEN 'umbrella' THEN 2000 WHEN 'shirt' THEN 2500 WHEN 'jacket' THEN 6500
 WHEN 'trousers' THEN 4000 WHEN 'cap' THEN 1500 WHEN 'shoes' THEN 5000 WHEN 'glasses' THEN 4500
 WHEN 'sunglasses' THEN 6500 WHEN 'premium_glasses' THEN 12000 WHEN 'watch' THEN 18000
 WHEN 'necklace' THEN 25000 WHEN 'ring' THEN 15000 WHEN 'holster' THEN 3500 ELSE 0 END;
 SELECT price_cents INTO v_price FROM ub_business_prices WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku FOR UPDATE;
 SET v_price=COALESCE(v_price,v_base);
 SET v_subtotal=CEIL(CAST(p_unit AS DECIMAL(20,0))*p_qty/100);
 IF v_base=0 OR p_unit<>v_price OR p_unit<CEIL(v_base*0.8) OR p_unit>FLOOR(v_base*1.2)
 OR v_subtotal>v_limit OR p_tax<>FLOOR(v_subtotal*0.05+0.5) OR v_balance+v_subtotal>1000000 THEN
  ROLLBACK; LEAVE proc;
 END IF;
 SELECT quantity INTO v_stock FROM ub_business_stock WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku FOR UPDATE;
 IF v_stock IS NULL OR v_stock<p_qty THEN ROLLBACK; LEAVE proc; END IF;
 IF p_tax>0 THEN
  SELECT balance INTO v_state FROM ub_state_budget WHERE id=1 FOR UPDATE;
  IF v_state IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State budget missing'; END IF;
 END IF;
 INSERT INTO ub_business_finance(property_id,citizenid,ownership_revision,kind,amount,balance_before,balance_after,status)
 VALUES(p_property,p_owner,p_rev,'revenue',v_subtotal,v_balance,v_balance+v_subtotal,'complete');
 SET v_fin=LAST_INSERT_ID();
 INSERT INTO ub_business_npc_sales(property_id,ownership_revision,seller,slot_id,owner_online,sku,item_label,quantity,unit_cents,subtotal,tax,stock_before,stock_after,finance_id)
 VALUES(p_property,p_rev,p_owner,p_slot,p_online,p_sku,p_label,p_qty,p_unit,v_subtotal,p_tax,v_stock,v_stock-p_qty,v_fin);
 SET v_sale=LAST_INSERT_ID();
 UPDATE ub_business_stock SET quantity=v_stock-p_qty WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku;
 INSERT INTO ub_business_stock_moves(property_id,ownership_revision,citizenid,sku,delta,quantity_before,quantity_after,kind,npc_id)
 VALUES(p_property,p_rev,p_owner,p_sku,-CAST(p_qty AS SIGNED),v_stock,v_stock-p_qty,'npc_sale',v_sale);
 UPDATE ub_properties SET ub_business_balance=v_balance+v_subtotal WHERE id=p_property;
 IF p_tax>0 THEN
  INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name)
  VALUES(CONCAT('ub_vehicles:npc_',v_sale),'business_tax',p_tax,0,'ub_vehicles');
  UPDATE ub_state_budget SET balance=v_state+p_tax WHERE id=1;
 END IF;
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_vehicles/sql/ub_business_F6.sql ===
-- F6, after F5. Stop UB writers and back up. Settings are live DB values, seeded once.
DROP PROCEDURE IF EXISTS ub_f6_preflight;
DELIMITER //
CREATE PROCEDURE ub_f6_preflight()
BEGIN
 IF NOT EXISTS(SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_npc_sales') THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Complete F5 first'; END IF;
 IF EXISTS(SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN('ub_job_company_settings','ub_job_company_work'))
 OR EXISTS(SELECT 1 FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME IN('ub_job_company_capture','ub_job_company_before_transfer'))
 OR EXISTS(SELECT 1 FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN('ub_job_company_settle','ub_job_company_map','ub_job_company_configure')) THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='F6 exists or partial; inspect manually'; END IF;
END//
DELIMITER ;
CALL ub_f6_preflight();
DROP PROCEDURE ub_f6_preflight;
CREATE TABLE ub_job_company_settings (
 job VARCHAR(40) PRIMARY KEY,
 property_id INT NULL,
 label VARCHAR(100) NOT NULL,
 min_level INT UNSIGNED NOT NULL,
 price INT UNSIGNED NOT NULL,
 share_percent INT UNSIGNED NOT NULL,
 hourly_cap INT UNSIGNED NOT NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 1,
 revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 UNIQUE KEY ub_job_company_property(property_id),
 CONSTRAINT ub_job_company_setting_rule CHECK(min_level BETWEEN 14 AND 100 AND price BETWEEN 1 AND 950000 AND share_percent<=30 AND hourly_cap<=25000 AND enabled IN(0,1))
) ENGINE=InnoDB;
CREATE TABLE ub_job_company_work (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 property_id INT NOT NULL,
 ownership_revision BIGINT UNSIGNED NOT NULL,
 owner VARCHAR(50) NOT NULL,
 worker VARCHAR(50) NOT NULL,
 job VARCHAR(40) NOT NULL,
 hour_id BIGINT UNSIGNED NOT NULL,
 amount INT UNSIGNED NOT NULL,
 share_percent INT UNSIGNED NOT NULL,
 hourly_cap INT UNSIGNED NOT NULL,
 credited INT UNSIGNED NOT NULL DEFAULT 0,
 tax INT UNSIGNED NOT NULL DEFAULT 0,
 finance_id BIGINT UNSIGNED NULL,
 status VARCHAR(16) NOT NULL DEFAULT 'pending',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 UNIQUE KEY ub_job_company_finance(finance_id),
 INDEX ub_job_company_pending(status,id),
 INDEX ub_job_company_hour(property_id,hour_id,status,id),
 INDEX ub_job_company_owner(property_id,ownership_revision,id),
 CONSTRAINT ub_job_company_work_rule CHECK(owner<>worker AND amount BETWEEN 1 AND 5000 AND share_percent<=30 AND hourly_cap<=25000 AND credited<=hourly_cap AND tax<=credited AND
 ((status='pending' AND credited=0 AND tax=0 AND finance_id IS NULL) OR
 (status='complete' AND ((credited=0 AND finance_id IS NULL) OR (credited>0 AND finance_id IS NOT NULL)))))
) ENGINE=InnoDB;
INSERT INTO ub_job_company_settings(job,label,min_level,price,share_percent,hourly_cap) VALUES
('cistac','United Clean',14,100000,12,288),
('farmer','United Agro',14,115000,12,324),
('smecar','Eko Balkan',14,130000,12,360),
('vrtlar','Green Balkan',14,145000,12,396),
('skladistar','United Warehouse',15,165000,12,432),
('dostavljac','Balkan Express',15,185000,12,504),
('mehanicar','Auto Assist',15,195000,12,504),
('gradjevinac','Balkan Gradnja',15,210000,12,540),
('rudar','Balkan Mining',16,235000,12,576),
('ribar','Adriatic Fish',16,260000,12,720),
('postar','Balkan Pošta',16,275000,12,720),
('grobar','Memorijal',16,285000,12,756),
('slepa','United Towing',17,310000,12,792),
('taxi','UnitedTaxi',17,340000,12,864),
('bus','Balkan Bus',17,350000,12,864),
('drvosjeca','Pilana',17,385000,12,972),
('lovac','Balkan Lov',18,420000,12,1080),
('zastitar','United Security',18,465000,12,1152),
('kamiondzija','Balkan Logistics',19,550000,12,1332),
('bankar_transport','United Secure Transport',19,610000,12,1368),
('deejay','Balkan Entertainment',19,625000,12,1404),
('pilot','United Airlines',20,700000,12,1440);
DELIMITER //
-- Existing validated PayJobServer UPDATE is the only normal earnings increment.
-- Capture only actual increases after cap. Payday reset, base pay, tips and wallet income never qualify.
CREATE TRIGGER ub_job_company_capture AFTER UPDATE ON ub_job_work FOR EACH ROW
BEGIN
 DECLARE v_property INT DEFAULT NULL;
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_open TINYINT DEFAULT 0;
 DECLARE v_locked TINYINT DEFAULT 1;
 DECLARE v_enabled TINYINT DEFAULT 0;
 DECLARE v_share INT UNSIGNED DEFAULT 0;
 DECLARE v_cap INT UNSIGNED DEFAULT 0;
 IF NEW.job=OLD.job AND NEW.earnings>OLD.earnings AND NEW.earnings-OLD.earnings<=5000 THEN
  SELECT property_id INTO v_property FROM ub_job_company_settings WHERE job=NEW.job;
  IF v_property IS NOT NULL THEN
   -- Lock the company before capturing. Closure and transfer cannot race a late accrual.
   SELECT owner,ub_business_revision,ub_business_open,locked INTO v_owner,v_rev,v_open,v_locked
    FROM ub_properties WHERE id=v_property AND slot_cmd='bizz' AND sub_type=CONCAT('work_',NEW.job) FOR UPDATE;
   SELECT enabled,share_percent,hourly_cap INTO v_enabled,v_share,v_cap FROM ub_job_company_settings WHERE job=NEW.job AND property_id=v_property FOR UPDATE;
   IF v_enabled=1 AND v_share>0 AND v_cap>0 AND v_owner IS NOT NULL AND v_owner<>'' AND v_owner<>NEW.citizenid AND v_open=1 AND v_locked=0 THEN
    INSERT INTO ub_job_company_work(property_id,ownership_revision,owner,worker,job,hour_id,amount,share_percent,hourly_cap)
    VALUES(v_property,v_rev,v_owner,NEW.citizenid,NEW.job,FLOOR(UNIX_TIMESTAMP()/3600),NEW.earnings-OLD.earnings,v_share,v_cap);
   END IF;
  END IF;
 END IF;
END//
-- Closed company accruals still settle. A transfer cannot bypass pending accruals.
CREATE TRIGGER ub_job_company_before_transfer BEFORE UPDATE ON ub_properties FOR EACH ROW FOLLOWS ub_business_retail_before_transfer
BEGIN
 IF OLD.slot_cmd='bizz' AND NOT(OLD.owner<=>NEW.owner) AND EXISTS(
  SELECT 1 FROM ub_job_company_work WHERE property_id=OLD.id AND status='pending') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Settle company work before transfer';
 END IF;
END//
CREATE PROCEDURE ub_job_company_settle(IN p_id BIGINT UNSIGNED,IN p_property INT)
proc: BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_balance BIGINT UNSIGNED;
 DECLARE v_job VARCHAR(40) DEFAULT NULL;
 DECLARE v_hour BIGINT UNSIGNED;
 DECLARE v_amount INT UNSIGNED;
 DECLARE v_pct INT UNSIGNED;
 DECLARE v_cap INT UNSIGNED;
 DECLARE v_prior BIGINT UNSIGNED;
 DECLARE v_cents BIGINT UNSIGNED;
 DECLARE v_credit INT UNSIGNED;
 DECLARE v_tax INT UNSIGNED;
 DECLARE v_fin BIGINT UNSIGNED DEFAULT NULL;
 DECLARE v_state BIGINT UNSIGNED DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,ub_business_revision,ub_business_balance INTO v_owner,v_rev,v_balance
 FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL THEN ROLLBACK; LEAVE proc; END IF;
 SELECT job,hour_id,amount,share_percent,hourly_cap INTO v_job,v_hour,v_amount,v_pct,v_cap
 FROM ub_job_company_work WHERE id=p_id AND property_id=p_property AND owner=v_owner AND ownership_revision=v_rev AND status='pending' FOR UPDATE;
 IF v_job IS NULL OR EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=p_property AND status NOT IN('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_business_finance WHERE property_id=p_property AND status NOT IN('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_business_retail WHERE property_id=p_property AND active_slot=1)
 OR EXISTS(SELECT 1 FROM ub_job_company_work WHERE property_id=p_property AND status='pending' AND id<p_id) THEN ROLLBACK; LEAVE proc; END IF;
 SELECT COALESCE(SUM(credited),0) INTO v_prior FROM ub_job_company_work WHERE property_id=p_property AND hour_id=v_hour AND status='complete';
 SELECT COALESCE(SUM(CAST(amount AS UNSIGNED)*share_percent),0) INTO v_cents FROM ub_job_company_work
 WHERE property_id=p_property AND hour_id=v_hour AND ownership_revision=v_rev AND status='complete';
 SET v_credit=LEAST(FLOOR((v_cents+v_amount*v_pct)/100)-FLOOR(v_cents/100),GREATEST(0,CAST(v_cap AS SIGNED)-CAST(v_prior AS SIGNED)),GREATEST(0,1000000-CAST(v_balance AS SIGNED)));
 SET v_tax=FLOOR(v_credit*0.05+0.5);
 IF v_credit>0 THEN
  IF v_tax>0 THEN
   SELECT balance INTO v_state FROM ub_state_budget WHERE id=1 FOR UPDATE;
   IF v_state IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State budget missing'; END IF;
   INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name)
   VALUES(CONCAT('ub_vehicles:job_company_',p_id),'business_tax',v_tax,0,'ub_vehicles');
   UPDATE ub_state_budget SET balance=v_state+v_tax WHERE id=1;
  END IF;
  INSERT INTO ub_business_finance(property_id,citizenid,ownership_revision,kind,amount,balance_before,balance_after,status)
  VALUES(p_property,v_owner,v_rev,'revenue',v_credit,v_balance,v_balance+v_credit,'complete');
  SET v_fin=LAST_INSERT_ID();
  UPDATE ub_properties SET ub_business_balance=v_balance+v_credit WHERE id=p_property;
 END IF;
 UPDATE ub_job_company_work SET credited=v_credit,tax=v_tax,finance_id=v_fin,status='complete' WHERE id=p_id;
 COMMIT;
END//
CREATE PROCEDURE ub_job_company_map(IN p_job VARCHAR(40),IN p_x DOUBLE,IN p_y DOUBLE,IN p_z DOUBLE,IN p_h DOUBLE)
proc: BEGIN
 DECLARE v_id INT DEFAULT NULL;
 DECLARE v_level INT DEFAULT NULL;
 DECLARE v_price INT;
 DECLARE v_label VARCHAR(100);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT property_id,min_level,price,label INTO v_id,v_level,v_price,v_label FROM ub_job_company_settings WHERE job=p_job FOR UPDATE;
 IF v_level IS NULL OR v_id IS NOT NULL OR EXISTS(SELECT 1 FROM ub_properties WHERE sub_type=CONCAT('work_',p_job))
 OR EXISTS(SELECT 1 FROM ub_properties WHERE POW(enter_x-p_x,2)+POW(enter_y-p_y,2)+POW(enter_z-p_z,2)<16) THEN ROLLBACK; LEAVE proc; END IF;
 INSERT INTO ub_properties(slot_cmd,sub_type,label,min_level,price,enter_x,enter_y,enter_z,enter_w)
 VALUES('bizz',CONCAT('work_',p_job),v_label,v_level,v_price,p_x,p_y,p_z,p_h);
 SET v_id=LAST_INSERT_ID();
 UPDATE ub_job_company_settings SET property_id=v_id,revision=revision+1 WHERE job=p_job;
 COMMIT;
END//
CREATE PROCEDURE ub_job_company_configure(IN p_job VARCHAR(40),IN p_rev BIGINT UNSIGNED,IN p_level INT UNSIGNED,IN p_price INT UNSIGNED,
 IN p_share INT UNSIGNED,IN p_cap INT UNSIGNED,IN p_enabled TINYINT UNSIGNED)
proc: BEGIN
 DECLARE v_id INT DEFAULT NULL;
 DECLARE v_prop INT DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 IF p_level IS NULL OR p_level NOT BETWEEN 14 AND 100 OR p_price IS NULL OR p_price NOT BETWEEN 1 AND 950000 OR p_share IS NULL OR p_share>30
 OR p_cap IS NULL OR p_cap>25000 OR p_enabled IS NULL OR p_enabled NOT IN(0,1) THEN LEAVE proc; END IF;
 START TRANSACTION;
 SELECT property_id INTO v_id FROM ub_job_company_settings WHERE job=p_job;
 IF v_id IS NOT NULL THEN
  SELECT id INTO v_prop FROM ub_properties WHERE id=v_id AND slot_cmd='bizz' AND sub_type=CONCAT('work_',p_job) FOR UPDATE;
  IF v_prop IS NULL OR EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=v_id AND status NOT IN('complete','cancelled')) THEN ROLLBACK; LEAVE proc; END IF;
 END IF;
 SELECT revision INTO v_rev FROM ub_job_company_settings WHERE job=p_job AND property_id<=>v_id FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN ROLLBACK; LEAVE proc; END IF;
 IF v_id IS NOT NULL THEN UPDATE ub_properties SET min_level=p_level,price=p_price WHERE id=v_id; END IF;
 UPDATE ub_job_company_settings SET min_level=p_level,price=p_price,share_percent=p_share,hourly_cap=p_cap,enabled=p_enabled,revision=revision+1 WHERE job=p_job;
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_vehicles/sql/ub_logistics_F7.sql ===
-- F7 durable freight. Apply once after F6, stopped server.
ALTER TABLE ub_job_work ADD COLUMN freight_units BIGINT UNSIGNED NOT NULL DEFAULT 0;
CREATE TABLE ub_freight_nodes (
 node_key VARCHAR(32) NOT NULL, cargo VARCHAR(16) NOT NULL,
 stock INT UNSIGNED NOT NULL, reserved INT UNSIGNED NOT NULL DEFAULT 0, capacity INT UNSIGNED NOT NULL,
 PRIMARY KEY(node_key,cargo), CONSTRAINT ub_freight_capacity CHECK(stock+reserved<=capacity)
) ENGINE=InnoDB;
CREATE TABLE ub_freight_routes (
 route_key VARCHAR(32) PRIMARY KEY, label VARCHAR(100) NOT NULL, origin VARCHAR(32) NOT NULL,
 destination VARCHAR(32) NOT NULL, cargo VARCHAR(16) NOT NULL, quantity INT UNSIGNED NOT NULL,
 payout INT UNSIGNED NOT NULL, model VARCHAR(32) NOT NULL, fuel_station VARCHAR(32) NULL,
 px DOUBLE NULL, py DOUBLE NULL, pz DOUBLE NULL, ph DOUBLE NULL,
 dx DOUBLE NULL, dy DOUBLE NULL, dz DOUBLE NULL, enabled TINYINT NOT NULL DEFAULT 0
) ENGINE=InnoDB;
CREATE TABLE ub_freight_orders (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, request_key CHAR(36) NOT NULL UNIQUE,
 worker VARCHAR(50) NOT NULL, route_key VARCHAR(32) NOT NULL,
 origin VARCHAR(32) NOT NULL, destination VARCHAR(32) NOT NULL, cargo VARCHAR(16) NOT NULL,
 quantity INT UNSIGNED NOT NULL, payout INT UNSIGNED NOT NULL, fuel_station VARCHAR(32) NULL,
 status ENUM('reserved','complete','cancelled') NOT NULL DEFAULT 'reserved',
 active_slot TINYINT NULL DEFAULT 1, paid INT UNSIGNED NOT NULL DEFAULT 0,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, finished_at TIMESTAMP NULL,
 UNIQUE KEY ub_freight_worker_slot(worker,active_slot), UNIQUE KEY ub_freight_pickup_slot(route_key,active_slot),
 CONSTRAINT ub_freight_state CHECK((status='reserved' AND active_slot IS NOT NULL AND active_slot=1 AND paid=0) OR (status='cancelled' AND active_slot IS NULL AND paid=0) OR (status='complete' AND active_slot IS NULL AND paid>0 AND paid<=payout))
) ENGINE=InnoDB;
CREATE TABLE ub_freight_stock_audit (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, node_key VARCHAR(32) NOT NULL, cargo VARCHAR(16) NOT NULL,
 delta INT NOT NULL, actor VARCHAR(100) NOT NULL, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;
INSERT INTO ub_freight_nodes(node_key,cargo,stock,capacity) VALUES
 ('wood_base','wood',0,180),('sawmill','wood',0,600),
 ('ore_base','ore',0,100),('factory','ore',0,400),
 ('farm_base','produce',0,100),('food_warehouse','produce',0,400),
 ('warehouse','goods',0,100),('city_depot','goods',0,400),
 ('refinery','petrol',6000,20000),('refinery','diesel',6000,20000);
INSERT INTO ub_freight_routes(route_key,label,origin,destination,cargo,quantity,payout,model,fuel_station) VALUES
 ('wood','Balvani: baza drvosječa → pilana','wood_base','sawmill','wood',6,350,'trailerlogs',NULL),
 ('ore','Ruda: rudnik → fabrika','ore_base','factory','ore',5,350,'trailers',NULL),
 ('farm','Poljoprivredni proizvodi → skladište hrane','farm_base','food_warehouse','produce',5,280,'trailers',NULL),
 ('goods','Roba: skladište → gradski depo','warehouse','city_depot','goods',5,300,'trailers2',NULL),
 ('petrol68','Benzin: rafinerija → Route 68','refinery','route68','petrol',1000,400,'tanker','route68'),
 ('diesel68','Dizel: rafinerija → Route 68','refinery','route68','diesel',1000,400,'tanker','route68'),
 ('petrol_davis','Benzin: rafinerija → Davis','refinery','davis','petrol',1000,400,'tanker','davis'),
 ('diesel_davis','Dizel: rafinerija → Davis','refinery','davis','diesel',1000,400,'tanker','davis'),
 ('petrol_sandy','Benzin: rafinerija → Sandy Shores','refinery','sandy','petrol',1000,400,'tanker','sandy'),
 ('diesel_sandy','Dizel: rafinerija → Sandy Shores','refinery','sandy','diesel',1000,400,'tanker','sandy');
DELIMITER $$
CREATE TRIGGER ub_freight_production AFTER UPDATE ON ub_job_work FOR EACH ROW
BEGIN
 DECLARE n VARCHAR(32) DEFAULT NULL; DECLARE c VARCHAR(16);
 DECLARE units INT;
 IF NEW.job=OLD.job AND NEW.earnings>OLD.earnings AND NEW.freight_units>OLD.freight_units THEN
  SET units=LEAST(6,NEW.freight_units-OLD.freight_units);
  CASE NEW.job
   WHEN 'drvosjeca' THEN SET n='wood_base',c='wood';
   WHEN 'rudar' THEN SET n='ore_base',c='ore';
   WHEN 'farmer' THEN SET n='farm_base',c='produce';
   WHEN 'skladistar' THEN SET n='warehouse',c='goods';
   ELSE SET n=NULL;
  END CASE;
  IF n IS NOT NULL THEN
   UPDATE ub_freight_nodes SET stock=stock+LEAST(units,capacity-stock-reserved) WHERE node_key=n AND cargo=c;
  END IF;
 END IF;
END$$
CREATE PROCEDURE ub_freight_reserve(IN req CHAR(36),IN cid VARCHAR(50),IN rk VARCHAR(32),IN worker_cap INT)
proc: BEGIN
 DECLARE j VARCHAR(32); DECLARE earn INT; DECLARE orig VARCHAR(32); DECLARE dest VARCHAR(32);
 DECLARE c VARCHAR(16); DECLARE q INT; DECLARE p INT; DECLARE fs VARCHAR(32); DECLARE free_qty DECIMAL(14,4);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT job,earnings INTO j,earn FROM ub_job_work WHERE citizenid=cid FOR UPDATE;
 IF j IS NULL OR j<>'kamiondzija' OR earn>=worker_cap THEN ROLLBACK; LEAVE proc; END IF;
 SELECT origin,destination,cargo,quantity,payout,fuel_station INTO orig,dest,c,q,p,fs FROM ub_freight_routes
  WHERE route_key=rk AND enabled=1 AND px IS NOT NULL AND py IS NOT NULL AND pz IS NOT NULL AND ph IS NOT NULL
  AND dx IS NOT NULL AND dy IS NOT NULL AND dz IS NOT NULL FOR UPDATE;
 IF orig IS NULL OR orig=dest OR q<=0 OR p<=0 OR p>5000 THEN ROLLBACK; LEAVE proc; END IF;
 IF fs IS NULL THEN SELECT capacity-stock-reserved INTO free_qty FROM ub_freight_nodes WHERE node_key=dest AND cargo=c;
 ELSE SELECT capacity-stock INTO free_qty FROM ub_fuel_stock WHERE station=fs AND fuel=c; END IF;
 IF free_qty IS NULL OR free_qty<q THEN ROLLBACK; LEAVE proc; END IF;
 UPDATE ub_freight_nodes SET stock=stock-q,reserved=reserved+q WHERE node_key=orig AND cargo=c AND stock>=q;
 IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
 INSERT INTO ub_freight_orders(request_key,worker,route_key,origin,destination,cargo,quantity,payout,fuel_station)
 VALUES(req,cid,rk,orig,dest,c,q,p,fs);
 COMMIT;
END$$
CREATE PROCEDURE ub_freight_cancel(IN req CHAR(36))
proc: BEGIN
 DECLARE orig VARCHAR(32); DECLARE c VARCHAR(16); DECLARE q INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT origin,cargo,quantity INTO orig,c,q FROM ub_freight_orders WHERE request_key=req AND status='reserved' FOR UPDATE;
 IF orig IS NULL THEN ROLLBACK; LEAVE proc; END IF;
 UPDATE ub_freight_nodes SET stock=stock+q,reserved=reserved-q WHERE node_key=orig AND cargo=c AND reserved>=q;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Freight reservation missing'; END IF;
 UPDATE ub_freight_orders SET status='cancelled',active_slot=NULL,finished_at=CURRENT_TIMESTAMP WHERE request_key=req;
 COMMIT;
END$$
CREATE PROCEDURE ub_freight_complete(IN req CHAR(36),IN cid VARCHAR(50),IN worker_cap INT)
proc: BEGIN
 DECLARE j VARCHAR(32); DECLARE earn INT; DECLARE orig VARCHAR(32); DECLARE dest VARCHAR(32);
 DECLARE c VARCHAR(16); DECLARE q INT; DECLARE p INT; DECLARE fs VARCHAR(32); DECLARE pay INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT job,earnings INTO j,earn FROM ub_job_work WHERE citizenid=cid FOR UPDATE;
 IF j IS NULL OR j<>'kamiondzija' OR earn>=worker_cap THEN ROLLBACK; LEAVE proc; END IF;
 SELECT origin,destination,cargo,quantity,payout,fuel_station INTO orig,dest,c,q,p,fs FROM ub_freight_orders
 WHERE request_key=req AND worker=cid AND status='reserved' FOR UPDATE;
 IF orig IS NULL THEN ROLLBACK; LEAVE proc; END IF;
 UPDATE ub_freight_nodes SET reserved=reserved-q WHERE node_key=orig AND cargo=c AND reserved>=q;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Freight reservation missing'; END IF;
 IF fs IS NULL THEN
  UPDATE ub_freight_nodes SET stock=stock+q WHERE node_key=dest AND cargo=c AND capacity-stock-reserved>=q;
  IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
 ELSE
  UPDATE ub_fuel_stock SET stock=stock+q WHERE station=fs AND fuel=c AND capacity-stock>=q;
  IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
 END IF;
 SET pay=LEAST(p,worker_cap-earn);
 UPDATE ub_job_work SET earnings=earnings+pay WHERE citizenid=cid AND job='kamiondzija';
 IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
 UPDATE ub_freight_orders SET status='complete',active_slot=NULL,paid=pay,finished_at=CURRENT_TIMESTAMP WHERE request_key=req;
 COMMIT;
END$$
CREATE PROCEDURE ub_freight_adjust(IN n VARCHAR(32),IN c VARCHAR(16),IN qty INT,IN who VARCHAR(100))
proc: BEGIN
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 UPDATE ub_freight_nodes SET stock=CAST(stock AS SIGNED)+qty WHERE node_key=n AND cargo=c
 AND CAST(stock AS SIGNED)+qty>=0 AND CAST(stock AS SIGNED)+qty<=capacity-reserved;
 IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
 INSERT INTO ub_freight_stock_audit(node_key,cargo,delta,actor) VALUES(n,c,qty,who);
 COMMIT;
END$$
DELIMITER ;

-- === resources/ub_vehicles/sql/ub_logistics_F7_1.sql ===
-- F7.1: independent, randomly assigned NPC freight. Apply once after F7; stop server.
ALTER TABLE ub_freight_routes ADD COLUMN contract_type ENUM('stock','npc') NOT NULL DEFAULT 'stock',
 ADD CONSTRAINT ub_freight_route_npc_rule CHECK(contract_type='stock' OR (origin='npc_sender' AND destination='npc_customer' AND quantity=1 AND fuel_station IS NULL));
ALTER TABLE ub_freight_orders ADD COLUMN contract_type ENUM('stock','npc') NOT NULL DEFAULT 'stock',
 ADD INDEX ub_freight_npc_history(worker,contract_type,status,finished_at),
 ADD CONSTRAINT ub_freight_order_npc_rule CHECK(contract_type='stock' OR (origin='npc_sender' AND destination='npc_customer' AND quantity=1 AND fuel_station IS NULL));
-- Draft test points: road-accessible areas must be checked in FXServer. Remap via /teretpunkt.
-- NPC orders use a single sealed consignment, not physical inventory nodes.
INSERT INTO ub_freight_routes(route_key,label,origin,destination,cargo,quantity,payout,model,fuel_station,
 px,py,pz,ph,dx,dy,dz,enabled,contract_type) VALUES
 ('npc_cars','Automobili · Terminal → Paleto Bay','npc_sender','npc_customer','cars',1,420,'tr2',NULL, 926.5,-3064.4,5.9,90, -114.0,6357.0,31.5,1,'npc'),
 ('npc_construction','Građevinski materijal · Elysian Island → Harmony','npc_sender','npc_customer','construction',1,350,'trflat',NULL, 746.0,-2905.0,5.9,180, 556.0,2738.0,42.2,1,'npc'),
 ('npc_furniture','Namještaj · La Mesa → Sandy Shores','npc_sender','npc_customer','furniture',1,320,'trailers2',NULL, 797.0,-1038.0,26.4,90, 1724.0,3600.0,35.5,1,'npc'),
 ('npc_appliances','Bijela tehnika · Cypress Flats → Grapeseed','npc_sender','npc_customer','appliances',1,340,'trailers',NULL, 936.0,-1559.0,30.7,90, 1680.0,4823.0,42.0,1,'npc'),
 ('npc_electronics','Elektronika · LSIA → La Mesa','npc_sender','npc_customer','electronics',1,380,'trailers3',NULL, -1025.0,-2700.0,13.8,150, 795.0,-1110.0,28.5,1,'npc'),
 ('npc_containers','Brodski kontejneri · Terminal → Cypress Flats','npc_sender','npc_customer','containers',1,400,'trailers',NULL, 1138.0,-3092.0,5.9,90, 867.0,-2114.0,30.5,1,'npc'),
 ('npc_frozen','Smrznuta hrana · Elysian Island → Paleto Bay','npc_sender','npc_customer','frozen',1,330,'trailers2',NULL, 680.0,-2776.0,6.0,90, 46.0,6296.0,31.3,1,'npc'),
 ('npc_drinks','Piće · Cypress Flats → Harmony','npc_sender','npc_customer','drinks',1,290,'trailers3',NULL, 884.0,-2175.0,30.5,175, 1190.0,2672.0,37.8,1,'npc'),
 ('npc_farm_eq','Poljoprivredna oprema · Grapeseed → Harmony','npc_sender','npc_customer','farm_eq',1,370,'trflat',NULL, 1700.0,4800.0,42.0,95, 605.0,2755.0,42.0,1,'npc'),
 ('npc_medical','Medicinska oprema · LSIA → Sandy Shores','npc_sender','npc_customer','medical',1,390,'trailers2',NULL, -991.0,-2726.0,13.8,150, 1820.0,3660.0,34.2,1,'npc'),
 ('npc_machinery','Industrijske mašine · La Mesa → Grapeseed','npc_sender','npc_customer','machinery',1,430,'trflat',NULL, 753.0,-1316.0,26.3,90, 1967.0,5178.0,47.9,1,'npc'),
 ('npc_textiles','Tekstil · Harmony → Cypress Flats','npc_sender','npc_customer','textiles',1,280,'trailers',NULL, 590.0,2750.0,42.0,185, 920.0,-2025.0,30.5,1,'npc'),
 ('npc_parts','Automobilski dijelovi · Sandy Shores → La Mesa','npc_sender','npc_customer','parts',1,350,'trailers3',NULL, 1950.0,3720.0,32.0,120, 746.0,-1362.0,26.3,1,'npc'),
 ('npc_recycling','Reciklažni materijal · Paleto Bay → Elysian Island','npc_sender','npc_customer','recycling',1,300,'trailers',NULL, -250.0,6200.0,31.0,135, 663.0,-2690.0,6.1,1,'npc'),
 ('npc_mail','Poštanske pošiljke · Terminal → Sandy Shores','npc_sender','npc_customer','mail',1,320,'trailers2',NULL, 1200.0,-3180.0,5.9,90, 1980.0,3700.0,32.4,1,'npc');
DROP PROCEDURE ub_freight_reserve;
DROP PROCEDURE ub_freight_cancel;
DROP PROCEDURE ub_freight_complete;
DELIMITER $$
CREATE PROCEDURE ub_freight_reserve(IN req CHAR(36),IN cid VARCHAR(50),IN rk VARCHAR(32),IN worker_cap INT)
proc: BEGIN
 DECLARE j VARCHAR(32); DECLARE earn INT; DECLARE orig VARCHAR(32); DECLARE dest VARCHAR(32);
 DECLARE c VARCHAR(16); DECLARE q INT; DECLARE p INT; DECLARE fs VARCHAR(32); DECLARE free_qty DECIMAL(14,4);
 DECLARE v_contract VARCHAR(8);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT job,earnings INTO j,earn FROM ub_job_work WHERE citizenid=cid FOR UPDATE;
 IF j IS NULL OR j<>'kamiondzija' OR earn>=worker_cap THEN ROLLBACK; LEAVE proc; END IF;
 SELECT origin,destination,cargo,quantity,payout,fuel_station,contract_type INTO orig,dest,c,q,p,fs,v_contract FROM ub_freight_routes
  WHERE route_key=rk AND enabled=1 AND px IS NOT NULL AND py IS NOT NULL AND pz IS NOT NULL AND ph IS NOT NULL
  AND dx IS NOT NULL AND dy IS NOT NULL AND dz IS NOT NULL FOR UPDATE;
 IF orig IS NULL OR orig=dest OR q<=0 OR p<=0 OR p>5000 THEN ROLLBACK; LEAVE proc; END IF;
 IF v_contract='stock' THEN
  IF fs IS NULL THEN SELECT capacity-stock-reserved INTO free_qty FROM ub_freight_nodes WHERE node_key=dest AND cargo=c;
  ELSE SELECT capacity-stock INTO free_qty FROM ub_fuel_stock WHERE station=fs AND fuel=c; END IF;
  IF free_qty IS NULL OR free_qty<q THEN ROLLBACK; LEAVE proc; END IF;
  UPDATE ub_freight_nodes SET stock=stock-q,reserved=reserved+q WHERE node_key=orig AND cargo=c AND stock>=q;
  IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
 ELSEIF v_contract='npc' THEN
  IF fs IS NOT NULL OR q<>1 OR orig<>'npc_sender' OR dest<>'npc_customer' THEN ROLLBACK; LEAVE proc; END IF;
  -- Cancellation cooldown survives reconnect/restart; no reroll by spamming cancel.
  IF EXISTS(SELECT 1 FROM ub_freight_orders WHERE worker=cid AND contract_type='npc' AND status='cancelled'
    AND finished_at>CURRENT_TIMESTAMP-INTERVAL 60 SECOND) THEN ROLLBACK; LEAVE proc; END IF;
 ELSE ROLLBACK; LEAVE proc; END IF;
 INSERT INTO ub_freight_orders(request_key,worker,route_key,origin,destination,cargo,quantity,payout,fuel_station,contract_type)
 VALUES(req,cid,rk,orig,dest,c,q,p,fs,v_contract);
 COMMIT;
END$$
CREATE PROCEDURE ub_freight_cancel(IN req CHAR(36))
proc: BEGIN
 DECLARE orig VARCHAR(32); DECLARE c VARCHAR(16); DECLARE q INT; DECLARE v_contract VARCHAR(8);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT origin,cargo,quantity,contract_type INTO orig,c,q,v_contract FROM ub_freight_orders WHERE request_key=req AND status='reserved' FOR UPDATE;
 IF orig IS NULL THEN ROLLBACK; LEAVE proc; END IF;
 IF v_contract='stock' THEN
  UPDATE ub_freight_nodes SET stock=stock+q,reserved=reserved-q WHERE node_key=orig AND cargo=c AND reserved>=q;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Freight reservation missing'; END IF;
 END IF;
 UPDATE ub_freight_orders SET status='cancelled',active_slot=NULL,finished_at=CURRENT_TIMESTAMP WHERE request_key=req;
 COMMIT;
END$$
CREATE PROCEDURE ub_freight_complete(IN req CHAR(36),IN cid VARCHAR(50),IN worker_cap INT)
proc: BEGIN
 DECLARE j VARCHAR(32); DECLARE earn INT; DECLARE orig VARCHAR(32); DECLARE dest VARCHAR(32);
 DECLARE c VARCHAR(16); DECLARE q INT; DECLARE p INT; DECLARE fs VARCHAR(32); DECLARE pay INT; DECLARE v_contract VARCHAR(8);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT job,earnings INTO j,earn FROM ub_job_work WHERE citizenid=cid FOR UPDATE;
 IF j IS NULL OR j<>'kamiondzija' OR earn>=worker_cap THEN ROLLBACK; LEAVE proc; END IF;
 SELECT origin,destination,cargo,quantity,payout,fuel_station,contract_type INTO orig,dest,c,q,p,fs,v_contract FROM ub_freight_orders
 WHERE request_key=req AND worker=cid AND status='reserved' FOR UPDATE;
 IF orig IS NULL THEN ROLLBACK; LEAVE proc; END IF;
 IF v_contract='stock' THEN
  UPDATE ub_freight_nodes SET reserved=reserved-q WHERE node_key=orig AND cargo=c AND reserved>=q;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Freight reservation missing'; END IF;
  IF fs IS NULL THEN
   UPDATE ub_freight_nodes SET stock=stock+q WHERE node_key=dest AND cargo=c AND capacity-stock-reserved>=q;
   IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
  ELSE
   UPDATE ub_fuel_stock SET stock=stock+q WHERE station=fs AND fuel=c AND capacity-stock>=q;
   IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
  END IF;
 ELSEIF v_contract='npc' THEN
  IF fs IS NOT NULL OR q<>1 OR orig<>'npc_sender' OR dest<>'npc_customer' THEN ROLLBACK; LEAVE proc; END IF;
 ELSE ROLLBACK; LEAVE proc; END IF;
 SET pay=LEAST(p,worker_cap-earn);
 UPDATE ub_job_work SET earnings=earnings+pay WHERE citizenid=cid AND job='kamiondzija';
 IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
 UPDATE ub_freight_orders SET status='complete',active_slot=NULL,paid=pay,finished_at=CURRENT_TIMESTAMP WHERE request_key=req;
 COMMIT;
END$$
DELIMITER ;

-- === resources/ub_vehicles/sql/ub_business_F8.sql ===
-- F8 domestic wholesale: use delivered raw stock, not virtual NPC freight.
-- Apply only after F7.1, once, with UB writers stopped.
CREATE TABLE ub_domestic_recipes (
 sku VARCHAR(40) PRIMARY KEY, node_key VARCHAR(32) NOT NULL, cargo VARCHAR(16) NOT NULL,
 units_per_raw INT UNSIGNED NOT NULL, discount_percent INT UNSIGNED NOT NULL DEFAULT 10,
 CONSTRAINT ub_domestic_recipe_rule CHECK(units_per_raw BETWEEN 1 AND 100 AND discount_percent<=30)
) ENGINE=InnoDB;
-- Domestic contribution to processing/assembly; other ingredients and labor included in wholesale cost.
INSERT INTO ub_domestic_recipes(sku,node_key,cargo,units_per_raw) VALUES
 ('juice','food_warehouse','produce',10),('sandwich','food_warehouse','produce',10),
 ('burger','food_warehouse','produce',10),('pizza','food_warehouse','produce',8),('meal','food_warehouse','produce',8),
 ('umbrella','sawmill','wood',10),('watch','factory','ore',5),('glasses','factory','ore',5),
 ('sunglasses','factory','ore',5),('premium_glasses','factory','ore',3),
 ('shirt','city_depot','goods',10),('jacket','city_depot','goods',5),('trousers','city_depot','goods',5),
 ('cap','city_depot','goods',10),('shoes','city_depot','goods',5),
 ('bandage','city_depot','goods',10),('firstaid','city_depot','goods',5),('water','city_depot','goods',10),
 ('energy','city_depot','goods',10),('cigarettes','city_depot','goods',10);
ALTER TABLE ub_business_orders ADD COLUMN supply_source ENUM('import','domestic') NOT NULL DEFAULT 'import',
 ADD COLUMN raw_node VARCHAR(32) NULL, ADD COLUMN raw_cargo VARCHAR(16) NULL, ADD COLUMN raw_qty INT UNSIGNED NULL,
 ADD CONSTRAINT ub_supply_source_rule CHECK((supply_source='import' AND raw_node IS NULL AND raw_cargo IS NULL AND raw_qty IS NULL)
 OR (supply_source='domestic' AND raw_node IS NOT NULL AND raw_cargo IS NOT NULL AND raw_qty IS NOT NULL AND raw_qty>0));
DELIMITER //
CREATE PROCEDURE ub_supply_create_local(IN p_request CHAR(36),IN p_property INT,IN p_cid VARCHAR(50),IN p_rev BIGINT UNSIGNED,
 IN p_sku VARCHAR(40),IN p_label VARCHAR(100),IN p_qty INT UNSIGNED,IN p_unit INT UNSIGNED,IN p_cap INT UNSIGNED,IN p_depot INT UNSIGNED)
BEGIN
 DECLARE v_owner VARCHAR(50) DEFAULT NULL;
 DECLARE v_rev BIGINT UNSIGNED;
 DECLARE v_balance BIGINT UNSIGNED;
 DECLARE v_stock INT UNSIGNED DEFAULT 0;
 DECLARE v_cost BIGINT UNSIGNED;
 DECLARE v_fin BIGINT UNSIGNED;
 DECLARE v_depot VARCHAR(80) DEFAULT NULL;
 DECLARE v_x DOUBLE; DECLARE v_y DOUBLE; DECLARE v_z DOUBLE;
 DECLARE v_node VARCHAR(32) DEFAULT NULL; DECLARE v_cargo VARCHAR(16); DECLARE v_ratio INT UNSIGNED; DECLARE v_raw INT UNSIGNED;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,ub_business_revision,ub_business_balance INTO v_owner,v_rev,v_balance FROM ub_properties WHERE id=p_property AND slot_cmd='bizz' FOR UPDATE;
 IF v_owner IS NULL OR v_owner<>p_cid OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Business ownership changed'; END IF;
 IF EXISTS(SELECT 1 FROM ub_business_finance WHERE property_id=p_property AND status NOT IN ('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=p_property AND status NOT IN ('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_business_orders WHERE property_id=p_property AND active_slot=1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Business busy'; END IF;
 SELECT label,x,y,z INTO v_depot,v_x,v_y,v_z FROM ub_wholesale_depots WHERE id=p_depot AND enabled=1 FOR UPDATE;
 IF v_depot IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Depot unavailable'; END IF;
 SELECT COALESCE(SUM(quantity),0) INTO v_stock FROM ub_business_stock WHERE property_id=p_property AND ownership_revision=p_rev AND sku=p_sku;
 SET v_cost=CEIL(CAST(p_qty AS DECIMAL(20,0))*p_unit/100);
 IF p_qty<1 OR p_cap<1 OR p_cap>10000 OR v_stock+p_qty>p_cap OR v_cost<1 OR v_cost>1000000 OR v_balance<v_cost THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stock or balance limit';
 END IF;
 SELECT node_key,cargo,units_per_raw INTO v_node,v_cargo,v_ratio FROM ub_domestic_recipes WHERE sku=p_sku FOR UPDATE;
 IF v_node IS NULL OR v_ratio<1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No domestic recipe'; END IF;
 SET v_raw=CEIL(p_qty/v_ratio);
 UPDATE ub_freight_nodes SET stock=stock-v_raw,reserved=reserved+v_raw WHERE node_key=v_node AND cargo=v_cargo AND stock>=v_raw;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Domestic raw stock unavailable'; END IF;
 INSERT INTO ub_business_finance(property_id,citizenid,ownership_revision,kind,amount,balance_before,balance_after,status)
 VALUES(p_property,p_cid,p_rev,'expense',v_cost,v_balance,v_balance-v_cost,'complete');
 SET v_fin=LAST_INSERT_ID();
 INSERT INTO ub_business_orders(request_key,property_id,ownership_revision,citizenid,sku,item_label,quantity,unit_cents,cost,capacity,depot_id,depot_label,pickup_x,pickup_y,pickup_z,finance_id,status,active_slot,supply_source,raw_node,raw_cargo,raw_qty)
 VALUES(p_request,p_property,p_rev,p_cid,p_sku,p_label,p_qty,p_unit,v_cost,p_cap,p_depot,v_depot,v_x,v_y,v_z,v_fin,'ordered',1,'domestic',v_node,v_cargo,v_raw);
 UPDATE ub_properties SET ub_business_balance=v_balance-v_cost WHERE id=p_property;
 COMMIT;
END//

-- F3 transitions keep the same API and transaction. Release only the raw reservation
-- on actual pickup (consume it) or cancellation before pickup (restore it).
CREATE TRIGGER ub_domestic_release BEFORE UPDATE ON ub_business_orders FOR EACH ROW
BEGIN
 IF OLD.supply_source='domestic' THEN
  IF NEW.supply_source<>OLD.supply_source OR NOT(NEW.raw_node<=>OLD.raw_node) OR NOT(NEW.raw_cargo<=>OLD.raw_cargo) OR NOT(NEW.raw_qty<=>OLD.raw_qty) THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Domestic receipt immutable';
  END IF;
  IF OLD.status='ordered' AND NEW.status IN ('in_transit','cancelled') THEN
   IF NEW.status='cancelled' THEN
    UPDATE ub_freight_nodes SET stock=stock+OLD.raw_qty,reserved=reserved-OLD.raw_qty WHERE node_key=OLD.raw_node AND cargo=OLD.raw_cargo AND reserved>=OLD.raw_qty;
    IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Domestic reservation missing'; END IF;
   ELSE
    UPDATE ub_freight_nodes SET reserved=reserved-OLD.raw_qty WHERE node_key=OLD.raw_node AND cargo=OLD.raw_cargo AND reserved>=OLD.raw_qty;
    IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Domestic reservation missing'; END IF;
   END IF;
  END IF;
 END IF;
END//
DELIMITER ;

-- === resources/ub_core/sql/ub_organizations_G1.sql ===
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

-- === resources/ub_core/sql/ub_organizations_G2.sql ===
-- G2: member-authorized operations. The G1 admin routine remains separate.
-- New routine shares the organization revision lock, never grants money or inventory.
DELIMITER //
CREATE PROCEDURE ub_org_member_manage(IN p_actor VARCHAR(50),IN p_id INT,IN p_rev BIGINT,IN p_target VARCHAR(50),IN p_rank INT,IN p_action VARCHAR(16))
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_enabled INT; DECLARE v_limit INT; DECLARE v_level INT;
 DECLARE v_actor_rank INT DEFAULT NULL; DECLARE v_actor_flags INT DEFAULT NULL;
 DECLARE v_target_org INT DEFAULT NULL; DECLARE v_target_rank INT DEFAULT NULL; DECLARE v_target_flags INT DEFAULT NULL;
 DECLARE v_new_flags INT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision,enabled,member_limit,min_level INTO v_rev,v_enabled,v_limit,v_level FROM ub_organizations WHERE id=p_id FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization changed'; END IF;
 SELECT m.rank_no,r.permissions INTO v_actor_rank,v_actor_flags FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no
 WHERE m.citizenid=p_actor AND m.org_id=p_id;
 IF v_actor_rank IS NULL OR v_actor_flags IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership required'; END IF;
 SELECT m.org_id,m.rank_no,r.permissions INTO v_target_org,v_target_rank,v_target_flags FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no
 WHERE m.citizenid=p_target;
 IF p_action='leave' THEN
  -- Ordinary members may leave even if the organization is disabled.
  IF p_actor<>p_target OR v_actor_rank=10 OR v_target_org IS NULL OR v_target_org<>p_id THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Leader must transfer first; member may only leave self'; END IF;
  DELETE FROM ub_org_members WHERE citizenid=p_actor AND org_id=p_id;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership changed'; END IF;
 ELSE
  IF v_enabled<>1 OR p_actor=p_target THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Inactive organization or self-management'; END IF;
  IF p_action='invite' THEN
   -- Server calls this only after the target explicitly accepts a live offer.
   SELECT permissions INTO v_new_flags FROM ub_org_ranks WHERE org_id=p_id AND rank_no=1;
   IF (v_actor_flags & 1)=0 OR p_rank<>1 OR v_new_flags IS NULL OR (v_new_flags & v_actor_flags)<>v_new_flags OR v_target_org IS NOT NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invitation not authorized'; END IF;
   IF NOT EXISTS(SELECT 1 FROM players WHERE citizenid=p_target) OR (SELECT COUNT(*) FROM ub_org_members WHERE org_id=p_id)>=v_limit OR COALESCE((SELECT level FROM ub_players_meta WHERE citizenid=p_target),0)<v_level THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Character, member or level limit'; END IF;
   INSERT INTO ub_org_members(citizenid,org_id,rank_no,leader_slot) VALUES(p_target,p_id,1,NULL);
   IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership changed'; END IF;
  ELSE
   IF v_target_org IS NULL OR v_target_org<>p_id OR v_target_rank IS NULL OR v_target_flags IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Target not a member of this organization'; END IF;
   IF p_action='transfer' THEN
    -- Only the current leader, and server must consume acceptance of a revision-bound offer.
    IF v_actor_rank<>10 OR v_target_rank>=10 OR p_rank<>10 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid leader transfer'; END IF;
    UPDATE ub_org_members SET rank_no=1,leader_slot=NULL WHERE citizenid=p_actor AND org_id=p_id AND leader_slot=1;
    IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Leader changed'; END IF;
    UPDATE ub_org_members SET rank_no=10,leader_slot=1 WHERE citizenid=p_target AND org_id=p_id AND rank_no=v_target_rank;
    IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Target changed'; END IF;
   ELSEIF p_action IN('rank','remove') THEN
    IF (v_actor_flags & 2)=0 OR v_target_rank>=v_actor_rank OR (v_target_flags & v_actor_flags)<>v_target_flags THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Protected rank or authority'; END IF;
    IF p_action='rank' THEN
     IF p_rank<1 OR p_rank>=v_actor_rank OR p_rank=10 OR p_rank=v_target_rank THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid new rank'; END IF;
     SELECT permissions INTO v_new_flags FROM ub_org_ranks WHERE org_id=p_id AND rank_no=p_rank;
     IF v_new_flags IS NULL OR (v_new_flags & v_actor_flags)<>v_new_flags THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='New rank missing or has excessive authority'; END IF;
     UPDATE ub_org_members SET rank_no=p_rank WHERE citizenid=p_target AND org_id=p_id;
     IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership changed'; END IF;
    ELSE
     DELETE FROM ub_org_members WHERE citizenid=p_target AND org_id=p_id;
     IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership changed'; END IF;
    END IF;
   ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown member action'; END IF;
  END IF;
 END IF;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_id;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_id,p_actor,CONCAT('member_',p_action),CONCAT(p_target,' / old rank ',COALESCE(v_target_rank,0),' / new rank ',IF(p_action IN('leave','remove'),0,p_rank)));
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_core/sql/ub_organizations_G3.sql ===
-- G3: organization treasury and crash-safe wallet journal. Apply once after G2.
ALTER TABLE ub_organizations ADD COLUMN illegal_balance INT UNSIGNED NOT NULL DEFAULT 0,
 ADD CONSTRAINT ub_org_illegal_balance_rule CHECK(illegal_balance<=1000000);
ALTER TABLE ub_payday_runs ADD COLUMN org_pay INT UNSIGNED NULL;
CREATE TABLE ub_org_finance (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 request_key VARCHAR(100) NOT NULL UNIQUE,
 org_id INT UNSIGNED NOT NULL, citizenid VARCHAR(50) NOT NULL,
 hour_id BIGINT UNSIGNED NOT NULL, salary_hour BIGINT UNSIGNED NULL,
 kind ENUM('deposit','withdraw','salary','state_grant','state_return') NOT NULL,
 bucket ENUM('legal','illegal') NOT NULL,
 amount INT UNSIGNED NOT NULL,
 org_delta INT NOT NULL DEFAULT 0, state_delta INT NOT NULL DEFAULT 0,
 reserve_amount INT UNSIGNED NOT NULL DEFAULT 0,
 status ENUM('pending','completed','review') NOT NULL DEFAULT 'pending',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, completed_at TIMESTAMP NULL,
 UNIQUE KEY ub_org_salary_once(citizenid,salary_hour),
 INDEX ub_org_finance_org(org_id,status,id), INDEX ub_org_finance_actor(citizenid,status,id),
 INDEX ub_org_finance_payroll(org_id,salary_hour,status),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_org_finance_amount_rule CHECK(amount BETWEEN 1 AND 50000 AND reserve_amount<=amount),
 CONSTRAINT ub_org_finance_salary_rule CHECK((kind='salary' AND salary_hour IS NOT NULL AND bucket='legal' AND hour_id=salary_hour) OR (kind<>'salary' AND salary_hour IS NULL)),
 CONSTRAINT ub_org_finance_state_rule CHECK((kind IN('state_grant','state_return','salary') AND bucket='legal') OR (kind IN('deposit','withdraw') AND state_delta=0 AND reserve_amount=0))
) ENGINE=InnoDB;

DELIMITER //
CREATE TRIGGER ub_org_finance_type_guard BEFORE UPDATE ON ub_organizations FOR EACH ROW
BEGIN
 IF NEW.kind<>OLD.kind AND (OLD.balance<>0 OR OLD.illegal_balance<>0 OR EXISTS(SELECT 1 FROM ub_org_finance WHERE org_id=OLD.id AND status IN('pending','review'))) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization has funds or unresolved finance';
 END IF;
 IF NEW.kind IN('police','justice','government','legal') AND NEW.illegal_balance<>0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Legal organization cannot hold illegal cash'; END IF;
END//
CREATE PROCEDURE ub_org_finance_prepare(IN p_ref VARCHAR(100),IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_kind VARCHAR(20),IN p_bucket VARCHAR(10),IN p_amount INT,IN p_hour BIGINT,IN p_admin TINYINT)
proc: BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_type VARCHAR(20); DECLARE v_enabled INT;
 DECLARE v_legal BIGINT; DECLARE v_illegal BIGINT; DECLARE v_flags INT DEFAULT NULL; DECLARE v_amount BIGINT;
 DECLARE v_state BIGINT DEFAULT NULL; DECLARE v_reserved BIGINT DEFAULT 0; DECLARE v_id BIGINT; DECLARE v_delta INT DEFAULT 0; DECLARE v_state_delta INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision,kind,enabled,balance,illegal_balance INTO v_rev,v_type,v_enabled,v_legal,v_illegal FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_ref IS NULL OR p_hour IS NULL OR p_amount IS NULL OR p_amount<1 OR p_bucket NOT IN('legal','illegal') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale finance request'; END IF;
 IF EXISTS(SELECT 1 FROM ub_org_finance WHERE request_key=p_ref OR (citizenid=p_actor AND status IN('pending','review'))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Finance review or duplicate request'; END IF;
 IF p_bucket='illegal' AND v_type NOT IN('gang','mafia','mc') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Illegal fund access denied'; END IF;
 SET v_amount=IF(p_bucket='legal',v_legal,v_illegal);
 SELECT COALESCE(SUM(amount),0) INTO v_reserved FROM ub_org_finance WHERE org_id=p_org AND bucket=p_bucket AND kind='deposit' AND status IN('pending','review');
 IF p_kind IN('state_grant','state_return') THEN
  IF p_admin<>1 OR p_bucket<>'legal' OR v_type NOT IN('police','justice','government') OR p_amount>50000 OR (p_kind='state_grant' AND v_enabled<>1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State transfer not authorized'; END IF;
  SET v_delta=IF(p_kind='state_grant',p_amount,-p_amount);SET v_state_delta=-v_delta;
  IF v_legal+v_delta<0 OR v_legal+v_delta+v_reserved>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization balance limit'; END IF;
  SELECT balance INTO v_state FROM ub_state_budget WHERE id=1 FOR UPDATE;
  IF v_state IS NULL OR v_state+v_state_delta<0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State funds unavailable'; END IF;
  INSERT INTO ub_org_finance(request_key,org_id,citizenid,hour_id,kind,bucket,amount,org_delta,state_delta,status,completed_at)
   VALUES(p_ref,p_org,p_actor,p_hour,p_kind,'legal',p_amount,v_delta,v_state_delta,'completed',CURRENT_TIMESTAMP);
  SET v_id=LAST_INSERT_ID();
  UPDATE ub_state_budget SET balance=balance+v_state_delta WHERE id=1;
  INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(CONCAT('ub_core:org:',v_id),p_kind,v_state_delta,0,'ub_core');
  UPDATE ub_organizations SET balance=balance+v_delta,revision=revision+1 WHERE id=p_org;
  INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,p_kind,CONCAT('finance #',v_id,' / $',p_amount));
 ELSEIF p_kind IN('deposit','withdraw') THEN
  IF p_admin<>0 OR v_enabled<>1 OR p_amount>10000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Member transfer not authorized'; END IF;
  SELECT r.permissions INTO v_flags FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no WHERE m.citizenid=p_actor AND m.org_id=p_org;
  IF v_flags IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership required'; END IF;
  IF EXISTS(SELECT 1 FROM ub_payday_runs WHERE citizenid=p_actor AND status='pending') OR EXISTS(SELECT 1 FROM ub_finance_operations WHERE citizenid=p_actor AND status='pending') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Player finance pending'; END IF;
  IF p_kind='deposit' THEN
   IF v_amount+v_reserved+p_amount>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization balance limit'; END IF;
  ELSE
   IF (v_flags & 16)=0 OR v_type IN('police','justice','government') OR v_amount<p_amount THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Withdrawal denied'; END IF;
   IF COALESCE((SELECT SUM(amount) FROM ub_org_finance WHERE org_id=p_org AND hour_id=p_hour AND kind='withdraw'),0)+p_amount>20000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Hourly withdrawal limit'; END IF;
   SET v_delta=-p_amount;
  END IF;
  INSERT INTO ub_org_finance(request_key,org_id,citizenid,hour_id,kind,bucket,amount,org_delta)
   VALUES(p_ref,p_org,p_actor,p_hour,p_kind,p_bucket,p_amount,v_delta);
  SET v_id=LAST_INSERT_ID();
  UPDATE ub_organizations SET balance=balance+IF(p_bucket='legal',v_delta,0),illegal_balance=illegal_balance+IF(p_bucket='illegal',v_delta,0),revision=revision+1 WHERE id=p_org;
  INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'finance_pending',CONCAT('finance #',v_id,' / ',p_kind,' / ',p_bucket,' / $',p_amount));
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown finance operation'; END IF;
 COMMIT;
END//
CREATE PROCEDURE ub_org_pay_prepare(IN p_ref VARCHAR(100),IN p_actor VARCHAR(50),IN p_hour BIGINT,IN p_org INT,IN p_rev BIGINT,IN p_reserve TINYINT)
proc: BEGIN
 DECLARE v_org INT DEFAULT NULL; DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_type VARCHAR(20); DECLARE v_enabled INT;
 DECLARE v_balance BIGINT; DECLARE v_cap INT; DECLARE v_salary INT DEFAULT NULL;
 DECLARE v_state BIGINT DEFAULT NULL; DECLARE v_short INT DEFAULT 0; DECLARE v_extra INT DEFAULT 0; DECLARE v_id BIGINT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SET v_org=p_org;
 SELECT revision,kind,enabled,balance,payroll_cap INTO v_rev,v_type,v_enabled,v_balance,v_cap FROM ub_organizations WHERE id=v_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN ROLLBACK;LEAVE proc; END IF;
 -- Only a claimed, eligible core payday can prepare a salary.
 IF NOT EXISTS(SELECT 1 FROM ub_payday_runs WHERE citizenid=p_actor AND hour_id=p_hour AND status='pending' AND stage='org_started') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No claimed payday'; END IF;
 IF EXISTS(SELECT 1 FROM ub_org_finance WHERE citizenid=p_actor AND salary_hour=p_hour) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Salary already claimed'; END IF;
 SELECT r.salary INTO v_salary FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no WHERE m.citizenid=p_actor AND m.org_id=v_org;
 IF v_enabled<>1 OR v_salary IS NULL OR v_salary<=0 OR v_cap<=0 THEN ROLLBACK;LEAVE proc; END IF;
 IF EXISTS(SELECT 1 FROM ub_org_finance WHERE citizenid=p_actor AND status IN('pending','review')) THEN ROLLBACK;LEAVE proc; END IF;
 IF COALESCE((SELECT SUM(amount) FROM ub_org_finance WHERE org_id=v_org AND salary_hour=p_hour),0)+v_salary>v_cap THEN ROLLBACK;LEAVE proc; END IF;
 -- Criminal and private legal salaries are paid solely by their legal contributed funds.
 SET v_short=GREATEST(0,v_salary-v_balance);
 IF v_short>0 THEN
  IF v_type NOT IN('police','justice','government') THEN ROLLBACK;LEAVE proc; END IF;
  SELECT balance INTO v_state FROM ub_state_budget WHERE id=1 FOR UPDATE;
  IF v_state IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State budget missing'; END IF;
  IF v_state<v_short THEN
   IF v_type<>'police' OR p_reserve<>1 THEN ROLLBACK;LEAVE proc; END IF;
   SET v_extra=v_short-v_state;
  END IF;
 END IF;
 INSERT INTO ub_org_finance(request_key,org_id,citizenid,hour_id,salary_hour,kind,bucket,amount,org_delta,state_delta,reserve_amount)
  VALUES(p_ref,v_org,p_actor,p_hour,p_hour,'salary','legal',v_salary,v_short-v_salary,-v_short,v_extra);
 SET v_id=LAST_INSERT_ID();
 IF v_short>0 THEN
  UPDATE ub_state_budget SET balance=balance+v_extra-v_short,reserve_total=reserve_total+v_extra WHERE id=1;
  INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(CONCAT('ub_core:org:',v_id),'org_salary',-v_short,v_extra,'ub_core');
 END IF;
 UPDATE ub_organizations SET balance=balance+v_short-v_salary,revision=revision+1 WHERE id=v_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(v_org,p_actor,'finance_pending',CONCAT('salary #',v_id,' / $',v_salary));
 COMMIT;
END//
CREATE PROCEDURE ub_org_finance_finish(IN p_id BIGINT,IN p_actor VARCHAR(50),IN p_success TINYINT)
BEGIN
 DECLARE v_org INT DEFAULT NULL; DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_kind VARCHAR(20); DECLARE v_bucket VARCHAR(10); DECLARE v_amount INT; DECLARE v_status VARCHAR(16) DEFAULT NULL; DECLARE v_delta INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT org_id INTO v_org FROM ub_org_finance WHERE id=p_id AND citizenid=p_actor;
 IF v_org IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Finance row missing'; END IF;
 SELECT revision INTO v_rev FROM ub_organizations WHERE id=v_org FOR UPDATE;
 SELECT kind,bucket,amount,status INTO v_kind,v_bucket,v_amount,v_status FROM ub_org_finance WHERE id=p_id AND citizenid=p_actor FOR UPDATE;
 IF v_rev IS NULL OR v_status IS NULL OR v_status<>'pending' OR v_kind NOT IN('deposit','withdraw','salary') OR p_success NOT IN(0,1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Finance row not pending'; END IF;
 -- Deposit is only posted once confirmed wallet debit and framework save returned.
 IF p_success=1 AND v_kind='deposit' THEN
  SET v_delta=v_amount;
  UPDATE ub_organizations SET balance=balance+IF(v_bucket='legal',v_delta,0),illegal_balance=illegal_balance+IF(v_bucket='illegal',v_delta,0),revision=revision+1 WHERE id=v_org;
  UPDATE ub_org_finance SET org_delta=v_delta WHERE id=p_id;
 ELSE
  UPDATE ub_organizations SET revision=revision+1 WHERE id=v_org;
 END IF;
 UPDATE ub_org_finance SET status=IF(p_success=1,'completed','review'),completed_at=IF(p_success=1,CURRENT_TIMESTAMP,NULL) WHERE id=p_id;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(v_org,p_actor,IF(p_success=1,'finance_completed','finance_review'),CONCAT('finance #',p_id,' / ',v_kind,' / $',v_amount));
 COMMIT;
END//
DELIMITER ;

-- Initial balance proposal ONLY for untouched, inactive G1 seeds. No cash is created.
-- Administrators can change these salaries/caps ingame before activation.
DELIMITER //
CREATE PROCEDURE ub_org_g3_seed(IN p_code VARCHAR(32),IN p_base INT,IN p_leader INT,IN p_cap INT)
BEGIN
 DECLARE v_id INT DEFAULT NULL; DECLARE v_label VARCHAR(80); DECLARE v_kind VARCHAR(20); DECLARE v_limit INT; DECLARE v_level INT;
 SELECT id,label,kind,member_limit,min_level INTO v_id,v_label,v_kind,v_limit,v_level FROM ub_organizations
 WHERE code=p_code AND revision=1 AND enabled=0 AND balance=0 AND illegal_balance=0 AND kind IN('police','justice','government');
 IF v_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=v_id) THEN
  CALL ub_org_configure('migration_g3',v_id,1,v_label,v_kind,v_limit,v_level,p_cap,0);
  CALL ub_org_rank('migration_g3',v_id,2,1,'Član',p_base,0,0);
  CALL ub_org_rank('migration_g3',v_id,3,10,'Lider',p_leader,31,0);
 END IF;
END//
DELIMITER ;
CALL ub_org_g3_seed('mup',155,230,6500);
CALL ub_org_g3_seed('pravda',140,210,2600);
CALL ub_org_g3_seed('vlada',125,195,2200);
DROP PROCEDURE ub_org_g3_seed;

-- === resources/ub_core/sql/ub_organizations_G3_1.sql ===
-- G3.1 separate organization ownership/authority. Old rows remain root-controlled.
ALTER TABLE ub_organizations
 ADD COLUMN authority_cid VARCHAR(50) NULL,
 ADD COLUMN authority_mode ENUM('none','delegate','private') NOT NULL DEFAULT 'none',
 ADD INDEX ub_org_authority_index(authority_cid),
 ADD CONSTRAINT ub_org_authority_rule CHECK((authority_cid IS NULL AND authority_mode='none') OR (authority_cid IS NOT NULL AND authority_mode IN('delegate','private') AND (authority_mode<>'private' OR kind NOT IN('police','justice','government'))));

DELIMITER //
CREATE PROCEDURE ub_org_authority_set(IN p_actor VARCHAR(50),IN p_id INT,IN p_rev BIGINT,IN p_target VARCHAR(50),IN p_mode VARCHAR(10))
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_kind VARCHAR(20); DECLARE v_old VARCHAR(50); DECLARE v_old_mode VARCHAR(10); DECLARE v_target VARCHAR(50) DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision,kind,authority_cid,authority_mode INTO v_rev,v_kind,v_old,v_old_mode FROM ub_organizations WHERE id=p_id FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_mode IS NULL OR p_mode NOT IN('none','delegate','private') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stale or invalid authority request'; END IF;
 IF p_mode='none' THEN
  IF p_target<>'' OR v_old IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No authority to revoke'; END IF;
 ELSE
  SELECT citizenid INTO v_target FROM players WHERE citizenid=p_target;
  IF v_target IS NULL OR (p_mode='private' AND v_kind IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid authority character or type'; END IF;
 END IF;
 UPDATE ub_organizations SET authority_cid=IF(p_mode='none',NULL,v_target),authority_mode=p_mode,revision=revision+1 WHERE id=p_id;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_id,p_actor,IF(p_mode='none','authority_revoke','authority_set'),CONCAT(COALESCE(v_old,'-'),' / ',v_old_mode,' -> ',COALESCE(v_target,'-'),' / ',p_mode));
 COMMIT;
END//
CREATE TRIGGER ub_org_authority_type_guard BEFORE UPDATE ON ub_organizations FOR EACH ROW
BEGIN
 IF NEW.kind<>OLD.kind AND OLD.authority_cid IS NOT NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Revoke authority before changing organization category'; END IF;
END//
DROP PROCEDURE ub_org_member//
CREATE PROCEDURE ub_org_member(IN p_actor VARCHAR(50),IN p_id INT,IN p_rev BIGINT,IN p_target VARCHAR(50),IN p_rank INT,IN p_action VARCHAR(16),IN p_admin TINYINT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_limit INT; DECLARE v_level INT; DECLARE v_enabled INT;
 DECLARE v_target_org INT DEFAULT NULL; DECLARE v_target_rank INT DEFAULT NULL; DECLARE v_actor_role INT DEFAULT NULL; DECLARE v_actor_flags INT DEFAULT NULL;
 DECLARE v_authority VARCHAR(50) DEFAULT NULL; DECLARE v_mode VARCHAR(10);
 DECLARE v_old_leader VARCHAR(50) DEFAULT '';
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision,member_limit,min_level,enabled,authority_cid,authority_mode INTO v_rev,v_limit,v_level,v_enabled,v_authority,v_mode FROM ub_organizations WHERE id=p_id FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization changed'; END IF;
 IF p_admin IS NULL OR p_admin NOT IN(0,1,2,3) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown authority'; END IF;
 IF p_admin=1 AND v_authority IS NOT NULL OR p_admin=3 AND (v_authority IS NULL OR v_authority<>p_actor OR v_mode NOT IN('delegate','private')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization authority denied'; END IF;
 IF p_action IN('leader','unleader') AND p_admin NOT IN(2,3) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Leader appointment reserved'; END IF;
 IF p_admin=0 THEN
  SELECT m.rank_no,r.permissions INTO v_actor_role,v_actor_flags FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no WHERE m.citizenid=p_actor AND m.org_id=p_id;
  IF v_enabled<>1 OR v_actor_role IS NULL OR p_action<>'invite' OR (v_actor_flags & 1)=0 OR p_rank<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invitation not authorized'; END IF;
 END IF;
 IF NOT EXISTS(SELECT 1 FROM players WHERE citizenid=p_target) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Character missing'; END IF;
 SELECT org_id,rank_no INTO v_target_org,v_target_rank FROM ub_org_members WHERE citizenid=p_target FOR UPDATE;
 IF v_target_org IS NOT NULL AND v_target_org<>p_id THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Member of another organization'; END IF;
 IF p_action='remove' THEN
  IF p_admin=0 OR v_target_org IS NULL OR v_target_rank=10 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No member'; END IF;
  DELETE FROM ub_org_members WHERE citizenid=p_target AND org_id=p_id;
 ELSEIF p_action='unleader' THEN
  IF v_target_org IS NULL OR v_target_org<>p_id OR v_target_rank<>10 OR p_rank<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Target is not leader'; END IF;
  UPDATE ub_org_members SET rank_no=1,leader_slot=NULL WHERE citizenid=p_target AND org_id=p_id AND leader_slot=1;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Leader changed'; END IF;
 ELSEIF p_action IN('add','invite','setrank','leader') THEN
  IF NOT EXISTS(SELECT 1 FROM ub_org_ranks WHERE org_id=p_id AND rank_no=p_rank) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Rank missing'; END IF;
  IF (p_action='leader')<>(p_rank=10) OR (p_action='setrank' AND v_target_org IS NULL)
   OR (p_action IN('add','invite') AND v_target_org IS NOT NULL) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid membership action'; END IF;
  IF v_target_rank=10 AND p_action='setrank' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Use explicit leader removal'; END IF;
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
DROP PROCEDURE ub_org_member_manage//
CREATE PROCEDURE ub_org_member_manage(IN p_actor VARCHAR(50),IN p_id INT,IN p_rev BIGINT,IN p_target VARCHAR(50),IN p_rank INT,IN p_action VARCHAR(16))
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_enabled INT; DECLARE v_limit INT; DECLARE v_level INT;
 DECLARE v_actor_rank INT DEFAULT NULL; DECLARE v_actor_flags INT DEFAULT NULL;
 DECLARE v_target_org INT DEFAULT NULL; DECLARE v_target_rank INT DEFAULT NULL; DECLARE v_target_flags INT DEFAULT NULL;
 DECLARE v_new_flags INT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision,enabled,member_limit,min_level INTO v_rev,v_enabled,v_limit,v_level FROM ub_organizations WHERE id=p_id FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization changed'; END IF;
 SELECT m.rank_no,r.permissions INTO v_actor_rank,v_actor_flags FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no
 WHERE m.citizenid=p_actor AND m.org_id=p_id;
 IF v_actor_rank IS NULL OR v_actor_flags IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership required'; END IF;
 SELECT m.org_id,m.rank_no,r.permissions INTO v_target_org,v_target_rank,v_target_flags FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no
 WHERE m.citizenid=p_target;
 IF p_action='leave' THEN
  -- Ordinary members may leave even if the organization is disabled.
  IF p_actor<>p_target OR v_actor_rank=10 OR v_target_org IS NULL OR v_target_org<>p_id THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Leader must be removed by authority; member may only leave self'; END IF;
  DELETE FROM ub_org_members WHERE citizenid=p_actor AND org_id=p_id;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership changed'; END IF;
 ELSE
  IF v_enabled<>1 OR p_actor=p_target THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Inactive organization or self-management'; END IF;
  IF p_action='invite' THEN
   -- Server calls this only after the target explicitly accepts a live offer.
   SELECT permissions INTO v_new_flags FROM ub_org_ranks WHERE org_id=p_id AND rank_no=1;
   IF (v_actor_flags & 1)=0 OR p_rank<>1 OR v_new_flags IS NULL OR (v_new_flags & v_actor_flags)<>v_new_flags OR v_target_org IS NOT NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invitation not authorized'; END IF;
   IF NOT EXISTS(SELECT 1 FROM players WHERE citizenid=p_target) OR (SELECT COUNT(*) FROM ub_org_members WHERE org_id=p_id)>=v_limit OR COALESCE((SELECT level FROM ub_players_meta WHERE citizenid=p_target),0)<v_level THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Character, member or level limit'; END IF;
   INSERT INTO ub_org_members(citizenid,org_id,rank_no,leader_slot) VALUES(p_target,p_id,1,NULL);
   IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership changed'; END IF;
  ELSE
   IF v_target_org IS NULL OR v_target_org<>p_id OR v_target_rank IS NULL OR v_target_flags IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Target not a member of this organization'; END IF;
   IF p_action IN('rank','remove') THEN
    IF (v_actor_flags & 2)=0 OR v_target_rank>=v_actor_rank OR (v_target_flags & v_actor_flags)<>v_target_flags THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Protected rank or authority'; END IF;
    IF p_action='rank' THEN
     IF p_rank<1 OR p_rank>=v_actor_rank OR p_rank=10 OR p_rank=v_target_rank THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid new rank'; END IF;
     SELECT permissions INTO v_new_flags FROM ub_org_ranks WHERE org_id=p_id AND rank_no=p_rank;
     IF v_new_flags IS NULL OR (v_new_flags & v_actor_flags)<>v_new_flags THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='New rank missing or has excessive authority'; END IF;
     UPDATE ub_org_members SET rank_no=p_rank WHERE citizenid=p_target AND org_id=p_id;
     IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership changed'; END IF;
    ELSE
     DELETE FROM ub_org_members WHERE citizenid=p_target AND org_id=p_id;
     IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership changed'; END IF;
    END IF;
   ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown member action'; END IF;
  END IF;
 END IF;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_id;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_id,p_actor,CONCAT('member_',p_action),CONCAT(p_target,' / old rank ',COALESCE(v_target_rank,0),' / new rank ',IF(p_action IN('leave','remove'),0,p_rank)));
 COMMIT;
END//
DROP PROCEDURE ub_org_finance_prepare//
CREATE PROCEDURE ub_org_finance_prepare(IN p_ref VARCHAR(100),IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_kind VARCHAR(20),IN p_bucket VARCHAR(10),IN p_amount INT,IN p_hour BIGINT,IN p_admin TINYINT)
proc: BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_type VARCHAR(20); DECLARE v_enabled INT;
 DECLARE v_legal BIGINT; DECLARE v_illegal BIGINT; DECLARE v_flags INT DEFAULT NULL; DECLARE v_amount BIGINT; DECLARE v_authority VARCHAR(50) DEFAULT NULL; DECLARE v_mode VARCHAR(10);
 DECLARE v_state BIGINT DEFAULT NULL; DECLARE v_reserved BIGINT DEFAULT 0; DECLARE v_id BIGINT; DECLARE v_delta INT DEFAULT 0; DECLARE v_state_delta INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision,kind,enabled,balance,illegal_balance,authority_cid,authority_mode INTO v_rev,v_type,v_enabled,v_legal,v_illegal,v_authority,v_mode FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_ref IS NULL OR p_hour IS NULL OR p_amount IS NULL OR p_amount<1 OR p_bucket NOT IN('legal','illegal') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale finance request'; END IF;
 IF EXISTS(SELECT 1 FROM ub_org_finance WHERE request_key=p_ref OR (citizenid=p_actor AND status IN('pending','review'))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Finance review or duplicate request'; END IF;
 IF p_bucket='illegal' AND v_type NOT IN('gang','mafia','mc') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Illegal fund access denied'; END IF;
 SET v_amount=IF(p_bucket='legal',v_legal,v_illegal);
 SELECT COALESCE(SUM(amount),0) INTO v_reserved FROM ub_org_finance WHERE org_id=p_org AND bucket=p_bucket AND kind='deposit' AND status IN('pending','review');
 IF p_kind IN('state_grant','state_return') THEN
  IF p_admin IS NULL OR p_admin NOT IN(1,3) OR (p_admin=1 AND v_authority IS NOT NULL) OR p_bucket<>'legal' OR v_type NOT IN('police','justice','government') OR p_amount>50000 OR (p_kind='state_grant' AND v_enabled<>1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State transfer not authorized'; END IF;
  SET v_delta=IF(p_kind='state_grant',p_amount,-p_amount);SET v_state_delta=-v_delta;
  IF v_legal+v_delta<0 OR v_legal+v_delta+v_reserved>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization balance limit'; END IF;
  SELECT balance INTO v_state FROM ub_state_budget WHERE id=1 FOR UPDATE;
  IF v_state IS NULL OR v_state+v_state_delta<0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State funds unavailable'; END IF;
  INSERT INTO ub_org_finance(request_key,org_id,citizenid,hour_id,kind,bucket,amount,org_delta,state_delta,status,completed_at)
   VALUES(p_ref,p_org,p_actor,p_hour,p_kind,'legal',p_amount,v_delta,v_state_delta,'completed',CURRENT_TIMESTAMP);
  SET v_id=LAST_INSERT_ID();
  UPDATE ub_state_budget SET balance=balance+v_state_delta WHERE id=1;
  INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(CONCAT('ub_core:org:',v_id),p_kind,v_state_delta,0,'ub_core');
  UPDATE ub_organizations SET balance=balance+v_delta,revision=revision+1 WHERE id=p_org;
  INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,p_kind,CONCAT('finance #',v_id,' / $',p_amount));
 ELSEIF p_kind IN('deposit','withdraw') THEN
  IF p_admin IS NULL OR p_admin NOT IN(0,2) OR v_enabled<>1 OR p_amount>10000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Member transfer not authorized'; END IF;
  IF p_admin=2 THEN
   IF v_authority IS NULL OR v_authority<>p_actor OR v_mode NOT IN('delegate','private') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization authority denied'; END IF;
   SET v_flags=31;
  ELSE
   SELECT r.permissions INTO v_flags FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no WHERE m.citizenid=p_actor AND m.org_id=p_org;
  END IF;
  IF v_flags IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership required'; END IF;
  IF EXISTS(SELECT 1 FROM ub_payday_runs WHERE citizenid=p_actor AND status='pending') OR EXISTS(SELECT 1 FROM ub_finance_operations WHERE citizenid=p_actor AND status='pending') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Player finance pending'; END IF;
  IF p_kind='deposit' THEN
   IF v_amount+v_reserved+p_amount>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization balance limit'; END IF;
  ELSE
   IF (v_flags & 16)=0 OR v_type IN('police','justice','government') OR v_amount<p_amount THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Withdrawal denied'; END IF;
   IF COALESCE((SELECT SUM(amount) FROM ub_org_finance WHERE org_id=p_org AND hour_id=p_hour AND kind='withdraw'),0)+p_amount>20000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Hourly withdrawal limit'; END IF;
   SET v_delta=-p_amount;
  END IF;
  INSERT INTO ub_org_finance(request_key,org_id,citizenid,hour_id,kind,bucket,amount,org_delta)
   VALUES(p_ref,p_org,p_actor,p_hour,p_kind,p_bucket,p_amount,v_delta);
  SET v_id=LAST_INSERT_ID();
  UPDATE ub_organizations SET balance=balance+IF(p_bucket='legal',v_delta,0),illegal_balance=illegal_balance+IF(p_bucket='illegal',v_delta,0),revision=revision+1 WHERE id=p_org;
  INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'finance_pending',CONCAT('finance #',v_id,' / ',p_kind,' / ',p_bucket,' / $',p_amount));
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown finance operation'; END IF;
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_core/sql/ub_organization_assets_G4.sql ===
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

-- === resources/ub_core/sql/ub_organization_vehicle_access_G4_1.sql ===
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

-- === resources/ub_core/sql/ub_organization_operations_G5.sql ===
-- G5: duty, per-rank operational ACL, announcements. Apply once after G4.1 with writers stopped.
CREATE TABLE ub_org_ops (
 org_id INT UNSIGNED PRIMARY KEY, chat_color TINYINT UNSIGNED NOT NULL DEFAULT 0,
 duty_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1023,radio_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1023,
 shared_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1023,gps_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 panic_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,notice_mask SMALLINT UNSIGNED NOT NULL DEFAULT 512,
 history_mask SMALLINT UNSIGNED NOT NULL DEFAULT 512,
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_org_ops_mask_rule CHECK(chat_color<=7 AND duty_mask<=1023 AND radio_mask<=1023 AND shared_mask<=1023 AND gps_mask<=1023 AND panic_mask<=1023 AND notice_mask<=1023 AND history_mask<=1023)
) ENGINE=InnoDB;
CREATE TABLE ub_org_duty_shifts (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,citizenid VARCHAR(50) NOT NULL,
 org_id INT UNSIGNED NULL,service_job ENUM('hitna','vatrogasac') NULL,
 started_at BIGINT UNSIGNED NOT NULL,last_seen_at BIGINT UNSIGNED NOT NULL,ended_at BIGINT UNSIGNED NULL,
 active_slot TINYINT NULL, end_reason VARCHAR(32) NULL,
 UNIQUE KEY ub_org_one_active_shift(citizenid,active_slot),INDEX ub_org_duty_org(org_id,id),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_org_duty_shift_rule CHECK(((org_id IS NOT NULL AND service_job IS NULL) OR (org_id IS NULL AND service_job IS NOT NULL))
 AND last_seen_at>=started_at AND ((active_slot IS NOT NULL AND active_slot=1 AND ended_at IS NULL AND end_reason IS NULL) OR (active_slot IS NULL AND ended_at IS NOT NULL AND ended_at=last_seen_at AND end_reason IS NOT NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_org_notices (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,org_id INT UNSIGNED NOT NULL,author_cid VARCHAR(50) NOT NULL,
 author_name VARCHAR(100) NOT NULL,body VARCHAR(240) NOT NULL,created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 INDEX ub_org_notices_org(org_id,id),FOREIGN KEY(org_id) REFERENCES ub_organizations(id)
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_org_ops_rank_cleanup AFTER DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 UPDATE ub_org_ops SET duty_mask=duty_mask & (1023 ^ (1 << (OLD.rank_no-1))),radio_mask=radio_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 shared_mask=shared_mask & (1023 ^ (1 << (OLD.rank_no-1))),gps_mask=gps_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 panic_mask=panic_mask & (1023 ^ (1 << (OLD.rank_no-1))),notice_mask=notice_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 history_mask=history_mask & (1023 ^ (1 << (OLD.rank_no-1))) WHERE org_id=OLD.org_id;
END//
CREATE PROCEDURE ub_org_ops_configure(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_role INT,IN p_feature VARCHAR(16),IN p_value INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_authority VARCHAR(50);DECLARE v_enabled INT;DECLARE v_kind VARCHAR(20);DECLARE v_valid INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision,authority_cid,enabled,kind INTO v_rev,v_authority,v_enabled,v_kind FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_role IS NULL OR p_role NOT IN(1,2,3,4) OR p_value IS NULL OR p_value NOT BETWEEN 0 AND 1023 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale ops config';END IF;
 IF (p_role=1 AND v_authority IS NOT NULL) OR (p_role=3 AND (v_authority IS NULL OR v_authority<>p_actor)) OR (p_role=4 AND (v_enabled<>1 OR NOT EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=p_org AND citizenid=p_actor AND rank_no=10 AND leader_slot=1))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Ops config not authorized';END IF;
 IF p_feature IS NULL OR p_feature NOT IN('color','duty','radio','shared','gps','panic','notice','history') OR (p_feature='color' AND p_value>7) OR (p_feature IN('gps','panic') AND v_kind<>'police') OR (p_feature='shared' AND v_kind NOT IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid feature';END IF;
 SELECT COALESCE(SUM(1 << (rank_no-1)),0) INTO v_valid FROM ub_org_ranks WHERE org_id=p_org;
 IF p_feature<>'color' AND (p_value & v_valid)<>p_value THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown rank';END IF;
 INSERT IGNORE INTO ub_org_ops(org_id) VALUES(p_org);
 UPDATE ub_org_ops SET chat_color=IF(p_feature='color',p_value,chat_color),duty_mask=IF(p_feature='duty',p_value,duty_mask),
 radio_mask=IF(p_feature='radio',p_value,radio_mask),shared_mask=IF(p_feature='shared',p_value,shared_mask),gps_mask=IF(p_feature='gps',p_value,gps_mask),
 panic_mask=IF(p_feature='panic',p_value,panic_mask),notice_mask=IF(p_feature='notice',p_value,notice_mask),history_mask=IF(p_feature='history',p_value,history_mask) WHERE org_id=p_org;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'ops_config',CONCAT(p_feature,': ',p_value));
 COMMIT;
END//
CREATE PROCEDURE ub_org_duty_begin(IN p_cid VARCHAR(50),IN p_org INT,IN p_job VARCHAR(24),IN p_rev BIGINT,IN p_now BIGINT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL;DECLARE v_enabled INT;DECLARE v_rank INT DEFAULT NULL;DECLARE v_mask INT DEFAULT 1023;DECLARE v_job VARCHAR(24) DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_org>0 AND p_job='' THEN
  SELECT revision,enabled INTO v_rev,v_enabled FROM ub_organizations WHERE id=p_org FOR UPDATE;
  SELECT rank_no INTO v_rank FROM ub_org_members WHERE org_id=p_org AND citizenid=p_cid;
  SELECT COALESCE((SELECT duty_mask FROM ub_org_ops WHERE org_id=p_org),1023) INTO v_mask;
  IF v_rev IS NULL OR v_rev<>p_rev OR v_enabled<>1 OR v_rank IS NULL OR (v_mask & (1 << (v_rank-1)))=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Duty membership denied';END IF;
 ELSEIF p_org=0 AND p_job IN('hitna','vatrogasac') THEN
  SELECT job INTO v_job FROM ub_job_work WHERE citizenid=p_cid FOR UPDATE;
  IF v_job IS NULL OR v_job<>p_job THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Service employment denied';END IF;
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid duty context';END IF;
 INSERT INTO ub_org_duty_shifts(citizenid,org_id,service_job,started_at,last_seen_at,active_slot) VALUES(p_cid,NULLIF(p_org,0),NULLIF(p_job,''),p_now,p_now,1);
 IF p_org>0 THEN INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_cid,'duty_start','On duty');END IF;
 COMMIT;
END//
CREATE PROCEDURE ub_org_notice_post(IN p_cid VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_name VARCHAR(100),IN p_body VARCHAR(240))
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL;DECLARE v_enabled INT;DECLARE v_rank INT DEFAULT NULL;DECLARE v_mask INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision,enabled INTO v_rev,v_enabled FROM ub_organizations WHERE id=p_org FOR UPDATE;
 SELECT rank_no INTO v_rank FROM ub_org_members WHERE org_id=p_org AND citizenid=p_cid;
 SELECT COALESCE((SELECT notice_mask FROM ub_org_ops WHERE org_id=p_org),512) INTO v_mask;
 IF v_rev IS NULL OR v_rev<>p_rev OR v_enabled<>1 OR v_rank IS NULL OR (v_mask & (1 << (v_rank-1)))=0 OR p_body IS NULL OR CHAR_LENGTH(TRIM(p_body)) NOT BETWEEN 1 AND 240 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Notice denied';END IF;
 INSERT INTO ub_org_notices(org_id,author_cid,author_name,body) VALUES(p_org,p_cid,p_name,p_body);
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_cid,'ops_notice',p_body);
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_police/sql/ub_police_G6_1.sql ===
-- G6.1: police action ACL and auditable read-only encounters. Apply after G5.
ALTER TABLE ub_org_ops ADD COLUMN identify_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN documents_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN search_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD CONSTRAINT ub_org_police_acl_rule CHECK(identify_mask<=1023 AND documents_mask<=1023 AND search_mask<=1023);
CREATE TABLE ub_police_checks (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 org_id INT UNSIGNED NOT NULL,officer_cid VARCHAR(50) NOT NULL,subject_cid VARCHAR(50) NOT NULL,officer_rank TINYINT UNSIGNED NOT NULL,
 action ENUM('identify','documents','search') NOT NULL,reason VARCHAR(120) NOT NULL,
 started_at BIGINT UNSIGNED NOT NULL,finished_at BIGINT UNSIGNED NULL,
 status ENUM('pending','completed','cancelled') NOT NULL DEFAULT 'pending',
 active_slot TINYINT NULL DEFAULT 1,result_summary VARCHAR(240) NULL,
 UNIQUE KEY ub_police_officer_active(officer_cid,active_slot),UNIQUE KEY ub_police_subject_active(subject_cid,active_slot),
 INDEX ub_police_subject_history(subject_cid,id),INDEX ub_police_org_history(org_id,id),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_police_check_rule CHECK(officer_rank BETWEEN 1 AND 10 AND officer_cid<>subject_cid
 AND ((status='pending' AND active_slot IS NOT NULL AND active_slot=1 AND finished_at IS NULL AND result_summary IS NULL)
 OR (status IN('completed','cancelled') AND active_slot IS NULL AND finished_at IS NOT NULL AND finished_at>=started_at AND result_summary IS NOT NULL)))
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_org_police_acl_rank_cleanup AFTER DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 UPDATE ub_org_ops SET identify_mask=identify_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 documents_mask=documents_mask & (1023 ^ (1 << (OLD.rank_no-1))),search_mask=search_mask & (1023 ^ (1 << (OLD.rank_no-1))) WHERE org_id=OLD.org_id;
END//
DROP PROCEDURE ub_org_ops_configure//
CREATE PROCEDURE ub_org_ops_configure(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_role INT,IN p_feature VARCHAR(16),IN p_value INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_authority VARCHAR(50);DECLARE v_enabled INT;DECLARE v_kind VARCHAR(20);DECLARE v_valid INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision,authority_cid,enabled,kind INTO v_rev,v_authority,v_enabled,v_kind FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_role IS NULL OR p_role NOT IN(1,2,3,4) OR p_value IS NULL OR p_value NOT BETWEEN 0 AND 1023 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale ops config';END IF;
 IF (p_role=1 AND v_authority IS NOT NULL) OR (p_role=3 AND (v_authority IS NULL OR v_authority<>p_actor)) OR (p_role=4 AND (v_enabled<>1 OR NOT EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=p_org AND citizenid=p_actor AND rank_no=10 AND leader_slot=1))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Ops config not authorized';END IF;
 IF p_feature IS NULL OR p_feature NOT IN('color','duty','radio','shared','gps','panic','notice','history','identify','documents','search') OR (p_feature='color' AND p_value>7) OR (p_feature IN('gps','panic','identify','documents','search') AND v_kind<>'police') OR (p_feature='shared' AND v_kind NOT IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid feature';END IF;
 SELECT COALESCE(SUM(1 << (rank_no-1)),0) INTO v_valid FROM ub_org_ranks WHERE org_id=p_org;
 IF p_feature<>'color' AND (p_value & v_valid)<>p_value THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown rank';END IF;
 INSERT IGNORE INTO ub_org_ops(org_id) VALUES(p_org);
 UPDATE ub_org_ops SET chat_color=IF(p_feature='color',p_value,chat_color),duty_mask=IF(p_feature='duty',p_value,duty_mask),
 radio_mask=IF(p_feature='radio',p_value,radio_mask),shared_mask=IF(p_feature='shared',p_value,shared_mask),gps_mask=IF(p_feature='gps',p_value,gps_mask),
 panic_mask=IF(p_feature='panic',p_value,panic_mask),notice_mask=IF(p_feature='notice',p_value,notice_mask),history_mask=IF(p_feature='history',p_value,history_mask),identify_mask=IF(p_feature='identify',p_value,identify_mask),documents_mask=IF(p_feature='documents',p_value,documents_mask),search_mask=IF(p_feature='search',p_value,search_mask) WHERE org_id=p_org;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'ops_config',CONCAT(p_feature,': ',p_value));
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_police/sql/ub_police_G6_2.sql ===
-- G6.2 custody and evidence journal. No external mutation replay.
ALTER TABLE ub_org_ops ADD COLUMN detain_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN transport_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN arrest_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD CONSTRAINT ub_org_custody_acl_rule CHECK(detain_mask<=1023 AND transport_mask<=1023 AND arrest_mask<=1023);
CREATE TABLE ub_police_custody (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 org_id INT UNSIGNED NOT NULL, officer_cid VARCHAR(50) NOT NULL, subject_cid VARCHAR(50) NOT NULL,
 officer_rank TINYINT UNSIGNED NOT NULL, reason VARCHAR(120) NOT NULL,
 started_at BIGINT UNSIGNED NOT NULL, active_slot TINYINT NULL DEFAULT 1,
 arrested_at BIGINT UNSIGNED NULL, arrest_reason VARCHAR(120) NULL,
 arrest_state ENUM('none','pending','completed','review') NOT NULL DEFAULT 'none',
 released_at BIGINT UNSIGNED NULL, release_reason VARCHAR(100) NULL,
 reviewed_at BIGINT UNSIGNED NULL, review_note VARCHAR(120) NULL,
 UNIQUE KEY ub_custody_subject_active(subject_cid,active_slot),
 UNIQUE KEY ub_custody_officer_active(officer_cid,active_slot),
 INDEX ub_custody_org_history(org_id,id),INDEX ub_custody_subject_history(subject_cid,id),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_custody_state_rule CHECK(officer_cid<>subject_cid AND officer_rank BETWEEN 1 AND 10
 AND ((active_slot IS NOT NULL AND active_slot=1 AND released_at IS NULL AND release_reason IS NULL)
 OR (active_slot IS NULL AND released_at IS NOT NULL AND release_reason IS NOT NULL AND released_at>=started_at))
 AND ((reviewed_at IS NULL AND review_note IS NULL) OR (arrest_state='review' AND active_slot IS NULL AND reviewed_at IS NOT NULL AND review_note IS NOT NULL AND reviewed_at>=released_at))
 AND ((arrest_state='none' AND arrested_at IS NULL AND arrest_reason IS NULL)
 OR (arrest_state<>'none' AND arrested_at IS NOT NULL AND arrested_at>=started_at AND arrest_reason IS NOT NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_police_evidence (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 custody_id BIGINT UNSIGNED NOT NULL, evidence_key VARCHAR(40) NOT NULL,
 kind ENUM('cash','item') NOT NULL, item_name VARCHAR(80) NOT NULL,
 quantity BIGINT UNSIGNED NOT NULL, before_count BIGINT UNSIGNED NOT NULL,
 item_slot INT UNSIGNED NULL, item_metadata LONGTEXT NULL,
 status ENUM('pending','completed','rejected','review') NOT NULL DEFAULT 'pending',
 created_at BIGINT UNSIGNED NOT NULL, finished_at BIGINT UNSIGNED NULL,
 UNIQUE KEY ub_evidence_once(custody_id,evidence_key),
 FOREIGN KEY(custody_id) REFERENCES ub_police_custody(id),
 CONSTRAINT ub_evidence_state_rule CHECK(quantity>0 AND before_count>=quantity
 AND ((kind='cash' AND item_slot IS NULL AND item_metadata IS NULL AND item_name='cash') OR (kind='item' AND item_slot IS NOT NULL AND item_slot>0))
 AND ((status='pending' AND finished_at IS NULL) OR (status<>'pending' AND finished_at IS NOT NULL AND finished_at>=created_at)))
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_org_custody_acl_rank_cleanup AFTER DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 UPDATE ub_org_ops SET detain_mask=detain_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 transport_mask=transport_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 arrest_mask=arrest_mask & (1023 ^ (1 << (OLD.rank_no-1))) WHERE org_id=OLD.org_id;
END//
DROP PROCEDURE ub_org_ops_configure//
CREATE PROCEDURE ub_org_ops_configure(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_role INT,IN p_feature VARCHAR(16),IN p_value INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_authority VARCHAR(50);DECLARE v_enabled INT;DECLARE v_kind VARCHAR(20);DECLARE v_valid INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision,authority_cid,enabled,kind INTO v_rev,v_authority,v_enabled,v_kind FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_role IS NULL OR p_role NOT IN(1,2,3,4) OR p_value IS NULL OR p_value NOT BETWEEN 0 AND 1023 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale ops config';END IF;
 IF (p_role=1 AND v_authority IS NOT NULL) OR (p_role=3 AND (v_authority IS NULL OR v_authority<>p_actor)) OR (p_role=4 AND (v_enabled<>1 OR NOT EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=p_org AND citizenid=p_actor AND rank_no=10 AND leader_slot=1))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Ops config not authorized';END IF;
 IF p_feature IS NULL OR p_feature NOT IN('color','duty','radio','shared','gps','panic','notice','history','identify','documents','search','detain','transport','arrest') OR (p_feature='color' AND p_value>7) OR (p_feature IN('gps','panic','identify','documents','search','detain','transport','arrest') AND v_kind<>'police') OR (p_feature='shared' AND v_kind NOT IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid feature';END IF;
 SELECT COALESCE(SUM(1 << (rank_no-1)),0) INTO v_valid FROM ub_org_ranks WHERE org_id=p_org;
 IF p_feature<>'color' AND (p_value & v_valid)<>p_value THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown rank';END IF;
 INSERT IGNORE INTO ub_org_ops(org_id) VALUES(p_org);
 UPDATE ub_org_ops SET chat_color=IF(p_feature='color',p_value,chat_color),duty_mask=IF(p_feature='duty',p_value,duty_mask),
 radio_mask=IF(p_feature='radio',p_value,radio_mask),shared_mask=IF(p_feature='shared',p_value,shared_mask),gps_mask=IF(p_feature='gps',p_value,gps_mask),
 panic_mask=IF(p_feature='panic',p_value,panic_mask),notice_mask=IF(p_feature='notice',p_value,notice_mask),history_mask=IF(p_feature='history',p_value,history_mask),identify_mask=IF(p_feature='identify',p_value,identify_mask),documents_mask=IF(p_feature='documents',p_value,documents_mask),search_mask=IF(p_feature='search',p_value,search_mask),detain_mask=IF(p_feature='detain',p_value,detain_mask),transport_mask=IF(p_feature='transport',p_value,transport_mask),arrest_mask=IF(p_feature='arrest',p_value,arrest_mask) WHERE org_id=p_org;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'ops_config',CONCAT(p_feature,': ',p_value));
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_police/sql/ub_police_G6_3.sql ===
-- G6.3: one durable case per check or arrested custody; online-only prison time.
ALTER TABLE ub_org_ops ADD COLUMN fine_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN sentence_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN record_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD CONSTRAINT ub_org_sentence_acl_rule CHECK(fine_mask<=1023 AND sentence_mask<=1023 AND record_mask<=1023);
CREATE TABLE ub_police_cases (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 org_id INT UNSIGNED NOT NULL, officer_cid VARCHAR(50) NOT NULL, subject_cid VARCHAR(50) NOT NULL,
 officer_rank TINYINT UNSIGNED NOT NULL, kind ENUM('fine','criminal') NOT NULL,
 offense_code VARCHAR(40) NOT NULL,offense_label VARCHAR(100) NOT NULL, reason VARCHAR(120) NOT NULL,
 check_id BIGINT UNSIGNED NULL,custody_id BIGINT UNSIGNED NULL,created_at BIGINT UNSIGNED NOT NULL,
 fine_amount INT UNSIGNED NOT NULL DEFAULT 0,
 fine_state ENUM('none','unpaid','debiting','debited','paid','review') NOT NULL DEFAULT 'none',
 paid_at BIGINT UNSIGNED NULL,fine_review_at BIGINT UNSIGNED NULL,fine_review_note VARCHAR(120) NULL,
 license_category VARCHAR(12) NULL,points_code VARCHAR(40) NULL,
 points_state ENUM('none','pending','posted','review') NOT NULL DEFAULT 'none',
 jail_total INT UNSIGNED NOT NULL DEFAULT 0,jail_remaining INT UNSIGNED NOT NULL DEFAULT 0,
 jail_active TINYINT NULL,jail_ended_at BIGINT UNSIGNED NULL,jail_end_reason VARCHAR(120) NULL,jail_exit_at BIGINT UNSIGNED NULL,
 UNIQUE KEY ub_police_case_check(check_id),UNIQUE KEY ub_police_case_custody(custody_id),
 UNIQUE KEY ub_police_case_active(subject_cid,jail_active),INDEX ub_police_case_subject(subject_cid,id),
 INDEX ub_police_case_release(jail_active,jail_exit_at),INDEX ub_police_case_fine(fine_state,id),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),FOREIGN KEY(check_id) REFERENCES ub_police_checks(id),FOREIGN KEY(custody_id) REFERENCES ub_police_custody(id),
 CONSTRAINT ub_police_case_rule CHECK(officer_cid<>subject_cid AND officer_rank BETWEEN 1 AND 10 AND fine_amount<=100000 AND jail_total<=7200 AND jail_remaining<=jail_total
 AND ((fine_amount=0 AND fine_state='none' AND paid_at IS NULL) OR (fine_amount>0 AND fine_state IN('unpaid','debiting','debited','review') AND paid_at IS NULL) OR (fine_amount>0 AND fine_state='paid' AND paid_at IS NOT NULL AND paid_at>=created_at))
 AND ((points_state='none' AND license_category IS NULL AND points_code IS NULL) OR (points_state<>'none' AND license_category IS NOT NULL AND points_code IS NOT NULL AND kind='fine'))
 AND ((fine_review_at IS NULL AND fine_review_note IS NULL) OR (fine_review_at IS NOT NULL AND fine_review_note IS NOT NULL))
 AND ((kind='fine' AND check_id IS NOT NULL AND custody_id IS NULL AND jail_total=0 AND jail_remaining=0 AND jail_active IS NULL AND jail_ended_at IS NULL AND jail_end_reason IS NULL AND jail_exit_at IS NULL AND fine_amount>0)
 OR (kind='criminal' AND custody_id IS NOT NULL AND check_id IS NULL AND jail_total>0 AND ((jail_active IS NOT NULL AND jail_active=1 AND jail_remaining>0 AND jail_ended_at IS NULL AND jail_end_reason IS NULL AND jail_exit_at IS NULL)
 OR (jail_active IS NULL AND jail_remaining=0 AND jail_ended_at IS NOT NULL AND jail_ended_at>=created_at AND jail_end_reason IS NOT NULL AND (jail_exit_at IS NULL OR jail_exit_at>=jail_ended_at))))))
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_org_sentence_acl_rank_cleanup AFTER DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 UPDATE ub_org_ops SET fine_mask=fine_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 sentence_mask=sentence_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 record_mask=record_mask & (1023 ^ (1 << (OLD.rank_no-1))) WHERE org_id=OLD.org_id;
END//
DROP PROCEDURE ub_org_ops_configure//
CREATE PROCEDURE ub_org_ops_configure(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_role INT,IN p_feature VARCHAR(16),IN p_value INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_authority VARCHAR(50);DECLARE v_enabled INT;DECLARE v_kind VARCHAR(20);DECLARE v_valid INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision,authority_cid,enabled,kind INTO v_rev,v_authority,v_enabled,v_kind FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_role IS NULL OR p_role NOT IN(1,2,3,4) OR p_value IS NULL OR p_value NOT BETWEEN 0 AND 1023 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale ops config';END IF;
 IF (p_role=1 AND v_authority IS NOT NULL) OR (p_role=3 AND (v_authority IS NULL OR v_authority<>p_actor)) OR (p_role=4 AND (v_enabled<>1 OR NOT EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=p_org AND citizenid=p_actor AND rank_no=10 AND leader_slot=1))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Ops config not authorized';END IF;
 IF p_feature IS NULL OR p_feature NOT IN('color','duty','radio','shared','gps','panic','notice','history','identify','documents','search','detain','transport','arrest','fine','sentence','record') OR (p_feature='color' AND p_value>7) OR (p_feature IN('gps','panic','identify','documents','search','detain','transport','arrest','fine','sentence','record') AND v_kind<>'police') OR (p_feature='shared' AND v_kind NOT IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid feature';END IF;
 SELECT COALESCE(SUM(1 << (rank_no-1)),0) INTO v_valid FROM ub_org_ranks WHERE org_id=p_org;
 IF p_feature<>'color' AND (p_value & v_valid)<>p_value THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown rank';END IF;
 INSERT IGNORE INTO ub_org_ops(org_id) VALUES(p_org);
 UPDATE ub_org_ops SET chat_color=IF(p_feature='color',p_value,chat_color),duty_mask=IF(p_feature='duty',p_value,duty_mask),
 radio_mask=IF(p_feature='radio',p_value,radio_mask),shared_mask=IF(p_feature='shared',p_value,shared_mask),gps_mask=IF(p_feature='gps',p_value,gps_mask),
 panic_mask=IF(p_feature='panic',p_value,panic_mask),notice_mask=IF(p_feature='notice',p_value,notice_mask),history_mask=IF(p_feature='history',p_value,history_mask),identify_mask=IF(p_feature='identify',p_value,identify_mask),documents_mask=IF(p_feature='documents',p_value,documents_mask),search_mask=IF(p_feature='search',p_value,search_mask),detain_mask=IF(p_feature='detain',p_value,detain_mask),transport_mask=IF(p_feature='transport',p_value,transport_mask),arrest_mask=IF(p_feature='arrest',p_value,arrest_mask),fine_mask=IF(p_feature='fine',p_value,fine_mask),sentence_mask=IF(p_feature='sentence',p_value,sentence_mask),record_mask=IF(p_feature='record',p_value,record_mask) WHERE org_id=p_org;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'ops_config',CONCAT(p_feature,': ',p_value));
 COMMIT;
END//

-- State credit and paid state are one transaction. A Qbox debit must already be confirmed.
CREATE PROCEDURE ub_police_fine_settle(IN p_case BIGINT UNSIGNED,IN p_now BIGINT UNSIGNED)
proc: BEGIN
 DECLARE v_amount BIGINT DEFAULT NULL; DECLARE v_state VARCHAR(20); DECLARE v_budget BIGINT DEFAULT NULL; DECLARE v_ref VARCHAR(120);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT balance INTO v_budget FROM ub_state_budget WHERE id=1 FOR UPDATE;
 SELECT fine_amount,fine_state INTO v_amount,v_state FROM ub_police_cases WHERE id=p_case FOR UPDATE;
 IF v_state='paid' THEN COMMIT;LEAVE proc;END IF;
 IF v_budget IS NULL OR v_amount IS NULL OR v_amount<=0 OR v_state<>'debited' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fine debit not confirmed';END IF;
 SET v_ref=CONCAT('ub_police:fine:',p_case);
 INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(v_ref,'fine',v_amount,0,'ub_police');
 UPDATE ub_state_budget SET balance=balance+v_amount WHERE id=1;
 UPDATE ub_police_cases SET fine_state='paid',paid_at=GREATEST(created_at,p_now) WHERE id=p_case;
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_police/sql/ub_police_G6_4.sql ===
-- G6.4: police warrants and emergency dispatch. Apply after G6.3.
ALTER TABLE ub_org_ops ADD COLUMN warrant_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1016,
 ADD COLUMN dispatch_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD CONSTRAINT ub_org_dispatch_acl_rule CHECK(warrant_mask<=1023 AND dispatch_mask<=1023);
CREATE TABLE ub_police_warrants (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 org_id INT UNSIGNED NOT NULL, officer_cid VARCHAR(50) NOT NULL, subject_cid VARCHAR(50) NOT NULL,
 check_id BIGINT UNSIGNED NOT NULL, subject_name VARCHAR(100) NOT NULL,
 severity TINYINT UNSIGNED NOT NULL, reason VARCHAR(120) NOT NULL,
 created_at BIGINT UNSIGNED NOT NULL, expires_at BIGINT UNSIGNED NOT NULL,
 status ENUM('active','served','cancelled','expired') NOT NULL DEFAULT 'active',
 active_slot TINYINT NULL DEFAULT 1, closed_at BIGINT UNSIGNED NULL, closed_by VARCHAR(50) NULL,
 close_reason VARCHAR(120) NULL, served_custody_id BIGINT UNSIGNED NULL,
 UNIQUE KEY ub_warrant_subject_active(subject_cid,active_slot),
 UNIQUE KEY ub_warrant_check_once(check_id), INDEX ub_warrant_expiry(status,expires_at),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 FOREIGN KEY(check_id) REFERENCES ub_police_checks(id), FOREIGN KEY(served_custody_id) REFERENCES ub_police_custody(id),
 CONSTRAINT ub_warrant_rule CHECK(officer_cid<>subject_cid AND severity BETWEEN 1 AND 5 AND expires_at>created_at
 AND ((status='active' AND active_slot IS NOT NULL AND active_slot=1 AND closed_at IS NULL AND closed_by IS NULL AND close_reason IS NULL AND served_custody_id IS NULL)
 OR (status<>'active' AND active_slot IS NULL AND closed_at IS NOT NULL AND closed_at>=created_at AND close_reason IS NOT NULL
 AND ((status='served' AND served_custody_id IS NOT NULL AND closed_by IS NOT NULL)
 OR (status='cancelled' AND served_custody_id IS NULL AND closed_by IS NOT NULL)
 OR (status='expired' AND served_custody_id IS NULL AND closed_by IS NULL)))))
) ENGINE=InnoDB;
CREATE TABLE ub_police_dispatch (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 caller_cid VARCHAR(50) NULL, crime_ref VARCHAR(120) NULL, message VARCHAR(160) NOT NULL,
 x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,
 created_at BIGINT UNSIGNED NOT NULL,expires_at BIGINT UNSIGNED NOT NULL,
 status ENUM('open','assigned','resolved','cancelled','expired') NOT NULL DEFAULT 'open',
 active_slot TINYINT NULL DEFAULT 1, assigned_cid VARCHAR(50) NULL,assigned_org INT UNSIGNED NULL,
 assignment_slot TINYINT NULL,assigned_at BIGINT UNSIGNED NULL,closed_at BIGINT UNSIGNED NULL,close_reason VARCHAR(120) NULL,
 UNIQUE KEY ub_dispatch_caller_active(caller_cid,active_slot),UNIQUE KEY ub_dispatch_crime_once(crime_ref),
 UNIQUE KEY ub_dispatch_officer_active(assigned_cid,assignment_slot),
 INDEX ub_dispatch_expiry(status,expires_at), INDEX ub_dispatch_caller_history(caller_cid,id),
 FOREIGN KEY(assigned_org) REFERENCES ub_organizations(id),
 CONSTRAINT ub_dispatch_rule CHECK((caller_cid IS NULL)<>(crime_ref IS NULL) AND expires_at>created_at
 AND ((status IN('open','assigned') AND active_slot IS NOT NULL AND active_slot=1 AND closed_at IS NULL AND close_reason IS NULL)
 OR (status IN('resolved','cancelled','expired') AND active_slot IS NULL AND closed_at IS NOT NULL AND closed_at>=created_at AND close_reason IS NOT NULL))
 AND ((status='open' AND assigned_cid IS NULL AND assigned_org IS NULL AND assigned_at IS NULL AND assignment_slot IS NULL)
 OR (status='assigned' AND assigned_cid IS NOT NULL AND assigned_org IS NOT NULL AND assigned_at IS NOT NULL AND assignment_slot IS NOT NULL AND assignment_slot=1)
 OR (status='resolved' AND assigned_cid IS NOT NULL AND assigned_org IS NOT NULL AND assigned_at IS NOT NULL AND assignment_slot IS NULL)
 OR (status IN('expired','cancelled') AND assignment_slot IS NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_police_dispatch_history (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, dispatch_id BIGINT UNSIGNED NOT NULL,
 old_status VARCHAR(12) NOT NULL,new_status VARCHAR(12) NOT NULL,
 officer_cid VARCHAR(50) NULL,org_id INT UNSIGNED NULL,changed_at BIGINT UNSIGNED NOT NULL,
 reason VARCHAR(120) NULL,INDEX ub_dispatch_history_call(dispatch_id,id),
 FOREIGN KEY(dispatch_id) REFERENCES ub_police_dispatch(id)
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_org_dispatch_acl_rank_cleanup AFTER DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 UPDATE ub_org_ops SET warrant_mask=warrant_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 dispatch_mask=dispatch_mask & (1023 ^ (1 << (OLD.rank_no-1))) WHERE org_id=OLD.org_id;
END//
-- Same transaction as confirmed G6.2 arrest; handcuffs/partial seizure cannot serve a warrant.
-- A warrant timestamp must strictly precede the arrest start (seconds precision).
CREATE TRIGGER ub_warrant_serve_arrest AFTER UPDATE ON ub_police_custody FOR EACH ROW
BEGIN
 IF NEW.arrest_state='completed' AND OLD.arrest_state<>'completed' THEN
  UPDATE ub_police_warrants SET status='served',active_slot=NULL,closed_at=GREATEST(created_at,UNIX_TIMESTAMP()),
   closed_by=NEW.officer_cid,close_reason='Potvrđeno hapšenje',served_custody_id=NEW.id
  WHERE subject_cid=NEW.subject_cid AND status='active' AND active_slot=1 AND created_at<NEW.arrested_at AND expires_at>NEW.arrested_at;
 END IF;
END//
CREATE TRIGGER ub_dispatch_history_update AFTER UPDATE ON ub_police_dispatch FOR EACH ROW
BEGIN
 IF OLD.status<>NEW.status THEN
  INSERT INTO ub_police_dispatch_history(dispatch_id,old_status,new_status,officer_cid,org_id,changed_at,reason)
  VALUES(NEW.id,OLD.status,NEW.status,COALESCE(NEW.assigned_cid,OLD.assigned_cid),
   COALESCE(NEW.assigned_org,OLD.assigned_org),UNIX_TIMESTAMP(),NEW.close_reason);
 END IF;
END//
DROP PROCEDURE ub_org_ops_configure//
CREATE PROCEDURE ub_org_ops_configure(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_role INT,IN p_feature VARCHAR(16),IN p_value INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_authority VARCHAR(50);DECLARE v_enabled INT;DECLARE v_kind VARCHAR(20);DECLARE v_valid INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision,authority_cid,enabled,kind INTO v_rev,v_authority,v_enabled,v_kind FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_role IS NULL OR p_role NOT IN(1,2,3,4) OR p_value IS NULL OR p_value NOT BETWEEN 0 AND 1023 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale ops config';END IF;
 IF (p_role=1 AND v_authority IS NOT NULL) OR (p_role=3 AND (v_authority IS NULL OR v_authority<>p_actor)) OR (p_role=4 AND (v_enabled<>1 OR NOT EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=p_org AND citizenid=p_actor AND rank_no=10 AND leader_slot=1))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Ops config not authorized';END IF;
 IF p_feature IS NULL OR p_feature NOT IN('color','duty','radio','shared','gps','panic','notice','history','identify','documents','search','detain','transport','arrest','fine','sentence','record','warrant','dispatch') OR (p_feature='color' AND p_value>7) OR (p_feature IN('gps','panic','identify','documents','search','detain','transport','arrest','fine','sentence','record','warrant','dispatch') AND v_kind<>'police') OR (p_feature='shared' AND v_kind NOT IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid feature';END IF;
 SELECT COALESCE(SUM(1 << (rank_no-1)),0) INTO v_valid FROM ub_org_ranks WHERE org_id=p_org;
 IF p_feature<>'color' AND (p_value & v_valid)<>p_value THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown rank';END IF;
 INSERT IGNORE INTO ub_org_ops(org_id) VALUES(p_org);
 UPDATE ub_org_ops SET chat_color=IF(p_feature='color',p_value,chat_color),duty_mask=IF(p_feature='duty',p_value,duty_mask),
 radio_mask=IF(p_feature='radio',p_value,radio_mask),shared_mask=IF(p_feature='shared',p_value,shared_mask),gps_mask=IF(p_feature='gps',p_value,gps_mask),
 panic_mask=IF(p_feature='panic',p_value,panic_mask),notice_mask=IF(p_feature='notice',p_value,notice_mask),history_mask=IF(p_feature='history',p_value,history_mask),identify_mask=IF(p_feature='identify',p_value,identify_mask),documents_mask=IF(p_feature='documents',p_value,documents_mask),search_mask=IF(p_feature='search',p_value,search_mask),detain_mask=IF(p_feature='detain',p_value,detain_mask),transport_mask=IF(p_feature='transport',p_value,transport_mask),arrest_mask=IF(p_feature='arrest',p_value,arrest_mask),fine_mask=IF(p_feature='fine',p_value,fine_mask),sentence_mask=IF(p_feature='sentence',p_value,sentence_mask),record_mask=IF(p_feature='record',p_value,record_mask),warrant_mask=IF(p_feature='warrant',p_value,warrant_mask),dispatch_mask=IF(p_feature='dispatch',p_value,dispatch_mask) WHERE org_id=p_org;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'ops_config',CONCAT(p_feature,': ',p_value));
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_police/sql/ub_police_G6_5.sql ===
-- G6.5 vehicle records, traffic audit, radar and police tow queue. Apply after G6.4.
ALTER TABLE ub_org_ops ADD COLUMN traffic_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN vehicle_search_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN radar_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN impound_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD CONSTRAINT ub_org_traffic_acl_rule CHECK(traffic_mask<=1023 AND vehicle_search_mask<=1023 AND radar_mask<=1023 AND impound_mask<=1023);
CREATE TABLE ub_police_vehicle_reports (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,vin CHAR(36) NOT NULL,owner_cid VARCHAR(50) NOT NULL,plate VARCHAR(32) NOT NULL,
 reason VARCHAR(120) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 status ENUM('active','withdrawn','recovered','ownership_changed') NOT NULL DEFAULT 'active',
 active_slot TINYINT NULL DEFAULT 1,closed_at BIGINT UNSIGNED NULL,closed_by VARCHAR(50) NULL,close_reason VARCHAR(120) NULL,
 UNIQUE KEY ub_stolen_active(vin,active_slot),INDEX ub_stolen_owner(owner_cid,id),
 CONSTRAINT ub_stolen_rule CHECK((status='active' AND active_slot IS NOT NULL AND active_slot=1 AND closed_at IS NULL AND close_reason IS NULL)
 OR (status<>'active' AND active_slot IS NULL AND closed_at IS NOT NULL AND closed_at>=created_at AND close_reason IS NOT NULL))
) ENGINE=InnoDB;
CREATE TABLE ub_police_traffic_log (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,org_id INT UNSIGNED NOT NULL,officer_cid VARCHAR(50) NOT NULL,
 vin CHAR(36) NULL,plate VARCHAR(32) NOT NULL,action ENUM('plate','search','radar') NOT NULL,
 reason VARCHAR(120) NOT NULL,summary VARCHAR(240) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 driver_cid VARCHAR(50) NULL,speed_kmh SMALLINT UNSIGNED NULL,posted_kmh SMALLINT UNSIGNED NULL,
 INDEX ub_traffic_org(org_id,id),INDEX ub_traffic_vin(vin,id),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_traffic_log_rule CHECK((action='radar' AND speed_kmh IS NOT NULL AND posted_kmh IS NOT NULL)
 OR (action<>'radar' AND speed_kmh IS NULL AND posted_kmh IS NULL AND driver_cid IS NULL))
) ENGINE=InnoDB;
ALTER TABLE ub_police_cases ADD COLUMN radar_id BIGINT UNSIGNED NULL,
 ADD UNIQUE KEY ub_case_radar_once(radar_id),
 ADD CONSTRAINT ub_case_radar_fk FOREIGN KEY(radar_id) REFERENCES ub_police_traffic_log(id),
 ADD CONSTRAINT ub_case_radar_rule CHECK(radar_id IS NULL OR (kind='fine' AND offense_code IN('minor_speed','major_speed')));
CREATE TABLE ub_police_tows (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,vin CHAR(36) NOT NULL,owner_cid VARCHAR(50) NOT NULL,plate VARCHAR(32) NOT NULL,
 org_id INT UNSIGNED NOT NULL,officer_cid VARCHAR(50) NOT NULL,reason VARCHAR(120) NOT NULL,
 x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,
 status ENUM('open','assigned','loaded','completed','cancelled','expired','review') NOT NULL DEFAULT 'open',
 active_slot TINYINT NULL DEFAULT 1,worker_cid VARCHAR(50) NULL,worker_slot TINYINT NULL,
 created_at BIGINT UNSIGNED NOT NULL,expires_at BIGINT UNSIGNED NOT NULL,
 assigned_at BIGINT UNSIGNED NULL,loaded_at BIGINT UNSIGNED NULL,closed_at BIGINT UNSIGNED NULL,
 impound_id BIGINT UNSIGNED NULL,reward INT UNSIGNED NOT NULL DEFAULT 0,
 UNIQUE KEY ub_tow_vehicle_active(vin,active_slot),UNIQUE KEY ub_tow_worker_active(worker_cid,worker_slot),
 UNIQUE KEY ub_tow_impound(impound_id),INDEX ub_tow_status(status,expires_at),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),FOREIGN KEY(impound_id) REFERENCES ub_vehicle_impounds(id),
 CONSTRAINT ub_tow_rule CHECK(expires_at>created_at AND
 ((status IN('open','assigned','loaded','review') AND active_slot IS NOT NULL AND active_slot=1 AND closed_at IS NULL)
 OR (status IN('completed','cancelled','expired') AND active_slot IS NULL AND worker_slot IS NULL AND closed_at IS NOT NULL))
 AND ((status='open' AND worker_cid IS NULL AND worker_slot IS NULL AND assigned_at IS NULL AND impound_id IS NULL)
 OR (status='assigned' AND worker_cid IS NOT NULL AND worker_slot IS NOT NULL AND worker_slot=1 AND assigned_at IS NOT NULL AND impound_id IS NULL)
 OR (status IN('loaded','review') AND worker_cid IS NOT NULL AND worker_slot IS NOT NULL AND worker_slot=1 AND impound_id IS NOT NULL AND loaded_at IS NOT NULL)
 OR (status='completed' AND worker_cid IS NOT NULL AND impound_id IS NOT NULL AND loaded_at IS NOT NULL)
 OR status IN('cancelled','expired'))
 AND (status='completed' OR reward=0))
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_org_traffic_acl_rank_cleanup AFTER DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 UPDATE ub_org_ops SET traffic_mask=traffic_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 vehicle_search_mask=vehicle_search_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 radar_mask=radar_mask & (1023 ^ (1 << (OLD.rank_no-1))),impound_mask=impound_mask & (1023 ^ (1 << (OLD.rank_no-1))) WHERE org_id=OLD.org_id;
END//
CREATE TRIGGER ub_stolen_transfer AFTER UPDATE ON player_vehicles FOR EACH ROW
BEGIN
 IF NOT (OLD.citizenid <=> NEW.citizenid) THEN
  UPDATE ub_police_vehicle_reports SET status='ownership_changed',active_slot=NULL,closed_at=GREATEST(created_at,UNIX_TIMESTAMP()),close_reason='Promjena vlasnika' WHERE vin=OLD.ub_vin AND status='active';
 END IF;
END//
CREATE TRIGGER ub_stolen_remove AFTER DELETE ON player_vehicles FOR EACH ROW
BEGIN
 UPDATE ub_police_vehicle_reports SET status='ownership_changed',active_slot=NULL,closed_at=GREATEST(created_at,UNIX_TIMESTAMP()),close_reason='Vozilo uklonjeno' WHERE vin=OLD.ub_vin AND status='active';
END//
CREATE TRIGGER ub_stolen_impound AFTER UPDATE ON ub_vehicle_impounds FOR EACH ROW
BEGIN
 IF NEW.status='held' AND OLD.status<>'held' THEN
  UPDATE ub_police_vehicle_reports SET status='recovered',active_slot=NULL,closed_at=GREATEST(created_at,UNIX_TIMESTAMP()),closed_by=NEW.officer,close_reason='Vozilo u policijskom depou' WHERE vin=NEW.vin AND owner_cid=NEW.citizenid AND status='active';
 END IF;
END//
-- Exactly-once payday earnings and depot release transition. No direct cash/tip.
CREATE PROCEDURE ub_police_tow_finish(IN p_id BIGINT UNSIGNED,IN p_worker VARCHAR(50),IN p_cap INT,IN p_pay INT,IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_worker VARCHAR(50) DEFAULT NULL;DECLARE v_imp BIGINT UNSIGNED DEFAULT NULL;DECLARE v_vin CHAR(36) DEFAULT NULL;DECLARE v_owner VARCHAR(50) DEFAULT NULL;DECLARE v_vehicle BIGINT DEFAULT NULL;DECLARE v_earn INT DEFAULT NULL;DECLARE v_reward INT;DECLARE v_status VARCHAR(24) DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT worker_cid,impound_id,vin,owner_cid INTO v_worker,v_imp,v_vin,v_owner FROM ub_police_tows WHERE id=p_id AND status='loaded' AND expires_at>p_now FOR UPDATE;
 IF v_worker IS NULL OR v_worker<>p_worker OR v_imp IS NULL OR p_cap IS NULL OR p_pay IS NULL OR p_cap NOT BETWEEN 1 AND 100000 OR p_pay NOT BETWEEN 1 AND 5000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid tow completion';END IF;
 SELECT status INTO v_status FROM ub_vehicle_impounds WHERE id=v_imp AND vin=v_vin AND citizenid=v_owner FOR UPDATE;
 SELECT id INTO v_vehicle FROM player_vehicles WHERE ub_vin=v_vin AND citizenid=v_owner AND ub_impound_id=v_imp AND state=2 FOR UPDATE;
 SELECT earnings INTO v_earn FROM ub_job_work WHERE citizenid=p_worker AND job='slepa' FOR UPDATE;
 IF v_status IS NULL OR v_status<>'transport' OR v_vehicle IS NULL OR v_earn IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid tow employment/impound';END IF;
 SET v_reward=LEAST(p_pay,GREATEST(0,p_cap-v_earn));
 UPDATE ub_job_work SET earnings=earnings+v_reward WHERE citizenid=p_worker AND job='slepa';
 UPDATE ub_vehicle_impounds SET status='held' WHERE id=v_imp AND status='transport';
 UPDATE ub_police_tows SET status='completed',active_slot=NULL,worker_slot=NULL,closed_at=p_now,reward=v_reward WHERE id=p_id;
 COMMIT;
END//
DROP PROCEDURE ub_org_ops_configure//
CREATE PROCEDURE ub_org_ops_configure(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_role INT,IN p_feature VARCHAR(16),IN p_value INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_authority VARCHAR(50);DECLARE v_enabled INT;DECLARE v_kind VARCHAR(20);DECLARE v_valid INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision,authority_cid,enabled,kind INTO v_rev,v_authority,v_enabled,v_kind FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_role IS NULL OR p_role NOT IN(1,2,3,4) OR p_value IS NULL OR p_value NOT BETWEEN 0 AND 1023 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale ops config';END IF;
 IF (p_role=1 AND v_authority IS NOT NULL) OR (p_role=3 AND (v_authority IS NULL OR v_authority<>p_actor)) OR (p_role=4 AND (v_enabled<>1 OR NOT EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=p_org AND citizenid=p_actor AND rank_no=10 AND leader_slot=1))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Ops config not authorized';END IF;
 IF p_feature IS NULL OR p_feature NOT IN('color','duty','radio','shared','gps','panic','notice','history','identify','documents','search','detain','transport','arrest','fine','sentence','record','warrant','dispatch','traffic','vehicle_search','radar','impound') OR (p_feature='color' AND p_value>7) OR (p_feature IN('gps','panic','identify','documents','search','detain','transport','arrest','fine','sentence','record','warrant','dispatch','traffic','vehicle_search','radar','impound') AND v_kind<>'police') OR (p_feature='shared' AND v_kind NOT IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid feature';END IF;
 SELECT COALESCE(SUM(1 << (rank_no-1)),0) INTO v_valid FROM ub_org_ranks WHERE org_id=p_org;
 IF p_feature<>'color' AND (p_value & v_valid)<>p_value THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown rank';END IF;
 INSERT IGNORE INTO ub_org_ops(org_id) VALUES(p_org);
 UPDATE ub_org_ops SET chat_color=IF(p_feature='color',p_value,chat_color),duty_mask=IF(p_feature='duty',p_value,duty_mask),
 radio_mask=IF(p_feature='radio',p_value,radio_mask),shared_mask=IF(p_feature='shared',p_value,shared_mask),gps_mask=IF(p_feature='gps',p_value,gps_mask),
 panic_mask=IF(p_feature='panic',p_value,panic_mask),notice_mask=IF(p_feature='notice',p_value,notice_mask),history_mask=IF(p_feature='history',p_value,history_mask),identify_mask=IF(p_feature='identify',p_value,identify_mask),documents_mask=IF(p_feature='documents',p_value,documents_mask),search_mask=IF(p_feature='search',p_value,search_mask),detain_mask=IF(p_feature='detain',p_value,detain_mask),transport_mask=IF(p_feature='transport',p_value,transport_mask),arrest_mask=IF(p_feature='arrest',p_value,arrest_mask),fine_mask=IF(p_feature='fine',p_value,fine_mask),sentence_mask=IF(p_feature='sentence',p_value,sentence_mask),record_mask=IF(p_feature='record',p_value,record_mask),warrant_mask=IF(p_feature='warrant',p_value,warrant_mask),dispatch_mask=IF(p_feature='dispatch',p_value,dispatch_mask),traffic_mask=IF(p_feature='traffic',p_value,traffic_mask),vehicle_search_mask=IF(p_feature='vehicle_search',p_value,vehicle_search_mask),radar_mask=IF(p_feature='radar',p_value,radar_mask),impound_mask=IF(p_feature='impound',p_value,impound_mask) WHERE org_id=p_org;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'ops_config',CONCAT(p_feature,': ',p_value));
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_police/sql/ub_police_G6_6.sql ===
-- G6.6: persistent, organization-scoped criminal investigations and evidence register.
-- No inventory/cash mutation occurs in this migration or its procedures.
ALTER TABLE ub_org_ops ADD COLUMN investigate_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1020,
 ADD COLUMN case_manage_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1016,
 ADD COLUMN evidence_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1020,
 ADD CONSTRAINT ub_org_investigation_acl_rule CHECK(investigate_mask<=1023 AND case_manage_mask<=1023 AND evidence_mask<=1023);
CREATE TABLE ub_police_investigations (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,org_id INT UNSIGNED NOT NULL,
 title VARCHAR(90) NOT NULL,description VARCHAR(240) NOT NULL,offense_code VARCHAR(40) NOT NULL,
 offense_label VARCHAR(100) NOT NULL,priority TINYINT UNSIGNED NOT NULL,
 status ENUM('open','review','closed') NOT NULL DEFAULT 'open',
 created_by VARCHAR(50) NOT NULL,assigned_cid VARCHAR(50) NOT NULL,assigned_name VARCHAR(100) NOT NULL,
 created_at BIGINT UNSIGNED NOT NULL,updated_at BIGINT UNSIGNED NOT NULL,revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 outcome ENUM('resolved','insufficient','referred') NULL,closed_at BIGINT UNSIGNED NULL,closed_by VARCHAR(50) NULL,
 close_reason VARCHAR(240) NULL,
 INDEX ub_investigation_org(org_id,status,id),INDEX ub_investigation_assignee(assigned_cid,status,id),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_investigation_rule CHECK(priority BETWEEN 1 AND 3 AND updated_at>=created_at AND revision>=1
 AND ((status='closed' AND outcome IS NOT NULL AND closed_at IS NOT NULL AND closed_at>=created_at AND closed_by IS NOT NULL AND close_reason IS NOT NULL)
 OR (status IN('open','review') AND outcome IS NULL AND closed_at IS NULL AND closed_by IS NULL AND close_reason IS NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_police_investigation_events (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,investigation_id BIGINT UNSIGNED NOT NULL,revision BIGINT UNSIGNED NOT NULL,
 actor_cid VARCHAR(50) NOT NULL,action VARCHAR(24) NOT NULL,reference_id BIGINT UNSIGNED NULL,
 category VARCHAR(24) NULL,detail VARCHAR(240) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 UNIQUE KEY ub_investigation_event_once(investigation_id,revision),
 FOREIGN KEY(investigation_id) REFERENCES ub_police_investigations(id)
) ENGINE=InnoDB;
CREATE TABLE ub_police_investigation_notes (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,investigation_id BIGINT UNSIGNED NOT NULL,author_cid VARCHAR(50) NOT NULL,
 kind ENUM('observation','interview','scene','lead') NOT NULL,body VARCHAR(240) NOT NULL,
 x DOUBLE NULL,y DOUBLE NULL,z DOUBLE NULL,created_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_investigation_note_case(investigation_id,id),FOREIGN KEY(investigation_id) REFERENCES ub_police_investigations(id),
 CONSTRAINT ub_investigation_note_rule CHECK((kind='scene' AND x IS NOT NULL AND y IS NOT NULL AND z IS NOT NULL AND ABS(x)<10000 AND ABS(y)<10000 AND ABS(z)<3000)
 OR (kind<>'scene' AND x IS NULL AND y IS NULL AND z IS NULL))
) ENGINE=InnoDB;
CREATE TABLE ub_police_investigation_subjects (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,investigation_id BIGINT UNSIGNED NOT NULL,
 subject_cid VARCHAR(50) NOT NULL,subject_name VARCHAR(100) NOT NULL,check_id BIGINT UNSIGNED NOT NULL,
 role ENUM('suspect','witness','victim','interest') NOT NULL,
 reason VARCHAR(240) NOT NULL,added_by VARCHAR(50) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 active_slot TINYINT NULL DEFAULT 1,withdrawn_at BIGINT UNSIGNED NULL,withdrawn_by VARCHAR(50) NULL,withdraw_reason VARCHAR(240) NULL,
 UNIQUE KEY ub_inv_subject_role(investigation_id,subject_cid,role,active_slot),
 INDEX ub_inv_subject_lookup(subject_cid,active_slot,investigation_id),
 FOREIGN KEY(investigation_id) REFERENCES ub_police_investigations(id),FOREIGN KEY(check_id) REFERENCES ub_police_checks(id),
 CONSTRAINT ub_inv_subject_rule CHECK((active_slot IS NOT NULL AND active_slot=1 AND withdrawn_at IS NULL AND withdrawn_by IS NULL AND withdraw_reason IS NULL)
 OR (active_slot IS NULL AND withdrawn_at IS NOT NULL AND withdrawn_at>=created_at AND withdrawn_by IS NOT NULL AND withdraw_reason IS NOT NULL))
) ENGINE=InnoDB;
CREATE TABLE ub_police_investigation_links (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,investigation_id BIGINT UNSIGNED NOT NULL,
 source_kind ENUM('check','custody','sentence','warrant','dispatch','traffic','tow') NOT NULL,source_id BIGINT UNSIGNED NOT NULL,
 summary VARCHAR(240) NOT NULL,reason VARCHAR(240) NOT NULL,linked_by VARCHAR(50) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 UNIQUE KEY ub_inv_link_once(investigation_id,source_kind,source_id),
 FOREIGN KEY(investigation_id) REFERENCES ub_police_investigations(id)
) ENGINE=InnoDB;
CREATE TABLE ub_police_investigation_evidence (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,investigation_id BIGINT UNSIGNED NOT NULL,evidence_id BIGINT UNSIGNED NOT NULL,
 kind ENUM('item','cash') NOT NULL,item_name VARCHAR(80) NOT NULL,quantity BIGINT UNSIGNED NOT NULL,
 status ENUM('secured','archived','disposal_recorded') NOT NULL DEFAULT 'secured',
 registered_by VARCHAR(50) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,last_by VARCHAR(50) NOT NULL,
 updated_at BIGINT UNSIGNED NOT NULL,last_reason VARCHAR(240) NOT NULL,
 UNIQUE KEY ub_inv_evidence_once(evidence_id),INDEX ub_inv_evidence_case(investigation_id,id),
 FOREIGN KEY(investigation_id) REFERENCES ub_police_investigations(id),FOREIGN KEY(evidence_id) REFERENCES ub_police_evidence(id),
 CONSTRAINT ub_inv_evidence_rule CHECK(quantity>0 AND updated_at>=created_at AND (kind='item' OR (kind='cash' AND item_name='cash' AND status<>'disposal_recorded')))
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_org_investigation_acl_rank_cleanup AFTER DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 UPDATE ub_org_ops SET investigate_mask=investigate_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 case_manage_mask=case_manage_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 evidence_mask=evidence_mask & (1023 ^ (1 << (OLD.rank_no-1))) WHERE org_id=OLD.org_id;
END//
CREATE TRIGGER ub_investigation_created AFTER INSERT ON ub_police_investigations FOR EACH ROW
BEGIN
 INSERT INTO ub_police_investigation_events(investigation_id,revision,actor_cid,action,detail,created_at)
 VALUES(NEW.id,NEW.revision,NEW.created_by,'create',NEW.title,NEW.created_at);
END//
-- All case writes serialize on the case revision. No stale menu can mutate it.
CREATE PROCEDURE ub_inv_write(IN p_case BIGINT UNSIGNED,IN p_rev BIGINT UNSIGNED,IN p_org INT UNSIGNED,IN p_actor VARCHAR(50),
 IN p_action VARCHAR(24),IN p_ref BIGINT UNSIGNED,IN p_kind VARCHAR(24),IN p_note VARCHAR(240),IN p_name VARCHAR(100),IN p_target VARCHAR(50),
 IN p_x DOUBLE,IN p_y DOUBLE,IN p_z DOUBLE,IN p_now BIGINT UNSIGNED,IN p_check_age INT)
BEGIN
 DECLARE v_org INT UNSIGNED DEFAULT NULL;DECLARE v_rev BIGINT UNSIGNED DEFAULT NULL;DECLARE v_status VARCHAR(12);DECLARE v_assignee VARCHAR(50);
 DECLARE v_i INT DEFAULT 0;DECLARE v_m INT DEFAULT 0;DECLARE v_e INT DEFAULT 0;DECLARE v_write INT DEFAULT 0;
 DECLARE v_summary VARCHAR(240) DEFAULT NULL;DECLARE v_ref BIGINT UNSIGNED DEFAULT NULL;DECLARE v_count INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT org_id,revision,status,assigned_cid INTO v_org,v_rev,v_status,v_assignee FROM ub_police_investigations WHERE id=p_case FOR UPDATE;
 IF v_org IS NULL OR v_org<>p_org OR v_rev<>p_rev OR p_actor IS NULL OR p_note IS NULL OR CHAR_LENGTH(TRIM(p_note))<5 OR p_now IS NULL OR p_action IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale investigation';END IF;
 SELECT (COALESCE(h.investigate_mask,1020) & (1 << (m.rank_no-1)))<>0,
 (COALESCE(h.case_manage_mask,1016) & (1 << (m.rank_no-1)))<>0,
 (COALESCE(h.evidence_mask,1020) & (1 << (m.rank_no-1)))<>0
 INTO v_i,v_m,v_e FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no
 JOIN ub_organizations o ON o.id=m.org_id JOIN ub_org_duty_shifts d ON d.org_id=m.org_id AND d.citizenid=m.citizenid AND d.active_slot=1
 LEFT JOIN ub_org_ops h ON h.org_id=o.id
 WHERE o.id=p_org AND o.enabled=1 AND o.kind='police' AND m.citizenid=p_actor AND d.last_seen_at>=GREATEST(0,p_now-25);
 SET v_write=(v_m=1 OR (v_i=1 AND v_assignee=p_actor));
 IF v_write<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Investigation not assigned or authorized';END IF;
 IF p_action IN('note','subject','withdraw_subject','link','evidence_attach','submit') AND v_status<>'open' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Investigation must be open';END IF;
 SET v_ref=NULLIF(p_ref,0);
 IF p_action='note' THEN
  IF p_kind NOT IN('observation','interview','scene','lead') OR (SELECT COUNT(*) FROM ub_police_investigation_notes WHERE investigation_id=p_case)>=200 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid note or limit';END IF;
  INSERT INTO ub_police_investigation_notes(investigation_id,author_cid,kind,body,x,y,z,created_at)
  VALUES(p_case,p_actor,p_kind,p_note,IF(p_kind='scene',p_x,NULL),IF(p_kind='scene',p_y,NULL),IF(p_kind='scene',p_z,NULL),p_now);
  SET v_ref=LAST_INSERT_ID();
 ELSEIF p_action='subject' THEN
  IF p_kind NOT IN('suspect','witness','victim','interest') OR p_name IS NULL OR CHAR_LENGTH(TRIM(p_name))<2 OR p_check_age IS NULL OR p_check_age NOT BETWEEN 60 AND 604800 OR (SELECT COUNT(*) FROM ub_police_investigation_subjects WHERE investigation_id=p_case)>=100 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid subject';END IF;
  INSERT INTO ub_police_investigation_subjects(investigation_id,subject_cid,subject_name,check_id,role,reason,added_by,created_at)
  SELECT p_case,c.subject_cid,p_name,c.id,p_kind,p_note,p_actor,p_now FROM ub_police_checks c
  WHERE c.id=p_ref AND c.org_id=p_org AND c.status='completed' AND c.action IN('identify','documents') AND c.result_summary LIKE 'identity_verified=true;%' AND c.finished_at BETWEEN GREATEST(0,p_now-p_check_age) AND p_now;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Verified identity required';END IF;
  SET v_ref=LAST_INSERT_ID();
 ELSEIF p_action='withdraw_subject' THEN
  UPDATE ub_police_investigation_subjects SET active_slot=NULL,withdrawn_at=GREATEST(created_at,p_now),withdrawn_by=p_actor,withdraw_reason=p_note WHERE id=p_ref AND investigation_id=p_case AND active_slot=1;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid subject correction';END IF;
 ELSEIF p_action='link' THEN
  IF (SELECT COUNT(*) FROM ub_police_investigation_links WHERE investigation_id=p_case)>=200 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Link limit';END IF;
  IF p_kind='check' THEN
   SELECT LEFT(CONCAT(action,' | ',reason,' | ',COALESCE(result_summary,'')),240) INTO v_summary FROM ub_police_checks WHERE id=p_ref AND org_id=p_org AND status='completed';
  ELSEIF p_kind='custody' THEN
   SELECT LEFT(CONCAT('Potvrđeno hapšenje | ',arrest_reason),240) INTO v_summary FROM ub_police_custody WHERE id=p_ref AND org_id=p_org AND arrest_state='completed';
  ELSEIF p_kind='sentence' THEN
   SELECT LEFT(CONCAT(offense_label,' | $',fine_amount,' | ',reason),240) INTO v_summary FROM ub_police_cases WHERE id=p_ref AND org_id=p_org;
  ELSEIF p_kind='warrant' THEN
   SELECT LEFT(CONCAT('Prioritet ',severity,' | ',status,' | ',reason),240) INTO v_summary FROM ub_police_warrants WHERE id=p_ref AND org_id=p_org;
  ELSEIF p_kind='dispatch' THEN
   SELECT LEFT(CONCAT(message,' | ',COALESCE(close_reason,'')),240) INTO v_summary FROM ub_police_dispatch WHERE id=p_ref AND assigned_org=p_org AND status='resolved';
  ELSEIF p_kind='traffic' THEN
   SELECT LEFT(CONCAT(action,' | ',plate,' | ',summary),240) INTO v_summary FROM ub_police_traffic_log WHERE id=p_ref AND org_id=p_org;
  ELSEIF p_kind='tow' THEN
   SELECT LEFT(CONCAT('Predato u depo | ',plate,' | ',reason),240) INTO v_summary FROM ub_police_tows WHERE id=p_ref AND org_id=p_org AND status='completed';
  END IF;
  IF v_summary IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Source unavailable or wrong organization';END IF;
  INSERT INTO ub_police_investigation_links(investigation_id,source_kind,source_id,summary,reason,linked_by,created_at)
  VALUES(p_case,p_kind,p_ref,v_summary,p_note,p_actor,p_now);
 ELSEIF p_action='evidence_attach' THEN
  IF v_e<>1 OR (SELECT COUNT(*) FROM ub_police_investigation_evidence WHERE investigation_id=p_case)>=200 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Evidence access or limit';END IF;
  INSERT INTO ub_police_investigation_evidence(investigation_id,evidence_id,kind,item_name,quantity,registered_by,created_at,last_by,updated_at,last_reason)
  SELECT p_case,e.id,e.kind,e.item_name,e.quantity,p_actor,p_now,p_actor,p_now,p_note
  FROM ub_police_evidence e JOIN ub_police_custody c ON c.id=e.custody_id
  WHERE e.id=p_ref AND e.status='completed' AND c.arrest_state='completed' AND c.org_id=p_org;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Evidence not confirmed';END IF;
 ELSEIF p_action='evidence_state' THEN
  IF v_e<>1 OR v_status='closed' OR p_kind NOT IN('secured','archived','disposal_recorded') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Evidence action denied';END IF;
  UPDATE ub_police_investigation_evidence SET status=p_kind,last_by=p_actor,updated_at=GREATEST(updated_at,p_now),last_reason=p_note
  WHERE evidence_id=p_ref AND investigation_id=p_case AND ((status='secured' AND p_kind='archived')
   OR (status='archived' AND p_kind='secured' AND v_status='open')
   OR (status='archived' AND p_kind='disposal_recorded' AND kind='item' AND v_m=1));
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid evidence transition';END IF;
 ELSEIF p_action='assign' THEN
  IF v_m<>1 OR v_status='closed' OR p_target IS NULL OR p_target=v_assignee OR p_name IS NULL OR CHAR_LENGTH(TRIM(p_name))<2 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Assignment denied';END IF;
  SELECT COUNT(*) INTO v_count FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no
  JOIN ub_org_duty_shifts d ON d.org_id=m.org_id AND d.citizenid=m.citizenid AND d.active_slot=1
  LEFT JOIN ub_org_ops h ON h.org_id=m.org_id
  WHERE m.org_id=p_org AND m.citizenid=p_target AND d.last_seen_at>=GREATEST(0,p_now-25) AND (COALESCE(h.investigate_mask,1020) & (1 << (m.rank_no-1)))<>0;
  IF v_count<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Assignee unavailable';END IF;
  UPDATE ub_police_investigations SET assigned_cid=p_target,assigned_name=p_name WHERE id=p_case;
 ELSEIF p_action='submit' THEN
  IF NOT EXISTS(SELECT 1 FROM ub_police_investigation_notes WHERE investigation_id=p_case) AND NOT EXISTS(SELECT 1 FROM ub_police_investigation_links WHERE investigation_id=p_case)
   AND NOT EXISTS(SELECT 1 FROM ub_police_investigation_evidence WHERE investigation_id=p_case) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Add investigation material before review';END IF;
  UPDATE ub_police_investigations SET status='review' WHERE id=p_case;
 ELSEIF p_action='close' THEN
  IF v_m<>1 OR v_status<>'review' OR p_kind NOT IN('resolved','insufficient','referred') OR EXISTS(SELECT 1 FROM ub_police_investigation_evidence WHERE investigation_id=p_case AND status='secured') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Review or evidence archive required';END IF;
  UPDATE ub_police_investigations SET status='closed',outcome=p_kind,closed_at=GREATEST(created_at,p_now),closed_by=p_actor,close_reason=p_note WHERE id=p_case;
 ELSEIF p_action='reopen' THEN
  IF v_m<>1 OR v_status NOT IN('review','closed') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Reopen denied';END IF;
  UPDATE ub_police_investigations SET status='open',outcome=NULL,closed_at=NULL,closed_by=NULL,close_reason=NULL WHERE id=p_case;
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown investigation action';
 END IF;
 UPDATE ub_police_investigations SET updated_at=GREATEST(updated_at,p_now),revision=revision+1 WHERE id=p_case AND revision=p_rev;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stale investigation';END IF;
 INSERT INTO ub_police_investigation_events(investigation_id,revision,actor_cid,action,reference_id,category,detail,created_at)
 VALUES(p_case,p_rev+1,p_actor,p_action,v_ref,NULLIF(p_kind,''),IF(p_action='assign',LEFT(CONCAT(p_name,' | ',p_note),240),p_note),p_now);
 COMMIT;
END//
DROP PROCEDURE ub_org_ops_configure//
CREATE PROCEDURE ub_org_ops_configure(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_role INT,IN p_feature VARCHAR(16),IN p_value INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_authority VARCHAR(50);DECLARE v_enabled INT;DECLARE v_kind VARCHAR(20);DECLARE v_valid INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision,authority_cid,enabled,kind INTO v_rev,v_authority,v_enabled,v_kind FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_role IS NULL OR p_role NOT IN(1,2,3,4) OR p_value IS NULL OR p_value NOT BETWEEN 0 AND 1023 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale ops config';END IF;
 IF (p_role=1 AND v_authority IS NOT NULL) OR (p_role=3 AND (v_authority IS NULL OR v_authority<>p_actor)) OR (p_role=4 AND (v_enabled<>1 OR NOT EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=p_org AND citizenid=p_actor AND rank_no=10 AND leader_slot=1))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Ops config not authorized';END IF;
 IF p_feature IS NULL OR p_feature NOT IN('color','duty','radio','shared','gps','panic','notice','history','identify','documents','search','detain','transport','arrest','fine','sentence','record','warrant','dispatch','traffic','vehicle_search','radar','impound','investigate','case_manage','evidence') OR (p_feature='color' AND p_value>7) OR (p_feature IN('gps','panic','identify','documents','search','detain','transport','arrest','fine','sentence','record','warrant','dispatch','traffic','vehicle_search','radar','impound','investigate','case_manage','evidence') AND v_kind<>'police') OR (p_feature='shared' AND v_kind NOT IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid feature';END IF;
 SELECT COALESCE(SUM(1 << (rank_no-1)),0) INTO v_valid FROM ub_org_ranks WHERE org_id=p_org;
 IF p_feature<>'color' AND (p_value & v_valid)<>p_value THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown rank';END IF;
 INSERT IGNORE INTO ub_org_ops(org_id) VALUES(p_org);
 UPDATE ub_org_ops SET chat_color=IF(p_feature='color',p_value,chat_color),duty_mask=IF(p_feature='duty',p_value,duty_mask),
 radio_mask=IF(p_feature='radio',p_value,radio_mask),shared_mask=IF(p_feature='shared',p_value,shared_mask),gps_mask=IF(p_feature='gps',p_value,gps_mask),
 panic_mask=IF(p_feature='panic',p_value,panic_mask),notice_mask=IF(p_feature='notice',p_value,notice_mask),history_mask=IF(p_feature='history',p_value,history_mask),identify_mask=IF(p_feature='identify',p_value,identify_mask),documents_mask=IF(p_feature='documents',p_value,documents_mask),search_mask=IF(p_feature='search',p_value,search_mask),detain_mask=IF(p_feature='detain',p_value,detain_mask),transport_mask=IF(p_feature='transport',p_value,transport_mask),arrest_mask=IF(p_feature='arrest',p_value,arrest_mask),fine_mask=IF(p_feature='fine',p_value,fine_mask),sentence_mask=IF(p_feature='sentence',p_value,sentence_mask),record_mask=IF(p_feature='record',p_value,record_mask),warrant_mask=IF(p_feature='warrant',p_value,warrant_mask),dispatch_mask=IF(p_feature='dispatch',p_value,dispatch_mask),traffic_mask=IF(p_feature='traffic',p_value,traffic_mask),vehicle_search_mask=IF(p_feature='vehicle_search',p_value,vehicle_search_mask),radar_mask=IF(p_feature='radar',p_value,radar_mask),impound_mask=IF(p_feature='impound',p_value,impound_mask),investigate_mask=IF(p_feature='investigate',p_value,investigate_mask),case_manage_mask=IF(p_feature='case_manage',p_value,case_manage_mask),evidence_mask=IF(p_feature='evidence',p_value,evidence_mask) WHERE org_id=p_org;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'ops_config',CONCAT(p_feature,': ',p_value));
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_core/sql/ub_organization_crime_G7.sql ===
-- G7: persist territory ownership and RP transfers between existing criminal organization ledgers.
-- SQL is authoritative; no physical weapons/items, cash issuance, or passive income.
CREATE TABLE ub_crime_zone_mutex (
 id TINYINT UNSIGNED PRIMARY KEY,
 CONSTRAINT ub_crime_zone_mutex_rule CHECK(id=1)
) ENGINE=InnoDB;
INSERT INTO ub_crime_zone_mutex(id) VALUES(1);
CREATE TABLE ub_crime_zones (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 label VARCHAR(80) NOT NULL,
 x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,radius SMALLINT UNSIGNED NOT NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 0,owner_org INT UNSIGNED NULL,
 captured_at BIGINT UNSIGNED NOT NULL DEFAULT 0,revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 FOREIGN KEY(owner_org) REFERENCES ub_organizations(id),
 CONSTRAINT ub_crime_zone_rule CHECK(enabled IN(0,1) AND radius BETWEEN 25 AND 100 AND ABS(x)<10000 AND ABS(y)<10000 AND ABS(z)<3000 AND revision>=1)
) ENGINE=InnoDB;
CREATE TABLE ub_crime_zone_history (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,zone_id INT UNSIGNED NOT NULL,revision BIGINT UNSIGNED NOT NULL,
 actor VARCHAR(50) NOT NULL,action ENUM('create','map','configure','neutralize','capture') NOT NULL,
 previous_org INT UNSIGNED NULL,new_org INT UNSIGNED NULL,
 reason VARCHAR(160) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 UNIQUE KEY ub_crime_zone_revision(zone_id,revision),FOREIGN KEY(zone_id) REFERENCES ub_crime_zones(id)
) ENGINE=InnoDB;
CREATE TABLE ub_crime_wash (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,request_key VARCHAR(100) NOT NULL UNIQUE,
 org_id INT UNSIGNED NOT NULL,citizenid VARCHAR(50) NOT NULL,hour_id BIGINT UNSIGNED NOT NULL,
 amount INT UNSIGNED NOT NULL,fee INT UNSIGNED NOT NULL,net INT UNSIGNED NOT NULL,
 created_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_crime_wash_hour(org_id,hour_id),FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_crime_wash_rule CHECK(amount BETWEEN 100 AND 5000 AND fee=CEIL(amount*30/100) AND net=amount-fee)
) ENGINE=InnoDB;
DELIMITER //
-- Explicit admin neutralization keeps disabled/converted organizations from silently owning territory.
CREATE TRIGGER ub_crime_org_kind_guard BEFORE UPDATE ON ub_organizations FOR EACH ROW
BEGIN
 IF NEW.kind<>OLD.kind AND NEW.kind NOT IN('gang','mafia','mc') AND EXISTS(SELECT 1 FROM ub_crime_zones WHERE owner_org=OLD.id) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Neutralize territories before changing organization type';
 END IF;
END//
CREATE PROCEDURE ub_crime_zone_admin(IN p_actor VARCHAR(50),IN p_zone INT UNSIGNED,IN p_rev BIGINT UNSIGNED,
 IN p_action VARCHAR(16),IN p_label VARCHAR(80),IN p_x DOUBLE,IN p_y DOUBLE,IN p_z DOUBLE,IN p_radius INT,IN p_enabled INT,IN p_reason VARCHAR(160))
BEGIN
 DECLARE v_lock INT;DECLARE v_rev BIGINT DEFAULT NULL;DECLARE v_owner INT UNSIGNED DEFAULT NULL;
 DECLARE v_x DOUBLE;DECLARE v_y DOUBLE;DECLARE v_z DOUBLE;DECLARE v_radius INT;DECLARE v_enabled INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT id INTO v_lock FROM ub_crime_zone_mutex WHERE id=1 FOR UPDATE;
 IF v_lock IS NULL OR p_actor IS NULL OR p_reason IS NULL OR CHAR_LENGTH(TRIM(p_reason))<5 OR p_action IS NULL OR p_action NOT IN('create','map','configure','neutralize') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid territory admin request';END IF;
 IF p_action='create' THEN
  IF p_zone<>0 OR p_rev<>0 OR (SELECT COUNT(*) FROM ub_crime_zones)>=40 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Zone limit';END IF;
  SET v_x=p_x;SET v_y=p_y;SET v_z=p_z;SET v_radius=p_radius;
 ELSE
  SELECT revision,owner_org,x,y,z,radius,enabled INTO v_rev,v_owner,v_x,v_y,v_z,v_radius,v_enabled FROM ub_crime_zones WHERE id=p_zone FOR UPDATE;
  IF v_rev IS NULL OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stale zone';END IF;
  IF p_action='map' THEN
   IF v_enabled<>0 OR v_owner IS NOT NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Disable and neutralize before mapping';END IF;
   SET v_x=p_x;SET v_y=p_y;SET v_z=p_z;SET v_radius=p_radius;
  ELSEIF p_action='configure' THEN
   IF p_enabled IS NULL OR p_enabled NOT IN(0,1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid enabled flag';END IF;
  ELSEIF v_owner IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Already neutral';END IF;
 END IF;
 IF p_action IN('create','map') THEN
  IF v_x IS NULL OR v_y IS NULL OR v_z IS NULL OR v_radius IS NULL OR v_radius NOT BETWEEN 25 AND 100 OR ABS(v_x)>=10000 OR ABS(v_y)>=10000 OR ABS(v_z)>=3000 OR EXISTS(SELECT 1 FROM ub_crime_zones WHERE id<>p_zone AND POW(x-v_x,2)+POW(y-v_y,2)<POW(radius+v_radius+10,2)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or overlapping territory';END IF;
 END IF;
 IF p_action IN('create','configure') AND (p_label IS NULL OR CHAR_LENGTH(TRIM(p_label))<3) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid label';END IF;
 IF p_action='create' THEN
  INSERT INTO ub_crime_zones(label,x,y,z,radius) VALUES(p_label,v_x,v_y,v_z,v_radius);
  SET p_zone=LAST_INSERT_ID();SET v_rev=0;
 ELSEIF p_action='map' THEN UPDATE ub_crime_zones SET x=v_x,y=v_y,z=v_z,radius=v_radius,revision=revision+1 WHERE id=p_zone;
 ELSEIF p_action='configure' THEN UPDATE ub_crime_zones SET label=p_label,enabled=p_enabled,revision=revision+1 WHERE id=p_zone;
 ELSE UPDATE ub_crime_zones SET owner_org=NULL,captured_at=0,revision=revision+1 WHERE id=p_zone;
 END IF;
 INSERT INTO ub_crime_zone_history(zone_id,revision,actor,action,previous_org,new_org,reason,created_at)
 VALUES(p_zone,v_rev+1,p_actor,p_action,v_owner,IF(p_action='neutralize',NULL,v_owner),p_reason,UNIX_TIMESTAMP());
 COMMIT;
END//
CREATE PROCEDURE ub_crime_zone_capture(IN p_zone INT UNSIGNED,IN p_rev BIGINT UNSIGNED,IN p_org INT UNSIGNED,IN p_actor VARCHAR(50),IN p_cooldown INT,IN p_rank INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL;DECLARE v_owner INT UNSIGNED;DECLARE v_at BIGINT;DECLARE v_enabled INT;DECLARE v_now BIGINT;DECLARE v_org INT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SET v_now=UNIX_TIMESTAMP();
 SELECT revision,owner_org,captured_at,enabled INTO v_rev,v_owner,v_at,v_enabled FROM ub_crime_zones WHERE id=p_zone FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR v_enabled<>1 OR p_org IS NULL OR (v_owner <=> p_org) OR p_cooldown IS NULL OR p_cooldown NOT BETWEEN 60 AND 86400 OR p_rank IS NULL OR p_rank NOT BETWEEN 1 AND 10 OR v_at+p_cooldown>v_now THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Capture unavailable or stale';END IF;
 SELECT id INTO v_org FROM ub_organizations WHERE id=p_org AND enabled=1 AND kind IN('gang','mafia','mc') FOR UPDATE;
 IF v_org IS NULL OR NOT EXISTS(SELECT 1 FROM ub_org_members m JOIN ub_org_duty_shifts d ON d.org_id=m.org_id AND d.citizenid=m.citizenid AND d.active_slot=1 LEFT JOIN ub_org_ops h ON h.org_id=m.org_id WHERE m.org_id=p_org AND m.citizenid=p_actor AND m.rank_no>=p_rank AND (COALESCE(h.duty_mask,1023) & (1 << (m.rank_no-1)))<>0 AND d.last_seen_at>=GREATEST(0,v_now-25)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Capture requires active eligible member';END IF;
 UPDATE ub_crime_zones SET owner_org=p_org,captured_at=v_now,revision=revision+1 WHERE id=p_zone;
 INSERT INTO ub_crime_zone_history(zone_id,revision,actor,action,previous_org,new_org,reason,created_at) VALUES(p_zone,p_rev+1,p_actor,'capture',v_owner,p_org,'Završen serverski izazov',v_now);
 COMMIT;
END//
CREATE PROCEDURE ub_crime_wash_funds(IN p_ref VARCHAR(100),IN p_org INT UNSIGNED,IN p_rev BIGINT UNSIGNED,IN p_actor VARCHAR(50),IN p_amount INT,IN p_hourly INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL;DECLARE v_kind VARCHAR(16);DECLARE v_enabled INT;DECLARE v_legal BIGINT;DECLARE v_illegal BIGINT;
 DECLARE v_now BIGINT;DECLARE v_hour BIGINT;DECLARE v_fee INT;DECLARE v_net INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SET v_now=UNIX_TIMESTAMP();SET v_hour=FLOOR(v_now/3600);
 SELECT revision,kind,enabled,balance,illegal_balance INTO v_rev,v_kind,v_enabled,v_legal,v_illegal FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR v_kind<>'gang' OR v_enabled<>1 OR p_ref IS NULL OR p_amount IS NULL OR p_amount NOT BETWEEN 100 AND 5000 OR p_hourly IS NULL OR p_hourly NOT BETWEEN 100 AND 5000 OR v_illegal<p_amount THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Wash unavailable';END IF;
 IF NOT EXISTS(SELECT 1 FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no JOIN ub_players_meta l ON l.citizenid=m.citizenid JOIN ub_org_duty_shifts d ON d.org_id=m.org_id AND d.citizenid=m.citizenid AND d.active_slot=1 LEFT JOIN ub_org_ops h ON h.org_id=m.org_id WHERE m.org_id=p_org AND m.citizenid=p_actor AND (COALESCE(h.duty_mask,1023) & (1 << (m.rank_no-1)))<>0 AND (r.permissions & 16)<>0 AND l.level>=8 AND d.last_seen_at>=GREATEST(0,v_now-25)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Gang member level 8 and finance permission required';END IF;
 IF EXISTS(SELECT 1 FROM ub_org_finance WHERE org_id=p_org AND status IN('pending','review')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Resolve pending organization finance first';END IF;
 IF COALESCE((SELECT SUM(amount) FROM ub_crime_wash WHERE org_id=p_org AND hour_id=v_hour),0)+p_amount>p_hourly THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Hourly limit';END IF;
 SET v_fee=CEIL(p_amount*30/100);SET v_net=p_amount-v_fee;
 IF v_legal+v_net>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Legal treasury capacity';END IF;
 INSERT INTO ub_crime_wash(request_key,org_id,citizenid,hour_id,amount,fee,net,created_at) VALUES(p_ref,p_org,p_actor,v_hour,p_amount,v_fee,v_net,v_now);
 UPDATE ub_organizations SET balance=balance+v_net,illegal_balance=illegal_balance-p_amount,revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'rp_wash',CONCAT('RP transfer #',LAST_INSERT_ID(),' / $',p_amount,' / fee $',v_fee));
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_core/sql/ub_territory_income_G7_0_1.sql ===
-- G7.0.1: scheduled RP territory income, independent of personal payday.
ALTER TABLE ub_crime_zones ADD COLUMN income_epoch BIGINT UNSIGNED NOT NULL DEFAULT 1,
 ADD COLUMN next_income_at BIGINT UNSIGNED NULL,
 ADD INDEX ub_crime_income_due(enabled,next_income_at),
 ADD CONSTRAINT ub_crime_income_schedule_rule CHECK(income_epoch>=1 AND (next_income_at IS NULL OR (enabled=1 AND owner_org IS NOT NULL)));
-- Existing territories start a new earning period, without retroactive income.
UPDATE ub_crime_zones SET next_income_at=UNIX_TIMESTAMP()+3600 WHERE enabled=1 AND owner_org IS NOT NULL;
CREATE TABLE ub_crime_zone_income (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,zone_id INT UNSIGNED NOT NULL,
 org_id INT UNSIGNED NOT NULL,income_epoch BIGINT UNSIGNED NOT NULL,due_at BIGINT UNSIGNED NOT NULL,settled_at BIGINT UNSIGNED NOT NULL,
 zone_label VARCHAR(80) NOT NULL,rolled_amount INT UNSIGNED NOT NULL,amount INT UNSIGNED NOT NULL,
 status ENUM('paid','capacity','inactive') NOT NULL,
 UNIQUE KEY ub_crime_income_once(zone_id,income_epoch,due_at),
 INDEX ub_crime_income_org(org_id,id),
 FOREIGN KEY(zone_id) REFERENCES ub_crime_zones(id),FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_crime_income_receipt_rule CHECK(income_epoch>=1 AND settled_at>=due_at AND rolled_amount BETWEEN 200 AND 300
 AND ((status='paid' AND amount=rolled_amount) OR (status IN('capacity','inactive') AND amount=0)))
) ENGINE=InnoDB;
DELIMITER //
-- Owner changes, neutralization or enable/disable reset the earning period. Rename/map-only changes do not.
CREATE TRIGGER ub_crime_income_schedule BEFORE UPDATE ON ub_crime_zones FOR EACH ROW
BEGIN
 IF NOT (NEW.owner_org <=> OLD.owner_org) OR NEW.enabled<>OLD.enabled THEN
  SET NEW.income_epoch=OLD.income_epoch+1;
  SET NEW.next_income_at=IF(NEW.enabled=1 AND NEW.owner_org IS NOT NULL,UNIX_TIMESTAMP()+3600,NULL);
 END IF;
END//
CREATE PROCEDURE ub_crime_income_settle(IN p_zone INT UNSIGNED,IN p_epoch BIGINT UNSIGNED,IN p_due BIGINT UNSIGNED)
proc: BEGIN
 DECLARE v_owner INT UNSIGNED DEFAULT NULL;DECLARE v_epoch BIGINT UNSIGNED DEFAULT NULL;DECLARE v_due BIGINT UNSIGNED;DECLARE v_enabled INT;
 DECLARE v_label VARCHAR(80);DECLARE v_kind VARCHAR(16);DECLARE v_org_enabled INT;DECLARE v_balance BIGINT;DECLARE v_reserved BIGINT;
 DECLARE v_now BIGINT;DECLARE v_rolled INT;DECLARE v_paid INT DEFAULT 0;DECLARE v_status VARCHAR(16);DECLARE v_receipt BIGINT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT owner_org,income_epoch,next_income_at,enabled,label INTO v_owner,v_epoch,v_due,v_enabled,v_label
 FROM ub_crime_zones WHERE id=p_zone FOR UPDATE;
 SET v_now=UNIX_TIMESTAMP();
 -- No replay, no early payout, no obsolete owner's income and no backfill.
 IF v_epoch IS NULL OR p_epoch IS NULL OR p_due IS NULL OR v_epoch<>p_epoch OR v_enabled<>1 OR v_owner IS NULL OR v_due IS NULL OR v_due<>p_due OR v_due>v_now THEN
  ROLLBACK; LEAVE proc;
 END IF;
 SELECT kind,enabled,illegal_balance INTO v_kind,v_org_enabled,v_balance FROM ub_organizations WHERE id=v_owner FOR UPDATE;
 SET v_rolled=200+FLOOR(RAND()*101);
 IF v_org_enabled IS NULL OR v_org_enabled<>1 OR v_kind NOT IN('gang','mafia','mc') THEN
  SET v_status='inactive';
 ELSE
  SELECT COALESCE(SUM(amount),0) INTO v_reserved FROM ub_org_finance WHERE org_id=v_owner AND bucket='illegal' AND kind='deposit' AND status IN('pending','review');
  IF v_balance+v_reserved+v_rolled>1000000 THEN SET v_status='capacity';
  ELSE SET v_status='paid';SET v_paid=v_rolled;END IF;
 END IF;
 INSERT INTO ub_crime_zone_income(zone_id,org_id,income_epoch,due_at,settled_at,zone_label,rolled_amount,amount,status)
 VALUES(p_zone,v_owner,v_epoch,v_due,v_now,v_label,v_rolled,v_paid,v_status);
 SET v_receipt=LAST_INSERT_ID();
 IF v_paid>0 THEN
  UPDATE ub_organizations SET illegal_balance=illegal_balance+v_paid,revision=revision+1 WHERE id=v_owner;
  INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(v_owner,'SYSTEM','territory_income',CONCAT('Territory #',p_zone,' / income #',v_receipt,' / $',v_paid));
 END IF;
 -- One payment maximum after downtime. Next hour starts at settlement time.
 UPDATE ub_crime_zones SET next_income_at=v_now+3600 WHERE id=p_zone;
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_core/sql/ub_illegal_specializations_G7_1.sql ===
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

-- === resources/ub_jobs/sql/ub_illegal_jobs_G8.sql ===
-- G8: persistent mapped NPC contract sites and durable payout claims.
CREATE TABLE ub_illegal_sites (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,role ENUM('dzeparos','provalnik','obijac_auta','diler_droge','haker') NOT NULL,
 label VARCHAR(80) NOT NULL,x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,w DOUBLE NOT NULL,
 drop_x DOUBLE NULL,drop_y DOUBLE NULL,drop_z DOUBLE NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 0,revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 CONSTRAINT ub_illegal_site_rule CHECK(enabled IN(0,1) AND revision>=1 AND ABS(x)<10000 AND ABS(y)<10000 AND ABS(z)<3000 AND
 ((drop_x IS NULL AND drop_y IS NULL AND drop_z IS NULL) OR (role='obijac_auta' AND drop_x IS NOT NULL AND drop_y IS NOT NULL AND drop_z IS NOT NULL AND ABS(drop_x)<10000 AND ABS(drop_y)<10000 AND ABS(drop_z)<3000)) AND
 (role<>'obijac_auta' OR enabled=0 OR drop_x IS NOT NULL))
) ENGINE=InnoDB;
CREATE TABLE ub_illegal_job_receipts (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,task_key VARCHAR(100) NOT NULL UNIQUE,
 citizenid VARCHAR(50) NOT NULL,role ENUM('dzeparos','provalnik','obijac_auta','diler_droge','haker') NOT NULL,
 site_id INT UNSIGNED NOT NULL,site_label VARCHAR(80) NOT NULL,payday_key BIGINT NOT NULL,
 amount INT UNSIGNED NOT NULL,item_state ENUM('none','required','removing','removed') NOT NULL DEFAULT 'none',
 item_name VARCHAR(80) NULL,item_slot INT UNSIGNED NULL,item_metadata LONGTEXT NULL,
 status ENUM('pending','crediting','completed','review') NOT NULL DEFAULT 'pending',
 restituted INT UNSIGNED NOT NULL DEFAULT 0,created_at BIGINT UNSIGNED NOT NULL,completed_at BIGINT UNSIGNED NULL,
 INDEX ub_illegal_receipt_period(citizenid,role,payday_key),INDEX ub_illegal_receipt_status(citizenid,status),
 FOREIGN KEY(site_id) REFERENCES ub_illegal_sites(id),
 CONSTRAINT ub_illegal_receipt_rule CHECK(amount BETWEEN 1 AND 2000 AND restituted<=amount AND
 ((role='diler_droge' AND item_state<>'none' AND item_name IS NOT NULL AND item_slot IS NOT NULL AND item_metadata IS NOT NULL)
 OR (role<>'diler_droge' AND item_state='none' AND item_name IS NULL AND item_slot IS NULL AND item_metadata IS NULL))
 AND ((status='completed' AND completed_at IS NOT NULL) OR (status<>'completed' AND completed_at IS NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_illegal_restitution_batches (
 custody_id BIGINT UNSIGNED PRIMARY KEY,subject_cid VARCHAR(50) NOT NULL,seized INT UNSIGNED NOT NULL,allocated INT UNSIGNED NOT NULL DEFAULT 0,
 created_at BIGINT UNSIGNED NOT NULL,
 FOREIGN KEY(custody_id) REFERENCES ub_police_custody(id),
 CONSTRAINT ub_illegal_restitution_batch_rule CHECK(allocated<=seized)
) ENGINE=InnoDB;
CREATE TABLE ub_illegal_restitution_lines (
 custody_id BIGINT UNSIGNED NOT NULL,receipt_id BIGINT UNSIGNED NOT NULL,amount INT UNSIGNED NOT NULL,
 PRIMARY KEY(custody_id,receipt_id),FOREIGN KEY(custody_id) REFERENCES ub_illegal_restitution_batches(custody_id),FOREIGN KEY(receipt_id) REFERENCES ub_illegal_job_receipts(id),
 CONSTRAINT ub_illegal_restitution_line_rule CHECK(amount>0)
) ENGINE=InnoDB;
DELIMITER //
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
-- Virtual NPC restitution accounting only: allocates already-confiscated classified cash, never mints funds.
CREATE PROCEDURE ub_illegal_npc_restitution(IN p_custody BIGINT UNSIGNED)
proc: BEGIN
 DECLARE v_actor VARCHAR(50) DEFAULT NULL;DECLARE v_arrest BIGINT;DECLARE v_seized BIGINT DEFAULT NULL;DECLARE v_remaining BIGINT;DECLARE v_id BIGINT;DECLARE v_left INT;DECLARE v_n INT;DECLARE v_sum INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT c.subject_cid,c.arrested_at INTO v_actor,v_arrest FROM ub_police_custody c WHERE c.id=p_custody AND c.arrest_state='completed' FOR UPDATE;
 IF v_actor IS NULL OR EXISTS(SELECT 1 FROM ub_illegal_restitution_batches WHERE custody_id=p_custody) THEN ROLLBACK;LEAVE proc;END IF;
 SELECT quantity INTO v_seized FROM ub_police_evidence WHERE custody_id=p_custody AND evidence_key='cash' AND status='completed' AND kind='cash';
 IF v_seized IS NULL OR v_seized=0 OR v_seized>4294967295 THEN ROLLBACK;LEAVE proc;END IF;
 INSERT INTO ub_illegal_restitution_batches(custody_id,subject_cid,seized,created_at) VALUES(p_custody,v_actor,v_seized,UNIX_TIMESTAMP());
 SET v_remaining=v_seized;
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

-- === resources/ub_jobs/sql/ub_pickpocket_G8_0_1.sql ===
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

-- === resources/ub_core/sql/ub_org_ransom_G8_1.sql ===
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

-- === resources/ub_core/sql/ub_org_raids_G8_2.sql ===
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

-- === resources/ub_core/sql/ub_bank_heists_G8_3.sql ===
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

-- === resources/ub_jobs/sql/ub_illegal_supply_G8_4.sql ===
-- G8.4 fictional inventory packet supply. No recipes or real-world contraband details.
CREATE TABLE ub_illegal_supply_sites (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,label VARCHAR(80) NOT NULL,
 x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,w DOUBLE NOT NULL,
 item_name VARCHAR(80) NOT NULL,unit_price INT UNSIGNED NOT NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 0,revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 CONSTRAINT ub_supply_rp_site_rule CHECK(enabled IN(0,1) AND revision>=1 AND unit_price BETWEEN 1 AND 99 AND item_name IN('weed_bag','weed_pooch','coke_bag','cocaine_bag','coke_pooch','meth_bag','meth_pooch','heroin_bag'))
) ENGINE=InnoDB;
CREATE TABLE ub_illegal_supply_receipts (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,request_key VARCHAR(100) NOT NULL UNIQUE,
 citizenid VARCHAR(50) NOT NULL,org_id INT UNSIGNED NOT NULL,site_id INT UNSIGNED NOT NULL,
 payday_key BIGINT NOT NULL,item_name VARCHAR(80) NOT NULL,quantity INT UNSIGNED NOT NULL,unit_price INT UNSIGNED NOT NULL,amount INT UNSIGNED NOT NULL,
 status ENUM('reserved','debiting','debited','granting','completed','rejected','review') NOT NULL DEFAULT 'reserved',
 created_at BIGINT UNSIGNED NOT NULL,completed_at BIGINT UNSIGNED NULL,
 INDEX ub_supply_rp_period(citizenid,payday_key),INDEX ub_supply_rp_pending(citizenid,status),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),FOREIGN KEY(site_id) REFERENCES ub_illegal_supply_sites(id),
 CONSTRAINT ub_supply_rp_receipt_rule CHECK(quantity BETWEEN 1 AND 5 AND unit_price BETWEEN 1 AND 99 AND amount=quantity*unit_price AND ((completed_at IS NOT NULL AND status='completed') OR (completed_at IS NULL AND status<>'completed')))
) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE ub_illegal_supply_prepare(IN p_key VARCHAR(100),IN p_actor VARCHAR(50),IN p_org INT UNSIGNED,IN p_site INT UNSIGNED,IN p_revision BIGINT UNSIGNED,IN p_qty INT UNSIGNED)
BEGIN
 DECLARE lvl INT DEFAULT NULL;DECLARE r VARCHAR(24) DEFAULT NULL;DECLARE p INT DEFAULT NULL;DECLARE item VARCHAR(80);DECLARE pr BIGINT;DECLARE used INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT level INTO lvl FROM ub_players_meta WHERE citizenid=p_actor FOR UPDATE;
 SELECT role INTO r FROM ub_illegal_specializations WHERE citizenid=p_actor FOR UPDATE;
 SELECT unit_price,item_name INTO p,item FROM ub_illegal_supply_sites WHERE id=p_site AND enabled=1 AND revision=p_revision FOR UPDATE;
 IF p_key IS NULL OR p_qty IS NULL OR p_qty NOT BETWEEN 1 AND 5 OR lvl IS NULL OR lvl<6 OR r IS NULL OR r<>'diler_droge' OR p IS NULL
 OR NOT EXISTS(SELECT 1 FROM ub_org_members m JOIN ub_organizations o ON o.id=m.org_id WHERE m.citizenid=p_actor AND o.id=p_org AND o.kind='gang' AND o.enabled=1)
 OR NOT EXISTS(SELECT 1 FROM ub_illegal_supply_sites s JOIN ub_crime_zones z ON z.enabled=1 AND z.owner_org=p_org AND POW(s.x-z.x,2)+POW(s.y-z.y,2)<=POW(z.radius,2) AND ABS(s.z-z.z)<=12 WHERE s.id=p_site)
 OR EXISTS(SELECT 1 FROM ub_payday_runs WHERE citizenid=p_actor AND status='pending')
 OR EXISTS(SELECT 1 FROM ub_illegal_supply_receipts WHERE citizenid=p_actor AND status IN('reserved','debiting','debited','granting','review')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Supply eligibility or unresolved receipt';END IF;
 SELECT COALESCE(MAX(hour_id),-1) INTO pr FROM ub_payday_runs WHERE citizenid=p_actor AND status='completed';
 SELECT COALESCE(SUM(quantity),0) INTO used FROM ub_illegal_supply_receipts WHERE citizenid=p_actor AND payday_key=pr AND status<>'rejected';
 IF used+p_qty>15 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Supply payday limit';END IF;
 INSERT INTO ub_illegal_supply_receipts(request_key,citizenid,org_id,site_id,payday_key,item_name,quantity,unit_price,amount,created_at)
 VALUES(p_key,p_actor,p_org,p_site,pr,item,p_qty,p*p_qty,UNIX_TIMESTAMP());
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_core/sql/ub_bank_heist_types_G8_5_1.sql ===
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

-- === resources/ub_jobs/sql/ub_armored_transport_G9.sql ===
-- G9: fictional in-game cargo; DB chooses cargo and settlement, never client.
CREATE TABLE ub_armored_routes (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,label VARCHAR(80) NOT NULL,
 x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,
 cash_chance TINYINT UNSIGNED NOT NULL DEFAULT 35,
 min_value INT UNSIGNED NOT NULL DEFAULT 3000,max_value INT UNSIGNED NOT NULL DEFAULT 6000,
 cooldown INT UNSIGNED NOT NULL DEFAULT 300,enabled TINYINT UNSIGNED NOT NULL DEFAULT 0,
 revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 CONSTRAINT ub_armored_route_rule CHECK(cash_chance<=100 AND min_value BETWEEN 1000 AND 15000 AND max_value BETWEEN min_value AND 15000 AND cooldown BETWEEN 60 AND 3600 AND enabled IN(0,1) AND revision>=1)
) ENGINE=InnoDB;
-- Prior generic destinations kept as inactive draft candidates, not verified GTA parking points.
INSERT INTO ub_armored_routes(label,x,y,z) VALUES
 ('Nacrt: gradsko odredište 1',-1212,-330,37.7),('Nacrt: gradsko odredište 2',149,-1040,29.3),
 ('Nacrt: ruralno odredište 1',-2962,482,15.3),('Nacrt: ruralno odredište 2',1175,2706,38.1);
CREATE TABLE ub_armored_shipments (
 request_key VARCHAR(36) PRIMARY KEY,route_id INT UNSIGNED NOT NULL,route_revision BIGINT UNSIGNED NOT NULL,
 driver_cid VARCHAR(50) NOT NULL,cargo ENUM('cash','gold','jewelry') NOT NULL,value_amount INT UNSIGNED NOT NULL,
 status ENUM('in_transit','delivered','robbed','cancelled') NOT NULL DEFAULT 'in_transit',
 crew_size TINYINT UNSIGNED NOT NULL,pay_rate INT UNSIGNED NOT NULL,driver_pay INT UNSIGNED NOT NULL DEFAULT 0,robber_org INT UNSIGNED NULL,robber_cid VARCHAR(50) NULL,
 created_at BIGINT UNSIGNED NOT NULL,finished_at BIGINT UNSIGNED NULL,
 active_driver VARCHAR(50) AS (IF(status='in_transit',driver_cid,NULL)) PERSISTENT,
 active_route INT UNSIGNED AS (IF(status='in_transit',route_id,NULL)) PERSISTENT,
 UNIQUE KEY ub_armored_driver_active(active_driver),UNIQUE KEY ub_armored_route_active(active_route),
 INDEX ub_armored_route_history(route_id,created_at),INDEX ub_armored_driver_history(driver_cid,created_at),
 INDEX ub_armored_robber_history(robber_org,finished_at),
 FOREIGN KEY(route_id) REFERENCES ub_armored_routes(id),FOREIGN KEY(robber_org) REFERENCES ub_organizations(id),
 CONSTRAINT ub_armored_shipment_rule CHECK(value_amount BETWEEN 1000 AND 15000 AND crew_size BETWEEN 1 AND 3 AND pay_rate=CASE crew_size WHEN 1 THEN 525 WHEN 2 THEN 438 ELSE 350 END AND driver_pay<=pay_rate AND
 ((status='in_transit' AND finished_at IS NULL AND driver_pay=0 AND robber_org IS NULL AND robber_cid IS NULL)
 OR (status='delivered' AND finished_at IS NOT NULL AND robber_org IS NULL AND robber_cid IS NULL)
 OR (status='robbed' AND cargo='cash' AND finished_at IS NOT NULL AND driver_pay=0 AND robber_org IS NOT NULL AND robber_cid IS NOT NULL)
 OR (status='cancelled' AND finished_at IS NOT NULL AND driver_pay=0 AND robber_org IS NULL AND robber_cid IS NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_armored_crew (
 request_key VARCHAR(36) NOT NULL,citizenid VARCHAR(50) NOT NULL,seat_no TINYINT UNSIGNED NOT NULL,
 active_slot TINYINT NULL DEFAULT 1,qualified TINYINT UNSIGNED NOT NULL DEFAULT 0,pay_amount INT UNSIGNED NOT NULL DEFAULT 0,
 PRIMARY KEY(request_key,citizenid),UNIQUE KEY ub_armored_crew_seat(request_key,seat_no),
 UNIQUE KEY ub_armored_crew_active(citizenid,active_slot),
 FOREIGN KEY(request_key) REFERENCES ub_armored_shipments(request_key),
 CONSTRAINT ub_armored_crew_rule CHECK(seat_no BETWEEN 1 AND 3 AND (active_slot IS NULL OR active_slot=1) AND qualified IN(0,1) AND pay_amount<=525 AND (qualified=1 OR pay_amount=0))
) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE ub_armored_start(IN p_key VARCHAR(36),IN p_driver VARCHAR(50),IN p_route INT UNSIGNED,IN p_revision BIGINT UNSIGNED,IN p_two VARCHAR(50),IN p_three VARCHAR(50))
BEGIN
 DECLARE rev BIGINT DEFAULT NULL;DECLARE en INT;DECLARE rate INT;DECLARE lo INT;DECLARE hi INT;DECLARE cd INT;
 DECLARE j VARCHAR(40) DEFAULT NULL;DECLARE crew_n INT;DECLARE j2 VARCHAR(40) DEFAULT NULL;DECLARE j3 VARCHAR(40) DEFAULT NULL;DECLARE wage INT;DECLARE n INT;DECLARE kind VARCHAR(8);DECLARE now_s BIGINT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_key IS NULL OR CHAR_LENGTH(p_key)<>36 OR p_driver IS NULL OR p_route IS NULL OR p_revision IS NULL OR p_two IS NULL OR p_three IS NULL OR p_driver='' OR p_two=p_driver OR p_three=p_driver OR (p_three<>'' AND (p_two='' OR p_three=p_two)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid shipment';END IF;
 SELECT revision,enabled,cash_chance,min_value,max_value,cooldown INTO rev,en,rate,lo,hi,cd FROM ub_armored_routes WHERE id=p_route FOR UPDATE;
 SELECT job INTO j FROM ub_job_work WHERE citizenid=p_driver FOR UPDATE;
 SET now_s=UNIX_TIMESTAMP();
 SET crew_n=1+IF(p_two='',0,1)+IF(p_three='',0,1);
 SET wage=CASE crew_n WHEN 1 THEN 525 WHEN 2 THEN 438 ELSE 350 END;
 IF p_two<>'' THEN SELECT job INTO j2 FROM ub_job_work WHERE citizenid=p_two FOR UPDATE;END IF;
 IF p_three<>'' THEN SELECT job INTO j3 FROM ub_job_work WHERE citizenid=p_three FOR UPDATE;END IF;
 IF rev IS NULL OR rev<>p_revision OR en<>1 OR j IS NULL OR j<>'bankar_transport'
 OR (p_two<>'' AND (j2 IS NULL OR j2<>'bankar_transport')) OR (p_three<>'' AND (j3 IS NULL OR j3<>'bankar_transport'))
 OR EXISTS(SELECT 1 FROM ub_armored_crew c JOIN ub_armored_shipments s ON s.request_key=c.request_key WHERE c.citizenid IN(p_driver,p_two,p_three) AND (c.active_slot=1 OR s.created_at+60>now_s))
 OR EXISTS(SELECT 1 FROM ub_armored_shipments WHERE (route_id=p_route AND (status='in_transit' OR created_at+cd>now_s)) OR (driver_cid=p_driver AND (status='in_transit' OR created_at+60>now_s)))
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Shipment unavailable';END IF;
 SET kind=IF(FLOOR(RAND()*100)<rate,'cash',IF(RAND()<0.5,'gold','jewelry'));
 SET n=lo+FLOOR(RAND()*(hi-lo+1));
 INSERT INTO ub_armored_shipments(request_key,route_id,route_revision,driver_cid,cargo,value_amount,created_at,crew_size,pay_rate) VALUES(p_key,p_route,p_revision,p_driver,kind,n,now_s,crew_n,wage);
 INSERT INTO ub_armored_crew(request_key,citizenid,seat_no) VALUES(p_key,p_driver,1);
 IF p_two<>'' THEN INSERT INTO ub_armored_crew(request_key,citizenid,seat_no) VALUES(p_key,p_two,2);END IF;
 IF p_three<>'' THEN INSERT INTO ub_armored_crew(request_key,citizenid,seat_no) VALUES(p_key,p_three,3);END IF;
 COMMIT;
END//
CREATE PROCEDURE ub_armored_deliver(IN p_key VARCHAR(36),IN p_driver VARCHAR(50),IN p_two VARCHAR(50),IN p_three VARCHAR(50))
BEGIN
 DECLARE st VARCHAR(12) DEFAULT NULL;DECLARE driver VARCHAR(50);DECLARE born BIGINT;DECLARE j VARCHAR(40) DEFAULT NULL;DECLARE wage INT;DECLARE n INT;DECLARE j2 VARCHAR(40) DEFAULT NULL;DECLARE j3 VARCHAR(40) DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_driver IS NULL OR p_key IS NULL OR p_two IS NULL OR p_three IS NULL OR p_driver='' OR p_two=p_driver OR p_three=p_driver OR (p_three<>'' AND p_three=p_two) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid crew';END IF;
 SELECT status,driver_cid,created_at,pay_rate INTO st,driver,born,wage FROM ub_armored_shipments WHERE request_key=p_key FOR UPDATE;
 SELECT job INTO j FROM ub_job_work WHERE citizenid=p_driver FOR UPDATE;
 IF p_two<>'' THEN SELECT job INTO j2 FROM ub_job_work WHERE citizenid=p_two FOR UPDATE;END IF;
 IF p_three<>'' THEN SELECT job INTO j3 FROM ub_job_work WHERE citizenid=p_three FOR UPDATE;END IF;
 IF st IS NULL OR st<>'in_transit' OR driver<>p_driver OR j IS NULL OR j<>'bankar_transport' OR born+1200<UNIX_TIMESTAMP()
 OR NOT EXISTS(SELECT 1 FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_driver AND seat_no=1 AND active_slot=1)
 OR (p_two<>'' AND NOT EXISTS(SELECT 1 FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_two AND seat_no=2 AND active_slot=1))
 OR (p_three<>'' AND NOT EXISTS(SELECT 1 FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_three AND seat_no=3 AND active_slot=1))
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Delivery unavailable';END IF;
 -- Lock/update each eligible crew member's job row; snapshot amounts first, then credit once.
 UPDATE ub_armored_crew c JOIN ub_job_work w ON w.citizenid=c.citizenid
 SET c.qualified=1,c.pay_amount=LEAST(wage,GREATEST(0,1900-w.earnings))
 WHERE c.request_key=p_key AND c.active_slot=1 AND c.citizenid IN(p_driver,p_two,p_three) AND w.job='bankar_transport';
 UPDATE ub_job_work w JOIN ub_armored_crew c ON c.citizenid=w.citizenid
 SET w.earnings=w.earnings+c.pay_amount WHERE c.request_key=p_key AND c.qualified=1 AND c.active_slot=1 AND w.job='bankar_transport';
 SELECT pay_amount INTO n FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_driver;
 UPDATE ub_armored_crew SET active_slot=NULL WHERE request_key=p_key;
 UPDATE ub_armored_shipments SET status='delivered',driver_pay=n,finished_at=UNIX_TIMESTAMP() WHERE request_key=p_key;
 COMMIT;
END//
CREATE PROCEDURE ub_armored_rob(IN p_key VARCHAR(36),IN p_org INT UNSIGNED,IN p_actor VARCHAR(50))
BEGIN
 DECLARE st VARCHAR(12) DEFAULT NULL;DECLARE driver VARCHAR(50);DECLARE cargo_kind VARCHAR(8);DECLARE n INT;DECLARE born BIGINT;
 DECLARE j VARCHAR(40) DEFAULT NULL;DECLARE k VARCHAR(16) DEFAULT NULL;DECLARE en INT;DECLARE bal BIGINT;DECLARE treasury BIGINT DEFAULT NULL;DECLARE now_s BIGINT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_key IS NULL OR p_org IS NULL OR p_actor IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid robbery';END IF;
 SELECT status,driver_cid,cargo,value_amount,created_at INTO st,driver,cargo_kind,n,born FROM ub_armored_shipments WHERE request_key=p_key FOR UPDATE;
 SELECT job INTO j FROM ub_job_work WHERE citizenid=driver FOR UPDATE;
 SELECT kind,enabled,illegal_balance INTO k,en,bal FROM ub_organizations WHERE id=p_org FOR UPDATE;
 SELECT balance INTO treasury FROM ub_state_budget WHERE id=1 FOR UPDATE;
 SET now_s=UNIX_TIMESTAMP();
 IF st IS NULL OR st<>'in_transit' OR cargo_kind<>'cash' OR driver=p_actor OR born+1200<now_s OR j IS NULL OR j<>'bankar_transport' OR k IS NULL OR k NOT IN('gang','mafia','mc') OR en<>1
 OR NOT EXISTS(SELECT 1 FROM ub_org_members m JOIN ub_org_duty_shifts d ON d.org_id=m.org_id AND d.citizenid=m.citizenid AND d.active_slot=1 JOIN ub_players_meta p ON p.citizenid=m.citizenid WHERE m.org_id=p_org AND m.citizenid=p_actor AND p.level>=5 AND d.last_seen_at>=GREATEST(0,now_s-25))
 OR EXISTS(SELECT 1 FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_actor)
 OR EXISTS(SELECT 1 FROM ub_armored_crew c JOIN ub_org_members m ON m.citizenid=c.citizenid WHERE c.request_key=p_key AND m.org_id=p_org)
 OR EXISTS(SELECT 1 FROM ub_armored_shipments WHERE robber_org=p_org AND finished_at>now_s-3600)
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Robbery unavailable';END IF;
 IF treasury IS NULL OR treasury<n+50000 OR bal+n+(SELECT COALESCE(SUM(amount),0) FROM ub_org_finance WHERE org_id=p_org AND bucket='illegal' AND kind='deposit' AND status IN('pending','review'))>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Insufficient protected funds';END IF;
 UPDATE ub_state_budget SET balance=balance-n WHERE id=1;
 UPDATE ub_organizations SET illegal_balance=illegal_balance+n WHERE id=p_org;
 UPDATE ub_armored_crew SET active_slot=NULL WHERE request_key=p_key;
 UPDATE ub_armored_shipments SET status='robbed',robber_org=p_org,robber_cid=p_actor,finished_at=now_s WHERE request_key=p_key;
 INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(CONCAT('ub_jobs:armored:',p_key),'armored_robbery',-n,0,'ub_jobs');
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'armored_robbery',CONCAT('$',n,' / ',p_key));
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_jobs/sql/ub_civil_work_H.sql ===
-- H: persistent mapped civil tasks, idempotent settlement and separately tracked rare bonus.
ALTER TABLE ub_job_work ADD COLUMN bonus_earnings INT UNSIGNED NOT NULL DEFAULT 0;
CREATE TABLE ub_civil_routes (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,job VARCHAR(40) NOT NULL,label VARCHAR(80) NOT NULL,
 ax DOUBLE NOT NULL,ay DOUBLE NOT NULL,az DOUBLE NOT NULL,aw DOUBLE NOT NULL DEFAULT 0,
 bx DOUBLE NULL,by DOUBLE NULL,bz DOUBLE NULL,bw DOUBLE NULL,
 cx DOUBLE NULL,cy DOUBLE NULL,cz DOUBLE NULL,cw DOUBLE NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 0,revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 INDEX ub_civil_route_job(job,enabled),
 CONSTRAINT ub_civil_route_rule CHECK(enabled IN(0,1) AND revision>=1 AND (enabled=0 OR (bx IS NOT NULL AND by IS NOT NULL AND bz IS NOT NULL AND bw IS NOT NULL AND cx IS NOT NULL AND cy IS NOT NULL AND cz IS NOT NULL AND cw IS NOT NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_civil_work_receipts (
 request_key VARCHAR(36) PRIMARY KEY,citizenid VARCHAR(50) NOT NULL,job VARCHAR(40) NOT NULL,route_id INT UNSIGNED NOT NULL,route_revision BIGINT UNSIGNED NOT NULL,
 units TINYINT UNSIGNED NOT NULL,normal_pay INT UNSIGNED NOT NULL,bonus_pay INT UNSIGNED NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_civil_work_cid(citizenid,created_at), FOREIGN KEY(route_id) REFERENCES ub_civil_routes(id),
 CONSTRAINT ub_civil_receipt_rule CHECK(units BETWEEN 1 AND 7 AND normal_pay<=450 AND bonus_pay<=300 AND (job='ribar' OR units=1) AND (bonus_pay=0 OR (normal_pay>0 AND ((job='ribar' AND bonus_pay BETWEEN 150 AND 200) OR (job='lovac' AND bonus_pay BETWEEN 250 AND 300)))))
) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE ub_civil_work_finish(IN p_key VARCHAR(36),IN p_cid VARCHAR(50),IN p_job VARCHAR(40),IN p_route INT UNSIGNED,IN p_revision BIGINT UNSIGNED,IN p_units INT,IN p_bonus INT)
BEGIN
 DECLARE current_job VARCHAR(40) DEFAULT NULL;DECLARE route_job VARCHAR(40) DEFAULT NULL;DECLARE rev BIGINT DEFAULT NULL;DECLARE enabled_route INT;
 DECLARE earned INT;DECLARE wage INT;DECLARE cap INT;DECLARE paid INT;DECLARE bonus INT;DECLARE freight INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_key IS NULL OR CHAR_LENGTH(p_key)<>36 OR p_cid IS NULL OR p_job IS NULL OR p_route IS NULL OR p_revision IS NULL OR p_units IS NULL OR p_units NOT BETWEEN 1 AND 7 OR p_bonus IS NULL OR p_bonus<0
 OR (p_job<>'ribar' AND p_units<>1) OR (p_bonus<>0 AND NOT ((p_job='ribar' AND p_bonus BETWEEN 150 AND 200) OR (p_job='lovac' AND p_bonus BETWEEN 250 AND 300)))
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid civil task';END IF;
 SELECT job,revision,enabled INTO route_job,rev,enabled_route FROM ub_civil_routes WHERE id=p_route FOR UPDATE;
 SELECT job,earnings INTO current_job,earned FROM ub_job_work WHERE citizenid=p_cid FOR UPDATE;
 IF route_job IS NULL OR route_job<>p_job OR rev<>p_revision OR enabled_route<>1 OR current_job IS NULL OR current_job<>p_job THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid task state';END IF;
 CASE p_job
 WHEN 'cistac' THEN SET wage=40;SET cap=400;
 WHEN 'farmer' THEN SET wage=45;SET cap=450;SET freight=1;
 WHEN 'smecar' THEN SET wage=100;SET cap=500;
 WHEN 'skladistar' THEN SET wage=60;SET cap=600;SET freight=1;
 WHEN 'dostavljac' THEN SET wage=100;SET cap=700;
 WHEN 'gradjevinac' THEN SET wage=75;SET cap=750;
 WHEN 'rudar' THEN SET wage=160;SET cap=800;SET freight=1;
 WHEN 'ribar' THEN SET wage=40*p_units;SET cap=1000;
 WHEN 'postar' THEN SET wage=50;SET cap=1000;
 WHEN 'grobar' THEN SET wage=210;SET cap=1050;
 WHEN 'taxi' THEN SET wage=120;SET cap=1200;
 WHEN 'bus' THEN SET wage=240;SET cap=1200;
 WHEN 'lovac' THEN SET wage=100;SET cap=1500;
 WHEN 'slepa' THEN SET wage=220;SET cap=1100;
 WHEN 'hitna' THEN SET wage=200;SET cap=1600;
 WHEN 'vatrogasac' THEN SET wage=290;SET cap=1450;
 WHEN 'zastitar' THEN SET wage=200;SET cap=1600;
 WHEN 'pilot' THEN SET wage=450;SET cap=2000;
 WHEN 'deejay' THEN SET wage=390;SET cap=1950;
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unsupported civil task';
 END CASE;
 SET paid=LEAST(wage,GREATEST(0,cap-earned));SET bonus=IF(paid>0,p_bonus,0);
 INSERT INTO ub_civil_work_receipts(request_key,citizenid,job,route_id,route_revision,units,normal_pay,bonus_pay,created_at)
 VALUES(p_key,p_cid,p_job,p_route,p_revision,p_units,paid,bonus,UNIX_TIMESTAMP());
 UPDATE ub_job_work SET earnings=earnings+paid,bonus_earnings=bonus_earnings+bonus,freight_units=freight_units+IF(paid>0,freight,0) WHERE citizenid=p_cid;
 COMMIT;
END//
DELIMITER ;

-- Existing approximate coordinates: deliberately disabled until verified in game.
INSERT INTO ub_civil_routes(job,label,ax,ay,az,aw,bx,by,bz,bw,cx,cy,cz,cw) VALUES
 ('cistac','Nacrt 1',195,-934,30.7,0,215.4,-810.2,30.7,0,-50.5,-1100,26.5,0),
 ('cistac','Nacrt 2',215.4,-810.2,30.7,0,-50.5,-1100,26.5,0,120,-1040,29.3,0),
 ('farmer','Nacrt 1',2040,4960,41,0,2075,4990,41.1,0,2016.8,4987.4,42.1,0),
 ('farmer','Nacrt 2',2075,4990,41.1,0,1990,5020,42,0,2016.8,4987.4,42.1,0),
 ('smecar','Nacrt 1',-200,-1450,31,0,-100,-1380,30,0,-322.2,-1545.8,31,0),
 ('smecar','Nacrt 2',-100,-1380,30,0,-30,-1500,30,0,-322.2,-1545.8,31,0),
 ('skladistar','Nacrt 1',1220,-3230,6,0,1190,-3200,6,0,1250,-3270,6,0),
 ('skladistar','Nacrt 2',1190,-3200,6,0,1250,-3270,6,0,1196.8,-3253.4,7.1,0),
 ('dostavljac','Nacrt 1',1180,-3120,6,0,215.4,-810.2,30.7,0,-60,-1000,29,0),
 ('dostavljac','Nacrt 2',1180,-3120,6,0,-60,-1000,29,0,1210,-3090,6,0),
 ('gradjevinac','Nacrt 1',-142.4,-1072.8,21.7,0,-160,-1070,25,0,-130,-1050,25,0),
 ('gradjevinac','Nacrt 2',-142.4,-1072.8,21.7,0,-130,-1050,25,0,-175,-1030,26,0),
 ('rudar','Nacrt 1',2930,2760,45,0,2953.8,2788.4,41.5,0,2953.8,2788.4,41.5,0),
 ('rudar','Nacrt 2',2975,2800,45,0,2953.8,2788.4,41.5,0,2953.8,2788.4,41.5,0),
 ('ribar','Nacrt 1',-1850,-1240,1.0,0,-1832.4,-1215.8,1.5,0,-1832.4,-1215.8,1.5,0),
 ('ribar','Nacrt 2',-1830,-1260,1.0,0,-1832.4,-1215.8,1.5,0,-1832.4,-1215.8,1.5,0),
 ('postar','Nacrt 1',78.8,111.9,81.2,0,-60,150,82,0,130,60,77,0),
 ('postar','Nacrt 2',78.8,111.9,81.2,0,130,60,77,0,250,-20,73,0),
 ('grobar','Nacrt 1',-1762.4,-262.8,48.1,0,-1730,-290,50,0,-1700,-270,50,0),
 ('grobar','Nacrt 2',-1762.4,-262.8,48.1,0,-1700,-270,50,0,-1760,-300,48,0),
 ('taxi','Nacrt 1',215.4,-810.2,30.7,0,-1037,-2737,13.8,0,-60,-1000,29,0),
 ('taxi','Nacrt 2',-1037,-2737,13.8,0,-60,-1000,29,0,1150,-450,66.8,0),
 ('bus','Nacrt 1',215.4,-810.2,30.7,0,-520.4,-220.8,36.8,0,300,-590,43,0),
 ('bus','Nacrt 2',-520.4,-220.8,36.8,0,300,-590,43,0,-250,-980,29.5,0),
 ('lovac','Nacrt 1',-700,5900,20,0,-679.2,5834.4,17.3,0,-679.2,5834.4,17.3,0),
 ('lovac','Nacrt 2',-600,5700,30,0,-679.2,5834.4,17.3,0,-679.2,5834.4,17.3,0),
 ('hitna','Nacrt 1',215.4,-810.2,30.7,0,307.8,-595.4,43.3,0,307.8,-595.4,43.3,0),
 ('hitna','Nacrt 2',-60,-1000,29,0,307.8,-595.4,43.3,0,307.8,-595.4,43.3,0),
 ('vatrogasac','Nacrt 1',1000,-1500,31,0,1193.4,-1474.2,34.8,0,1193.4,-1474.2,34.8,0),
 ('vatrogasac','Nacrt 2',850,-1700,30,0,1193.4,-1474.2,34.8,0,1193.4,-1474.2,34.8,0),
 ('zastitar','Nacrt 1',-1037,-2737,13.8,0,-75,-818,30,0,425,-979,30,0),
 ('zastitar','Nacrt 2',-75,-818,30,0,425,-979,30,0,235,216,106,0),
 ('pilot','Nacrt 1',-968.2,-2982.4,13.9,0,1750,3250,41,0,2140,4800,41,0),
 ('pilot','Nacrt 2',-968.2,-2982.4,13.9,0,2140,4800,41,0,-2300,3250,33,0),
 ('deejay','Nacrt 1',128.4,-1283.2,29.3,0,132,-1280,29.3,0,126,-1288,29.3,0),
 ('deejay','Nacrt 2',128.4,-1283.2,29.3,0,126,-1288,29.3,0,128.4,-1283.2,29.3,0),
 ('slepa','Nacrt 1',-539.5,-886.7,25.1,0,408.2,-1625.4,29.3,0,408.2,-1625.4,29.3,0),
 ('slepa','Nacrt 2',285.6,-1269.5,29.2,0,408.2,-1625.4,29.3,0,408.2,-1625.4,29.3,0);

-- === resources/ub_police/sql/ub_police_I.sql ===
-- I: judicial review, appointed staff, bail escrow, probation and prison service.
ALTER TABLE ub_police_cases ADD COLUMN court_state ENUM('police','pending','upheld','reduced','dismissed','conditional') NOT NULL DEFAULT 'police',
 ADD COLUMN jail_generation INT UNSIGNED NOT NULL DEFAULT 0,
 ADD COLUMN prison_work_credit INT UNSIGNED NOT NULL DEFAULT 0;
ALTER TABLE ub_police_cases DROP CONSTRAINT ub_police_case_rule;
ALTER TABLE ub_police_cases ADD CONSTRAINT ub_police_case_rule CHECK(officer_cid<>subject_cid AND officer_rank BETWEEN 1 AND 10 AND fine_amount<=100000 AND jail_total<=7200 AND jail_remaining<=jail_total
 AND ((fine_amount=0 AND fine_state='none' AND paid_at IS NULL) OR (fine_amount>0 AND fine_state IN('unpaid','debiting','debited','review') AND paid_at IS NULL) OR (fine_amount>0 AND fine_state='paid' AND paid_at IS NOT NULL AND paid_at>=created_at))
 AND ((points_state='none' AND license_category IS NULL AND points_code IS NULL) OR (points_state<>'none' AND license_category IS NOT NULL AND points_code IS NOT NULL AND kind='fine'))
 AND ((fine_review_at IS NULL AND fine_review_note IS NULL) OR (fine_review_at IS NOT NULL AND fine_review_note IS NOT NULL))
 AND ((kind='fine' AND check_id IS NOT NULL AND custody_id IS NULL AND jail_total=0 AND jail_remaining=0 AND jail_active IS NULL AND jail_ended_at IS NULL AND jail_end_reason IS NULL AND jail_exit_at IS NULL AND (fine_amount>0 OR (fine_amount=0 AND court_state IN('reduced','dismissed'))))
 OR (kind='criminal' AND custody_id IS NOT NULL AND check_id IS NULL AND jail_total>0 AND ((jail_active IS NOT NULL AND jail_active=1 AND jail_remaining>0 AND jail_ended_at IS NULL AND jail_end_reason IS NULL AND jail_exit_at IS NULL)
 OR (jail_active IS NULL AND jail_remaining=0 AND jail_ended_at IS NOT NULL AND jail_ended_at>=created_at AND jail_end_reason IS NOT NULL AND (jail_exit_at IS NULL OR jail_exit_at>=jail_ended_at))))));
CREATE TABLE ub_court_staff (
 citizenid VARCHAR(50) PRIMARY KEY,org_id INT UNSIGNED NOT NULL,role ENUM('judge','lawyer') NOT NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 1,appointed_by VARCHAR(50) NOT NULL,updated_at BIGINT UNSIGNED NOT NULL,
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_court_staff_rule CHECK(enabled IN(0,1))
) ENGINE=InnoDB;
CREATE TABLE ub_court_reviews (
 case_id BIGINT UNSIGNED PRIMARY KEY,subject_cid VARCHAR(50) NOT NULL,requested_by VARCHAR(50) NOT NULL,
 appeal_reason VARCHAR(240) NOT NULL,requested_at BIGINT UNSIGNED NOT NULL,
 judge_cid VARCHAR(50) NULL,lawyer_requested VARCHAR(50) NULL,lawyer_cid VARCHAR(50) NULL,
 status ENUM('open','hearing','final') NOT NULL DEFAULT 'open',revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 hearing_at BIGINT UNSIGNED NULL,attended_at BIGINT UNSIGNED NULL,missed_online INT UNSIGNED NOT NULL DEFAULT 0,
 decision ENUM('upheld','reduced','dismissed','conditional','defaulted','withdrawn') NULL,decision_reason VARCHAR(240) NULL,decided_at BIGINT UNSIGNED NULL,
 original_fine INT UNSIGNED NOT NULL,original_jail INT UNSIGNED NOT NULL,
 bond_amount INT UNSIGNED NOT NULL DEFAULT 0,
 bond_state ENUM('none','offered','debiting','debited','held','refundable','refunding','refunded','forfeited','review_debit','review_refund') NOT NULL DEFAULT 'none',
 bond_suspended INT UNSIGNED NOT NULL DEFAULT 0,bond_before BIGINT NULL,
 INDEX ub_court_subject(subject_cid,status),INDEX ub_court_queue(status,judge_cid),
 FOREIGN KEY(case_id) REFERENCES ub_police_cases(id),
 CONSTRAINT ub_court_review_rule CHECK(revision>=1 AND missed_online<=180 AND bond_suspended<=7200 AND bond_amount<=1500
 AND ((bond_state='none' AND bond_amount=0) OR (bond_state<>'none' AND bond_amount>=200))
 AND ((status='final' AND decision IS NOT NULL AND decision_reason IS NOT NULL AND decided_at IS NOT NULL) OR (status<>'final' AND decision IS NULL AND decision_reason IS NULL AND decided_at IS NULL))
 AND (attended_at IS NULL OR hearing_at IS NOT NULL))
) ENGINE=InnoDB;
CREATE TABLE ub_court_notes (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,case_id BIGINT UNSIGNED NOT NULL,author_cid VARCHAR(50) NOT NULL,
 role ENUM('subject','judge','lawyer','officer','admin') NOT NULL,body VARCHAR(240) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_court_notes_case(case_id,id),FOREIGN KEY(case_id) REFERENCES ub_court_reviews(case_id)
) ENGINE=InnoDB;
CREATE TABLE ub_court_probation (
 case_id BIGINT UNSIGNED PRIMARY KEY,subject_cid VARCHAR(50) NOT NULL,suspended_seconds INT UNSIGNED NOT NULL,
 start_hour BIGINT UNSIGNED NOT NULL,created_at BIGINT UNSIGNED NOT NULL,required_paydays TINYINT UNSIGNED NOT NULL DEFAULT 3,
 status ENUM('active','review','completed','revoked','waived') NOT NULL DEFAULT 'active',active_slot TINYINT NULL DEFAULT 1,
 updated_at BIGINT UNSIGNED NOT NULL,decision_actor VARCHAR(50) NULL,decision_note VARCHAR(240) NULL,
 UNIQUE KEY ub_court_probation_active(subject_cid,active_slot),
 FOREIGN KEY(case_id) REFERENCES ub_police_cases(id),
 CONSTRAINT ub_court_probation_rule CHECK(suspended_seconds BETWEEN 1 AND 7200 AND required_paydays=3 AND ((status IN('active','review') AND active_slot IS NOT NULL AND active_slot=1) OR (status IN('completed','revoked','waived') AND active_slot IS NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_prison_work_receipts (
 request_key VARCHAR(36) PRIMARY KEY,case_id BIGINT UNSIGNED NOT NULL,subject_cid VARCHAR(50) NOT NULL,
 work_kind VARCHAR(20) NOT NULL,reduction INT UNSIGNED NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 FOREIGN KEY(case_id) REFERENCES ub_police_cases(id),
 CONSTRAINT ub_prison_work_rule CHECK(reduction BETWEEN 1 AND 15)
) ENGINE=InnoDB;

DELIMITER //
-- Actor is a real subject or a currently appointed, on-duty justice judge. Head admin is not a judge by default.
CREATE PROCEDURE ub_court_open(IN p_case BIGINT UNSIGNED,IN p_actor VARCHAR(50),IN p_reason VARCHAR(240),IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_subject VARCHAR(50) DEFAULT NULL;DECLARE v_officer VARCHAR(50);DECLARE v_state VARCHAR(20);DECLARE v_fine_state VARCHAR(20);DECLARE v_fine INT;DECLARE v_jail INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT subject_cid,officer_cid,court_state,fine_state,fine_amount,jail_total INTO v_subject,v_officer,v_state,v_fine_state,v_fine,v_jail FROM ub_police_cases WHERE id=p_case FOR UPDATE;
 IF v_subject IS NULL OR v_state<>'police' OR v_fine_state NOT IN('none','unpaid') OR p_actor IS NULL OR p_reason IS NULL OR CHAR_LENGTH(p_reason)<5 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unavailable case';END IF;
 IF p_actor<>v_subject AND (p_actor=v_officer OR NOT EXISTS(SELECT 1 FROM ub_court_staff t JOIN ub_org_members m ON m.citizenid=t.citizenid AND m.org_id=t.org_id JOIN ub_organizations o ON o.id=t.org_id JOIN ub_org_duty_shifts s ON s.org_id=o.id AND s.citizenid=m.citizenid AND s.active_slot=1 WHERE t.citizenid=p_actor AND t.role='judge' AND t.enabled=1 AND o.kind='justice' AND o.enabled=1 AND s.last_seen_at>=p_now-120)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Not a party';END IF;
 INSERT INTO ub_court_reviews(case_id,subject_cid,requested_by,appeal_reason,requested_at,original_fine,original_jail) VALUES(p_case,v_subject,p_actor,p_reason,p_now,v_fine,v_jail);
 UPDATE ub_police_cases SET court_state='pending' WHERE id=p_case;
 COMMIT;
END//
-- Subject may withdraw an unpaid appeal if no deposit is in flight or held.
CREATE PROCEDURE ub_court_withdraw(IN p_case BIGINT UNSIGNED,IN p_actor VARCHAR(50),IN p_revision BIGINT UNSIGNED,IN p_reason VARCHAR(240),IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_state VARCHAR(20) DEFAULT NULL;DECLARE v_bond VARCHAR(20);DECLARE v_status VARCHAR(20);DECLARE v_rev BIGINT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT court_state INTO v_state FROM ub_police_cases WHERE id=p_case AND subject_cid=p_actor FOR UPDATE;
 SELECT status,bond_state,revision INTO v_status,v_bond,v_rev FROM ub_court_reviews WHERE case_id=p_case AND subject_cid=p_actor FOR UPDATE;
 IF v_state IS NULL OR v_state<>'pending' OR v_status='final' OR v_rev<>p_revision OR v_bond NOT IN('none','offered','refunded') OR p_reason IS NULL OR CHAR_LENGTH(p_reason)<5 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cannot withdraw';END IF;
 UPDATE ub_police_cases SET court_state='police' WHERE id=p_case;
 UPDATE ub_court_reviews SET status='final',decision='withdrawn',decision_reason=p_reason,decided_at=p_now,revision=revision+1,bond_amount=IF(v_bond='offered',0,bond_amount),bond_state=IF(v_bond='offered','none',bond_state) WHERE case_id=p_case;
 COMMIT;
END//
-- Bail debit is confirmed by the wallet journal first. Release and escrow status are one SQL commit.
CREATE PROCEDURE ub_court_bond_settle(IN p_case BIGINT UNSIGNED,IN p_cid VARCHAR(50),IN p_now BIGINT UNSIGNED)
proc: BEGIN
 DECLARE v_state VARCHAR(20) DEFAULT NULL;DECLARE v_bond VARCHAR(20);DECLARE v_active INT;DECLARE v_remaining INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT court_state,jail_active,jail_remaining INTO v_state,v_active,v_remaining FROM ub_police_cases WHERE id=p_case AND subject_cid=p_cid FOR UPDATE;
 SELECT bond_state INTO v_bond FROM ub_court_reviews WHERE case_id=p_case AND subject_cid=p_cid FOR UPDATE;
 IF v_bond IN('held','refundable','refunded','forfeited') THEN COMMIT;LEAVE proc;END IF;
 IF v_state IS NULL OR v_state<>'pending' OR v_bond IS NULL OR v_bond<>'debited' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No confirmed deposit';END IF;
 IF v_active=1 AND v_remaining>0 THEN
  UPDATE ub_police_cases SET jail_remaining=0,jail_active=NULL,jail_ended_at=GREATEST(created_at,p_now),jail_end_reason='court bail',jail_exit_at=NULL WHERE id=p_case;
  UPDATE ub_court_reviews SET bond_state='held',bond_suspended=v_remaining,revision=revision+1 WHERE case_id=p_case;
 ELSE
  UPDATE ub_court_reviews SET bond_state='refundable',revision=revision+1 WHERE case_id=p_case;
 END IF;
 COMMIT;
END//
CREATE PROCEDURE ub_court_decide(IN p_case BIGINT UNSIGNED,IN p_actor VARCHAR(50),IN p_revision BIGINT UNSIGNED,IN p_kind VARCHAR(20),IN p_percent INT,IN p_reason VARCHAR(240),IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_cid VARCHAR(50) DEFAULT NULL;DECLARE v_officer VARCHAR(50);DECLARE v_state VARCHAR(20);DECLARE v_fine_state VARCHAR(20);DECLARE v_points VARCHAR(10);DECLARE v_kind VARCHAR(10);DECLARE v_fine INT;DECLARE v_remaining INT;DECLARE v_active INT;
 DECLARE v_judge VARCHAR(50);DECLARE v_lawyer VARCHAR(50);DECLARE v_status VARCHAR(20);DECLARE v_rev BIGINT;DECLARE v_attended BIGINT;DECLARE v_missed INT;DECLARE v_bond VARCHAR(20);DECLARE v_amount INT;DECLARE v_susp INT;DECLARE v_out VARCHAR(20);DECLARE v_budget BIGINT;
 DECLARE v_newfine INT;DECLARE v_newjail INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT balance INTO v_budget FROM ub_state_budget WHERE id=1 FOR UPDATE;
 SELECT subject_cid,officer_cid,court_state,fine_state,points_state,kind,fine_amount,jail_remaining,jail_active INTO v_cid,v_officer,v_state,v_fine_state,v_points,v_kind,v_fine,v_remaining,v_active FROM ub_police_cases WHERE id=p_case FOR UPDATE;
 SELECT judge_cid,lawyer_cid,status,revision,attended_at,missed_online,bond_state,bond_amount,bond_suspended INTO v_judge,v_lawyer,v_status,v_rev,v_attended,v_missed,v_bond,v_amount,v_susp FROM ub_court_reviews WHERE case_id=p_case FOR UPDATE;
 IF v_cid IS NULL OR v_state<>'pending' OR v_fine_state NOT IN('none','unpaid') OR v_status<>'hearing' OR v_rev<>p_revision OR p_actor IS NULL OR v_judge IS NULL OR p_actor<>v_judge OR p_actor IN(v_cid,v_officer) OR p_actor<=>v_lawyer OR p_kind IS NULL OR p_kind NOT IN('upheld','reduced','dismissed','conditional','defaulted') OR p_reason IS NULL OR CHAR_LENGTH(p_reason)<5 OR v_bond IN('debiting','debited','refunding','review_debit','review_refund') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid review';END IF;
 IF NOT EXISTS(SELECT 1 FROM ub_court_staff t JOIN ub_org_members m ON m.citizenid=t.citizenid AND m.org_id=t.org_id JOIN ub_organizations o ON o.id=t.org_id JOIN ub_org_duty_shifts s ON s.org_id=o.id AND s.citizenid=m.citizenid AND s.active_slot=1 WHERE t.citizenid=p_actor AND t.role='judge' AND t.enabled=1 AND o.kind='justice' AND o.enabled=1 AND s.last_seen_at>=p_now-120) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Not appointed';END IF;
 IF p_kind='defaulted' THEN
  IF v_bond<>'held' OR v_attended IS NOT NULL OR v_missed<180 OR v_budget IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No verified missed hearing';END IF;
  INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(CONCAT('ub_police:bond:',p_case),'court_bond',v_amount,0,'ub_police');
  UPDATE ub_state_budget SET balance=balance+v_amount WHERE id=1;
 ELSEIF v_attended IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Defendant has not attended';END IF;
 SET v_newfine=v_fine;SET v_newjail=IF(v_active=1,v_remaining,IF(v_bond='held',v_susp,0));SET v_out=IF(p_kind='defaulted','upheld',p_kind);
 IF p_kind='reduced' THEN
  IF p_percent IS NULL OR p_percent NOT IN(25,50,75) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid reduction';END IF;
  SET v_newfine=FLOOR(v_fine*(100-p_percent)/100);SET v_newjail=FLOOR(v_newjail*(100-p_percent)/100);
 ELSEIF p_kind='dismissed' THEN
  IF v_points<>'none' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='License points require separate review';END IF;
  SET v_newfine=0;SET v_newjail=0;
 ELSEIF p_kind='conditional' THEN
  IF v_kind<>'criminal' OR v_newjail<=0 OR EXISTS(SELECT 1 FROM ub_court_probation WHERE subject_cid=v_cid AND active_slot=1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No eligible active sentence';END IF;
  INSERT INTO ub_court_probation(case_id,subject_cid,suspended_seconds,start_hour,created_at,updated_at) VALUES(p_case,v_cid,v_newjail,FLOOR(p_now/3600),p_now,p_now);
  SET v_newjail=0;
 END IF;
 UPDATE ub_police_cases SET court_state=v_out,fine_amount=v_newfine,fine_state=IF(v_newfine=0,'none',v_fine_state) WHERE id=p_case;
 IF v_active=1 AND v_newjail=0 THEN
  UPDATE ub_police_cases SET jail_remaining=0,jail_active=NULL,jail_ended_at=GREATEST(created_at,p_now),jail_end_reason=CONCAT('court ',p_kind),jail_exit_at=NULL WHERE id=p_case;
 ELSEIF v_active=1 THEN UPDATE ub_police_cases SET jail_remaining=v_newjail WHERE id=p_case;
 ELSEIF v_newjail>0 THEN
  IF EXISTS(SELECT 1 FROM ub_police_cases WHERE subject_cid=v_cid AND (jail_active=1 OR (jail_total>0 AND jail_ended_at IS NOT NULL AND jail_exit_at IS NULL))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Await previous prison exit';END IF;
  UPDATE ub_police_cases SET jail_remaining=v_newjail,jail_active=1,jail_ended_at=NULL,jail_end_reason=NULL,jail_exit_at=NULL,jail_generation=jail_generation+1 WHERE id=p_case;
 END IF;
 UPDATE ub_court_reviews SET status='final',decision=p_kind,decision_reason=p_reason,decided_at=p_now,revision=revision+1,
 bond_state=CASE WHEN p_kind='defaulted' THEN 'forfeited' WHEN bond_state='held' THEN 'refundable' WHEN bond_state='offered' THEN 'none' ELSE bond_state END,
 bond_amount=IF(v_bond='offered',0,bond_amount) WHERE case_id=p_case;
 COMMIT;
END//
-- Probation is only three actual completed later payday hours. New criminal records require judicial review, not automatic imprisonment.
CREATE PROCEDURE ub_court_probation_update(IN p_case BIGINT UNSIGNED,IN p_actor VARCHAR(50),IN p_action VARCHAR(12),IN p_note VARCHAR(240),IN p_now BIGINT UNSIGNED)
proc: BEGIN
 DECLARE v_cid VARCHAR(50) DEFAULT NULL;DECLARE v_started BIGINT;DECLARE v_hour BIGINT;DECLARE v_secs INT;DECLARE v_status VARCHAR(20);DECLARE v_count INT;DECLARE v_new INT;DECLARE v_active INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT subject_cid,jail_active INTO v_cid,v_active FROM ub_police_cases WHERE id=p_case FOR UPDATE;
 SELECT created_at,start_hour,suspended_seconds,status INTO v_started,v_hour,v_secs,v_status FROM ub_court_probation WHERE case_id=p_case FOR UPDATE;
 IF v_cid IS NULL OR v_status IS NULL OR v_status NOT IN('active','review') THEN COMMIT;LEAVE proc;END IF;
 SELECT COUNT(*) INTO v_new FROM ub_police_cases WHERE subject_cid=v_cid AND kind='criminal' AND id<>p_case AND created_at>v_started AND court_state<>'dismissed';
 SELECT COUNT(*) INTO v_count FROM ub_payday_runs WHERE citizenid=v_cid AND status='completed' AND hour_id>v_hour;
 IF p_action='refresh' THEN
  UPDATE ub_court_probation SET status=CASE WHEN v_new>0 THEN 'review' WHEN v_count>=3 THEN 'completed' ELSE 'active' END,active_slot=IF(v_new=0 AND v_count>=3,NULL,1),updated_at=p_now WHERE case_id=p_case;
 ELSE
  IF p_actor IS NULL OR p_actor=v_cid OR EXISTS(SELECT 1 FROM ub_police_cases WHERE id=p_case AND officer_cid=p_actor) OR EXISTS(SELECT 1 FROM ub_court_reviews WHERE case_id=p_case AND lawyer_cid=p_actor) OR p_note IS NULL OR CHAR_LENGTH(p_note)<5 OR p_action NOT IN('waive','revoke') OR v_status<>'review' OR NOT EXISTS(SELECT 1 FROM ub_court_staff t JOIN ub_org_members m ON m.citizenid=t.citizenid AND m.org_id=t.org_id JOIN ub_organizations o ON o.id=t.org_id JOIN ub_org_duty_shifts s ON s.org_id=o.id AND s.citizenid=m.citizenid AND s.active_slot=1 WHERE t.citizenid=p_actor AND t.role='judge' AND t.enabled=1 AND o.kind='justice' AND o.enabled=1 AND s.last_seen_at>=p_now-120) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No judicial authority';END IF;
  IF p_action='revoke' THEN
   IF v_new=0 OR NOT EXISTS(SELECT 1 FROM ub_police_cases WHERE subject_cid=v_cid AND kind='criminal' AND id<>p_case AND created_at>v_started AND court_state IN('upheld','reduced','conditional')) OR EXISTS(SELECT 1 FROM ub_police_cases WHERE subject_cid=v_cid AND (jail_active=1 OR (jail_total>0 AND jail_ended_at IS NOT NULL AND jail_exit_at IS NULL))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No confirmed breach or active prison conflict';END IF;
   UPDATE ub_police_cases SET jail_remaining=v_secs,jail_active=1,jail_ended_at=NULL,jail_end_reason=NULL,jail_exit_at=NULL,jail_generation=jail_generation+1 WHERE id=p_case;
  END IF;
  UPDATE ub_court_probation SET status=IF(p_action='revoke','revoked','waived'),active_slot=NULL,updated_at=p_now,decision_actor=p_actor,decision_note=p_note WHERE case_id=p_case;
 END IF;
 COMMIT;
END//
CREATE PROCEDURE ub_prison_work_finish(IN p_key VARCHAR(36),IN p_case BIGINT UNSIGNED,IN p_cid VARCHAR(50),IN p_kind VARCHAR(20),IN p_now BIGINT UNSIGNED)
proc: BEGIN
 DECLARE v_total INT DEFAULT NULL;DECLARE v_remaining INT;DECLARE v_credit INT;DECLARE v_reduce INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT jail_total,jail_remaining,prison_work_credit INTO v_total,v_remaining,v_credit FROM ub_police_cases WHERE id=p_case AND subject_cid=p_cid AND jail_active=1 FOR UPDATE;
 IF v_total IS NULL OR p_key IS NULL OR CHAR_LENGTH(p_key)<>36 OR p_kind IS NULL OR p_kind NOT IN('clean','laundry','maintenance') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid prison service';END IF;
 SET v_reduce=LEAST(15,GREATEST(0,LEAST(60,FLOOR(v_total/5))-v_credit),GREATEST(0,v_remaining-1));
 IF v_reduce=0 THEN COMMIT;LEAVE proc;END IF;
 INSERT INTO ub_prison_work_receipts(request_key,case_id,subject_cid,work_kind,reduction,created_at) VALUES(p_key,p_case,p_cid,p_kind,v_reduce,p_now);
 UPDATE ub_police_cases SET jail_remaining=jail_remaining-v_reduce,prison_work_credit=prison_work_credit+v_reduce WHERE id=p_case;
 COMMIT;
END//
DELIMITER ;
-- Draft prison work checkpoints, editable only by head admin. All must be enabled to start service.
CREATE TABLE ub_prison_work_points (
 slot TINYINT UNSIGNED PRIMARY KEY,x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 0,revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 CONSTRAINT ub_prison_work_point_rule CHECK(slot BETWEEN 1 AND 3 AND enabled IN(0,1) AND revision>=1)
) ENGINE=InnoDB;
INSERT INTO ub_prison_work_points(slot,x,y,z) VALUES(1,1680.5,2560.5,45.5),(2,1690.5,2575.5,45.5),(3,1705.5,2565.5,45.5);

CREATE TABLE ub_court_staff_history (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,citizenid VARCHAR(50) NOT NULL,org_id INT UNSIGNED NOT NULL,
 role ENUM('judge','lawyer') NOT NULL,enabled TINYINT UNSIGNED NOT NULL,actor VARCHAR(50) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_court_staff_history_cid(citizenid,id)
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_court_staff_created AFTER INSERT ON ub_court_staff FOR EACH ROW
BEGIN
 INSERT INTO ub_court_staff_history(citizenid,org_id,role,enabled,actor,created_at) VALUES(NEW.citizenid,NEW.org_id,NEW.role,NEW.enabled,NEW.appointed_by,NEW.updated_at);
END//
CREATE TRIGGER ub_court_staff_changed AFTER UPDATE ON ub_court_staff FOR EACH ROW
BEGIN
 INSERT INTO ub_court_staff_history(citizenid,org_id,role,enabled,actor,created_at) VALUES(NEW.citizenid,NEW.org_id,NEW.role,NEW.enabled,NEW.appointed_by,NEW.updated_at);
END//
DELIMITER ;

-- === resources/ub_core/sql/ub_admin_J.sql ===
-- J: account-level staff, durable moderation, private reports, immutable action intents.
CREATE TABLE ub_admin_staff (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,license VARCHAR(80) NOT NULL UNIQUE,rank_no TINYINT UNSIGNED NOT NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 1,display_name VARCHAR(100) NOT NULL,assigned_by VARCHAR(80) NOT NULL,updated_at BIGINT UNSIGNED NOT NULL,
 CONSTRAINT ub_admin_staff_rule CHECK(rank_no BETWEEN 1 AND 4 AND enabled IN(0,1))
) ENGINE=InnoDB;
CREATE TABLE ub_admin_duty (
 session_key VARCHAR(36) PRIMARY KEY,license VARCHAR(80) NOT NULL,citizenid VARCHAR(50) NOT NULL,rank_no TINYINT UNSIGNED NOT NULL,
 started_at BIGINT UNSIGNED NOT NULL,ended_at BIGINT UNSIGNED NULL,end_reason VARCHAR(80) NULL,active_slot TINYINT NULL DEFAULT 1,
 UNIQUE KEY ub_admin_duty_active(license,active_slot),INDEX ub_admin_duty_history(license,started_at),
 CONSTRAINT ub_admin_duty_rule CHECK(rank_no BETWEEN 1 AND 5 AND ((active_slot IS NOT NULL AND active_slot=1 AND ended_at IS NULL AND end_reason IS NULL) OR (active_slot IS NULL AND ended_at IS NOT NULL AND end_reason IS NOT NULL AND ended_at>=started_at)))
) ENGINE=InnoDB;
CREATE TABLE ub_admin_actions (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,request_key VARCHAR(36) NOT NULL UNIQUE,
 actor_license VARCHAR(80) NOT NULL,actor_cid VARCHAR(50) NOT NULL,actor_rank TINYINT UNSIGNED NOT NULL,duty_key VARCHAR(36) NOT NULL,
 actor_name VARCHAR(100) NOT NULL,action VARCHAR(32) NOT NULL,target_license VARCHAR(80) NULL,target_cid VARCHAR(50) NULL,target_name VARCHAR(100) NULL,
 reason VARCHAR(240) NOT NULL,details VARCHAR(240) NULL,status ENUM('prepared','executing','completed','failed','review') NOT NULL DEFAULT 'prepared',
 duration_seconds INT UNSIGNED NOT NULL DEFAULT 0,delta_amount INT NOT NULL DEFAULT 0,before_amount BIGINT NULL,after_amount BIGINT NULL,
 created_at BIGINT UNSIGNED NOT NULL,updated_at BIGINT UNSIGNED NOT NULL,review_note VARCHAR(240) NULL,
 INDEX ub_admin_action_target(target_license,id),INDEX ub_admin_action_actor(actor_license,id),INDEX ub_admin_action_state(status,id),
 FOREIGN KEY(duty_key) REFERENCES ub_admin_duty(session_key),
 CONSTRAINT ub_admin_action_rule CHECK(actor_rank BETWEEN 1 AND 5 AND delta_amount BETWEEN -5000 AND 5000 AND updated_at>=created_at)
) ENGINE=InnoDB;
CREATE TABLE ub_admin_sanctions (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,action_id BIGINT UNSIGNED NOT NULL UNIQUE,
 target_license VARCHAR(80) NOT NULL,target_cid VARCHAR(50) NOT NULL,target_name VARCHAR(100) NOT NULL,issuer_rank TINYINT UNSIGNED NOT NULL,
 kind ENUM('warn','ban') NOT NULL,reason VARCHAR(240) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,expires_at BIGINT UNSIGNED NULL,
 status ENUM('active','revoked','expired') NOT NULL DEFAULT 'active',active_ban TINYINT NULL,
 closed_at BIGINT UNSIGNED NULL,closed_by VARCHAR(80) NULL,close_reason VARCHAR(240) NULL,
 UNIQUE KEY ub_admin_one_ban(target_license,active_ban),INDEX ub_admin_sanction_active(target_license,kind,status,expires_at),
 FOREIGN KEY(action_id) REFERENCES ub_admin_actions(id),
 CONSTRAINT ub_admin_sanction_rule CHECK(issuer_rank BETWEEN 2 AND 5 AND (expires_at IS NULL OR expires_at>created_at)
 AND (kind<>'warn' OR (expires_at IS NOT NULL AND active_ban IS NULL))
 AND ((status='active' AND closed_at IS NULL AND closed_by IS NULL AND close_reason IS NULL AND (kind='warn' OR (active_ban IS NOT NULL AND active_ban=1)))
 OR (status<>'active' AND active_ban IS NULL AND closed_at IS NOT NULL AND closed_by IS NOT NULL AND close_reason IS NOT NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_admin_reports (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,reporter_license VARCHAR(80) NOT NULL,reporter_cid VARCHAR(50) NOT NULL,reporter_name VARCHAR(100) NOT NULL,
 category ENUM('question','rule','bug','other') NOT NULL,body VARCHAR(500) NOT NULL,
 subject_license VARCHAR(80) NULL,subject_cid VARCHAR(50) NULL,subject_name VARCHAR(100) NULL,
 status ENUM('open','claimed','closed') NOT NULL DEFAULT 'open',revision BIGINT UNSIGNED NOT NULL DEFAULT 1,active_slot TINYINT NULL DEFAULT 1,
 assigned_license VARCHAR(80) NULL,assigned_name VARCHAR(100) NULL,created_at BIGINT UNSIGNED NOT NULL,updated_at BIGINT UNSIGNED NOT NULL,closed_at BIGINT UNSIGNED NULL,
 UNIQUE KEY ub_admin_one_report(reporter_license,active_slot),INDEX ub_admin_report_queue(status,updated_at),
 CONSTRAINT ub_admin_report_rule CHECK(revision>=1 AND updated_at>=created_at AND
 ((status='open' AND active_slot IS NOT NULL AND active_slot=1 AND assigned_license IS NULL AND assigned_name IS NULL AND closed_at IS NULL)
 OR (status='claimed' AND active_slot IS NOT NULL AND active_slot=1 AND assigned_license IS NOT NULL AND assigned_name IS NOT NULL AND closed_at IS NULL)
 OR (status='closed' AND active_slot IS NULL AND closed_at IS NOT NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_admin_report_events (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,report_id BIGINT UNSIGNED NOT NULL,revision BIGINT UNSIGNED NOT NULL,
 actor_license VARCHAR(80) NOT NULL,actor_name VARCHAR(100) NOT NULL,actor_role ENUM('player','staff','system') NOT NULL,
 action ENUM('claim','message','close','requeue') NOT NULL,body VARCHAR(500) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 UNIQUE KEY ub_admin_report_revision(report_id,revision),FOREIGN KEY(report_id) REFERENCES ub_admin_reports(id)
) ENGINE=InnoDB;

DELIMITER //
-- Caller creates the complete, authenticated audit intent first. No client amount or account enters a procedure.
CREATE PROCEDURE ub_admin_sanction(IN p_action BIGINT UNSIGNED,IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_actor VARCHAR(80) DEFAULT NULL;DECLARE v_rank INT;DECLARE v_duty VARCHAR(36);DECLARE v_target VARCHAR(80);DECLARE v_cid VARCHAR(50);DECLARE v_name VARCHAR(100);
 DECLARE v_action VARCHAR(32);DECLARE v_reason VARCHAR(240);DECLARE v_state VARCHAR(20);DECLARE v_seconds INT;DECLARE v_exp BIGINT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT actor_license,actor_rank,duty_key,target_license,target_cid,target_name,action,reason,status,duration_seconds INTO v_actor,v_rank,v_duty,v_target,v_cid,v_name,v_action,v_reason,v_state,v_seconds FROM ub_admin_actions WHERE id=p_action FOR UPDATE;
 IF v_actor IS NULL OR v_target IS NULL OR v_actor=v_target OR v_cid IS NULL OR v_state<>'prepared' OR v_action NOT IN('warn','ban') OR v_rank<2 OR NOT EXISTS(SELECT 1 FROM ub_admin_duty WHERE session_key=v_duty AND license=v_actor AND rank_no=v_rank AND active_slot=1) OR (v_rank<5 AND NOT EXISTS(SELECT 1 FROM ub_admin_staff WHERE license=v_actor AND rank_no=v_rank AND enabled=1)) OR EXISTS(SELECT 1 FROM ub_admin_staff WHERE license=v_target AND enabled=1 AND rank_no>=v_rank) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid staff sanction';END IF;
 IF v_action='warn' THEN SET v_exp=p_now+2592000;
 ELSE
  IF v_rank<3 OR (v_seconds=0 AND v_rank<>5) OR (v_rank=3 AND v_seconds>604800) OR (v_rank=4 AND v_seconds>2592000) OR (v_rank=5 AND v_seconds>315360000) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid ban duration';END IF;
  UPDATE ub_admin_sanctions SET status='expired',active_ban=NULL,closed_at=p_now,closed_by='system',close_reason='expired' WHERE target_license=v_target AND kind='ban' AND status='active' AND expires_at IS NOT NULL AND expires_at<=p_now;
  IF v_seconds>0 THEN SET v_exp=p_now+v_seconds;END IF;
 END IF;
 INSERT INTO ub_admin_sanctions(action_id,target_license,target_cid,target_name,issuer_rank,kind,reason,created_at,expires_at,active_ban)
 VALUES(p_action,v_target,v_cid,v_name,v_rank,v_action,v_reason,p_now,v_exp,IF(v_action='ban',1,NULL));
 IF v_action='warn' THEN UPDATE ub_players_meta SET warns=warns+1 WHERE citizenid=v_cid;END IF;
 UPDATE ub_admin_actions SET status='completed',updated_at=p_now WHERE id=p_action;
 COMMIT;
END//
CREATE PROCEDURE ub_admin_revoke_sanction(IN p_action BIGINT UNSIGNED,IN p_sanction BIGINT UNSIGNED,IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_actor VARCHAR(80) DEFAULT NULL;DECLARE v_rank INT;DECLARE v_duty VARCHAR(36);DECLARE v_target VARCHAR(80);DECLARE v_action VARCHAR(32);DECLARE v_reason VARCHAR(240);DECLARE v_state VARCHAR(20);
 DECLARE s_target VARCHAR(80);DECLARE s_kind VARCHAR(10);DECLARE s_rank INT;DECLARE s_state VARCHAR(20);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT actor_license,actor_rank,duty_key,target_license,action,reason,status INTO v_actor,v_rank,v_duty,v_target,v_action,v_reason,v_state FROM ub_admin_actions WHERE id=p_action FOR UPDATE;
 SELECT target_license,kind,issuer_rank,status INTO s_target,s_kind,s_rank,s_state FROM ub_admin_sanctions WHERE id=p_sanction FOR UPDATE;
 IF v_actor IS NULL OR v_target IS NULL OR s_target IS NULL OR v_target<>s_target OR v_actor=v_target OR v_state<>'prepared' OR s_state<>'active' OR v_action NOT IN('unban','voidWarn') OR v_rank<s_rank OR (v_action='unban' AND (v_rank<3 OR s_kind<>'ban')) OR (v_action='voidWarn' AND (v_rank<4 OR s_kind<>'warn')) OR NOT EXISTS(SELECT 1 FROM ub_admin_duty WHERE session_key=v_duty AND license=v_actor AND rank_no=v_rank AND active_slot=1) OR (v_rank<5 AND NOT EXISTS(SELECT 1 FROM ub_admin_staff WHERE license=v_actor AND rank_no=v_rank AND enabled=1)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Not authorized to revoke';END IF;
 UPDATE ub_admin_sanctions SET status='revoked',active_ban=NULL,closed_at=p_now,closed_by=v_actor,close_reason=v_reason WHERE id=p_sanction;
 UPDATE ub_admin_actions SET status='completed',updated_at=p_now WHERE id=p_action;
 COMMIT;
END//
CREATE PROCEDURE ub_admin_staff_set(IN p_action BIGINT UNSIGNED,IN p_rank INT,IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_actor VARCHAR(80) DEFAULT NULL;DECLARE v_rank INT;DECLARE v_duty VARCHAR(36);DECLARE v_target VARCHAR(80);DECLARE v_name VARCHAR(100);DECLARE v_action VARCHAR(32);DECLARE v_state VARCHAR(20);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT actor_license,actor_rank,duty_key,target_license,target_name,action,status INTO v_actor,v_rank,v_duty,v_target,v_name,v_action,v_state FROM ub_admin_actions WHERE id=p_action FOR UPDATE;
 IF v_actor IS NULL OR v_target IS NULL OR v_actor=v_target OR v_rank<>5 OR v_action<>'staffSet' OR v_state<>'prepared' OR p_rank IS NULL OR p_rank NOT BETWEEN 0 AND 4 OR NOT EXISTS(SELECT 1 FROM ub_admin_duty WHERE session_key=v_duty AND license=v_actor AND rank_no=5 AND active_slot=1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Head only';END IF;
 IF p_rank=0 THEN
  UPDATE ub_admin_staff SET enabled=0,assigned_by=v_actor,updated_at=p_now WHERE license=v_target AND enabled=1;
 ELSE
  INSERT INTO ub_admin_staff(license,rank_no,enabled,display_name,assigned_by,updated_at) VALUES(v_target,p_rank,1,v_name,v_actor,p_now)
  ON DUPLICATE KEY UPDATE rank_no=VALUES(rank_no),enabled=1,display_name=VALUES(display_name),assigned_by=VALUES(assigned_by),updated_at=VALUES(updated_at);
 END IF;
 UPDATE ub_admin_actions SET status='completed',updated_at=p_now WHERE id=p_action;
 COMMIT;
END//
CREATE PROCEDURE ub_admin_report_action(IN p_id BIGINT UNSIGNED,IN p_rev BIGINT UNSIGNED,IN p_actor VARCHAR(80),IN p_name VARCHAR(100),IN p_rank INT,IN p_duty VARCHAR(36),IN p_action VARCHAR(12),IN p_body VARCHAR(500),IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_reporter VARCHAR(80) DEFAULT NULL;DECLARE v_assigned VARCHAR(80);DECLARE v_status VARCHAR(16);DECLARE v_rev BIGINT;DECLARE v_role VARCHAR(10);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT reporter_license,assigned_license,status,revision INTO v_reporter,v_assigned,v_status,v_rev FROM ub_admin_reports WHERE id=p_id FOR UPDATE;
 IF v_reporter IS NULL OR v_status='closed' OR v_rev<>p_rev OR p_actor IS NULL OR p_body IS NULL OR CHAR_LENGTH(p_body)<2 OR p_action NOT IN('claim','message','close','requeue') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid report revision';END IF;
 IF p_actor=v_reporter THEN
  SET v_role='player';IF p_action NOT IN('message','close') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Reporter action forbidden';END IF;
 ELSEIF p_actor='system' AND p_rank=0 AND p_action='requeue' THEN
  SET v_role='system';IF v_status<>'claimed' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Nothing to requeue';END IF;
 ELSE
  IF p_rank<1 OR p_rank>5 OR NOT EXISTS(SELECT 1 FROM ub_admin_duty WHERE session_key=p_duty AND license=p_actor AND rank_no=p_rank AND active_slot=1) OR (p_rank<5 AND NOT EXISTS(SELECT 1 FROM ub_admin_staff WHERE license=p_actor AND rank_no=p_rank AND enabled=1)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Not on staff duty';END IF;
  SET v_role='staff';
  IF p_action='claim' THEN IF v_status<>'open' OR v_assigned IS NOT NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Already claimed';END IF;
  ELSEIF v_status<>'claimed' OR (NOT (p_actor<=>v_assigned) AND p_rank<4) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Not assigned';END IF;
 END IF;
 IF p_action='claim' THEN UPDATE ub_admin_reports SET status='claimed',assigned_license=p_actor,assigned_name=p_name,revision=revision+1,updated_at=p_now WHERE id=p_id;
 ELSEIF p_action='requeue' THEN UPDATE ub_admin_reports SET status='open',assigned_license=NULL,assigned_name=NULL,revision=revision+1,updated_at=p_now WHERE id=p_id;
 ELSEIF p_action='close' THEN UPDATE ub_admin_reports SET status='closed',active_slot=NULL,closed_at=p_now,revision=revision+1,updated_at=p_now WHERE id=p_id;
 ELSE UPDATE ub_admin_reports SET revision=revision+1,updated_at=p_now WHERE id=p_id;END IF;
 INSERT INTO ub_admin_report_events(report_id,revision,actor_license,actor_name,actor_role,action,body,created_at) VALUES(p_id,v_rev+1,p_actor,p_name,v_role,p_action,p_body,p_now);
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_jobs/sql/ub_fleet_layout_K1_K2.sql ===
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

-- === resources/ub_jobs/sql/ub_job_layout_K3.sql ===
-- K3: persisted, revisioned staging of actual job bases and fixed special work points.
CREATE TABLE ub_job_map_control (
 id TINYINT UNSIGNED PRIMARY KEY,
 CONSTRAINT ub_job_map_control_rule CHECK(id=1)
) ENGINE=InnoDB;
INSERT INTO ub_job_map_control(id) VALUES(1);
CREATE TABLE ub_job_map_points (
 job VARCHAR(32) NOT NULL,point_kind ENUM('base','tree','mechanic','task') NOT NULL,slot_no SMALLINT UNSIGNED NOT NULL,
 mode ENUM('mapped','default') NOT NULL,x DOUBLE NULL,y DOUBLE NULL,z DOUBLE NULL,w DOUBLE NULL,
 revision BIGINT UNSIGNED NOT NULL,updated_by VARCHAR(50) NOT NULL,updated_at BIGINT UNSIGNED NOT NULL,
 PRIMARY KEY(job,point_kind,slot_no),
 CONSTRAINT ub_job_map_point_rule CHECK(slot_no BETWEEN 1 AND 100 AND (point_kind<>'base' OR slot_no=1) AND revision>=1 AND (
  (mode='mapped' AND x IS NOT NULL AND y IS NOT NULL AND z IS NOT NULL AND w IS NOT NULL AND x BETWEEN -10000 AND 10000 AND y BETWEEN -10000 AND 10000 AND z BETWEEN -3000 AND 3000 AND w>=0 AND w<360)
  OR (mode='default' AND x IS NULL AND y IS NULL AND z IS NULL AND w IS NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_job_map_history (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,job VARCHAR(32) NOT NULL,point_kind ENUM('base','tree','mechanic','task') NOT NULL,slot_no SMALLINT UNSIGNED NOT NULL,
 revision BIGINT UNSIGNED NOT NULL,actor VARCHAR(50) NOT NULL,reason VARCHAR(180) NOT NULL,mode ENUM('mapped','default') NOT NULL,
 x DOUBLE NULL,y DOUBLE NULL,z DOUBLE NULL,w DOUBLE NULL,created_at BIGINT UNSIGNED NOT NULL,
 UNIQUE KEY ub_job_map_history_revision(job,point_kind,slot_no,revision),
 FOREIGN KEY(job,point_kind,slot_no) REFERENCES ub_job_map_points(job,point_kind,slot_no)
) ENGINE=InnoDB;

DELIMITER //
CREATE PROCEDURE ub_job_map_save(IN p_job VARCHAR(32),IN p_kind VARCHAR(12),IN p_slot INT,IN p_expected BIGINT UNSIGNED,IN p_mode VARCHAR(12),IN p_x DOUBLE,IN p_y DOUBLE,IN p_z DOUBLE,IN p_w DOUBLE,IN p_actor VARCHAR(50),IN p_reason VARCHAR(180),IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_lock INT DEFAULT NULL;DECLARE v_rev BIGINT UNSIGNED DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT id INTO v_lock FROM ub_job_map_control WHERE id=1 FOR UPDATE;
 IF v_lock IS NULL OR p_job IS NULL OR p_job NOT REGEXP '^[a-z_]{1,32}$' OR p_kind IS NULL OR p_kind NOT IN('base','tree','mechanic','task') OR p_slot IS NULL OR p_slot NOT BETWEEN 1 AND 100 OR (p_kind='base' AND p_slot<>1) OR (p_kind='tree' AND p_job<>'drvosjeca') OR (p_kind='mechanic' AND p_job<>'mehanicar') OR p_expected IS NULL OR p_expected>=9007199254740991 OR p_mode IS NULL OR p_mode NOT IN('mapped','default') OR p_actor IS NULL OR CHAR_LENGTH(p_actor)<1 OR p_reason IS NULL OR CHAR_LENGTH(p_reason)<3 OR p_now IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid job mapping';END IF;
 SELECT COALESCE(MAX(revision),0) INTO v_rev FROM ub_job_map_points WHERE job=p_job AND point_kind=p_kind AND slot_no=p_slot;
 IF p_expected<>v_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stale job mapping';END IF;
 IF p_mode='mapped' THEN
  IF p_x IS NULL OR p_y IS NULL OR p_z IS NULL OR p_w IS NULL OR ABS(p_x)>10000 OR ABS(p_y)>10000 OR ABS(p_z)>3000 OR p_w<0 OR p_w>=360 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid job location';END IF;
 ELSE SET p_x=NULL;SET p_y=NULL;SET p_z=NULL;SET p_w=NULL;END IF;
 INSERT INTO ub_job_map_points(job,point_kind,slot_no,mode,x,y,z,w,revision,updated_by,updated_at) VALUES(p_job,p_kind,p_slot,p_mode,p_x,p_y,p_z,p_w,v_rev+1,p_actor,p_now)
 ON DUPLICATE KEY UPDATE mode=VALUES(mode),x=VALUES(x),y=VALUES(y),z=VALUES(z),w=VALUES(w),revision=VALUES(revision),updated_by=VALUES(updated_by),updated_at=VALUES(updated_at);
 INSERT INTO ub_job_map_history(job,point_kind,slot_no,revision,actor,reason,mode,x,y,z,w,created_at) VALUES(p_job,p_kind,p_slot,v_rev+1,p_actor,p_reason,p_mode,p_x,p_y,p_z,p_w,p_now);
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_core/sql/ub_config_K4.sql ===
-- K4: approved setting catalog, desired/active values, optimistic revision, transactional audit.
CREATE TABLE ub_k4_settings (
 config_key VARCHAR(80) PRIMARY KEY, default_value INT UNSIGNED NOT NULL,
 min_value INT UNSIGNED NOT NULL,max_value INT UNSIGNED NOT NULL,
 active_value INT UNSIGNED NOT NULL,desired_value INT UNSIGNED NOT NULL,
 revision BIGINT UNSIGNED NOT NULL DEFAULT 0,active_revision BIGINT UNSIGNED NOT NULL DEFAULT 0,
 CONSTRAINT ub_k4_setting_rule CHECK(min_value<=default_value AND default_value<=max_value AND active_value BETWEEN min_value AND max_value AND desired_value BETWEEN min_value AND max_value AND active_revision<=revision)
) ENGINE=InnoDB;
CREATE TABLE ub_k4_history (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,config_key VARCHAR(80) NOT NULL,
 revision BIGINT UNSIGNED NOT NULL,old_value INT UNSIGNED NOT NULL,new_value INT UNSIGNED NOT NULL,
 actor VARCHAR(100) NOT NULL,reason VARCHAR(180) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 UNIQUE KEY ub_k4_history_revision(config_key,revision),FOREIGN KEY(config_key) REFERENCES ub_k4_settings(config_key)
) ENGINE=InnoDB;
INSERT INTO ub_k4_settings(config_key,default_value,min_value,max_value,active_value,desired_value) VALUES
 ('job.farmer.minLevel',0,0,100,0,0),
 ('job.farmer.salary',34,1,2000,34,34),
 ('job.farmer.cap',450,1,10000,450,450),
 ('job.farmer.quitPaydays',3,0,100,3,3),
 ('job.farmer.enabled',1,0,1,1,1),
 ('job.farmer.fleetCount',9,1,20,9,9),
 ('job.farmer.taskPay',45,1,450,45,45),
 ('job.cistac.minLevel',0,0,100,0,0),
 ('job.cistac.salary',38,1,2000,38,38),
 ('job.cistac.cap',400,1,10000,400,400),
 ('job.cistac.quitPaydays',4,0,100,4,4),
 ('job.cistac.enabled',1,0,1,1,1),
 ('job.cistac.taskPay',40,1,450,40,40),
 ('job.smecar.minLevel',1,0,100,1,1),
 ('job.smecar.salary',43,1,2000,43,43),
 ('job.smecar.cap',500,1,10000,500,500),
 ('job.smecar.quitPaydays',4,0,100,4,4),
 ('job.smecar.enabled',1,0,1,1,1),
 ('job.smecar.fleetCount',8,1,20,8,8),
 ('job.smecar.taskPay',100,1,450,100,100),
 ('job.vrtlar.minLevel',1,0,100,1,1),
 ('job.vrtlar.salary',41,1,2000,41,41),
 ('job.vrtlar.cap',550,1,10000,550,550),
 ('job.vrtlar.quitPaydays',5,0,100,5,5),
 ('job.vrtlar.enabled',1,0,1,1,1),
 ('job.vrtlar.fleetCount',8,1,20,8,8),
 ('job.skladistar.minLevel',2,0,100,2,2),
 ('job.skladistar.salary',52,1,2000,52,52),
 ('job.skladistar.cap',600,1,10000,600,600),
 ('job.skladistar.quitPaydays',5,0,100,5,5),
 ('job.skladistar.enabled',1,0,1,1,1),
 ('job.skladistar.fleetCount',9,1,20,9,9),
 ('job.skladistar.taskPay',60,1,450,60,60),
 ('job.dostavljac.minLevel',2,0,100,2,2),
 ('job.dostavljac.salary',47,1,2000,47,47),
 ('job.dostavljac.cap',700,1,10000,700,700),
 ('job.dostavljac.quitPaydays',5,0,100,5,5),
 ('job.dostavljac.enabled',1,0,1,1,1),
 ('job.dostavljac.fleetCount',9,1,20,9,9),
 ('job.dostavljac.taskPay',100,1,450,100,100),
 ('job.gradjevinac.minLevel',3,0,100,3,3),
 ('job.gradjevinac.salary',61,1,2000,61,61),
 ('job.gradjevinac.cap',750,1,10000,750,750),
 ('job.gradjevinac.quitPaydays',5,0,100,5,5),
 ('job.gradjevinac.enabled',1,0,1,1,1),
 ('job.gradjevinac.taskPay',75,1,450,75,75),
 ('job.mehanicar.minLevel',3,0,100,3,3),
 ('job.mehanicar.salary',49,1,2000,49,49),
 ('job.mehanicar.cap',700,1,10000,700,700),
 ('job.mehanicar.quitPaydays',6,0,100,6,6),
 ('job.mehanicar.enabled',1,0,1,1,1),
 ('job.mehanicar.fleetCount',8,1,20,8,8),
 ('job.mehanicar.taskPay',100,1,450,100,100),
 ('job.rudar.minLevel',4,0,100,4,4),
 ('job.rudar.salary',67,1,2000,67,67),
 ('job.rudar.cap',800,1,10000,800,800),
 ('job.rudar.quitPaydays',6,0,100,6,6),
 ('job.rudar.enabled',1,0,1,1,1),
 ('job.rudar.fleetCount',7,1,20,7,7),
 ('job.rudar.taskPay',160,1,450,160,160),
 ('job.ribar.minLevel',5,0,100,5,5),
 ('job.ribar.salary',72,1,2000,72,72),
 ('job.ribar.cap',1000,1,10000,1000,1000),
 ('job.ribar.quitPaydays',7,0,100,7,7),
 ('job.ribar.enabled',1,0,1,1,1),
 ('job.ribar.fleetCount',8,1,20,8,8),
 ('job.ribar.taskPay',40,1,64,40,40),
 ('job.slepa.minLevel',5,0,100,5,5),
 ('job.slepa.salary',69,1,2000,69,69),
 ('job.slepa.cap',1100,1,10000,1100,1100),
 ('job.slepa.quitPaydays',6,0,100,6,6),
 ('job.slepa.enabled',1,0,1,1,1),
 ('job.slepa.fleetCount',6,1,20,6,6),
 ('job.slepa.taskPay',220,1,450,220,220),
 ('job.postar.minLevel',6,0,100,6,6),
 ('job.postar.salary',79,1,2000,79,79),
 ('job.postar.cap',1000,1,10000,1000,1000),
 ('job.postar.quitPaydays',7,0,100,7,7),
 ('job.postar.enabled',1,0,1,1,1),
 ('job.postar.fleetCount',7,1,20,7,7),
 ('job.postar.taskPay',50,1,450,50,50),
 ('job.grobar.minLevel',6,0,100,6,6),
 ('job.grobar.salary',73,1,2000,73,73),
 ('job.grobar.cap',1050,1,10000,1050,1050),
 ('job.grobar.quitPaydays',7,0,100,7,7),
 ('job.grobar.enabled',1,0,1,1,1),
 ('job.grobar.fleetCount',5,1,20,5,5),
 ('job.grobar.taskPay',210,1,450,210,210),
 ('job.taxi.minLevel',7,0,100,7,7),
 ('job.taxi.salary',76,1,2000,76,76),
 ('job.taxi.cap',1200,1,10000,1200,1200),
 ('job.taxi.quitPaydays',6,0,100,6,6),
 ('job.taxi.enabled',1,0,1,1,1),
 ('job.taxi.fleetCount',10,1,20,10,10),
 ('job.taxi.taskPay',120,1,450,120,120),
 ('job.bus.minLevel',8,0,100,8,8),
 ('job.bus.salary',83,1,2000,83,83),
 ('job.bus.cap',1200,1,10000,1200,1200),
 ('job.bus.quitPaydays',8,0,100,8,8),
 ('job.bus.enabled',1,0,1,1,1),
 ('job.bus.fleetCount',6,1,20,6,6),
 ('job.bus.taskPay',240,1,450,240,240),
 ('job.drvosjeca.minLevel',8,0,100,8,8),
 ('job.drvosjeca.salary',81,1,2000,81,81),
 ('job.drvosjeca.cap',1350,1,10000,1350,1350),
 ('job.drvosjeca.quitPaydays',8,0,100,8,8),
 ('job.drvosjeca.enabled',1,0,1,1,1),
 ('job.drvosjeca.fleetCount',7,1,20,7,7),
 ('job.drvosjeca.taskPay',150,1,450,150,150),
 ('job.lovac.minLevel',8,0,100,8,8),
 ('job.lovac.salary',67,1,2000,67,67),
 ('job.lovac.cap',1500,1,10000,1500,1500),
 ('job.lovac.quitPaydays',8,0,100,8,8),
 ('job.lovac.enabled',1,0,1,1,1),
 ('job.lovac.fleetCount',6,1,20,6,6),
 ('job.lovac.taskPay',100,1,450,100,100),
 ('job.hitna.minLevel',9,0,100,9,9),
 ('job.hitna.salary',98,1,2000,98,98),
 ('job.hitna.cap',1600,1,10000,1600,1600),
 ('job.hitna.quitPaydays',10,0,100,10,10),
 ('job.hitna.enabled',1,0,1,1,1),
 ('job.hitna.fleetCount',7,1,20,7,7),
 ('job.hitna.taskPay',200,1,450,200,200),
 ('job.vatrogasac.minLevel',9,0,100,9,9),
 ('job.vatrogasac.salary',101,1,2000,101,101),
 ('job.vatrogasac.cap',1450,1,10000,1450,1450),
 ('job.vatrogasac.quitPaydays',9,0,100,9,9),
 ('job.vatrogasac.enabled',1,0,1,1,1),
 ('job.vatrogasac.fleetCount',5,1,20,5,5),
 ('job.vatrogasac.taskPay',290,1,450,290,290),
 ('job.zastitar.minLevel',10,0,100,10,10),
 ('job.zastitar.salary',113,1,2000,113,113),
 ('job.zastitar.cap',1600,1,10000,1600,1600),
 ('job.zastitar.quitPaydays',10,0,100,10,10),
 ('job.zastitar.enabled',1,0,1,1,1),
 ('job.zastitar.fleetCount',6,1,20,6,6),
 ('job.zastitar.taskPay',200,1,450,200,200),
 ('job.kamiondzija.minLevel',12,0,100,12,12),
 ('job.kamiondzija.salary',106,1,2000,106,106),
 ('job.kamiondzija.cap',1850,1,10000,1850,1850),
 ('job.kamiondzija.quitPaydays',11,0,100,11,11),
 ('job.kamiondzija.enabled',1,0,1,1,1),
 ('job.kamiondzija.fleetCount',7,1,20,7,7),
 ('job.bankar_transport.minLevel',14,0,100,14,14),
 ('job.bankar_transport.salary',117,1,2000,117,117),
 ('job.bankar_transport.cap',1900,1,10000,1900,1900),
 ('job.bankar_transport.quitPaydays',12,0,100,12,12),
 ('job.bankar_transport.enabled',1,0,1,1,1),
 ('job.bankar_transport.fleetCount',5,1,20,5,5),
 ('job.deejay.minLevel',14,0,100,14,14),
 ('job.deejay.salary',129,1,2000,129,129),
 ('job.deejay.cap',1950,1,10000,1950,1950),
 ('job.deejay.quitPaydays',11,0,100,11,11),
 ('job.deejay.enabled',1,0,1,1,1),
 ('job.deejay.taskPay',390,1,450,390,390),
 ('job.pilot.minLevel',17,0,100,17,17),
 ('job.pilot.salary',147,1,2000,147,147),
 ('job.pilot.cap',2000,1,10000,2000,2000),
 ('job.pilot.quitPaydays',13,0,100,13,13),
 ('job.pilot.enabled',1,0,1,1,1),
 ('job.pilot.fleetCount',5,1,20,5,5),
 ('job.pilot.taskPay',450,1,450,450,450),
 ('vehicle.faggio',800,100,750000,800,800),
 ('vehicle.faggio2',1200,100,750000,1200,1200),
 ('vehicle.faggio3',2200,100,750000,2200,2200),
 ('vehicle.sanchez',3500,100,750000,3500,3500),
 ('vehicle.bati',12000,100,750000,12000,12000),
 ('vehicle.akuma',14000,100,750000,14000,14000),
 ('vehicle.double',18000,100,750000,18000,18000),
 ('vehicle.hakuchou',26000,100,750000,26000,26000),
 ('vehicle.asea',4000,100,750000,4000,4000),
 ('vehicle.blista',4800,100,750000,4800,4800),
 ('vehicle.panto',5200,100,750000,5200,5200),
 ('vehicle.issi2',6500,100,750000,6500,6500),
 ('vehicle.primo',7000,100,750000,7000,7000),
 ('vehicle.emperor',8500,100,750000,8500,8500),
 ('vehicle.dilettante',9000,100,750000,9000,9000),
 ('vehicle.sultan',18000,100,750000,18000,18000),
 ('vehicle.tailgater',22000,100,750000,22000,22000),
 ('vehicle.oracle',24000,100,750000,24000,24000),
 ('vehicle.fugitive',14000,100,750000,14000,14000),
 ('vehicle.intruder',10000,100,750000,10000,10000),
 ('vehicle.schafter2',28000,100,750000,28000,28000),
 ('vehicle.premier',12000,100,750000,12000,12000),
 ('vehicle.granger',28000,100,750000,28000,28000),
 ('vehicle.baller',30000,100,750000,30000,30000),
 ('vehicle.seminole',16000,100,750000,16000,16000),
 ('vehicle.dubsta',35000,100,750000,35000,35000),
 ('vehicle.rocoto',24000,100,750000,24000,24000),
 ('vehicle.elegy2',45000,100,750000,45000,45000),
 ('vehicle.comet2',60000,100,750000,60000,60000),
 ('vehicle.jester',75000,100,750000,75000,75000),
 ('vehicle.massacro',85000,100,750000,85000,85000),
 ('vehicle.feltzer2',55000,100,750000,55000,55000),
 ('vehicle.rapidgt',95000,100,750000,95000,95000),
 ('vehicle.adder',180000,100,750000,180000,180000),
 ('vehicle.zentorno',250000,100,750000,250000,250000),
 ('vehicle.t20',350000,100,750000,350000,350000),
 ('vehicle.osiris',300000,100,750000,300000,300000),
 ('vehicle.entityxf',150000,100,750000,150000,150000),
 ('vehicle.turismor',220000,100,750000,220000,220000),
 ('vehicle.reaper',400000,100,750000,400000,400000),
 ('vehicle.vagner',500000,100,750000,500000,500000),
 ('vehicle.speedo',18000,100,750000,18000,18000),
 ('vehicle.burrito3',16000,100,750000,16000,16000),
 ('vehicle.rumpo',22000,100,750000,22000,22000),
 ('vehicle.bobcatxl',19000,100,750000,19000,19000),
 ('vehicle.bison',24000,100,750000,24000,24000),
 ('vehicle.benson',65000,100,750000,65000,65000),
 ('vehicle.mule',55000,100,750000,55000,55000),
 ('vehicle.tipper',85000,100,750000,85000,85000),
 ('vehicle.flatbed',90000,100,750000,90000,90000),
 ('vehicle.packer',120000,100,750000,120000,120000),
 ('vehicle.phantom',140000,100,750000,140000,140000),
 ('vehicle.bus',95000,100,750000,95000,95000),
 ('vehicle.coach',125000,100,750000,125000,125000),
 ('vehicle.tractor2',18000,100,750000,18000,18000),
 ('vehicle.tractor3',24000,100,750000,24000,24000),
 ('vehicle.dinghy',22000,100,750000,22000,22000),
 ('vehicle.jetmax',45000,100,750000,45000,45000),
 ('vehicle.speeder',70000,100,750000,70000,70000),
 ('vehicle.tropic',35000,100,750000,35000,35000),
 ('vehicle.mammatus',120000,100,750000,120000,120000),
 ('vehicle.cuban800',150000,100,750000,150000,150000),
 ('vehicle.duster',90000,100,750000,90000,90000),
 ('vehicle.frogger',220000,100,750000,220000,220000),
 ('vehicle.maverick',300000,100,750000,300000,300000),
 ('vehicle.voltic',65000,100,750000,65000,65000),
 ('vehicle.surge',26000,100,750000,26000,26000),
 ('vehicle.raiden',78000,100,750000,78000,78000),
 ('eco.unemployment',25,0,500,25,25),
 ('eco.vehicleTax',300,0,2000,300,300),
 ('eco.luxuryTax',500,0,2000,500,500),
 ('eco.propertyTax',200,0,2000,200,200),
 ('eco.privateVehicleTax',100,0,2000,100,100),
 ('eco.savingsRate',50,0,500,50,50),
 ('eco.transferRate',100,0,1000,100,100),
 ('eco.transferMax',50,0,1000,50,50),
 ('eco.credit1',500,0,3000,500,500),
 ('eco.credit2',700,0,3000,700,700),
 ('eco.credit3',900,0,3000,900,900),
 ('eco.credit4',1000,0,3000,1000,1000),
 ('eco.credit5',1200,0,3000,1200,1200),
 ('fine.fines.parking',60,1,10000,60,60),
 ('fine.fines.disturbance',80,1,10000,80,80),
 ('fine.fines.minor_speed',100,1,10000,100,100),
 ('fine.fines.red_light',120,1,10000,120,120),
 ('fine.fines.unregistered',150,1,10000,150,150),
 ('fine.fines.no_license',180,1,10000,180,180),
 ('fine.fines.major_speed',250,1,10000,250,250),
 ('fine.fines.dangerous_driving',300,1,10000,300,300),
 ('fine.fines.collision',400,1,10000,400,400),
 ('fine.fines.dui',450,1,10000,450,450),
 ('fine.fines.evading',500,1,10000,500,500),
 ('fine.crimes.theft',250,1,10000,250,250),
 ('fine.crimes.assault',400,1,10000,400,400),
 ('fine.crimes.burglary',450,1,10000,450,450),
 ('fine.crimes.drugs',550,1,10000,550,550),
 ('fine.crimes.vehicle_theft',650,1,10000,650,650),
 ('fine.crimes.atm',800,1,10000,800,800),
 ('fine.crimes.robbery',850,1,10000,850,850),
 ('fine.crimes.severe',1500,1,10000,1500,1500);
DELIMITER //
CREATE PROCEDURE ub_k4_save(IN p_key VARCHAR(80),IN p_rev BIGINT UNSIGNED,IN p_value INT,IN p_actor VARCHAR(100),IN p_reason VARCHAR(180))
BEGIN
 DECLARE v_rev BIGINT UNSIGNED DEFAULT NULL;DECLARE v_old INT;DECLARE v_min INT;DECLARE v_max INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision,desired_value,min_value,max_value INTO v_rev,v_old,v_min,v_max FROM ub_k4_settings WHERE config_key=p_key FOR UPDATE;
 IF v_rev IS NULL OR p_rev IS NULL OR v_rev<>p_rev OR p_value IS NULL OR p_value NOT BETWEEN v_min AND v_max OR p_value=v_old OR p_actor IS NULL OR CHAR_LENGTH(p_actor)<1 OR p_reason IS NULL OR CHAR_LENGTH(p_reason)<3
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale K4 edit';END IF;
 UPDATE ub_k4_settings SET desired_value=p_value,revision=v_rev+1 WHERE config_key=p_key;
 INSERT INTO ub_k4_history(config_key,revision,old_value,new_value,actor,reason,created_at) VALUES(p_key,v_rev+1,v_old,p_value,p_actor,p_reason,UNIX_TIMESTAMP());
 COMMIT;
END//
DELIMITER ;

DROP PROCEDURE IF EXISTS ub_civil_work_finish;
DROP PROCEDURE IF EXISTS ub_armored_deliver;
DELIMITER //
CREATE PROCEDURE ub_civil_work_finish(IN p_key VARCHAR(36),IN p_cid VARCHAR(50),IN p_job VARCHAR(40),IN p_route INT UNSIGNED,IN p_revision BIGINT UNSIGNED,IN p_units INT,IN p_bonus INT)
BEGIN
 DECLARE current_job VARCHAR(40) DEFAULT NULL;DECLARE route_job VARCHAR(40) DEFAULT NULL;DECLARE rev BIGINT DEFAULT NULL;DECLARE enabled_route INT;
 DECLARE earned INT;DECLARE wage INT;DECLARE cap INT;DECLARE paid INT;DECLARE bonus INT;DECLARE freight INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_key IS NULL OR CHAR_LENGTH(p_key)<>36 OR p_cid IS NULL OR p_job IS NULL OR p_route IS NULL OR p_revision IS NULL OR p_units IS NULL OR p_units NOT BETWEEN 1 AND 7 OR p_bonus IS NULL OR p_bonus<0
 OR (p_job<>'ribar' AND p_units<>1) OR (p_bonus<>0 AND NOT ((p_job='ribar' AND p_bonus BETWEEN 150 AND 200) OR (p_job='lovac' AND p_bonus BETWEEN 250 AND 300)))
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid civil task';END IF;
 SELECT job,revision,enabled INTO route_job,rev,enabled_route FROM ub_civil_routes WHERE id=p_route FOR UPDATE;
 SELECT job,earnings INTO current_job,earned FROM ub_job_work WHERE citizenid=p_cid FOR UPDATE;
 IF route_job IS NULL OR route_job<>p_job OR rev<>p_revision OR enabled_route<>1 OR current_job IS NULL OR current_job<>p_job THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid task state';END IF;
 CASE p_job
 WHEN 'cistac' THEN SET wage=40;SET cap=400;
 WHEN 'farmer' THEN SET wage=45;SET cap=450;SET freight=1;
 WHEN 'smecar' THEN SET wage=100;SET cap=500;
 WHEN 'skladistar' THEN SET wage=60;SET cap=600;SET freight=1;
 WHEN 'dostavljac' THEN SET wage=100;SET cap=700;
 WHEN 'gradjevinac' THEN SET wage=75;SET cap=750;
 WHEN 'rudar' THEN SET wage=160;SET cap=800;SET freight=1;
 WHEN 'ribar' THEN SET wage=40*p_units;SET cap=1000;
 WHEN 'postar' THEN SET wage=50;SET cap=1000;
 WHEN 'grobar' THEN SET wage=210;SET cap=1050;
 WHEN 'taxi' THEN SET wage=120;SET cap=1200;
 WHEN 'bus' THEN SET wage=240;SET cap=1200;
 WHEN 'lovac' THEN SET wage=100;SET cap=1500;
 WHEN 'slepa' THEN SET wage=220;SET cap=1100;
 WHEN 'hitna' THEN SET wage=200;SET cap=1600;
 WHEN 'vatrogasac' THEN SET wage=290;SET cap=1450;
 WHEN 'zastitar' THEN SET wage=200;SET cap=1600;
 WHEN 'pilot' THEN SET wage=450;SET cap=2000;
 WHEN 'deejay' THEN SET wage=390;SET cap=1950;
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unsupported civil task';
 END CASE;
 IF (SELECT active_value FROM ub_k4_settings WHERE config_key=CONCAT('job.',p_job,'.enabled'))<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Job disabled';END IF;
 SELECT active_value INTO wage FROM ub_k4_settings WHERE config_key=CONCAT('job.',p_job,'.taskPay');
 IF p_job='ribar' THEN SET wage=wage*p_units;END IF;
 SELECT active_value INTO cap FROM ub_k4_settings WHERE config_key=CONCAT('job.',p_job,'.cap');
 SET paid=LEAST(wage,GREATEST(0,cap-earned));SET bonus=IF(paid>0,p_bonus,0);
 INSERT INTO ub_civil_work_receipts(request_key,citizenid,job,route_id,route_revision,units,normal_pay,bonus_pay,created_at)
 VALUES(p_key,p_cid,p_job,p_route,p_revision,p_units,paid,bonus,UNIX_TIMESTAMP());
 UPDATE ub_job_work SET earnings=earnings+paid,bonus_earnings=bonus_earnings+bonus,freight_units=freight_units+IF(paid>0,freight,0) WHERE citizenid=p_cid;
 COMMIT;
END//
CREATE PROCEDURE ub_armored_deliver(IN p_key VARCHAR(36),IN p_driver VARCHAR(50),IN p_two VARCHAR(50),IN p_three VARCHAR(50))
BEGIN
 DECLARE st VARCHAR(12) DEFAULT NULL;DECLARE driver VARCHAR(50);DECLARE born BIGINT;DECLARE j VARCHAR(40) DEFAULT NULL;DECLARE wage INT;DECLARE cap INT;DECLARE n INT;DECLARE j2 VARCHAR(40) DEFAULT NULL;DECLARE j3 VARCHAR(40) DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_driver IS NULL OR p_key IS NULL OR p_two IS NULL OR p_three IS NULL OR p_driver='' OR p_two=p_driver OR p_three=p_driver OR (p_three<>'' AND p_three=p_two) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid crew';END IF;
 SELECT status,driver_cid,created_at,pay_rate INTO st,driver,born,wage FROM ub_armored_shipments WHERE request_key=p_key FOR UPDATE;
 SELECT job INTO j FROM ub_job_work WHERE citizenid=p_driver FOR UPDATE;
 IF p_two<>'' THEN SELECT job INTO j2 FROM ub_job_work WHERE citizenid=p_two FOR UPDATE;END IF;
 IF p_three<>'' THEN SELECT job INTO j3 FROM ub_job_work WHERE citizenid=p_three FOR UPDATE;END IF;
 IF st IS NULL OR st<>'in_transit' OR driver<>p_driver OR j IS NULL OR j<>'bankar_transport' OR born+1200<UNIX_TIMESTAMP()
 OR NOT EXISTS(SELECT 1 FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_driver AND seat_no=1 AND active_slot=1)
 OR (p_two<>'' AND NOT EXISTS(SELECT 1 FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_two AND seat_no=2 AND active_slot=1))
 OR (p_three<>'' AND NOT EXISTS(SELECT 1 FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_three AND seat_no=3 AND active_slot=1))
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Delivery unavailable';END IF;
 SELECT active_value INTO cap FROM ub_k4_settings WHERE config_key='job.bankar_transport.cap';
 IF (SELECT active_value FROM ub_k4_settings WHERE config_key='job.bankar_transport.enabled')<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Job disabled';END IF;
 -- Lock/update each eligible crew member's job row; snapshot amounts first, then credit once.
 UPDATE ub_armored_crew c JOIN ub_job_work w ON w.citizenid=c.citizenid
 SET c.qualified=1,c.pay_amount=LEAST(wage,GREATEST(0,cap-w.earnings))
 WHERE c.request_key=p_key AND c.active_slot=1 AND c.citizenid IN(p_driver,p_two,p_three) AND w.job='bankar_transport';
 UPDATE ub_job_work w JOIN ub_armored_crew c ON c.citizenid=w.citizenid
 SET w.earnings=w.earnings+c.pay_amount WHERE c.request_key=p_key AND c.qualified=1 AND c.active_slot=1 AND w.job='bankar_transport';
 SELECT pay_amount INTO n FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_driver;
 UPDATE ub_armored_crew SET active_slot=NULL WHERE request_key=p_key;
 UPDATE ub_armored_shipments SET status='delivered',driver_pay=n,finished_at=UNIX_TIMESTAMP() WHERE request_key=p_key;
 COMMIT;
END//
DELIMITER ;

-- Asset base prices: immediate, only state-owned independently purchasable assets.
-- Row lock + expected price/history revision, existing ownership and pending settlement checks.
CREATE TABLE ub_k4_asset_price_history (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,asset_kind ENUM('property','garage') NOT NULL,asset_id INT UNSIGNED NOT NULL,
 old_price INT UNSIGNED NOT NULL,new_price INT UNSIGNED NOT NULL,actor VARCHAR(100) NOT NULL,reason VARCHAR(180) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_k4_asset_price_lookup(asset_kind,asset_id,id),
 CONSTRAINT ub_k4_asset_price_rule CHECK(new_price BETWEEN 1 AND 750000 AND old_price<>new_price)
) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE ub_k4_asset_price(IN p_kind VARCHAR(12),IN p_id INT UNSIGNED,IN p_price INT UNSIGNED,IN p_expected INT UNSIGNED,IN p_revision BIGINT UNSIGNED,IN p_actor VARCHAR(100),IN p_reason VARCHAR(180))
BEGIN
 DECLARE v_price INT DEFAULT NULL;DECLARE v_owner VARCHAR(50);DECLARE v_type VARCHAR(30);DECLARE v_rev BIGINT UNSIGNED;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_kind IS NULL OR p_kind NOT IN('property','garage') OR p_id IS NULL OR p_id<1 OR p_price IS NULL OR p_price NOT BETWEEN 1 AND 750000 OR p_expected IS NULL OR p_revision IS NULL OR p_actor IS NULL OR CHAR_LENGTH(p_actor)<1 OR p_reason IS NULL OR CHAR_LENGTH(p_reason)<3
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid asset price edit';END IF;
 IF p_kind='property' THEN
  SELECT price,owner,slot_cmd INTO v_price,v_owner,v_type FROM ub_properties WHERE id=p_id FOR UPDATE;
 ELSE
  SELECT price,owner,garage_type INTO v_price,v_owner,v_type FROM ub_garages WHERE id=p_id FOR UPDATE;
 END IF;
 SELECT COALESCE(MAX(id),0) INTO v_rev FROM ub_k4_asset_price_history WHERE asset_kind=p_kind AND asset_id=p_id;
 IF v_price IS NULL OR v_price<0 OR v_price<>p_expected OR p_price=v_price OR v_rev<>p_revision OR COALESCE(v_owner,'')<>'' OR (p_kind='garage' AND (v_type IS NULL OR v_type<>'large_10'))
 OR EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind=p_kind AND asset_id=p_id AND status NOT IN('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_asset_leases WHERE asset_kind=p_kind AND asset_id=p_id AND status='active')
 OR (p_kind='property' AND EXISTS(SELECT 1 FROM ub_job_company_settings WHERE property_id=p_id))
 OR (p_kind='property' AND EXISTS(SELECT 1 FROM ub_business_finance WHERE property_id=p_id AND status NOT IN('complete','cancelled')))
 OR (p_kind='garage' AND EXISTS(SELECT 1 FROM ub_garage_payments WHERE garage_id=p_id AND status NOT IN('complete','cancelled')))
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Asset price stale, owned or transaction pending';END IF;
 IF p_kind='property' THEN UPDATE ub_properties SET price=p_price WHERE id=p_id;
 ELSE UPDATE ub_garages SET price=p_price WHERE id=p_id;END IF;
 INSERT INTO ub_k4_asset_price_history(asset_kind,asset_id,old_price,new_price,actor,reason,created_at) VALUES(p_kind,p_id,v_price,p_price,p_actor,p_reason,UNIX_TIMESTAMP());
 COMMIT;
END//
DELIMITER ;

-- === resources/ub_core/sql/ub_stability_K5.sql ===
-- K5: durable intent for two-leg wallet moves (Qbox persistence remains external).
-- No existing balance, ownership, item or journal row is modified.
CREATE TABLE ub_wallet_moves (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 sender VARCHAR(50) NOT NULL, recipient VARCHAR(50) NOT NULL,
 from_account ENUM('cash','bank') NOT NULL, to_account ENUM('cash','bank') NOT NULL,
 amount INT UNSIGNED NOT NULL, fee INT UNSIGNED NOT NULL DEFAULT 0,
 sender_before BIGINT UNSIGNED NOT NULL, recipient_before BIGINT UNSIGNED NOT NULL,
 status ENUM('prepared','debiting','debited','crediting','credited','completed','rejected','review') NOT NULL DEFAULT 'prepared',
 review_stage VARCHAR(20) NULL,
 caller VARCHAR(64) NOT NULL,
 created_at BIGINT UNSIGNED NOT NULL, updated_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_wallet_moves_sender(sender,status,id),
 INDEX ub_wallet_moves_recipient(recipient,status,id),
 CONSTRAINT ub_wallet_moves_rule CHECK(amount BETWEEN 1 AND 1000000 AND fee<=50 AND sender_before>=amount+fee AND updated_at>=created_at
   AND ((sender=recipient AND from_account<>to_account AND fee=0) OR (sender<>recipient AND from_account='bank' AND to_account='bank'))
   AND ((status='review' AND review_stage IS NOT NULL) OR (status<>'review' AND review_stage IS NULL)))
) ENGINE=InnoDB;

-- === resources/ub_properties/sql/ub_estate_storage_K6.sql ===
-- K6: private storage and safe transactions. Existing safe cash is deliberately not classified as legal.
ALTER TABLE ub_properties ADD COLUMN IF NOT EXISTS safe_cash_legal INT UNSIGNED NOT NULL DEFAULT 0;
CREATE TABLE IF NOT EXISTS ub_estate_storage (
 property_id INT PRIMARY KEY,created_at BIGINT UNSIGNED NOT NULL
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS ub_estate_safe_ops (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,property_id INT NOT NULL,citizenid VARCHAR(50) NOT NULL,
 action ENUM('deposit','withdraw') NOT NULL,amount INT UNSIGNED NOT NULL,legal_amount INT UNSIGNED NOT NULL,
 status ENUM('prepared','executing','wallet_done','complete','cancelled','review') NOT NULL DEFAULT 'prepared',
 active_slot TINYINT UNSIGNED DEFAULT 1,created_at BIGINT UNSIGNED NOT NULL,
 UNIQUE KEY ub_estate_safe_active(property_id,active_slot),INDEX(citizenid,status),
 CONSTRAINT ub_estate_safe_amount CHECK(amount BETWEEN 1 AND 1000000 AND legal_amount<=amount)
) ENGINE=InnoDB;
-- Reserve cash or allocate an active journal under the property row lock.
DROP PROCEDURE IF EXISTS ub_estate_safe_prepare;
DELIMITER //
CREATE PROCEDURE ub_estate_safe_prepare(IN p_id INT,IN p_cid VARCHAR(50),IN p_action VARCHAR(8),IN p_amount INT,IN p_time BIGINT)
BEGIN
 DECLARE c VARCHAR(50); DECLARE x INT; DECLARE l INT; DECLARE s VARCHAR(30);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT owner,safe_cash,safe_cash_legal,slot_cmd INTO c,x,l,s FROM ub_properties WHERE id=p_id FOR UPDATE;
 IF c IS NULL OR c<>p_cid OR s='bizz' OR x<0 OR l<0 OR l>x OR p_amount<1 OR p_amount>1000000 OR
    p_action NOT IN('deposit','withdraw') OR EXISTS(SELECT 1 FROM ub_estate_safe_ops WHERE property_id=p_id AND active_slot=1) OR
    EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=p_id AND status NOT IN('complete','cancelled')) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Safe not available';
 END IF;
 IF p_action='deposit' THEN
  IF x+p_amount>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Safe full'; END IF;
  INSERT INTO ub_estate_safe_ops(property_id,citizenid,action,amount,legal_amount,created_at) VALUES(p_id,p_cid,'deposit',p_amount,p_amount,p_time);
 ELSE
  IF x<p_amount THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Insufficient safe cash'; END IF;
  INSERT INTO ub_estate_safe_ops(property_id,citizenid,action,amount,legal_amount,created_at) VALUES(p_id,p_cid,'withdraw',p_amount,LEAST(l,p_amount),p_time);
  UPDATE ub_properties SET safe_cash=x-p_amount,safe_cash_legal=l-LEAST(l,p_amount) WHERE id=p_id;
 END IF;
 COMMIT;
END//
DELIMITER ;
DROP PROCEDURE IF EXISTS ub_estate_safe_finish;
DELIMITER //
CREATE PROCEDURE ub_estate_safe_finish(IN p_id BIGINT,IN p_cid VARCHAR(50),IN p_finish VARCHAR(10))
BEGIN
 DECLARE n INT; DECLARE a INT; DECLARE l INT; DECLARE k VARCHAR(8); DECLARE s VARCHAR(12); DECLARE c VARCHAR(50);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT property_id,amount,legal_amount,action,status INTO n,a,l,k,s FROM ub_estate_safe_ops WHERE id=p_id AND citizenid=p_cid AND active_slot=1 FOR UPDATE;
 SELECT owner INTO c FROM ub_properties WHERE id=n FOR UPDATE;
 IF c IS NULL OR c<>p_cid OR NOT ((p_finish='complete' AND s='wallet_done') OR (p_finish='cancelled' AND s='prepared')) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid safe state';
 END IF;
 IF (p_finish='complete' AND k='deposit') OR (p_finish='cancelled' AND k='withdraw') THEN
  UPDATE ub_properties SET safe_cash=safe_cash+a,safe_cash_legal=safe_cash_legal+l WHERE id=n;
 END IF;
 UPDATE ub_estate_safe_ops SET status=p_finish,active_slot=NULL WHERE id=p_id AND active_slot=1;
 COMMIT;
END//
DELIMITER ;
