-- DISPOSABLE TEST database only, after all 45 migrations; not a production script.
CALL ub_org_create('g61test','g61_test_mup','G6.1 Test MUP','police',30,0,0);
SET @org=(SELECT id FROM ub_organizations WHERE code='g61_test_mup');
SET @rev=(SELECT revision FROM ub_organizations WHERE id=@org);
CALL ub_org_ops_configure('g61test',@org,@rev,2,'identify',2);
SELECT identify_mask=2 AND documents_mask=1022 AND search_mask=1022 AS mask_ok FROM ub_org_ops WHERE org_id=@org;
SET @t=UNIX_TIMESTAMP();
INSERT INTO ub_police_checks(org_id,officer_cid,subject_cid,officer_rank,action,reason,started_at)
 VALUES(@org,'G61_TEST_OFFICER','G61_TEST_SUBJECT',2,'identify','Test RP razlog',@t);
SET @check=LAST_INSERT_ID();
-- Each following insert, if executed separately, must fail (active officer / active subject):
-- INSERT INTO ub_police_checks(org_id,officer_cid,subject_cid,officer_rank,action,reason,started_at) VALUES(@org,'G61_TEST_OFFICER','G61_TEST_OTHER',2,'search','Test RP razlog',@t);
-- INSERT INTO ub_police_checks(org_id,officer_cid,subject_cid,officer_rank,action,reason,started_at) VALUES(@org,'G61_TEST_OTHER','G61_TEST_SUBJECT',2,'search','Test RP razlog',@t);
UPDATE ub_police_checks SET status='completed',active_slot=NULL,finished_at=@t+3,result_summary='Test provjera' WHERE id=@check;
INSERT INTO ub_police_checks(org_id,officer_cid,subject_cid,officer_rank,action,reason,started_at)
 VALUES(@org,'G61_TEST_OFFICER','G61_TEST_SUBJECT',2,'search','Test RP razlog',@t+10);
UPDATE ub_police_checks SET status='cancelled',active_slot=NULL,finished_at=@t+11,result_summary='Test prekid' WHERE id=LAST_INSERT_ID();
SELECT COUNT(*)=2 AS history_ok FROM ub_police_checks WHERE org_id=@org AND active_slot IS NULL;
-- An invalid rank, same subject/officer, mismatched status or invalid active_slot must fail.
-- Test rank deletion trigger, non-police ACL rejection and stale revisions separately in a disposable DB.
