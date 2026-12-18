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
