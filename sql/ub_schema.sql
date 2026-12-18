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
