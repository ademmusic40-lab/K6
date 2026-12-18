-- G3.1 separate organization ownership/authority. Old rows remain root-controlled.
ALTER TABLE ub_organizations
 ADD COLUMN authority_cid VARCHAR(50) NULL,
 ADD COLUMN authority_mode ENUM('none','delegate','private') NOT NULL DEFAULT 'none',
 ADD INDEX ub_org_authority_index(authority_cid),
 ADD CONSTRAINT ub_org_authority_rule CHECK((authority_cid IS NULL AND authority_mode='none') OR (authority_cid IS NOT NULL AND authority_mode IN('delegate','private') AND (authority_mode<>'private' OR kind NOT IN('police','justice','government'))));

DELIMITER //
CREATE PROCEDURE ub_org_authority_set(IN p_actor VARCHAR(50),IN p_id INT,IN p_rev BIGINT,IN p_target VARCHAR(50),IN p_mode VARCHAR(10))
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_kind VARCHAR(20); DECLARE v_old VARCHAR(50); DECLARE v_old_mode VARCHAR(10); DECLARE v_target VARCHAR(50) DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision,kind,authority_cid,authority_mode INTO v_rev,v_kind,v_old,v_old_mode FROM ub_organizations WHERE id=p_id FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_mode IS NULL OR p_mode NOT IN('none','delegate','private') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stale or invalid authority request'; END IF;
 IF p_mode='none' THEN
  IF p_target<>'' OR v_old IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No authority to revoke'; END IF;
 ELSE
  SELECT citizenid INTO v_target FROM players WHERE citizenid=p_target;
  IF v_target IS NULL OR (p_mode='private' AND v_kind IN('police','justice','government')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid authority character or type'; END IF;
 END IF;
 UPDATE ub_organizations SET authority_cid=IF(p_mode='none',NULL,v_target),authority_mode=p_mode,revision=revision+1 WHERE id=p_id;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_id,p_actor,IF(p_mode='none','authority_revoke','authority_set'),CONCAT(COALESCE(v_old,'-'),' / ',v_old_mode,' -> ',COALESCE(v_target,'-'),' / ',p_mode));
 COMMIT;
END//
CREATE TRIGGER ub_org_authority_type_guard BEFORE UPDATE ON ub_organizations FOR EACH ROW
BEGIN
 IF NEW.kind<>OLD.kind AND OLD.authority_cid IS NOT NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Revoke authority before changing organization category'; END IF;
END//
DROP PROCEDURE ub_org_member//
CREATE PROCEDURE ub_org_member(IN p_actor VARCHAR(50),IN p_id INT,IN p_rev BIGINT,IN p_target VARCHAR(50),IN p_rank INT,IN p_action VARCHAR(16),IN p_admin TINYINT)
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_limit INT; DECLARE v_level INT; DECLARE v_enabled INT;
 DECLARE v_target_org INT DEFAULT NULL; DECLARE v_target_rank INT DEFAULT NULL; DECLARE v_actor_role INT DEFAULT NULL; DECLARE v_actor_flags INT DEFAULT NULL;
 DECLARE v_authority VARCHAR(50) DEFAULT NULL; DECLARE v_mode VARCHAR(10);
 DECLARE v_old_leader VARCHAR(50) DEFAULT '';
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision,member_limit,min_level,enabled,authority_cid,authority_mode INTO v_rev,v_limit,v_level,v_enabled,v_authority,v_mode FROM ub_organizations WHERE id=p_id FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization changed'; END IF;
 IF p_admin IS NULL OR p_admin NOT IN(0,1,2,3) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown authority'; END IF;
 IF p_admin=1 AND v_authority IS NOT NULL OR p_admin=3 AND (v_authority IS NULL OR v_authority<>p_actor OR v_mode NOT IN('delegate','private')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization authority denied'; END IF;
 IF p_action IN('leader','unleader') AND p_admin NOT IN(2,3) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Leader appointment reserved'; END IF;
 IF p_admin=0 THEN
  SELECT m.rank_no,r.permissions INTO v_actor_role,v_actor_flags FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no WHERE m.citizenid=p_actor AND m.org_id=p_id;
  IF v_enabled<>1 OR v_actor_role IS NULL OR p_action<>'invite' OR (v_actor_flags & 1)=0 OR p_rank<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invitation not authorized'; END IF;
 END IF;
 IF NOT EXISTS(SELECT 1 FROM players WHERE citizenid=p_target) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Character missing'; END IF;
 SELECT org_id,rank_no INTO v_target_org,v_target_rank FROM ub_org_members WHERE citizenid=p_target FOR UPDATE;
 IF v_target_org IS NOT NULL AND v_target_org<>p_id THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Member of another organization'; END IF;
 IF p_action='remove' THEN
  IF p_admin=0 OR v_target_org IS NULL OR v_target_rank=10 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No member'; END IF;
  DELETE FROM ub_org_members WHERE citizenid=p_target AND org_id=p_id;
 ELSEIF p_action='unleader' THEN
  IF v_target_org IS NULL OR v_target_org<>p_id OR v_target_rank<>10 OR p_rank<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Target is not leader'; END IF;
  UPDATE ub_org_members SET rank_no=1,leader_slot=NULL WHERE citizenid=p_target AND org_id=p_id AND leader_slot=1;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Leader changed'; END IF;
 ELSEIF p_action IN('add','invite','setrank','leader') THEN
  IF NOT EXISTS(SELECT 1 FROM ub_org_ranks WHERE org_id=p_id AND rank_no=p_rank) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Rank missing'; END IF;
  IF (p_action='leader')<>(p_rank=10) OR (p_action='setrank' AND v_target_org IS NULL)
   OR (p_action IN('add','invite') AND v_target_org IS NOT NULL) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid membership action'; END IF;
  IF v_target_rank=10 AND p_action='setrank' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Use explicit leader removal'; END IF;
  IF v_target_org IS NULL THEN
   IF (SELECT COUNT(*) FROM ub_org_members WHERE org_id=p_id)>=v_limit OR COALESCE((SELECT level FROM ub_players_meta WHERE citizenid=p_target),0)<v_level THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Member or level limit'; END IF;
  END IF;
  IF p_action='leader' THEN
   SELECT citizenid INTO v_old_leader FROM ub_org_members WHERE org_id=p_id AND leader_slot=1;
   UPDATE ub_org_members SET rank_no=1,leader_slot=NULL WHERE org_id=p_id AND leader_slot=1 AND citizenid<>p_target;
  END IF;
  IF v_target_org IS NULL THEN
   INSERT INTO ub_org_members(citizenid,org_id,rank_no,leader_slot) VALUES(p_target,p_id,p_rank,IF(p_rank=10,1,NULL));
  ELSE
   UPDATE ub_org_members SET rank_no=p_rank,leader_slot=IF(p_rank=10,1,NULL) WHERE citizenid=p_target AND org_id=p_id;
  END IF;
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown membership action'; END IF;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_id;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_id,p_actor,CONCAT('member_',p_action),CONCAT(p_target,' / rank ',p_rank,' / old leader ',v_old_leader));
 COMMIT;
END//
DROP PROCEDURE ub_org_member_manage//
CREATE PROCEDURE ub_org_member_manage(IN p_actor VARCHAR(50),IN p_id INT,IN p_rev BIGINT,IN p_target VARCHAR(50),IN p_rank INT,IN p_action VARCHAR(16))
BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_enabled INT; DECLARE v_limit INT; DECLARE v_level INT;
 DECLARE v_actor_rank INT DEFAULT NULL; DECLARE v_actor_flags INT DEFAULT NULL;
 DECLARE v_target_org INT DEFAULT NULL; DECLARE v_target_rank INT DEFAULT NULL; DECLARE v_target_flags INT DEFAULT NULL;
 DECLARE v_new_flags INT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision,enabled,member_limit,min_level INTO v_rev,v_enabled,v_limit,v_level FROM ub_organizations WHERE id=p_id FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization changed'; END IF;
 SELECT m.rank_no,r.permissions INTO v_actor_rank,v_actor_flags FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no
 WHERE m.citizenid=p_actor AND m.org_id=p_id;
 IF v_actor_rank IS NULL OR v_actor_flags IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership required'; END IF;
 SELECT m.org_id,m.rank_no,r.permissions INTO v_target_org,v_target_rank,v_target_flags FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no
 WHERE m.citizenid=p_target;
 IF p_action='leave' THEN
  -- Ordinary members may leave even if the organization is disabled.
  IF p_actor<>p_target OR v_actor_rank=10 OR v_target_org IS NULL OR v_target_org<>p_id THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Leader must be removed by authority; member may only leave self'; END IF;
  DELETE FROM ub_org_members WHERE citizenid=p_actor AND org_id=p_id;
  IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership changed'; END IF;
 ELSE
  IF v_enabled<>1 OR p_actor=p_target THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Inactive organization or self-management'; END IF;
  IF p_action='invite' THEN
   -- Server calls this only after the target explicitly accepts a live offer.
   SELECT permissions INTO v_new_flags FROM ub_org_ranks WHERE org_id=p_id AND rank_no=1;
   IF (v_actor_flags & 1)=0 OR p_rank<>1 OR v_new_flags IS NULL OR (v_new_flags & v_actor_flags)<>v_new_flags OR v_target_org IS NOT NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invitation not authorized'; END IF;
   IF NOT EXISTS(SELECT 1 FROM players WHERE citizenid=p_target) OR (SELECT COUNT(*) FROM ub_org_members WHERE org_id=p_id)>=v_limit OR COALESCE((SELECT level FROM ub_players_meta WHERE citizenid=p_target),0)<v_level THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Character, member or level limit'; END IF;
   INSERT INTO ub_org_members(citizenid,org_id,rank_no,leader_slot) VALUES(p_target,p_id,1,NULL);
   IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership changed'; END IF;
  ELSE
   IF v_target_org IS NULL OR v_target_org<>p_id OR v_target_rank IS NULL OR v_target_flags IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Target not a member of this organization'; END IF;
   IF p_action IN('rank','remove') THEN
    IF (v_actor_flags & 2)=0 OR v_target_rank>=v_actor_rank OR (v_target_flags & v_actor_flags)<>v_target_flags THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Protected rank or authority'; END IF;
    IF p_action='rank' THEN
     IF p_rank<1 OR p_rank>=v_actor_rank OR p_rank=10 OR p_rank=v_target_rank THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid new rank'; END IF;
     SELECT permissions INTO v_new_flags FROM ub_org_ranks WHERE org_id=p_id AND rank_no=p_rank;
     IF v_new_flags IS NULL OR (v_new_flags & v_actor_flags)<>v_new_flags THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='New rank missing or has excessive authority'; END IF;
     UPDATE ub_org_members SET rank_no=p_rank WHERE citizenid=p_target AND org_id=p_id;
     IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership changed'; END IF;
    ELSE
     DELETE FROM ub_org_members WHERE citizenid=p_target AND org_id=p_id;
     IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership changed'; END IF;
    END IF;
   ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown member action'; END IF;
  END IF;
 END IF;
 UPDATE ub_organizations SET revision=revision+1 WHERE id=p_id;
 INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_id,p_actor,CONCAT('member_',p_action),CONCAT(p_target,' / old rank ',COALESCE(v_target_rank,0),' / new rank ',IF(p_action IN('leave','remove'),0,p_rank)));
 COMMIT;
END//
DROP PROCEDURE ub_org_finance_prepare//
CREATE PROCEDURE ub_org_finance_prepare(IN p_ref VARCHAR(100),IN p_actor VARCHAR(50),IN p_org INT,IN p_rev BIGINT,IN p_kind VARCHAR(20),IN p_bucket VARCHAR(10),IN p_amount INT,IN p_hour BIGINT,IN p_admin TINYINT)
proc: BEGIN
 DECLARE v_rev BIGINT DEFAULT NULL; DECLARE v_type VARCHAR(20); DECLARE v_enabled INT;
 DECLARE v_legal BIGINT; DECLARE v_illegal BIGINT; DECLARE v_flags INT DEFAULT NULL; DECLARE v_amount BIGINT; DECLARE v_authority VARCHAR(50) DEFAULT NULL; DECLARE v_mode VARCHAR(10);
 DECLARE v_state BIGINT DEFAULT NULL; DECLARE v_reserved BIGINT DEFAULT 0; DECLARE v_id BIGINT; DECLARE v_delta INT DEFAULT 0; DECLARE v_state_delta INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT revision,kind,enabled,balance,illegal_balance,authority_cid,authority_mode INTO v_rev,v_type,v_enabled,v_legal,v_illegal,v_authority,v_mode FROM ub_organizations WHERE id=p_org FOR UPDATE;
 IF v_rev IS NULL OR v_rev<>p_rev OR p_ref IS NULL OR p_hour IS NULL OR p_amount IS NULL OR p_amount<1 OR p_bucket NOT IN('legal','illegal') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or stale finance request'; END IF;
 IF EXISTS(SELECT 1 FROM ub_org_finance WHERE request_key=p_ref OR (citizenid=p_actor AND status IN('pending','review'))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Finance review or duplicate request'; END IF;
 IF p_bucket='illegal' AND v_type NOT IN('gang','mafia','mc') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Illegal fund access denied'; END IF;
 SET v_amount=IF(p_bucket='legal',v_legal,v_illegal);
 SELECT COALESCE(SUM(amount),0) INTO v_reserved FROM ub_org_finance WHERE org_id=p_org AND bucket=p_bucket AND kind='deposit' AND status IN('pending','review');
 IF p_kind IN('state_grant','state_return') THEN
  IF p_admin IS NULL OR p_admin NOT IN(1,3) OR (p_admin=1 AND v_authority IS NOT NULL) OR p_bucket<>'legal' OR v_type NOT IN('police','justice','government') OR p_amount>50000 OR (p_kind='state_grant' AND v_enabled<>1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State transfer not authorized'; END IF;
  SET v_delta=IF(p_kind='state_grant',p_amount,-p_amount);SET v_state_delta=-v_delta;
  IF v_legal+v_delta<0 OR v_legal+v_delta+v_reserved>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization balance limit'; END IF;
  SELECT balance INTO v_state FROM ub_state_budget WHERE id=1 FOR UPDATE;
  IF v_state IS NULL OR v_state+v_state_delta<0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='State funds unavailable'; END IF;
  INSERT INTO ub_org_finance(request_key,org_id,citizenid,hour_id,kind,bucket,amount,org_delta,state_delta,status,completed_at)
   VALUES(p_ref,p_org,p_actor,p_hour,p_kind,'legal',p_amount,v_delta,v_state_delta,'completed',CURRENT_TIMESTAMP);
  SET v_id=LAST_INSERT_ID();
  UPDATE ub_state_budget SET balance=balance+v_state_delta WHERE id=1;
  INSERT INTO ub_state_ledger(reference,category,amount,reserve_amount,resource_name) VALUES(CONCAT('ub_core:org:',v_id),p_kind,v_state_delta,0,'ub_core');
  UPDATE ub_organizations SET balance=balance+v_delta,revision=revision+1 WHERE id=p_org;
  INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,p_kind,CONCAT('finance #',v_id,' / $',p_amount));
 ELSEIF p_kind IN('deposit','withdraw') THEN
  IF p_admin IS NULL OR p_admin NOT IN(0,2) OR v_enabled<>1 OR p_amount>10000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Member transfer not authorized'; END IF;
  IF p_admin=2 THEN
   IF v_authority IS NULL OR v_authority<>p_actor OR v_mode NOT IN('delegate','private') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization authority denied'; END IF;
   SET v_flags=31;
  ELSE
   SELECT r.permissions INTO v_flags FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no WHERE m.citizenid=p_actor AND m.org_id=p_org;
  END IF;
  IF v_flags IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Membership required'; END IF;
  IF EXISTS(SELECT 1 FROM ub_payday_runs WHERE citizenid=p_actor AND status='pending') OR EXISTS(SELECT 1 FROM ub_finance_operations WHERE citizenid=p_actor AND status='pending') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Player finance pending'; END IF;
  IF p_kind='deposit' THEN
   IF v_amount+v_reserved+p_amount>1000000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Organization balance limit'; END IF;
  ELSE
   IF (v_flags & 16)=0 OR v_type IN('police','justice','government') OR v_amount<p_amount THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Withdrawal denied'; END IF;
   IF COALESCE((SELECT SUM(amount) FROM ub_org_finance WHERE org_id=p_org AND hour_id=p_hour AND kind='withdraw'),0)+p_amount>20000 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Hourly withdrawal limit'; END IF;
   SET v_delta=-p_amount;
  END IF;
  INSERT INTO ub_org_finance(request_key,org_id,citizenid,hour_id,kind,bucket,amount,org_delta)
   VALUES(p_ref,p_org,p_actor,p_hour,p_kind,p_bucket,p_amount,v_delta);
  SET v_id=LAST_INSERT_ID();
  UPDATE ub_organizations SET balance=balance+IF(p_bucket='legal',v_delta,0),illegal_balance=illegal_balance+IF(p_bucket='illegal',v_delta,0),revision=revision+1 WHERE id=p_org;
  INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(p_org,p_actor,'finance_pending',CONCAT('finance #',v_id,' / ',p_kind,' / ',p_bucket,' / $',p_amount));
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown finance operation'; END IF;
 COMMIT;
END//
DELIMITER ;
