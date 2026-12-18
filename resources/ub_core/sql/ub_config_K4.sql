-- K4: approved setting catalog, desired/active values, optimistic revision, transactional audit.
CREATE TABLE ub_k4_settings (
 config_key VARCHAR(80) PRIMARY KEY, default_value INT UNSIGNED NOT NULL,
 min_value INT UNSIGNED NOT NULL,max_value INT UNSIGNED NOT NULL,
 active_value INT UNSIGNED NOT NULL,desired_value INT UNSIGNED NOT NULL,
 revision BIGINT UNSIGNED NOT NULL DEFAULT 0,active_revision BIGINT UNSIGNED NOT NULL DEFAULT 0,
 CONSTRAINT ub_k4_setting_rule CHECK(min_value<=default_value AND default_value<=max_value AND active_value BETWEEN min_value AND max_value AND desired_value BETWEEN min_value AND max_value AND active_revision<=revision)
) ENGINE=InnoDB;
CREATE TABLE ub_k4_history (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,config_key VARCHAR(80) NOT NULL,
 revision BIGINT UNSIGNED NOT NULL,old_value INT UNSIGNED NOT NULL,new_value INT UNSIGNED NOT NULL,
 actor VARCHAR(100) NOT NULL,reason VARCHAR(180) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 UNIQUE KEY ub_k4_history_revision(config_key,revision),FOREIGN KEY(config_key) REFERENCES ub_k4_settings(config_key)
) ENGINE=InnoDB;
INSERT INTO ub_k4_settings(config_key,default_value,min_value,max_value,active_value,desired_value) VALUES
 ('job.farmer.minLevel',0,0,100,0,0),
 ('job.farmer.salary',34,1,2000,34,34),
 ('job.farmer.cap',450,1,10000,450,450),
 ('job.farmer.quitPaydays',3,0,100,3,3),
 ('job.farmer.enabled',1,0,1,1,1),
 ('job.farmer.fleetCount',9,1,20,9,9),
 ('job.farmer.taskPay',45,1,450,45,45),
 ('job.cistac.minLevel',0,0,100,0,0),
 ('job.cistac.salary',38,1,2000,38,38),
 ('job.cistac.cap',400,1,10000,400,400),
 ('job.cistac.quitPaydays',4,0,100,4,4),
 ('job.cistac.enabled',1,0,1,1,1),
 ('job.cistac.taskPay',40,1,450,40,40),
 ('job.smecar.minLevel',1,0,100,1,1),
 ('job.smecar.salary',43,1,2000,43,43),
 ('job.smecar.cap',500,1,10000,500,500),
 ('job.smecar.quitPaydays',4,0,100,4,4),
 ('job.smecar.enabled',1,0,1,1,1),
 ('job.smecar.fleetCount',8,1,20,8,8),
 ('job.smecar.taskPay',100,1,450,100,100),
 ('job.vrtlar.minLevel',1,0,100,1,1),
 ('job.vrtlar.salary',41,1,2000,41,41),
 ('job.vrtlar.cap',550,1,10000,550,550),
 ('job.vrtlar.quitPaydays',5,0,100,5,5),
 ('job.vrtlar.enabled',1,0,1,1,1),
 ('job.vrtlar.fleetCount',8,1,20,8,8),
 ('job.skladistar.minLevel',2,0,100,2,2),
 ('job.skladistar.salary',52,1,2000,52,52),
 ('job.skladistar.cap',600,1,10000,600,600),
 ('job.skladistar.quitPaydays',5,0,100,5,5),
 ('job.skladistar.enabled',1,0,1,1,1),
 ('job.skladistar.fleetCount',9,1,20,9,9),
 ('job.skladistar.taskPay',60,1,450,60,60),
 ('job.dostavljac.minLevel',2,0,100,2,2),
 ('job.dostavljac.salary',47,1,2000,47,47),
 ('job.dostavljac.cap',700,1,10000,700,700),
 ('job.dostavljac.quitPaydays',5,0,100,5,5),
 ('job.dostavljac.enabled',1,0,1,1,1),
 ('job.dostavljac.fleetCount',9,1,20,9,9),
 ('job.dostavljac.taskPay',100,1,450,100,100),
 ('job.gradjevinac.minLevel',3,0,100,3,3),
 ('job.gradjevinac.salary',61,1,2000,61,61),
 ('job.gradjevinac.cap',750,1,10000,750,750),
 ('job.gradjevinac.quitPaydays',5,0,100,5,5),
 ('job.gradjevinac.enabled',1,0,1,1,1),
 ('job.gradjevinac.taskPay',75,1,450,75,75),
 ('job.mehanicar.minLevel',3,0,100,3,3),
 ('job.mehanicar.salary',49,1,2000,49,49),
 ('job.mehanicar.cap',700,1,10000,700,700),
 ('job.mehanicar.quitPaydays',6,0,100,6,6),
 ('job.mehanicar.enabled',1,0,1,1,1),
 ('job.mehanicar.fleetCount',8,1,20,8,8),
 ('job.mehanicar.taskPay',100,1,450,100,100),
 ('job.rudar.minLevel',4,0,100,4,4),
 ('job.rudar.salary',67,1,2000,67,67),
 ('job.rudar.cap',800,1,10000,800,800),
 ('job.rudar.quitPaydays',6,0,100,6,6),
 ('job.rudar.enabled',1,0,1,1,1),
 ('job.rudar.fleetCount',7,1,20,7,7),
 ('job.rudar.taskPay',160,1,450,160,160),
 ('job.ribar.minLevel',5,0,100,5,5),
 ('job.ribar.salary',72,1,2000,72,72),
 ('job.ribar.cap',1000,1,10000,1000,1000),
 ('job.ribar.quitPaydays',7,0,100,7,7),
 ('job.ribar.enabled',1,0,1,1,1),
 ('job.ribar.fleetCount',8,1,20,8,8),
 ('job.ribar.taskPay',40,1,64,40,40),
 ('job.slepa.minLevel',5,0,100,5,5),
 ('job.slepa.salary',69,1,2000,69,69),
 ('job.slepa.cap',1100,1,10000,1100,1100),
 ('job.slepa.quitPaydays',6,0,100,6,6),
 ('job.slepa.enabled',1,0,1,1,1),
 ('job.slepa.fleetCount',6,1,20,6,6),
 ('job.slepa.taskPay',220,1,450,220,220),
 ('job.postar.minLevel',6,0,100,6,6),
 ('job.postar.salary',79,1,2000,79,79),
 ('job.postar.cap',1000,1,10000,1000,1000),
 ('job.postar.quitPaydays',7,0,100,7,7),
 ('job.postar.enabled',1,0,1,1,1),
 ('job.postar.fleetCount',7,1,20,7,7),
 ('job.postar.taskPay',50,1,450,50,50),
 ('job.grobar.minLevel',6,0,100,6,6),
 ('job.grobar.salary',73,1,2000,73,73),
 ('job.grobar.cap',1050,1,10000,1050,1050),
 ('job.grobar.quitPaydays',7,0,100,7,7),
 ('job.grobar.enabled',1,0,1,1,1),
 ('job.grobar.fleetCount',5,1,20,5,5),
 ('job.grobar.taskPay',210,1,450,210,210),
 ('job.taxi.minLevel',7,0,100,7,7),
 ('job.taxi.salary',76,1,2000,76,76),
 ('job.taxi.cap',1200,1,10000,1200,1200),
 ('job.taxi.quitPaydays',6,0,100,6,6),
 ('job.taxi.enabled',1,0,1,1,1),
 ('job.taxi.fleetCount',10,1,20,10,10),
 ('job.taxi.taskPay',120,1,450,120,120),
 ('job.bus.minLevel',8,0,100,8,8),
 ('job.bus.salary',83,1,2000,83,83),
 ('job.bus.cap',1200,1,10000,1200,1200),
 ('job.bus.quitPaydays',8,0,100,8,8),
 ('job.bus.enabled',1,0,1,1,1),
 ('job.bus.fleetCount',6,1,20,6,6),
 ('job.bus.taskPay',240,1,450,240,240),
 ('job.drvosjeca.minLevel',8,0,100,8,8),
 ('job.drvosjeca.salary',81,1,2000,81,81),
 ('job.drvosjeca.cap',1350,1,10000,1350,1350),
 ('job.drvosjeca.quitPaydays',8,0,100,8,8),
 ('job.drvosjeca.enabled',1,0,1,1,1),
 ('job.drvosjeca.fleetCount',7,1,20,7,7),
 ('job.drvosjeca.taskPay',150,1,450,150,150),
 ('job.lovac.minLevel',8,0,100,8,8),
 ('job.lovac.salary',67,1,2000,67,67),
 ('job.lovac.cap',1500,1,10000,1500,1500),
 ('job.lovac.quitPaydays',8,0,100,8,8),
 ('job.lovac.enabled',1,0,1,1,1),
 ('job.lovac.fleetCount',6,1,20,6,6),
 ('job.lovac.taskPay',100,1,450,100,100),
 ('job.hitna.minLevel',9,0,100,9,9),
 ('job.hitna.salary',98,1,2000,98,98),
 ('job.hitna.cap',1600,1,10000,1600,1600),
 ('job.hitna.quitPaydays',10,0,100,10,10),
 ('job.hitna.enabled',1,0,1,1,1),
 ('job.hitna.fleetCount',7,1,20,7,7),
 ('job.hitna.taskPay',200,1,450,200,200),
 ('job.vatrogasac.minLevel',9,0,100,9,9),
 ('job.vatrogasac.salary',101,1,2000,101,101),
 ('job.vatrogasac.cap',1450,1,10000,1450,1450),
 ('job.vatrogasac.quitPaydays',9,0,100,9,9),
 ('job.vatrogasac.enabled',1,0,1,1,1),
 ('job.vatrogasac.fleetCount',5,1,20,5,5),
 ('job.vatrogasac.taskPay',290,1,450,290,290),
 ('job.zastitar.minLevel',10,0,100,10,10),
 ('job.zastitar.salary',113,1,2000,113,113),
 ('job.zastitar.cap',1600,1,10000,1600,1600),
 ('job.zastitar.quitPaydays',10,0,100,10,10),
 ('job.zastitar.enabled',1,0,1,1,1),
 ('job.zastitar.fleetCount',6,1,20,6,6),
 ('job.zastitar.taskPay',200,1,450,200,200),
 ('job.kamiondzija.minLevel',12,0,100,12,12),
 ('job.kamiondzija.salary',106,1,2000,106,106),
 ('job.kamiondzija.cap',1850,1,10000,1850,1850),
 ('job.kamiondzija.quitPaydays',11,0,100,11,11),
 ('job.kamiondzija.enabled',1,0,1,1,1),
 ('job.kamiondzija.fleetCount',7,1,20,7,7),
 ('job.bankar_transport.minLevel',14,0,100,14,14),
 ('job.bankar_transport.salary',117,1,2000,117,117),
 ('job.bankar_transport.cap',1900,1,10000,1900,1900),
 ('job.bankar_transport.quitPaydays',12,0,100,12,12),
 ('job.bankar_transport.enabled',1,0,1,1,1),
 ('job.bankar_transport.fleetCount',5,1,20,5,5),
 ('job.deejay.minLevel',14,0,100,14,14),
 ('job.deejay.salary',129,1,2000,129,129),
 ('job.deejay.cap',1950,1,10000,1950,1950),
 ('job.deejay.quitPaydays',11,0,100,11,11),
 ('job.deejay.enabled',1,0,1,1,1),
 ('job.deejay.taskPay',390,1,450,390,390),
 ('job.pilot.minLevel',17,0,100,17,17),
 ('job.pilot.salary',147,1,2000,147,147),
 ('job.pilot.cap',2000,1,10000,2000,2000),
 ('job.pilot.quitPaydays',13,0,100,13,13),
 ('job.pilot.enabled',1,0,1,1,1),
 ('job.pilot.fleetCount',5,1,20,5,5),
 ('job.pilot.taskPay',450,1,450,450,450),
 ('vehicle.faggio',800,100,750000,800,800),
 ('vehicle.faggio2',1200,100,750000,1200,1200),
 ('vehicle.faggio3',2200,100,750000,2200,2200),
 ('vehicle.sanchez',3500,100,750000,3500,3500),
 ('vehicle.bati',12000,100,750000,12000,12000),
 ('vehicle.akuma',14000,100,750000,14000,14000),
 ('vehicle.double',18000,100,750000,18000,18000),
 ('vehicle.hakuchou',26000,100,750000,26000,26000),
 ('vehicle.asea',4000,100,750000,4000,4000),
 ('vehicle.blista',4800,100,750000,4800,4800),
 ('vehicle.panto',5200,100,750000,5200,5200),
 ('vehicle.issi2',6500,100,750000,6500,6500),
 ('vehicle.primo',7000,100,750000,7000,7000),
 ('vehicle.emperor',8500,100,750000,8500,8500),
 ('vehicle.dilettante',9000,100,750000,9000,9000),
 ('vehicle.sultan',18000,100,750000,18000,18000),
 ('vehicle.tailgater',22000,100,750000,22000,22000),
 ('vehicle.oracle',24000,100,750000,24000,24000),
 ('vehicle.fugitive',14000,100,750000,14000,14000),
 ('vehicle.intruder',10000,100,750000,10000,10000),
 ('vehicle.schafter2',28000,100,750000,28000,28000),
 ('vehicle.premier',12000,100,750000,12000,12000),
 ('vehicle.granger',28000,100,750000,28000,28000),
 ('vehicle.baller',30000,100,750000,30000,30000),
 ('vehicle.seminole',16000,100,750000,16000,16000),
 ('vehicle.dubsta',35000,100,750000,35000,35000),
 ('vehicle.rocoto',24000,100,750000,24000,24000),
 ('vehicle.elegy2',45000,100,750000,45000,45000),
 ('vehicle.comet2',60000,100,750000,60000,60000),
 ('vehicle.jester',75000,100,750000,75000,75000),
 ('vehicle.massacro',85000,100,750000,85000,85000),
 ('vehicle.feltzer2',55000,100,750000,55000,55000),
 ('vehicle.rapidgt',95000,100,750000,95000,95000),
 ('vehicle.adder',180000,100,750000,180000,180000),
 ('vehicle.zentorno',250000,100,750000,250000,250000),
 ('vehicle.t20',350000,100,750000,350000,350000),
 ('vehicle.osiris',300000,100,750000,300000,300000),
 ('vehicle.entityxf',150000,100,750000,150000,150000),
 ('vehicle.turismor',220000,100,750000,220000,220000),
 ('vehicle.reaper',400000,100,750000,400000,400000),
 ('vehicle.vagner',500000,100,750000,500000,500000),
 ('vehicle.speedo',18000,100,750000,18000,18000),
 ('vehicle.burrito3',16000,100,750000,16000,16000),
 ('vehicle.rumpo',22000,100,750000,22000,22000),
 ('vehicle.bobcatxl',19000,100,750000,19000,19000),
 ('vehicle.bison',24000,100,750000,24000,24000),
 ('vehicle.benson',65000,100,750000,65000,65000),
 ('vehicle.mule',55000,100,750000,55000,55000),
 ('vehicle.tipper',85000,100,750000,85000,85000),
 ('vehicle.flatbed',90000,100,750000,90000,90000),
 ('vehicle.packer',120000,100,750000,120000,120000),
 ('vehicle.phantom',140000,100,750000,140000,140000),
 ('vehicle.bus',95000,100,750000,95000,95000),
 ('vehicle.coach',125000,100,750000,125000,125000),
 ('vehicle.tractor2',18000,100,750000,18000,18000),
 ('vehicle.tractor3',24000,100,750000,24000,24000),
 ('vehicle.dinghy',22000,100,750000,22000,22000),
 ('vehicle.jetmax',45000,100,750000,45000,45000),
 ('vehicle.speeder',70000,100,750000,70000,70000),
 ('vehicle.tropic',35000,100,750000,35000,35000),
 ('vehicle.mammatus',120000,100,750000,120000,120000),
 ('vehicle.cuban800',150000,100,750000,150000,150000),
 ('vehicle.duster',90000,100,750000,90000,90000),
 ('vehicle.frogger',220000,100,750000,220000,220000),
 ('vehicle.maverick',300000,100,750000,300000,300000),
 ('vehicle.voltic',65000,100,750000,65000,65000),
 ('vehicle.surge',26000,100,750000,26000,26000),
 ('vehicle.raiden',78000,100,750000,78000,78000),
 ('eco.unemployment',25,0,500,25,25),
 ('eco.vehicleTax',300,0,2000,300,300),
 ('eco.luxuryTax',500,0,2000,500,500),
 ('eco.propertyTax',200,0,2000,200,200),
 ('eco.privateVehicleTax',100,0,2000,100,100),
 ('eco.savingsRate',50,0,500,50,50),
 ('eco.transferRate',100,0,1000,100,100),
 ('eco.transferMax',50,0,1000,50,50),
 ('eco.credit1',500,0,3000,500,500),
 ('eco.credit2',700,0,3000,700,700),
 ('eco.credit3',900,0,3000,900,900),
 ('eco.credit4',1000,0,3000,1000,1000),
 ('eco.credit5',1200,0,3000,1200,1200),
 ('fine.fines.parking',60,1,10000,60,60),
 ('fine.fines.disturbance',80,1,10000,80,80),
 ('fine.fines.minor_speed',100,1,10000,100,100),
 ('fine.fines.red_light',120,1,10000,120,120),
 ('fine.fines.unregistered',150,1,10000,150,150),
 ('fine.fines.no_license',180,1,10000,180,180),
 ('fine.fines.major_speed',250,1,10000,250,250),
 ('fine.fines.dangerous_driving',300,1,10000,300,300),
 ('fine.fines.collision',400,1,10000,400,400),
 ('fine.fines.dui',450,1,10000,450,450),
 ('fine.fines.evading',500,1,10000,500,500),
 ('fine.crimes.theft',250,1,10000,250,250),
 ('fine.crimes.assault',400,1,10000,400,400),
 ('fine.crimes.burglary',450,1,10000,450,450),
 ('fine.crimes.drugs',550,1,10000,550,550),
 ('fine.crimes.vehicle_theft',650,1,10000,650,650),
 ('fine.crimes.atm',800,1,10000,800,800),
 ('fine.crimes.robbery',850,1,10000,850,850),
 ('fine.crimes.severe',1500,1,10000,1500,1500);
DELIMITER //
CREATE PROCEDURE ub_k4_save(IN p_key VARCHAR(80),IN p_rev BIGINT UNSIGNED,IN p_value INT,IN p_actor VARCHAR(100),IN p_reason VARCHAR(180))
BEGIN
 DECLARE v_rev BIGINT UNSIGNED DEFAULT NULL;DECLARE v_old INT;DECLARE v_min INT;DECLARE v_max INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision,desired_value,min_value,max_value INTO v_rev,v_old,v_min,v_max FROM ub_k4_settings WHERE config_key=p_key FOR UPDATE;
 IF v_rev IS NULL OR p_rev IS NULL OR v_rev<>p_rev OR p_value IS NULL OR p_value NOT BETWEEN v_min AND v_max OR p_value=v_old OR p_actor IS NULL OR CHAR_LENGTH(p_actor)<1 OR p_reason IS NULL OR CHAR_LENGTH(p_reason)<3
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale K4 edit';END IF;
 UPDATE ub_k4_settings SET desired_value=p_value,revision=v_rev+1 WHERE config_key=p_key;
 INSERT INTO ub_k4_history(config_key,revision,old_value,new_value,actor,reason,created_at) VALUES(p_key,v_rev+1,v_old,p_value,p_actor,p_reason,UNIX_TIMESTAMP());
 COMMIT;
END//
DELIMITER ;

DROP PROCEDURE IF EXISTS ub_civil_work_finish;
DROP PROCEDURE IF EXISTS ub_armored_deliver;
DELIMITER //
CREATE PROCEDURE ub_civil_work_finish(IN p_key VARCHAR(36),IN p_cid VARCHAR(50),IN p_job VARCHAR(40),IN p_route INT UNSIGNED,IN p_revision BIGINT UNSIGNED,IN p_units INT,IN p_bonus INT)
BEGIN
 DECLARE current_job VARCHAR(40) DEFAULT NULL;DECLARE route_job VARCHAR(40) DEFAULT NULL;DECLARE rev BIGINT DEFAULT NULL;DECLARE enabled_route INT;
 DECLARE earned INT;DECLARE wage INT;DECLARE cap INT;DECLARE paid INT;DECLARE bonus INT;DECLARE freight INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_key IS NULL OR CHAR_LENGTH(p_key)<>36 OR p_cid IS NULL OR p_job IS NULL OR p_route IS NULL OR p_revision IS NULL OR p_units IS NULL OR p_units NOT BETWEEN 1 AND 7 OR p_bonus IS NULL OR p_bonus<0
 OR (p_job<>'ribar' AND p_units<>1) OR (p_bonus<>0 AND NOT ((p_job='ribar' AND p_bonus BETWEEN 150 AND 200) OR (p_job='lovac' AND p_bonus BETWEEN 250 AND 300)))
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid civil task';END IF;
 SELECT job,revision,enabled INTO route_job,rev,enabled_route FROM ub_civil_routes WHERE id=p_route FOR UPDATE;
 SELECT job,earnings INTO current_job,earned FROM ub_job_work WHERE citizenid=p_cid FOR UPDATE;
 IF route_job IS NULL OR route_job<>p_job OR rev<>p_revision OR enabled_route<>1 OR current_job IS NULL OR current_job<>p_job THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid task state';END IF;
 CASE p_job
 WHEN 'cistac' THEN SET wage=40;SET cap=400;
 WHEN 'farmer' THEN SET wage=45;SET cap=450;SET freight=1;
 WHEN 'smecar' THEN SET wage=100;SET cap=500;
 WHEN 'skladistar' THEN SET wage=60;SET cap=600;SET freight=1;
 WHEN 'dostavljac' THEN SET wage=100;SET cap=700;
 WHEN 'gradjevinac' THEN SET wage=75;SET cap=750;
 WHEN 'rudar' THEN SET wage=160;SET cap=800;SET freight=1;
 WHEN 'ribar' THEN SET wage=40*p_units;SET cap=1000;
 WHEN 'postar' THEN SET wage=50;SET cap=1000;
 WHEN 'grobar' THEN SET wage=210;SET cap=1050;
 WHEN 'taxi' THEN SET wage=120;SET cap=1200;
 WHEN 'bus' THEN SET wage=240;SET cap=1200;
 WHEN 'lovac' THEN SET wage=100;SET cap=1500;
 WHEN 'slepa' THEN SET wage=220;SET cap=1100;
 WHEN 'hitna' THEN SET wage=200;SET cap=1600;
 WHEN 'vatrogasac' THEN SET wage=290;SET cap=1450;
 WHEN 'zastitar' THEN SET wage=200;SET cap=1600;
 WHEN 'pilot' THEN SET wage=450;SET cap=2000;
 WHEN 'deejay' THEN SET wage=390;SET cap=1950;
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unsupported civil task';
 END CASE;
 IF (SELECT active_value FROM ub_k4_settings WHERE config_key=CONCAT('job.',p_job,'.enabled'))<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Job disabled';END IF;
 SELECT active_value INTO wage FROM ub_k4_settings WHERE config_key=CONCAT('job.',p_job,'.taskPay');
 IF p_job='ribar' THEN SET wage=wage*p_units;END IF;
 SELECT active_value INTO cap FROM ub_k4_settings WHERE config_key=CONCAT('job.',p_job,'.cap');
 SET paid=LEAST(wage,GREATEST(0,cap-earned));SET bonus=IF(paid>0,p_bonus,0);
 INSERT INTO ub_civil_work_receipts(request_key,citizenid,job,route_id,route_revision,units,normal_pay,bonus_pay,created_at)
 VALUES(p_key,p_cid,p_job,p_route,p_revision,p_units,paid,bonus,UNIX_TIMESTAMP());
 UPDATE ub_job_work SET earnings=earnings+paid,bonus_earnings=bonus_earnings+bonus,freight_units=freight_units+IF(paid>0,freight,0) WHERE citizenid=p_cid;
 COMMIT;
END//
CREATE PROCEDURE ub_armored_deliver(IN p_key VARCHAR(36),IN p_driver VARCHAR(50),IN p_two VARCHAR(50),IN p_three VARCHAR(50))
BEGIN
 DECLARE st VARCHAR(12) DEFAULT NULL;DECLARE driver VARCHAR(50);DECLARE born BIGINT;DECLARE j VARCHAR(40) DEFAULT NULL;DECLARE wage INT;DECLARE cap INT;DECLARE n INT;DECLARE j2 VARCHAR(40) DEFAULT NULL;DECLARE j3 VARCHAR(40) DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_driver IS NULL OR p_key IS NULL OR p_two IS NULL OR p_three IS NULL OR p_driver='' OR p_two=p_driver OR p_three=p_driver OR (p_three<>'' AND p_three=p_two) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid crew';END IF;
 SELECT status,driver_cid,created_at,pay_rate INTO st,driver,born,wage FROM ub_armored_shipments WHERE request_key=p_key FOR UPDATE;
 SELECT job INTO j FROM ub_job_work WHERE citizenid=p_driver FOR UPDATE;
 IF p_two<>'' THEN SELECT job INTO j2 FROM ub_job_work WHERE citizenid=p_two FOR UPDATE;END IF;
 IF p_three<>'' THEN SELECT job INTO j3 FROM ub_job_work WHERE citizenid=p_three FOR UPDATE;END IF;
 IF st IS NULL OR st<>'in_transit' OR driver<>p_driver OR j IS NULL OR j<>'bankar_transport' OR born+1200<UNIX_TIMESTAMP()
 OR NOT EXISTS(SELECT 1 FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_driver AND seat_no=1 AND active_slot=1)
 OR (p_two<>'' AND NOT EXISTS(SELECT 1 FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_two AND seat_no=2 AND active_slot=1))
 OR (p_three<>'' AND NOT EXISTS(SELECT 1 FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_three AND seat_no=3 AND active_slot=1))
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Delivery unavailable';END IF;
 SELECT active_value INTO cap FROM ub_k4_settings WHERE config_key='job.bankar_transport.cap';
 IF (SELECT active_value FROM ub_k4_settings WHERE config_key='job.bankar_transport.enabled')<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Job disabled';END IF;
 -- Lock/update each eligible crew member's job row; snapshot amounts first, then credit once.
 UPDATE ub_armored_crew c JOIN ub_job_work w ON w.citizenid=c.citizenid
 SET c.qualified=1,c.pay_amount=LEAST(wage,GREATEST(0,cap-w.earnings))
 WHERE c.request_key=p_key AND c.active_slot=1 AND c.citizenid IN(p_driver,p_two,p_three) AND w.job='bankar_transport';
 UPDATE ub_job_work w JOIN ub_armored_crew c ON c.citizenid=w.citizenid
 SET w.earnings=w.earnings+c.pay_amount WHERE c.request_key=p_key AND c.qualified=1 AND c.active_slot=1 AND w.job='bankar_transport';
 SELECT pay_amount INTO n FROM ub_armored_crew WHERE request_key=p_key AND citizenid=p_driver;
 UPDATE ub_armored_crew SET active_slot=NULL WHERE request_key=p_key;
 UPDATE ub_armored_shipments SET status='delivered',driver_pay=n,finished_at=UNIX_TIMESTAMP() WHERE request_key=p_key;
 COMMIT;
END//
DELIMITER ;

-- Asset base prices: immediate, only state-owned independently purchasable assets.
-- Row lock + expected price/history revision, existing ownership and pending settlement checks.
CREATE TABLE ub_k4_asset_price_history (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,asset_kind ENUM('property','garage') NOT NULL,asset_id INT UNSIGNED NOT NULL,
 old_price INT UNSIGNED NOT NULL,new_price INT UNSIGNED NOT NULL,actor VARCHAR(100) NOT NULL,reason VARCHAR(180) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_k4_asset_price_lookup(asset_kind,asset_id,id),
 CONSTRAINT ub_k4_asset_price_rule CHECK(new_price BETWEEN 1 AND 750000 AND old_price<>new_price)
) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE ub_k4_asset_price(IN p_kind VARCHAR(12),IN p_id INT UNSIGNED,IN p_price INT UNSIGNED,IN p_expected INT UNSIGNED,IN p_revision BIGINT UNSIGNED,IN p_actor VARCHAR(100),IN p_reason VARCHAR(180))
BEGIN
 DECLARE v_price INT DEFAULT NULL;DECLARE v_owner VARCHAR(50);DECLARE v_type VARCHAR(30);DECLARE v_rev BIGINT UNSIGNED;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 IF p_kind IS NULL OR p_kind NOT IN('property','garage') OR p_id IS NULL OR p_id<1 OR p_price IS NULL OR p_price NOT BETWEEN 1 AND 750000 OR p_expected IS NULL OR p_revision IS NULL OR p_actor IS NULL OR CHAR_LENGTH(p_actor)<1 OR p_reason IS NULL OR CHAR_LENGTH(p_reason)<3
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid asset price edit';END IF;
 IF p_kind='property' THEN
  SELECT price,owner,slot_cmd INTO v_price,v_owner,v_type FROM ub_properties WHERE id=p_id FOR UPDATE;
 ELSE
  SELECT price,owner,garage_type INTO v_price,v_owner,v_type FROM ub_garages WHERE id=p_id FOR UPDATE;
 END IF;
 SELECT COALESCE(MAX(id),0) INTO v_rev FROM ub_k4_asset_price_history WHERE asset_kind=p_kind AND asset_id=p_id;
 IF v_price IS NULL OR v_price<0 OR v_price<>p_expected OR p_price=v_price OR v_rev<>p_revision OR COALESCE(v_owner,'')<>'' OR (p_kind='garage' AND (v_type IS NULL OR v_type<>'large_10'))
 OR EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind=p_kind AND asset_id=p_id AND status NOT IN('complete','cancelled'))
 OR EXISTS(SELECT 1 FROM ub_asset_leases WHERE asset_kind=p_kind AND asset_id=p_id AND status='active')
 OR (p_kind='property' AND EXISTS(SELECT 1 FROM ub_job_company_settings WHERE property_id=p_id))
 OR (p_kind='property' AND EXISTS(SELECT 1 FROM ub_business_finance WHERE property_id=p_id AND status NOT IN('complete','cancelled')))
 OR (p_kind='garage' AND EXISTS(SELECT 1 FROM ub_garage_payments WHERE garage_id=p_id AND status NOT IN('complete','cancelled')))
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Asset price stale, owned or transaction pending';END IF;
 IF p_kind='property' THEN UPDATE ub_properties SET price=p_price WHERE id=p_id;
 ELSE UPDATE ub_garages SET price=p_price WHERE id=p_id;END IF;
 INSERT INTO ub_k4_asset_price_history(asset_kind,asset_id,old_price,new_price,actor,reason,created_at) VALUES(p_kind,p_id,v_price,p_price,p_actor,p_reason,UNIX_TIMESTAMP());
 COMMIT;
END//
DELIMITER ;
