-- G8.4 fictional inventory packet supply. No recipes or real-world contraband details.
CREATE TABLE ub_illegal_supply_sites (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,label VARCHAR(80) NOT NULL,
 x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,w DOUBLE NOT NULL,
 item_name VARCHAR(80) NOT NULL,unit_price INT UNSIGNED NOT NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 0,revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 CONSTRAINT ub_supply_rp_site_rule CHECK(enabled IN(0,1) AND revision>=1 AND unit_price BETWEEN 1 AND 99 AND item_name IN('weed_bag','weed_pooch','coke_bag','cocaine_bag','coke_pooch','meth_bag','meth_pooch','heroin_bag'))
) ENGINE=InnoDB;
CREATE TABLE ub_illegal_supply_receipts (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,request_key VARCHAR(100) NOT NULL UNIQUE,
 citizenid VARCHAR(50) NOT NULL,org_id INT UNSIGNED NOT NULL,site_id INT UNSIGNED NOT NULL,
 payday_key BIGINT NOT NULL,item_name VARCHAR(80) NOT NULL,quantity INT UNSIGNED NOT NULL,unit_price INT UNSIGNED NOT NULL,amount INT UNSIGNED NOT NULL,
 status ENUM('reserved','debiting','debited','granting','completed','rejected','review') NOT NULL DEFAULT 'reserved',
 created_at BIGINT UNSIGNED NOT NULL,completed_at BIGINT UNSIGNED NULL,
 INDEX ub_supply_rp_period(citizenid,payday_key),INDEX ub_supply_rp_pending(citizenid,status),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),FOREIGN KEY(site_id) REFERENCES ub_illegal_supply_sites(id),
 CONSTRAINT ub_supply_rp_receipt_rule CHECK(quantity BETWEEN 1 AND 5 AND unit_price BETWEEN 1 AND 99 AND amount=quantity*unit_price AND ((completed_at IS NOT NULL AND status='completed') OR (completed_at IS NULL AND status<>'completed')))
) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE ub_illegal_supply_prepare(IN p_key VARCHAR(100),IN p_actor VARCHAR(50),IN p_org INT UNSIGNED,IN p_site INT UNSIGNED,IN p_revision BIGINT UNSIGNED,IN p_qty INT UNSIGNED)
BEGIN
 DECLARE lvl INT DEFAULT NULL;DECLARE r VARCHAR(24) DEFAULT NULL;DECLARE p INT DEFAULT NULL;DECLARE item VARCHAR(80);DECLARE pr BIGINT;DECLARE used INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT level INTO lvl FROM ub_players_meta WHERE citizenid=p_actor FOR UPDATE;
 SELECT role INTO r FROM ub_illegal_specializations WHERE citizenid=p_actor FOR UPDATE;
 SELECT unit_price,item_name INTO p,item FROM ub_illegal_supply_sites WHERE id=p_site AND enabled=1 AND revision=p_revision FOR UPDATE;
 IF p_key IS NULL OR p_qty IS NULL OR p_qty NOT BETWEEN 1 AND 5 OR lvl IS NULL OR lvl<6 OR r IS NULL OR r<>'diler_droge' OR p IS NULL
 OR NOT EXISTS(SELECT 1 FROM ub_org_members m JOIN ub_organizations o ON o.id=m.org_id WHERE m.citizenid=p_actor AND o.id=p_org AND o.kind='gang' AND o.enabled=1)
 OR NOT EXISTS(SELECT 1 FROM ub_illegal_supply_sites s JOIN ub_crime_zones z ON z.enabled=1 AND z.owner_org=p_org AND POW(s.x-z.x,2)+POW(s.y-z.y,2)<=POW(z.radius,2) AND ABS(s.z-z.z)<=12 WHERE s.id=p_site)
 OR EXISTS(SELECT 1 FROM ub_payday_runs WHERE citizenid=p_actor AND status='pending')
 OR EXISTS(SELECT 1 FROM ub_illegal_supply_receipts WHERE citizenid=p_actor AND status IN('reserved','debiting','debited','granting','review')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Supply eligibility or unresolved receipt';END IF;
 SELECT COALESCE(MAX(hour_id),-1) INTO pr FROM ub_payday_runs WHERE citizenid=p_actor AND status='completed';
 SELECT COALESCE(SUM(quantity),0) INTO used FROM ub_illegal_supply_receipts WHERE citizenid=p_actor AND payday_key=pr AND status<>'rejected';
 IF used+p_qty>15 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Supply payday limit';END IF;
 INSERT INTO ub_illegal_supply_receipts(request_key,citizenid,org_id,site_id,payday_key,item_name,quantity,unit_price,amount,created_at)
 VALUES(p_key,p_actor,p_org,p_site,pr,item,p_qty,p*p_qty,UNIX_TIMESTAMP());
 COMMIT;
END//
DELIMITER ;
