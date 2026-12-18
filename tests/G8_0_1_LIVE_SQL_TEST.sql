-- Test ONLY on disposable DB, after all 55 migrations. Does not move actual wallets.
INSERT INTO ub_players_meta(citizenid,level) VALUES('G801_ACTOR',5),('G801_VICTIM',3);
CALL ub_illegal_role_choose('G801_ACTOR','dzeparos',0);
CALL ub_player_pickpocket_prepare('G801-01','G801_ACTOR','G801_VICTIM',1003,0,250,0);
SELECT amount=250 AND status='reserved' AS quarter_ok FROM ub_player_pickpockets WHERE task_key='G801-01';
UPDATE ub_player_pickpockets SET status='completed',completed_at=UNIX_TIMESTAMP() WHERE task_key='G801-01';
-- Must fail if run separately: victim cooldown.
-- CALL ub_player_pickpocket_prepare('G801-02','G801_ACTOR','G801_VICTIM',1000,250,250,0);
-- Test shared cap: a $2000 quarter cannot fit after prior $250 claim.
INSERT INTO ub_players_meta(citizenid,level) VALUES('G801_VICTIM2',3);
-- CALL ub_player_pickpocket_prepare('G801-03','G801_ACTOR','G801_VICTIM2',8000,250,2000,0);
CALL ub_org_create('g801test','g801_test_mup','G801 Fixture MUP','police',30,0,0);
SET @org=(SELECT id FROM ub_organizations WHERE code='g801_test_mup');
INSERT INTO ub_police_custody(org_id,officer_cid,subject_cid,officer_rank,reason,started_at,arrested_at,arrest_reason,arrest_state)
 VALUES(@org,'G801_POLICE','G801_ACTOR',10,'Fixture',UNIX_TIMESTAMP(),UNIX_TIMESTAMP(),'Fixture','completed');
SET @custody=LAST_INSERT_ID();
INSERT INTO ub_police_evidence(custody_id,evidence_key,kind,item_name,quantity,before_count,status,created_at,finished_at)
 VALUES(@custody,'cash','cash','cash',250,250,'completed',UNIX_TIMESTAMP(),UNIX_TIMESTAMP());
CALL ub_illegal_npc_restitution(@custody);
CALL ub_illegal_npc_restitution(@custody);
SELECT COUNT(*)=1 AND SUM(amount)=250 AND SUM(legal_part)=250 AS allocated_once FROM ub_player_pickpocket_returns WHERE custody_id=@custody;
