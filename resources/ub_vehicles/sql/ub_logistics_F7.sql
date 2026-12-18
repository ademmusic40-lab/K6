-- F7 durable freight. Apply once after F6, stopped server.
ALTER TABLE ub_job_work ADD COLUMN freight_units BIGINT UNSIGNED NOT NULL DEFAULT 0;
CREATE TABLE ub_freight_nodes (
 node_key VARCHAR(32) NOT NULL, cargo VARCHAR(16) NOT NULL,
 stock INT UNSIGNED NOT NULL, reserved INT UNSIGNED NOT NULL DEFAULT 0, capacity INT UNSIGNED NOT NULL,
 PRIMARY KEY(node_key,cargo), CONSTRAINT ub_freight_capacity CHECK(stock+reserved<=capacity)
) ENGINE=InnoDB;
CREATE TABLE ub_freight_routes (
 route_key VARCHAR(32) PRIMARY KEY, label VARCHAR(100) NOT NULL, origin VARCHAR(32) NOT NULL,
 destination VARCHAR(32) NOT NULL, cargo VARCHAR(16) NOT NULL, quantity INT UNSIGNED NOT NULL,
 payout INT UNSIGNED NOT NULL, model VARCHAR(32) NOT NULL, fuel_station VARCHAR(32) NULL,
 px DOUBLE NULL, py DOUBLE NULL, pz DOUBLE NULL, ph DOUBLE NULL,
 dx DOUBLE NULL, dy DOUBLE NULL, dz DOUBLE NULL, enabled TINYINT NOT NULL DEFAULT 0
) ENGINE=InnoDB;
CREATE TABLE ub_freight_orders (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, request_key CHAR(36) NOT NULL UNIQUE,
 worker VARCHAR(50) NOT NULL, route_key VARCHAR(32) NOT NULL,
 origin VARCHAR(32) NOT NULL, destination VARCHAR(32) NOT NULL, cargo VARCHAR(16) NOT NULL,
 quantity INT UNSIGNED NOT NULL, payout INT UNSIGNED NOT NULL, fuel_station VARCHAR(32) NULL,
 status ENUM('reserved','complete','cancelled') NOT NULL DEFAULT 'reserved',
 active_slot TINYINT NULL DEFAULT 1, paid INT UNSIGNED NOT NULL DEFAULT 0,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, finished_at TIMESTAMP NULL,
 UNIQUE KEY ub_freight_worker_slot(worker,active_slot), UNIQUE KEY ub_freight_pickup_slot(route_key,active_slot),
 CONSTRAINT ub_freight_state CHECK((status='reserved' AND active_slot IS NOT NULL AND active_slot=1 AND paid=0) OR (status='cancelled' AND active_slot IS NULL AND paid=0) OR (status='complete' AND active_slot IS NULL AND paid>0 AND paid<=payout))
) ENGINE=InnoDB;
CREATE TABLE ub_freight_stock_audit (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, node_key VARCHAR(32) NOT NULL, cargo VARCHAR(16) NOT NULL,
 delta INT NOT NULL, actor VARCHAR(100) NOT NULL, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;
INSERT INTO ub_freight_nodes(node_key,cargo,stock,capacity) VALUES
 ('wood_base','wood',0,180),('sawmill','wood',0,600),
 ('ore_base','ore',0,100),('factory','ore',0,400),
 ('farm_base','produce',0,100),('food_warehouse','produce',0,400),
 ('warehouse','goods',0,100),('city_depot','goods',0,400),
 ('refinery','petrol',6000,20000),('refinery','diesel',6000,20000);
INSERT INTO ub_freight_routes(route_key,label,origin,destination,cargo,quantity,payout,model,fuel_station) VALUES
 ('wood','Balvani: baza drvosječa → pilana','wood_base','sawmill','wood',6,350,'trailerlogs',NULL),
 ('ore','Ruda: rudnik → fabrika','ore_base','factory','ore',5,350,'trailers',NULL),
 ('farm','Poljoprivredni proizvodi → skladište hrane','farm_base','food_warehouse','produce',5,280,'trailers',NULL),
 ('goods','Roba: skladište → gradski depo','warehouse','city_depot','goods',5,300,'trailers2',NULL),
 ('petrol68','Benzin: rafinerija → Route 68','refinery','route68','petrol',1000,400,'tanker','route68'),
 ('diesel68','Dizel: rafinerija → Route 68','refinery','route68','diesel',1000,400,'tanker','route68'),
 ('petrol_davis','Benzin: rafinerija → Davis','refinery','davis','petrol',1000,400,'tanker','davis'),
 ('diesel_davis','Dizel: rafinerija → Davis','refinery','davis','diesel',1000,400,'tanker','davis'),
 ('petrol_sandy','Benzin: rafinerija → Sandy Shores','refinery','sandy','petrol',1000,400,'tanker','sandy'),
 ('diesel_sandy','Dizel: rafinerija → Sandy Shores','refinery','sandy','diesel',1000,400,'tanker','sandy');
DELIMITER $$
CREATE TRIGGER ub_freight_production AFTER UPDATE ON ub_job_work FOR EACH ROW
BEGIN
 DECLARE n VARCHAR(32) DEFAULT NULL; DECLARE c VARCHAR(16);
 DECLARE units INT;
 IF NEW.job=OLD.job AND NEW.earnings>OLD.earnings AND NEW.freight_units>OLD.freight_units THEN
  SET units=LEAST(6,NEW.freight_units-OLD.freight_units);
  CASE NEW.job
   WHEN 'drvosjeca' THEN SET n='wood_base',c='wood';
   WHEN 'rudar' THEN SET n='ore_base',c='ore';
   WHEN 'farmer' THEN SET n='farm_base',c='produce';
   WHEN 'skladistar' THEN SET n='warehouse',c='goods';
   ELSE SET n=NULL;
  END CASE;
  IF n IS NOT NULL THEN
   UPDATE ub_freight_nodes SET stock=stock+LEAST(units,capacity-stock-reserved) WHERE node_key=n AND cargo=c;
  END IF;
 END IF;
END$$
CREATE PROCEDURE ub_freight_reserve(IN req CHAR(36),IN cid VARCHAR(50),IN rk VARCHAR(32),IN worker_cap INT)
proc: BEGIN
 DECLARE j VARCHAR(32); DECLARE earn INT; DECLARE orig VARCHAR(32); DECLARE dest VARCHAR(32);
 DECLARE c VARCHAR(16); DECLARE q INT; DECLARE p INT; DECLARE fs VARCHAR(32); DECLARE free_qty DECIMAL(14,4);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT job,earnings INTO j,earn FROM ub_job_work WHERE citizenid=cid FOR UPDATE;
 IF j IS NULL OR j<>'kamiondzija' OR earn>=worker_cap THEN ROLLBACK; LEAVE proc; END IF;
 SELECT origin,destination,cargo,quantity,payout,fuel_station INTO orig,dest,c,q,p,fs FROM ub_freight_routes
  WHERE route_key=rk AND enabled=1 AND px IS NOT NULL AND py IS NOT NULL AND pz IS NOT NULL AND ph IS NOT NULL
  AND dx IS NOT NULL AND dy IS NOT NULL AND dz IS NOT NULL FOR UPDATE;
 IF orig IS NULL OR orig=dest OR q<=0 OR p<=0 OR p>5000 THEN ROLLBACK; LEAVE proc; END IF;
 IF fs IS NULL THEN SELECT capacity-stock-reserved INTO free_qty FROM ub_freight_nodes WHERE node_key=dest AND cargo=c;
 ELSE SELECT capacity-stock INTO free_qty FROM ub_fuel_stock WHERE station=fs AND fuel=c; END IF;
 IF free_qty IS NULL OR free_qty<q THEN ROLLBACK; LEAVE proc; END IF;
 UPDATE ub_freight_nodes SET stock=stock-q,reserved=reserved+q WHERE node_key=orig AND cargo=c AND stock>=q;
 IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
 INSERT INTO ub_freight_orders(request_key,worker,route_key,origin,destination,cargo,quantity,payout,fuel_station)
 VALUES(req,cid,rk,orig,dest,c,q,p,fs);
 COMMIT;
END$$
CREATE PROCEDURE ub_freight_cancel(IN req CHAR(36))
proc: BEGIN
 DECLARE orig VARCHAR(32); DECLARE c VARCHAR(16); DECLARE q INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT origin,cargo,quantity INTO orig,c,q FROM ub_freight_orders WHERE request_key=req AND status='reserved' FOR UPDATE;
 IF orig IS NULL THEN ROLLBACK; LEAVE proc; END IF;
 UPDATE ub_freight_nodes SET stock=stock+q,reserved=reserved-q WHERE node_key=orig AND cargo=c AND reserved>=q;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Freight reservation missing'; END IF;
 UPDATE ub_freight_orders SET status='cancelled',active_slot=NULL,finished_at=CURRENT_TIMESTAMP WHERE request_key=req;
 COMMIT;
END$$
CREATE PROCEDURE ub_freight_complete(IN req CHAR(36),IN cid VARCHAR(50),IN worker_cap INT)
proc: BEGIN
 DECLARE j VARCHAR(32); DECLARE earn INT; DECLARE orig VARCHAR(32); DECLARE dest VARCHAR(32);
 DECLARE c VARCHAR(16); DECLARE q INT; DECLARE p INT; DECLARE fs VARCHAR(32); DECLARE pay INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT job,earnings INTO j,earn FROM ub_job_work WHERE citizenid=cid FOR UPDATE;
 IF j IS NULL OR j<>'kamiondzija' OR earn>=worker_cap THEN ROLLBACK; LEAVE proc; END IF;
 SELECT origin,destination,cargo,quantity,payout,fuel_station INTO orig,dest,c,q,p,fs FROM ub_freight_orders
 WHERE request_key=req AND worker=cid AND status='reserved' FOR UPDATE;
 IF orig IS NULL THEN ROLLBACK; LEAVE proc; END IF;
 UPDATE ub_freight_nodes SET reserved=reserved-q WHERE node_key=orig AND cargo=c AND reserved>=q;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Freight reservation missing'; END IF;
 IF fs IS NULL THEN
  UPDATE ub_freight_nodes SET stock=stock+q WHERE node_key=dest AND cargo=c AND capacity-stock-reserved>=q;
  IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
 ELSE
  UPDATE ub_fuel_stock SET stock=stock+q WHERE station=fs AND fuel=c AND capacity-stock>=q;
  IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
 END IF;
 SET pay=LEAST(p,worker_cap-earn);
 UPDATE ub_job_work SET earnings=earnings+pay WHERE citizenid=cid AND job='kamiondzija';
 IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
 UPDATE ub_freight_orders SET status='complete',active_slot=NULL,paid=pay,finished_at=CURRENT_TIMESTAMP WHERE request_key=req;
 COMMIT;
END$$
CREATE PROCEDURE ub_freight_adjust(IN n VARCHAR(32),IN c VARCHAR(16),IN qty INT,IN who VARCHAR(100))
proc: BEGIN
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 UPDATE ub_freight_nodes SET stock=CAST(stock AS SIGNED)+qty WHERE node_key=n AND cargo=c
 AND CAST(stock AS SIGNED)+qty>=0 AND CAST(stock AS SIGNED)+qty<=capacity-reserved;
 IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
 INSERT INTO ub_freight_stock_audit(node_key,cargo,delta,actor) VALUES(n,c,qty,who);
 COMMIT;
END$$
DELIMITER ;
