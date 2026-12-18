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
