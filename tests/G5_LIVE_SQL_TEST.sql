-- Dedicated disposable TEST database only. Requires successful migrations #1-44.
-- These cases exercise real MariaDB procedures (not yet run in development environment).
CALL ub_org_create('g5test','g5_test_mup','G5 Test MUP','police',30,0,0);
SET @g5org=(SELECT id FROM ub_organizations WHERE code='g5_test_mup');
SET @g5rev=(SELECT revision FROM ub_organizations WHERE id=@g5org);
CALL ub_org_ops_configure('g5test',@g5org,@g5rev,2,'color',4);
SELECT chat_color=4 AS color_ok FROM ub_org_ops WHERE org_id=@g5org;
SET @g5rev=(SELECT revision FROM ub_organizations WHERE id=@g5org);
CALL ub_org_ops_configure('g5test',@g5org,@g5rev,2,'gps',18);
SELECT gps_mask=18 AS exact_rank_mask FROM ub_org_ops WHERE org_id=@g5org;
-- Use existing dedicated test character ids; substitute them yourself:
-- SET @testchar='TEST_CITIZENID';
-- CALL ub_org_member('g5test',@g5org,(SELECT revision FROM ub_organizations WHERE id=@g5org),@testchar,2,'add',2);
-- CALL ub_org_configure('g5test',@g5org,(SELECT revision FROM ub_organizations WHERE id=@g5org),'G5 Test MUP','police',30,0,0,1);
-- CALL ub_org_duty_begin(@testchar,@g5org,'',(SELECT revision FROM ub_organizations WHERE id=@g5org),UNIX_TIMESTAMP());
-- SELECT * FROM ub_org_duty_shifts WHERE citizenid=@testchar AND active_slot=1;
-- A repeated call must fail because ub_org_one_active_shift forbids a second open shift.
-- Attempt notice with rank 2 (default leader-only) must fail; leader assignment and then notice must succeed.
-- On a stopped server, close test shifts:
-- UPDATE ub_org_duty_shifts SET active_slot=NULL,ended_at=last_seen_at,end_reason='test_complete' WHERE citizenid=@testchar AND active_slot=1;
