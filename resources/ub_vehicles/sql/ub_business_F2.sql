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
