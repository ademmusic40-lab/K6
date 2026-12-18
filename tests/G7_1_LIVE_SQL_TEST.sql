-- Disposable MariaDB after all 53 migrations; not executed on actual DB here.
-- Test role choice only. Native ox_inventory stash requires a real FiveM server.
INSERT INTO ub_players_meta(citizenid,level) VALUES('G71_TEST_ROLE',10);
CALL ub_illegal_role_choose('G71_TEST_ROLE','haker',0);
SELECT role='haker' AND revision=1 AS hacker_ok FROM ub_illegal_specializations WHERE citizenid='G71_TEST_ROLE';
-- Must fail when tested separately (stale revision and switch cooldown):
-- CALL ub_illegal_role_choose('G71_TEST_ROLE','provalnik',0);
-- CALL ub_illegal_role_choose('G71_TEST_ROLE','provalnik',1);
CALL ub_illegal_role_choose('G71_TEST_ROLE','',1);
SELECT role IS NULL AND revision=2 AS quit_ok FROM ub_illegal_specializations WHERE citizenid='G71_TEST_ROLE';
UPDATE ub_illegal_specializations SET selected_at=UNIX_TIMESTAMP()-3601 WHERE citizenid='G71_TEST_ROLE';
CALL ub_illegal_role_choose('G71_TEST_ROLE','obijac_auta',2);
CALL ub_org_create('g71test','g71_test_mup','G7.1 Legal Fixture','police',30,0,0);
SET @org=(SELECT id FROM ub_organizations WHERE code='g71_test_mup');
INSERT INTO ub_org_members(citizenid,org_id,rank_no,leader_slot) VALUES('G71_TEST_ROLE',@org,1,NULL);
SELECT role IS NULL AND revision=4 AS legal_membership_invalidates FROM ub_illegal_specializations WHERE citizenid='G71_TEST_ROLE';
-- Must fail separately even though level 10:
-- CALL ub_illegal_role_choose('G71_TEST_ROLE','haker',4);
