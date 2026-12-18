-- DISPOSABLE MariaDB/Qbox test database after all 50 migrations. Not executed in this workspace.
-- Fixture CIDs are fictional. Do not run on production; no inventory/cash is changed.
CALL ub_org_create('g66test','g66_test_mup','G6.6 Test MUP','police',30,0,0);
SET @org=(SELECT id FROM ub_organizations WHERE code='g66_test_mup');
INSERT INTO ub_org_ranks(org_id,rank_no,label,salary,permissions) VALUES(@org,3,'Test investigator',0,0);
INSERT INTO ub_org_members(citizenid,org_id,rank_no,leader_slot) VALUES
 ('G66_MANAGER',@org,10,1),('G66_INV',@org,3,NULL),('G66_INV2',@org,3,NULL);
SET @t=UNIX_TIMESTAMP();
INSERT INTO ub_org_duty_shifts(citizenid,org_id,started_at,last_seen_at,active_slot) VALUES
 ('G66_MANAGER',@org,@t-10,@t,1),('G66_INV',@org,@t-10,@t,1),('G66_INV2',@org,@t-10,@t,1);
INSERT INTO ub_police_checks(org_id,officer_cid,subject_cid,officer_rank,action,reason,started_at,finished_at,status,active_slot,result_summary)
 VALUES(@org,'G66_INV','G66_SUBJECT',3,'identify','Test fixture',@t-5,@t-4,'completed',NULL,'identity_verified=true; documents=1; unverified=0');
SET @check=LAST_INSERT_ID();
INSERT INTO ub_police_custody(org_id,officer_cid,subject_cid,officer_rank,reason,started_at,arrested_at,arrest_reason,arrest_state)
 VALUES(@org,'G66_INV','G66_SUBJECT',3,'Test fixture',@t-4,@t-3,'Test seizure','completed');
SET @custody=LAST_INSERT_ID();
INSERT INTO ub_police_evidence(custody_id,evidence_key,kind,item_name,quantity,before_count,item_slot,item_metadata,status,created_at,finished_at)
 VALUES(@custody,'slot:1','item','test_item',2,2,1,'{}','completed',@t-3,@t-2);
SET @item=LAST_INSERT_ID();
INSERT INTO ub_police_evidence(custody_id,evidence_key,kind,item_name,quantity,before_count,status,created_at,finished_at)
 VALUES(@custody,'cash','cash','cash',50,50,'completed',@t-3,@t-2);
SET @cash=LAST_INSERT_ID();
INSERT INTO ub_police_investigations(org_id,title,description,offense_code,offense_label,priority,created_by,assigned_cid,assigned_name,created_at,updated_at)
 VALUES(@org,'Test case','Test RP investigation','theft','Krađa',2,'G66_INV','G66_INV','Test investigator',@t,@t);
SET @case=LAST_INSERT_ID();
CALL ub_inv_write(@case,1,@org,'G66_INV','note',0,'scene','RP scene note','','',100,200,30,@t,86400);
CALL ub_inv_write(@case,2,@org,'G66_INV','subject',@check,'suspect','RP allegation','Test Subject','',0,0,0,@t,86400);
SET @subject=(SELECT id FROM ub_police_investigation_subjects WHERE investigation_id=@case);
CALL ub_inv_write(@case,3,@org,'G66_INV','link',@custody,'custody','RP linked arrest','','',0,0,0,@t,86400);
CALL ub_inv_write(@case,4,@org,'G66_INV','evidence_attach',@item,'','RP item evidence','','',0,0,0,@t,86400);
CALL ub_inv_write(@case,5,@org,'G66_INV','evidence_attach',@cash,'','RP cash evidence','','',0,0,0,@t,86400);
CALL ub_inv_write(@case,6,@org,'G66_INV','submit',0,'','RP review request','','',0,0,0,@t,86400);
-- The following must fail if run separately (secured evidence):
-- CALL ub_inv_write(@case,7,@org,'G66_MANAGER','close',0,'resolved','Case closure','','',0,0,0,@t,86400);
CALL ub_inv_write(@case,7,@org,'G66_MANAGER','evidence_state',@item,'archived','Archived item','','',0,0,0,@t,86400);
CALL ub_inv_write(@case,8,@org,'G66_MANAGER','evidence_state',@cash,'archived','Archived cash','','',0,0,0,@t,86400);
-- Must fail if run separately: cash disposition.
-- CALL ub_inv_write(@case,9,@org,'G66_MANAGER','evidence_state',@cash,'disposal_recorded','Cash disposition','','',0,0,0,@t,86400);
CALL ub_inv_write(@case,9,@org,'G66_MANAGER','evidence_state',@item,'disposal_recorded','Disposition record only','','',0,0,0,@t,86400);
CALL ub_inv_write(@case,10,@org,'G66_MANAGER','close',0,'referred','RP investigation referred','','',0,0,0,@t,86400);
SELECT status='closed' AND revision=11 AND outcome='referred' AS closure_ok FROM ub_police_investigations WHERE id=@case;
CALL ub_inv_write(@case,11,@org,'G66_MANAGER','reopen',0,'','New RP information','','',0,0,0,@t,86400);
CALL ub_inv_write(@case,12,@org,'G66_MANAGER','assign',0,'','New investigator','Test Investigator 2','G66_INV2',0,0,0,@t,86400);
CALL ub_inv_write(@case,13,@org,'G66_INV2','withdraw_subject',@subject,'','Correct inaccurate role','','',0,0,0,@t,86400);
SELECT revision=14 AND assigned_cid='G66_INV2' AND status='open' AS assignment_ok FROM ub_police_investigations WHERE id=@case;
SELECT COUNT(*)=14 AS audit_once_per_revision FROM ub_police_investigation_events WHERE investigation_id=@case;
SELECT active_slot IS NULL AND withdrawn_by='G66_INV2' AS correction_ok FROM ub_police_investigation_subjects WHERE id=@subject;
SELECT COUNT(*)=2 AS original_evidence_preserved FROM ub_police_evidence WHERE custody_id=@custody AND status='completed';
-- Separately test stale revision, wrong org, off duty, unauthorized rank, same evidence attached to a different case,
-- missing/unchecked identity, duplicate active role, duplicate link, assigning out-of-org investigator and archived cash disposition.
