-- G6.5 vehicle records, traffic audit, radar and police tow queue. Apply after G6.4.
ALTER TABLE ub_org_ops ADD COLUMN traffic_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN vehicle_search_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN radar_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD COLUMN impound_mask SMALLINT UNSIGNED NOT NULL DEFAULT 1022,
 ADD CONSTRAINT ub_org_traffic_acl_rule CHECK(traffic_mask<=1023 AND vehicle_search_mask<=1023 AND radar_mask<=1023 AND impound_mask<=1023);
CREATE TABLE ub_police_vehicle_reports (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,vin CHAR(36) NOT NULL,owner_cid VARCHAR(50) NOT NULL,plate VARCHAR(32) NOT NULL,
 reason VARCHAR(120) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 status ENUM('active','withdrawn','recovered','ownership_changed') NOT NULL DEFAULT 'active',
 active_slot TINYINT NULL DEFAULT 1,closed_at BIGINT UNSIGNED NULL,closed_by VARCHAR(50) NULL,close_reason VARCHAR(120) NULL,
 UNIQUE KEY ub_stolen_active(vin,active_slot),INDEX ub_stolen_owner(owner_cid,id),
 CONSTRAINT ub_stolen_rule CHECK((status='active' AND active_slot IS NOT NULL AND active_slot=1 AND closed_at IS NULL AND close_reason IS NULL)
 OR (status<>'active' AND active_slot IS NULL AND closed_at IS NOT NULL AND closed_at>=created_at AND close_reason IS NOT NULL))
) ENGINE=InnoDB;
CREATE TABLE ub_police_traffic_log (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,org_id INT UNSIGNED NOT NULL,officer_cid VARCHAR(50) NOT NULL,
 vin CHAR(36) NULL,plate VARCHAR(32) NOT NULL,action ENUM('plate','search','radar') NOT NULL,
 reason VARCHAR(120) NOT NULL,summary VARCHAR(240) NOT NULL,created_at BIGINT UNSIGNED NOT NULL,
 driver_cid VARCHAR(50) NULL,speed_kmh SMALLINT UNSIGNED NULL,posted_kmh SMALLINT UNSIGNED NULL,
 INDEX ub_traffic_org(org_id,id),INDEX ub_traffic_vin(vin,id),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),
 CONSTRAINT ub_traffic_log_rule CHECK((action='radar' AND speed_kmh IS NOT NULL AND posted_kmh IS NOT NULL)
 OR (action<>'radar' AND speed_kmh IS NULL AND posted_kmh IS NULL AND driver_cid IS NULL))
) ENGINE=InnoDB;
ALTER TABLE ub_police_cases ADD COLUMN radar_id BIGINT UNSIGNED NULL,
 ADD UNIQUE KEY ub_case_radar_once(radar_id),
 ADD CONSTRAINT ub_case_radar_fk FOREIGN KEY(radar_id) REFERENCES ub_police_traffic_log(id),
 ADD CONSTRAINT ub_case_radar_rule CHECK(radar_id IS NULL OR (kind='fine' AND offense_code IN('minor_speed','major_speed')));
CREATE TABLE ub_police_tows (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,vin CHAR(36) NOT NULL,owner_cid VARCHAR(50) NOT NULL,plate VARCHAR(32) NOT NULL,
 org_id INT UNSIGNED NOT NULL,officer_cid VARCHAR(50) NOT NULL,reason VARCHAR(120) NOT NULL,
 x DOUBLE NOT NULL,y DOUBLE NOT NULL,z DOUBLE NOT NULL,
 status ENUM('open','assigned','loaded','completed','cancelled','expired','review') NOT NULL DEFAULT 'open',
 active_slot TINYINT NULL DEFAULT 1,worker_cid VARCHAR(50) NULL,worker_slot TINYINT NULL,
 created_at BIGINT UNSIGNED NOT NULL,expires_at BIGINT UNSIGNED NOT NULL,
 assigned_at BIGINT UNSIGNED NULL,loaded_at BIGINT UNSIGNED NULL,closed_at BIGINT UNSIGNED NULL,
 impound_id BIGINT UNSIGNED NULL,reward INT UNSIGNED NOT NULL DEFAULT 0,
 UNIQUE KEY ub_tow_vehicle_active(vin,active_slot),UNIQUE KEY ub_tow_worker_active(worker_cid,worker_slot),
 UNIQUE KEY ub_tow_impound(impound_id),INDEX ub_tow_status(status,expires_at),
 FOREIGN KEY(org_id) REFERENCES ub_organizations(id),FOREIGN KEY(impound_id) REFERENCES ub_vehicle_impounds(id),
 CONSTRAINT ub_tow_rule CHECK(expires_at>created_at AND
 ((status IN('open','assigned','loaded','review') AND active_slot IS NOT NULL AND active_slot=1 AND closed_at IS NULL)
 OR (status IN('completed','cancelled','expired') AND active_slot IS NULL AND worker_slot IS NULL AND closed_at IS NOT NULL))
 AND ((status='open' AND worker_cid IS NULL AND worker_slot IS NULL AND assigned_at IS NULL AND impound_id IS NULL)
 OR (status='assigned' AND worker_cid IS NOT NULL AND worker_slot IS NOT NULL AND worker_slot=1 AND assigned_at IS NOT NULL AND impound_id IS NULL)
 OR (status IN('loaded','review') AND worker_cid IS NOT NULL AND worker_slot IS NOT NULL AND worker_slot=1 AND impound_id IS NOT NULL AND loaded_at IS NOT NULL)
 OR (status='completed' AND worker_cid IS NOT NULL AND impound_id IS NOT NULL AND loaded_at IS NOT NULL)
 OR status IN('cancelled','expired'))
 AND (status='completed' OR reward=0))
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER ub_org_traffic_acl_rank_cleanup AFTER DELETE ON ub_org_ranks FOR EACH ROW
BEGIN
 UPDATE ub_org_ops SET traffic_mask=traffic_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 vehicle_search_mask=vehicle_search_mask & (1023 ^ (1 << (OLD.rank_no-1))),
 radar_mask=radar_mask & (1023 ^ (1 << (OLD.rank_no-1))),impound_mask=impound_mask & (1023 ^ (1 << (OLD.rank_no-1))) WHERE org_id=OLD.org_id;
END//
CREATE TRIGGER ub_stolen_transfer AFTER UPDATE ON player_vehicles FOR EACH ROW
BEGIN
 IF NOT (OLD.citizenid <=> NEW.citizenid) THEN
  UPDATE ub_police_vehicle_reports SET status='ownership_changed',active_slot=NULL,closed_at=GREATEST(created_at,UNIX_TIMESTAMP()),close_reason='Promjena vlasnika' WHERE vin=OLD.ub_vin AND status='active';
 END IF;
END//
CREATE TRIGGER ub_stolen_remove AFTER DELETE ON player_vehicles FOR EACH ROW
BEGIN
 UPDATE ub_police_vehicle_reports SET status='ownership_changed',active_slot=NULL,closed_at=GREATEST(created_at,UNIX_TIMESTAMP()),close_reason='Vozilo uklonjeno' WHERE vin=OLD.ub_vin AND status='active';
END//
CREATE TRIGGER ub_stolen_impound AFTER UPDATE ON ub_vehicle_impounds FOR EACH ROW
BEGIN
 IF NEW.status='held' AND OLD.status<>'held' THEN
  UPDATE ub_police_vehicle_reports SET status='recovered',active_slot=NULL,closed_at=GREATEST(created_at,UNIX_TIMESTAMP()),closed_by=NEW.officer,close_reason='Vozilo u policijskom depou' WHERE vin=NEW.vin AND owner_cid=NEW.citizenid AND status='active';
 END IF;
END//
-- Exactly-once payday earnings and depot release transition. No direct cash/tip.
CREATE PROCEDURE ub_police_tow_finish(IN p_id BIGINT UNSIGNED,IN p_worker VARCHAR(50),IN p_cap INT,IN p_pay INT,IN p_now BIGINT UNSIGNED)
BEGIN
 DECLARE v_worker VARCHAR(50) DEFAULT NULL;DECLARE v_imp BIGINT UNSIGNED DEFAULT NULL;DECLARE v_vin CHAR(36) DEFAULT NULL;DECLARE v_owner VARCHAR(50) DEFAULT NULL;DECLARE v_vehicle BIGINT DEFAULT NULL;DECLARE v_earn INT DEFAULT NULL;DECLARE v_reward INT;DECLARE v_status VARCHAR(24) DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT worker_cid,impound_id,vin,owner_cid INTO v_worker,v_imp,v_vin,v_owner FROM ub_police_tows WHERE id=p_id AND status='loaded' AND expires_at>p_now FOR UPDATE;
 IF v_worker IS NULL OR v_worker<>p_worker OR v_imp IS NULL OR p_cap IS NULL OR p_pay IS NULL OR p_cap NOT BETWEEN 1 AND 100000 OR p_pay NOT BETWEEN 1 AND 5000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid tow completion';END IF;
 SELECT status INTO v_status FROM ub_vehicle_impounds WHERE id=v_imp AND vin=v_vin AND citizenid=v_owner FOR UPDATE;
 SELECT id INTO v_vehicle FROM player_vehicles WHERE ub_vin=v_vin AND citizenid=v_owner AND ub_impound_id=v_imp AND state=2 FOR UPDATE;
 SELECT earnings INTO v_earn FROM ub_job_work WHERE citizenid=p_worker AND job='slepa' FOR UPDATE;
 IF v_status IS NULL OR v_status<>'transport' OR v_vehicle IS NULL OR v_earn IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid tow employment/impound';END IF;
 SET v_reward=LEAST(p_pay,GREATEST(0,p_cap-v_earn));
 UPDATE ub_job_work SET earnings=earnings+v_reward WHERE citizenid=p_worker AND job='slepa';
 UPDATE ub_vehicle_impounds SET status='held' WHERE id=v_imp AND status='transport';
 UPDATE ub_police_tows SET status='completed',active_slot=NULL,worker_slot=NULL,closed_at=p_now,reward=v_reward WHERE id=p_id;
 COMMIT;
END//
DROP PROCEDURE ub_org_ops_configure//
CREATE PROCEDURE ub_org_ops_configure(IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_role INT,IN p_feature VARCHAR(16),IN p_value INT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_authority VARCHAR(50);DECLARE v_enabled INT;DECLARE v_kind VARCHAR(20);DECLARE v_valid INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK;RESIGNAL;END;
 START TRANSACTION;
 SELECT revision,authority_cid,enabled,kind INTO v_rev,v_authority,v_enabled,v_kind FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_role IS NULL OR p_role NOT IN(1,2,3,4) OR p_value IS NULL OR p_value NOT BETWEEN 0 AND 1023 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale ops config';END IF;
 IF (p_role=1 AND v_authority IS NOT NULL) OR (p_role=3 AND (v_authority IS NULL OR v_authority<>p_actor)) OR (p_role=4 AND (v_enabled<>1 OR NOT EXISTS(SELECT 1 FROM ub_org_members WHERE org_id=p_org AND citizenid=p_actor AND rank_no=10 AND leader_slot=1))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Ops config not authorized';END IF;
 IF p_feature IS NULL OR p_feature NOT IN('color','duty','radio','shared','gps','panic','notice','history','identify','documents','search','detain','transport','arrest','fine','sentence','record','warrant','dispatch','traffic','vehicle_search','radar','impound') OR (p_feature='color' AND p_value>7) OR (p_feature IN('gps','panic','identify','documents','search','detain','transport','arrest','fine','sentence','record','warrant','dispatch','traffic','vehicle_search','radar','impound') AND v_kind<>'police') OR (p_feature='shared' AND v_kind NOT IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid feature';END IF;
 SELECT COALESCE(SUM(1 << (rank_no-1)),0) INTO v_valid FROM ub_org_ranks WHERE org_id=p_org;
 IF p_feature<>'color' AND (p_value & v_valid)<>p_value THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown rank';END IF;
 INSERT IGNORE INTO ub_org_ops(org_id) VALUES(p_org);
 UPDATE ub_org_ops SET chat_color=IF(p_feature='color',p_value,chat_color),duty_mask=IF(p_feature='duty',p_value,duty_mask),
 radio_mask=IF(p_feature='radio',p_value,radio_mask),shared_mask=IF(p_feature='shared',p_value,shared_mask),gps_mask=IF(p_feature='gps',p_value,gps_mask),
 panic_mask=IF(p_feature='panic',p_value,panic_mask),notice_mask=IF(p_feature='notice',p_value,notice_mask),history_mask=IF(p_feature='history',p_value,history_mask),identify_mask=IF(p_feature='identify',p_value,identify_mask),documents_mask=IF(p_feature='documents',p_value,documents_mask),search_mask=IF(p_feature='search',p_value,search_mask),detain_mask=IF(p_feature='detain',p_value,detain_mask),transport_mask=IF(p_feature='transport',p_value,transport_mask),arrest_mask=IF(p_feature='arrest',p_value,arrest_mask),fine_mask=IF(p_feature='fine',p_value,fine_mask),sentence_mask=IF(p_feature='sentence',p_value,sentence_mask),record_mask=IF(p_feature='record',p_value,record_mask),warrant_mask=IF(p_feature='warrant',p_value,warrant_mask),dispatch_mask=IF(p_feature='dispatch',p_value,dispatch_mask),traffic_mask=IF(p_feature='traffic',p_value,traffic_mask),vehicle_search_mask=IF(p_feature='vehicle_search',p_value,vehicle_search_mask),radar_mask=IF(p_feature='radar',p_value,radar_mask),impound_mask=IF(p_feature='impound',p_value,impound_mask) WHERE org_id=p_org;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_org;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'ops_config',CONCAT(p_feature,': ',p_value));
 COMMIT;
END//
DELIMITER ;
