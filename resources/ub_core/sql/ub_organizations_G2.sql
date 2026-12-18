-- G2: member-authorized operations. The G1 admin routine remains separate.
-- New routine shares the organization revision lock, never grants money or inventory.
DELIMITER //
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
  IF p_actor<>p_target OR v_actor_rank=10 OR v_target_org IS NULL OR v_target_org<>p_id THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Leader must transfer first; member may only leave self'; END IF;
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
   IF p_action='transfer' THEN
    -- Only the current leader, and server must consume acceptance of a revision-bound offer.
    IF v_actor_rank<>10 OR v_target_rank>=10 OR p_rank<>10 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid leader transfer'; END IF;
    UPDATE ub_org_members SET rank_no=1,leader_slot=NULL WHERE citizenid=p_actor AND org_id=p_id AND leader_slot=1;
    IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Leader changed'; END IF;
    UPDATE ub_org_members SET rank_no=10,leader_slot=1 WHERE citizenid=p_target AND org_id=p_id AND rank_no=v_target_rank;
    IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Target changed'; END IF;
   ELSEIF p_action IN('rank','remove') THEN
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
DELIMITER ;
