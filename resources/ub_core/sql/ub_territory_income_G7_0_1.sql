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
