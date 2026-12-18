-- Test database ONLY. Requires all 43 migrations. Do not run on production.
CALL ub_org_create('g41_test','g41_check_mup','G4.1 TEST MUP','police',30,0,0);
SET @p=(SELECT id FROM ub_organizations WHERE code='g41_check_mup');
SELECT member_limit=30 AS default_limit FROM ub_organizations WHERE id=@p;
SELECT rank_no,label FROM ub_org_ranks WHERE org_id=@p ORDER BY rank_no;
CALL ub_org_create('g41_test','g41_check_legal','G4.1 TEST Legal','legal',30,0,0);
SET @o=(SELECT id FROM ub_organizations WHERE code='g41_check_legal');
CALL ub_org_vehicle('g41_test',@o,1,'bison',1,1,0,0,0,0,0,0);
SET @r=(SELECT revision FROM ub_organizations WHERE id=@o);
CALL ub_org_vehicle_rank_set('g41_test',@o,@r,'bison',1,0,2);
SELECT rank_mask=1 AS exact_rank_one FROM ub_org_vehicles_config WHERE org_id=@o AND model='bison';
SET @r=(SELECT revision FROM ub_organizations WHERE id=@o);
CALL ub_org_vehicle_rank_set('g41_test',@o,@r,'bison',0,0,2);
SELECT rank_mask=0 AS no_access FROM ub_org_vehicles_config WHERE org_id=@o AND model='bison';
SET @r=(SELECT revision FROM ub_organizations WHERE id=@o);
CALL ub_org_vehicle_rank_set('g41_test',@o,@r,'bison',0,1,2);
SELECT rank_mask IS NULL AS fallback FROM ub_org_vehicles_config WHERE org_id=@o AND model='bison';
-- Verify rejected leader spoof separately: use role 4 with a non-member citizen ID and current revision.
-- Verify 31st member and rank removal with dedicated test accounts; clean up test DB after.
