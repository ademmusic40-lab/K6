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
