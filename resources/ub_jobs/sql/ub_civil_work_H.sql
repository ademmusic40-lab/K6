-- H: persistent mapped civil tasks, idempotent settlement and separately tracked rare bonus.
ALTER TABLE ub_job_work ADD COLUMN bonus_earnings INT UNSIGNED NOT NULL DEFAULT 0;
CREATE TABLE ub_civil_routes (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,job VARCHAR(40) NOT NULL,label VARCHAR(80) NOT NULL,
 ax DOUBLE NOT NULL,ay DOUBLE NOT NULL,az DOUBLE NOT NULL,aw DOUBLE NOT NULL DEFAULT 0,
 bx DOUBLE NULL,by DOUBLE NULL,bz DOUBLE NULL,bw DOUBLE NULL,
 cx DOUBLE NULL,cy DOUBLE NULL,cz DOUBLE NULL,cw DOUBLE NULL,
 enabled TINYINT UNSIGNED NOT NULL DEFAULT 0,revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
 INDEX ub_civil_route_job(job,enabled),
 CONSTRAINT ub_civil_route_rule CHECK(enabled IN(0,1) AND revision>=1 AND (enabled=0 OR (bx IS NOT NULL AND by IS NOT NULL AND bz IS NOT NULL AND bw IS NOT NULL AND cx IS NOT NULL AND cy IS NOT NULL AND cz IS NOT NULL AND cw IS NOT NULL)))
) ENGINE=InnoDB;
CREATE TABLE ub_civil_work_receipts (
 request_key VARCHAR(36) PRIMARY KEY,citizenid VARCHAR(50) NOT NULL,job VARCHAR(40) NOT NULL,route_id INT UNSIGNED NOT NULL,route_revision BIGINT UNSIGNED NOT NULL,
 units TINYINT UNSIGNED NOT NULL,normal_pay INT UNSIGNED NOT NULL,bonus_pay INT UNSIGNED NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_civil_work_cid(citizenid,created_at), FOREIGN KEY(route_id) REFERENCES ub_civil_routes(id),
 CONSTRAINT ub_civil_receipt_rule CHECK(units BETWEEN 1 AND 7 AND normal_pay<=450 AND bonus_pay<=300 AND (job='ribar' OR units=1) AND (bonus_pay=0 OR (normal_pay>0 AND ((job='ribar' AND bonus_pay BETWEEN 150 AND 200) OR (job='lovac' AND bonus_pay BETWEEN 250 AND 300)))))
) ENGINE=InnoDB;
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
 SET paid=LEAST(wage,GREATEST(0,cap-earned));SET bonus=IF(paid>0,p_bonus,0);
 INSERT INTO ub_civil_work_receipts(request_key,citizenid,job,route_id,route_revision,units,normal_pay,bonus_pay,created_at)
 VALUES(p_key,p_cid,p_job,p_route,p_revision,p_units,paid,bonus,UNIX_TIMESTAMP());
 UPDATE ub_job_work SET earnings=earnings+paid,bonus_earnings=bonus_earnings+bonus,freight_units=freight_units+IF(paid>0,freight,0) WHERE citizenid=p_cid;
 COMMIT;
END//
DELIMITER ;

-- Existing approximate coordinates: deliberately disabled until verified in game.
INSERT INTO ub_civil_routes(job,label,ax,ay,az,aw,bx,by,bz,bw,cx,cy,cz,cw) VALUES
 ('cistac','Nacrt 1',195,-934,30.7,0,215.4,-810.2,30.7,0,-50.5,-1100,26.5,0),
 ('cistac','Nacrt 2',215.4,-810.2,30.7,0,-50.5,-1100,26.5,0,120,-1040,29.3,0),
 ('farmer','Nacrt 1',2040,4960,41,0,2075,4990,41.1,0,2016.8,4987.4,42.1,0),
 ('farmer','Nacrt 2',2075,4990,41.1,0,1990,5020,42,0,2016.8,4987.4,42.1,0),
 ('smecar','Nacrt 1',-200,-1450,31,0,-100,-1380,30,0,-322.2,-1545.8,31,0),
 ('smecar','Nacrt 2',-100,-1380,30,0,-30,-1500,30,0,-322.2,-1545.8,31,0),
 ('skladistar','Nacrt 1',1220,-3230,6,0,1190,-3200,6,0,1250,-3270,6,0),
 ('skladistar','Nacrt 2',1190,-3200,6,0,1250,-3270,6,0,1196.8,-3253.4,7.1,0),
 ('dostavljac','Nacrt 1',1180,-3120,6,0,215.4,-810.2,30.7,0,-60,-1000,29,0),
 ('dostavljac','Nacrt 2',1180,-3120,6,0,-60,-1000,29,0,1210,-3090,6,0),
 ('gradjevinac','Nacrt 1',-142.4,-1072.8,21.7,0,-160,-1070,25,0,-130,-1050,25,0),
 ('gradjevinac','Nacrt 2',-142.4,-1072.8,21.7,0,-130,-1050,25,0,-175,-1030,26,0),
 ('rudar','Nacrt 1',2930,2760,45,0,2953.8,2788.4,41.5,0,2953.8,2788.4,41.5,0),
 ('rudar','Nacrt 2',2975,2800,45,0,2953.8,2788.4,41.5,0,2953.8,2788.4,41.5,0),
 ('ribar','Nacrt 1',-1850,-1240,1.0,0,-1832.4,-1215.8,1.5,0,-1832.4,-1215.8,1.5,0),
 ('ribar','Nacrt 2',-1830,-1260,1.0,0,-1832.4,-1215.8,1.5,0,-1832.4,-1215.8,1.5,0),
 ('postar','Nacrt 1',78.8,111.9,81.2,0,-60,150,82,0,130,60,77,0),
 ('postar','Nacrt 2',78.8,111.9,81.2,0,130,60,77,0,250,-20,73,0),
 ('grobar','Nacrt 1',-1762.4,-262.8,48.1,0,-1730,-290,50,0,-1700,-270,50,0),
 ('grobar','Nacrt 2',-1762.4,-262.8,48.1,0,-1700,-270,50,0,-1760,-300,48,0),
 ('taxi','Nacrt 1',215.4,-810.2,30.7,0,-1037,-2737,13.8,0,-60,-1000,29,0),
 ('taxi','Nacrt 2',-1037,-2737,13.8,0,-60,-1000,29,0,1150,-450,66.8,0),
 ('bus','Nacrt 1',215.4,-810.2,30.7,0,-520.4,-220.8,36.8,0,300,-590,43,0),
 ('bus','Nacrt 2',-520.4,-220.8,36.8,0,300,-590,43,0,-250,-980,29.5,0),
 ('lovac','Nacrt 1',-700,5900,20,0,-679.2,5834.4,17.3,0,-679.2,5834.4,17.3,0),
 ('lovac','Nacrt 2',-600,5700,30,0,-679.2,5834.4,17.3,0,-679.2,5834.4,17.3,0),
 ('hitna','Nacrt 1',215.4,-810.2,30.7,0,307.8,-595.4,43.3,0,307.8,-595.4,43.3,0),
 ('hitna','Nacrt 2',-60,-1000,29,0,307.8,-595.4,43.3,0,307.8,-595.4,43.3,0),
 ('vatrogasac','Nacrt 1',1000,-1500,31,0,1193.4,-1474.2,34.8,0,1193.4,-1474.2,34.8,0),
 ('vatrogasac','Nacrt 2',850,-1700,30,0,1193.4,-1474.2,34.8,0,1193.4,-1474.2,34.8,0),
 ('zastitar','Nacrt 1',-1037,-2737,13.8,0,-75,-818,30,0,425,-979,30,0),
 ('zastitar','Nacrt 2',-75,-818,30,0,425,-979,30,0,235,216,106,0),
 ('pilot','Nacrt 1',-968.2,-2982.4,13.9,0,1750,3250,41,0,2140,4800,41,0),
 ('pilot','Nacrt 2',-968.2,-2982.4,13.9,0,2140,4800,41,0,-2300,3250,33,0),
 ('deejay','Nacrt 1',128.4,-1283.2,29.3,0,132,-1280,29.3,0,126,-1288,29.3,0),
 ('deejay','Nacrt 2',128.4,-1283.2,29.3,0,126,-1288,29.3,0,128.4,-1283.2,29.3,0),
 ('slepa','Nacrt 1',-539.5,-886.7,25.1,0,408.2,-1625.4,29.3,0,408.2,-1625.4,29.3,0),
 ('slepa','Nacrt 2',285.6,-1269.5,29.2,0,408.2,-1625.4,29.3,0,408.2,-1625.4,29.3,0);
