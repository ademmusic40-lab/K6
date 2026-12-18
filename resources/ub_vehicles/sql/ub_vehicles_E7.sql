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
