-- F7.1: independent, randomly assigned NPC freight. Apply once after F7; stop server.
ALTER TABLE ub_freight_routes ADD COLUMN contract_type ENUM('stock','npc') NOT NULL DEFAULT 'stock',
 ADD CONSTRAINT ub_freight_route_npc_rule CHECK(contract_type='stock' OR (origin='npc_sender' AND destination='npc_customer' AND quantity=1 AND fuel_station IS NULL));
ALTER TABLE ub_freight_orders ADD COLUMN contract_type ENUM('stock','npc') NOT NULL DEFAULT 'stock',
 ADD INDEX ub_freight_npc_history(worker,contract_type,status,finished_at),
 ADD CONSTRAINT ub_freight_order_npc_rule CHECK(contract_type='stock' OR (origin='npc_sender' AND destination='npc_customer' AND quantity=1 AND fuel_station IS NULL));
-- Draft test points: road-accessible areas must be checked in FXServer. Remap via /teretpunkt.
-- NPC orders use a single sealed consignment, not physical inventory nodes.
INSERT INTO ub_freight_routes(route_key,label,origin,destination,cargo,quantity,payout,model,fuel_station,
 px,py,pz,ph,dx,dy,dz,enabled,contract_type) VALUES
 ('npc_cars','Automobili · Terminal → Paleto Bay','npc_sender','npc_customer','cars',1,420,'tr2',NULL, 926.5,-3064.4,5.9,90, -114.0,6357.0,31.5,1,'npc'),
 ('npc_construction','Građevinski materijal · Elysian Island → Harmony','npc_sender','npc_customer','construction',1,350,'trflat',NULL, 746.0,-2905.0,5.9,180, 556.0,2738.0,42.2,1,'npc'),
 ('npc_furniture','Namještaj · La Mesa → Sandy Shores','npc_sender','npc_customer','furniture',1,320,'trailers2',NULL, 797.0,-1038.0,26.4,90, 1724.0,3600.0,35.5,1,'npc'),
 ('npc_appliances','Bijela tehnika · Cypress Flats → Grapeseed','npc_sender','npc_customer','appliances',1,340,'trailers',NULL, 936.0,-1559.0,30.7,90, 1680.0,4823.0,42.0,1,'npc'),
 ('npc_electronics','Elektronika · LSIA → La Mesa','npc_sender','npc_customer','electronics',1,380,'trailers3',NULL, -1025.0,-2700.0,13.8,150, 795.0,-1110.0,28.5,1,'npc'),
 ('npc_containers','Brodski kontejneri · Terminal → Cypress Flats','npc_sender','npc_customer','containers',1,400,'trailers',NULL, 1138.0,-3092.0,5.9,90, 867.0,-2114.0,30.5,1,'npc'),
 ('npc_frozen','Smrznuta hrana · Elysian Island → Paleto Bay','npc_sender','npc_customer','frozen',1,330,'trailers2',NULL, 680.0,-2776.0,6.0,90, 46.0,6296.0,31.3,1,'npc'),
 ('npc_drinks','Piće · Cypress Flats → Harmony','npc_sender','npc_customer','drinks',1,290,'trailers3',NULL, 884.0,-2175.0,30.5,175, 1190.0,2672.0,37.8,1,'npc'),
 ('npc_farm_eq','Poljoprivredna oprema · Grapeseed → Harmony','npc_sender','npc_customer','farm_eq',1,370,'trflat',NULL, 1700.0,4800.0,42.0,95, 605.0,2755.0,42.0,1,'npc'),
 ('npc_medical','Medicinska oprema · LSIA → Sandy Shores','npc_sender','npc_customer','medical',1,390,'trailers2',NULL, -991.0,-2726.0,13.8,150, 1820.0,3660.0,34.2,1,'npc'),
 ('npc_machinery','Industrijske mašine · La Mesa → Grapeseed','npc_sender','npc_customer','machinery',1,430,'trflat',NULL, 753.0,-1316.0,26.3,90, 1967.0,5178.0,47.9,1,'npc'),
 ('npc_textiles','Tekstil · Harmony → Cypress Flats','npc_sender','npc_customer','textiles',1,280,'trailers',NULL, 590.0,2750.0,42.0,185, 920.0,-2025.0,30.5,1,'npc'),
 ('npc_parts','Automobilski dijelovi · Sandy Shores → La Mesa','npc_sender','npc_customer','parts',1,350,'trailers3',NULL, 1950.0,3720.0,32.0,120, 746.0,-1362.0,26.3,1,'npc'),
 ('npc_recycling','Reciklažni materijal · Paleto Bay → Elysian Island','npc_sender','npc_customer','recycling',1,300,'trailers',NULL, -250.0,6200.0,31.0,135, 663.0,-2690.0,6.1,1,'npc'),
 ('npc_mail','Poštanske pošiljke · Terminal → Sandy Shores','npc_sender','npc_customer','mail',1,320,'trailers2',NULL, 1200.0,-3180.0,5.9,90, 1980.0,3700.0,32.4,1,'npc');
DROP PROCEDURE ub_freight_reserve;
DROP PROCEDURE ub_freight_cancel;
DROP PROCEDURE ub_freight_complete;
DELIMITER $$
CREATE PROCEDURE ub_freight_reserve(IN req CHAR(36),IN cid VARCHAR(50),IN rk VARCHAR(32),IN worker_cap INT)
proc: BEGIN
 DECLARE j VARCHAR(32); DECLARE earn INT; DECLARE orig VARCHAR(32); DECLARE dest VARCHAR(32);
 DECLARE c VARCHAR(16); DECLARE q INT; DECLARE p INT; DECLARE fs VARCHAR(32); DECLARE free_qty DECIMAL(14,4);
 DECLARE v_contract VARCHAR(8);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT job,earnings INTO j,earn FROM ub_job_work WHERE citizenid=cid FOR UPDATE;
 IF j IS NULL OR j<>'kamiondzija' OR earn>=worker_cap THEN ROLLBACK; LEAVE proc; END IF;
 SELECT origin,destination,cargo,quantity,payout,fuel_station,contract_type INTO orig,dest,c,q,p,fs,v_contract FROM ub_freight_routes
  WHERE route_key=rk AND enabled=1 AND px IS NOT NULL AND py IS NOT NULL AND pz IS NOT NULL AND ph IS NOT NULL
  AND dx IS NOT NULL AND dy IS NOT NULL AND dz IS NOT NULL FOR UPDATE;
 IF orig IS NULL OR orig=dest OR q<=0 OR p<=0 OR p>5000 THEN ROLLBACK; LEAVE proc; END IF;
 IF v_contract='stock' THEN
  IF fs IS NULL THEN SELECT capacity-stock-reserved INTO free_qty FROM ub_freight_nodes WHERE node_key=dest AND cargo=c;
  ELSE SELECT capacity-stock INTO free_qty FROM ub_fuel_stock WHERE station=fs AND fuel=c; END IF;
  IF free_qty IS NULL OR free_qty<q THEN ROLLBACK; LEAVE proc; END IF;
  UPDATE ub_freight_nodes SET stock=stock-q,reserved=reserved+q WHERE node_key=orig AND cargo=c AND stock>=q;
  IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
 ELSEIF v_contract='npc' THEN
  IF fs IS NOT NULL OR q<>1 OR orig<>'npc_sender' OR dest<>'npc_customer' THEN ROLLBACK; LEAVE proc; END IF;
  -- Cancellation cooldown survives reconnect/restart; no reroll by spamming cancel.
  IF EXISTS(SELECT 1 FROM ub_freight_orders WHERE worker=cid AND contract_type='npc' AND status='cancelled'
    AND finished_at>CURRENT_TIMESTAMP-INTERVAL 60 SECOND) THEN ROLLBACK; LEAVE proc; END IF;
 ELSE ROLLBACK; LEAVE proc; END IF;
 INSERT INTO ub_freight_orders(request_key,worker,route_key,origin,destination,cargo,quantity,payout,fuel_station,contract_type)
 VALUES(req,cid,rk,orig,dest,c,q,p,fs,v_contract);
 COMMIT;
END$$
CREATE PROCEDURE ub_freight_cancel(IN req CHAR(36))
proc: BEGIN
 DECLARE orig VARCHAR(32); DECLARE c VARCHAR(16); DECLARE q INT; DECLARE v_contract VARCHAR(8);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT origin,cargo,quantity,contract_type INTO orig,c,q,v_contract FROM ub_freight_orders WHERE request_key=req AND status='reserved' FOR UPDATE;
 IF orig IS NULL THEN ROLLBACK; LEAVE proc; END IF;
 IF v_contract='stock' THEN
  UPDATE ub_freight_nodes SET stock=stock+q,reserved=reserved-q WHERE node_key=orig AND cargo=c AND reserved>=q;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Freight reservation missing'; END IF;
 END IF;
 UPDATE ub_freight_orders SET status='cancelled',active_slot=NULL,finished_at=CURRENT_TIMESTAMP WHERE request_key=req;
 COMMIT;
END$$
CREATE PROCEDURE ub_freight_complete(IN req CHAR(36),IN cid VARCHAR(50),IN worker_cap INT)
proc: BEGIN
 DECLARE j VARCHAR(32); DECLARE earn INT; DECLARE orig VARCHAR(32); DECLARE dest VARCHAR(32);
 DECLARE c VARCHAR(16); DECLARE q INT; DECLARE p INT; DECLARE fs VARCHAR(32); DECLARE pay INT; DECLARE v_contract VARCHAR(8);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT job,earnings INTO j,earn FROM ub_job_work WHERE citizenid=cid FOR UPDATE;
 IF j IS NULL OR j<>'kamiondzija' OR earn>=worker_cap THEN ROLLBACK; LEAVE proc; END IF;
 SELECT origin,destination,cargo,quantity,payout,fuel_station,contract_type INTO orig,dest,c,q,p,fs,v_contract FROM ub_freight_orders
 WHERE request_key=req AND worker=cid AND status='reserved' FOR UPDATE;
 IF orig IS NULL THEN ROLLBACK; LEAVE proc; END IF;
 IF v_contract='stock' THEN
  UPDATE ub_freight_nodes SET reserved=reserved-q WHERE node_key=orig AND cargo=c AND reserved>=q;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Freight reservation missing'; END IF;
  IF fs IS NULL THEN
   UPDATE ub_freight_nodes SET stock=stock+q WHERE node_key=dest AND cargo=c AND capacity-stock-reserved>=q;
   IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
  ELSE
   UPDATE ub_fuel_stock SET stock=stock+q WHERE station=fs AND fuel=c AND capacity-stock>=q;
   IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
  END IF;
 ELSEIF v_contract='npc' THEN
  IF fs IS NOT NULL OR q<>1 OR orig<>'npc_sender' OR dest<>'npc_customer' THEN ROLLBACK; LEAVE proc; END IF;
 ELSE ROLLBACK; LEAVE proc; END IF;
 SET pay=LEAST(p,worker_cap-earn);
 UPDATE ub_job_work SET earnings=earnings+pay WHERE citizenid=cid AND job='kamiondzija';
 IF ROW_COUNT()<>1 THEN ROLLBACK; LEAVE proc; END IF;
 UPDATE ub_freight_orders SET status='complete',active_slot=NULL,paid=pay,finished_at=CURRENT_TIMESTAMP WHERE request_key=req;
 COMMIT;
END$$
DELIMITER ;
