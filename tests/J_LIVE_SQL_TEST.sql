-- ONLY DISPOSABLE DATABASE, after migration 64. Not executed in this environment.
-- Tests SQL transitions; fixture license values are synthetic, not actual account records.
SET @t=UNIX_TIMESTAMP();
SET @head=UUID();SET @mod=UUID();SET @a='J_TEST_HEAD';SET @b='J_TEST_MOD';SET @c='J_TEST_SUBJECT';
INSERT INTO ub_admin_duty(session_key,license,citizenid,rank_no,started_at) VALUES(@head,@a,'J_HEAD',5,@t);
INSERT INTO ub_admin_actions(request_key,actor_license,actor_cid,actor_rank,duty_key,actor_name,action,target_license,target_cid,target_name,reason,created_at,updated_at)
 VALUES(UUID(),@a,'J_HEAD',5,@head,'Head','staffSet',@b,'J_MOD','Moderator','Test assignment',@t,@t);
SET @act=LAST_INSERT_ID();
CALL ub_admin_staff_set(@act,2,@t);
SELECT COUNT(*)=1 AS assigned FROM ub_admin_staff WHERE license=@b AND rank_no=2 AND enabled=1;
INSERT INTO ub_admin_duty(session_key,license,citizenid,rank_no,started_at) VALUES(@mod,@b,'J_MOD',2,@t);
INSERT INTO ub_admin_actions(request_key,actor_license,actor_cid,actor_rank,duty_key,actor_name,action,target_license,target_cid,target_name,reason,created_at,updated_at)
 VALUES(UUID(),@b,'J_MOD',2,@mod,'Moderator','warn',@c,'J_SUBJECT','Subject','Test warning',@t,@t);
SET @warn=LAST_INSERT_ID();CALL ub_admin_sanction(@warn,@t);
SELECT COUNT(*)=1 AS warning_once FROM ub_admin_sanctions WHERE action_id=@warn AND kind='warn' AND expires_at=@t+2592000;
INSERT INTO ub_admin_actions(request_key,actor_license,actor_cid,actor_rank,duty_key,actor_name,action,target_license,target_cid,target_name,reason,duration_seconds,created_at,updated_at)
 VALUES(UUID(),@a,'J_HEAD',5,@head,'Head','ban',@c,'J_SUBJECT','Subject','Test ban',86400,@t,@t);
SET @ban=LAST_INSERT_ID();CALL ub_admin_sanction(@ban,@t);
SET @sid=(SELECT id FROM ub_admin_sanctions WHERE action_id=@ban);
INSERT INTO ub_admin_actions(request_key,actor_license,actor_cid,actor_rank,duty_key,actor_name,action,target_license,target_cid,target_name,reason,created_at,updated_at)
 VALUES(UUID(),@a,'J_HEAD',5,@head,'Head','unban',@c,'J_SUBJECT','Subject','Test unban',@t,@t);
SET @unban=LAST_INSERT_ID();CALL ub_admin_revoke_sanction(@unban,@sid,@t);
SELECT COUNT(*)=1 AS revoked_ban FROM ub_admin_sanctions WHERE id=@sid AND status='revoked' AND active_ban IS NULL;
INSERT INTO ub_admin_reports(reporter_license,reporter_cid,reporter_name,category,body,created_at,updated_at) VALUES(@c,'J_SUBJECT','Subject','question','Test report',@t,@t);
SET @r=LAST_INSERT_ID();CALL ub_admin_report_action(@r,1,@b,'Moderator',2,@mod,'claim','Claim test',@t);
CALL ub_admin_report_action(@r,2,@c,'Subject',0,'','message','Reply test',@t);
CALL ub_admin_report_action(@r,3,@b,'Moderator',2,@mod,'close','Close test',@t);
SELECT COUNT(*)=1 AS closed_report FROM ub_admin_reports WHERE id=@r AND revision=4 AND status='closed' AND active_slot IS NULL;
SELECT COUNT(*)=3 AS event_history FROM ub_admin_report_events WHERE report_id=@r;
-- These intentionally invalid calls should SIGNAL if run individually:
-- CALL ub_admin_sanction(@warn,@t); -- duplicate action
-- CALL ub_admin_report_action(@r,1,@b,'Moderator',2,@mod,'claim','Old revision',@t);
-- Retain test data for inspection, discard database afterwards.
