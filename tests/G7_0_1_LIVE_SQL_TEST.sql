-- Disposable DB only, after all 52 migrations. Test of actual income procedure/trigger.
-- Not executed on live MariaDB here.
CALL ub_org_create('income_test','g701_test_gang','Income Fixture','gang',30,0,0);
SET @o=(SELECT id FROM ub_organizations WHERE code='g701_test_gang');
UPDATE ub_organizations SET enabled=1 WHERE id=@o;
CALL ub_crime_zone_admin('income_test',0,0,'create','Income Fixture Zone',5000,4500,50,40,0,'Fixture mapping');
SET @z=(SELECT id FROM ub_crime_zones WHERE label='Income Fixture Zone');
-- Direct SQL fixtures, not player actions.
UPDATE ub_crime_zones SET enabled=1,owner_org=@o WHERE id=@z;
SELECT next_income_at BETWEEN UNIX_TIMESTAMP()+3595 AND UNIX_TIMESTAMP()+3600 AS schedule_after_capture FROM ub_crime_zones WHERE id=@z;
SET @epoch=(SELECT income_epoch FROM ub_crime_zones WHERE id=@z);
-- Simulate one elapsed hour, without waiting in a disposable DB.
UPDATE ub_crime_zones SET next_income_at=UNIX_TIMESTAMP()-10 WHERE id=@z;
SET @due=(SELECT next_income_at FROM ub_crime_zones WHERE id=@z);
CALL ub_crime_income_settle(@z,@epoch,@due);
SELECT amount BETWEEN 200 AND 300 AND amount=rolled_amount AND status='paid' AS random_paid FROM ub_crime_zone_income WHERE zone_id=@z;
SELECT illegal_balance=(SELECT amount FROM ub_crime_zone_income WHERE zone_id=@z) AS org_balance_ok FROM ub_organizations WHERE id=@o;
CALL ub_crime_income_settle(@z,@epoch,@due); -- duplicate must be ignored.
SELECT COUNT(*)=1 AS no_replay FROM ub_crime_zone_income WHERE zone_id=@z;
UPDATE ub_crime_zones SET next_income_at=UNIX_TIMESTAMP()-7200 WHERE id=@z;
SET @overdue=(SELECT next_income_at FROM ub_crime_zones WHERE id=@z);
CALL ub_crime_income_settle(@z,@epoch,@overdue);
SELECT COUNT(*)=2 AS no_multiple_backpay FROM ub_crime_zone_income WHERE zone_id=@z;
SELECT next_income_at BETWEEN UNIX_TIMESTAMP()+3595 AND UNIX_TIMESTAMP()+3600 AS rescheduled FROM ub_crime_zones WHERE id=@z;
UPDATE ub_organizations SET illegal_balance=999900 WHERE id=@o;
UPDATE ub_crime_zones SET next_income_at=UNIX_TIMESTAMP()-10 WHERE id=@z;
SET @due=(SELECT next_income_at FROM ub_crime_zones WHERE id=@z);
CALL ub_crime_income_settle(@z,@epoch,@due);
SELECT amount=0 AND status='capacity' AS capacity_guard FROM ub_crime_zone_income WHERE zone_id=@z ORDER BY id DESC LIMIT 1;
UPDATE ub_crime_zones SET owner_org=NULL WHERE id=@z;
SELECT next_income_at IS NULL AND income_epoch>@epoch AS reset_on_neutralization FROM ub_crime_zones WHERE id=@z;
CALL ub_crime_income_settle(@z,@epoch,@due); -- stale period, no credit.
SELECT COUNT(*)=3 AS old_owner_no_credit FROM ub_crime_zone_income WHERE zone_id=@z;
