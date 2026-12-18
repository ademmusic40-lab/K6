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
