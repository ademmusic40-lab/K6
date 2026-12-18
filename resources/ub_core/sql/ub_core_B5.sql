CREATE TABLE IF NOT EXISTS ub_state_budget (
 id TINYINT UNSIGNED PRIMARY KEY,
 balance BIGINT UNSIGNED NOT NULL,
 reserve_total BIGINT UNSIGNED NOT NULL DEFAULT 0
) ENGINE=InnoDB;
INSERT IGNORE INTO ub_state_budget (id,balance) VALUES (1,500000);
CREATE TABLE IF NOT EXISTS ub_state_ledger (
 reference VARCHAR(120) PRIMARY KEY,
 category VARCHAR(40) NOT NULL,
 amount BIGINT NOT NULL,
 reserve_amount BIGINT UNSIGNED NOT NULL DEFAULT 0,
 resource_name VARCHAR(80) NOT NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;
DROP PROCEDURE IF EXISTS ub_state_post;
DELIMITER $$
CREATE PROCEDURE ub_state_post(IN ref VARCHAR(120), IN cat VARCHAR(40), IN delta BIGINT, IN caller VARCHAR(80), IN allow_reserve BOOLEAN)
proc: BEGIN
 DECLARE bal BIGINT DEFAULT 0;
 DECLARE extra BIGINT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT balance INTO bal FROM ub_state_budget WHERE id=1 FOR UPDATE;
 IF EXISTS (SELECT 1 FROM ub_state_ledger WHERE reference=ref) THEN ROLLBACK; LEAVE proc; END IF;
 IF delta<0 AND bal+delta<0 THEN
  IF NOT allow_reserve THEN ROLLBACK; LEAVE proc; END IF;
  SET extra=-(bal+delta);
 END IF;
 INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(ref,cat,delta,extra,caller);
 UPDATE ub_state_budget SET balance=bal+delta+extra,reserve_total=reserve_total+extra WHERE id=1;
 COMMIT;
END$$
DELIMITER ;
