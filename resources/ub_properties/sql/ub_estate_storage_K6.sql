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
