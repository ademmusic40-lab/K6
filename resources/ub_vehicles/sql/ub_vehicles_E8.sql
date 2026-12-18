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
