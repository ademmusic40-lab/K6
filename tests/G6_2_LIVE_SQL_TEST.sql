-- DISPOSABLE test DB ONLY, after 46 migrations; no actual wallet/item mutations.
CALL ub_org_create('g62test','g62_test_mup','G6.2 Test MUP','police',30,0,0);
SET @org=(SELECT id FROM ub_organizations WHERE code='g62_test_mup');
SET @rev=(SELECT revision FROM ub_organizations WHERE id=@org);
CALL ub_org_ops_configure('g62test',@org,@rev,2,'arrest',2);
SELECT arrest_mask=2 AND detain_mask=1022 AND transport_mask=1022 AS acl_ok FROM ub_org_ops WHERE org_id=@org;
SET @t=UNIX_TIMESTAMP();
INSERT INTO ub_police_custody(org_id,officer_cid,subject_cid,officer_rank,reason,started_at)
 VALUES(@org,'G62_TEST_OFFICER','G62_TEST_SUBJECT',2,'Test RP privođenje',@t);
SET @id=LAST_INSERT_ID();
-- Run separately; duplicate active officer/subject must fail:
-- INSERT INTO ub_police_custody(org_id,officer_cid,subject_cid,officer_rank,reason,started_at) VALUES(@org,'G62_TEST_OFFICER','G62_TEST_OTHER',2,'Test RP',@t);
-- INSERT INTO ub_police_custody(org_id,officer_cid,subject_cid,officer_rank,reason,started_at) VALUES(@org,'G62_TEST_OTHER','G62_TEST_SUBJECT',2,'Test RP',@t);
UPDATE ub_police_custody SET arrest_state='pending',arrested_at=@t,arrest_reason='Test RP hapšenje' WHERE id=@id AND arrest_state='none';
INSERT INTO ub_police_evidence(custody_id,evidence_key,kind,item_name,quantity,before_count,created_at)
 VALUES(@id,'cash','cash','cash',150,300,@t);
-- Duplicate evidence must fail if executed separately:
-- INSERT INTO ub_police_evidence(custody_id,evidence_key,kind,item_name,quantity,before_count,created_at) VALUES(@id,'cash','cash','cash',150,300,@t);
UPDATE ub_police_evidence SET status='completed',finished_at=@t+1 WHERE custody_id=@id AND evidence_key='cash';
INSERT INTO ub_police_evidence(custody_id,evidence_key,kind,item_name,quantity,before_count,item_slot,item_metadata,created_at)
 VALUES(@id,'slot:1','item','weed_bag',4,4,1,'{}',@t);
UPDATE ub_police_evidence SET status='review',finished_at=@t+1 WHERE custody_id=@id AND evidence_key='slot:1';
UPDATE ub_police_custody SET active_slot=NULL,released_at=@t+2,release_reason='test release',arrest_state='review' WHERE id=@id;
UPDATE ub_police_custody SET reviewed_at=@t+3,review_note='Disposable SQL fixture only' WHERE id=@id AND arrest_state='review' AND active_slot IS NULL;
SELECT reviewed_at IS NOT NULL AND active_slot IS NULL AND arrest_state='review' AS reconciliation_ok FROM ub_police_custody WHERE id=@id;
SELECT COUNT(*)=2 AS evidence_count_ok FROM ub_police_evidence WHERE custody_id=@id;
