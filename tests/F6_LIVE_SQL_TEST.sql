-- DISPOSABLE clean UB F6 database ONLY; FXServer STOPPED. Leaves test records.
-- Not executed in development environment. Run with a client that stops on errors.
DELIMITER //
CREATE PROCEDURE ub_f6_fixture_assert(IN ok BOOLEAN,IN msg VARCHAR(128))
BEGIN
 IF ok IS NULL OR ok=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=msg; END IF;
END//
DELIMITER ;
CALL ub_f6_fixture_assert((SELECT COUNT(*)=0 FROM ub_properties),'Use a clean disposable DB');
CALL ub_job_company_map('drvosjeca',123,123,25,0);
CALL ub_job_company_map('drvosjeca',130,130,25,0);
SET @p=(SELECT property_id FROM ub_job_company_settings WHERE job='drvosjeca');
CALL ub_f6_fixture_assert((SELECT COUNT(*)=1 FROM ub_properties WHERE sub_type='work_drvosjeca'),'Duplicate mapping');
SET @revision=(SELECT revision FROM ub_job_company_settings WHERE job='drvosjeca');
CALL ub_job_company_configure('drvosjeca',@revision,17,450000,12,20,1);
CALL ub_f6_fixture_assert((SELECT price=450000 FROM ub_properties WHERE id=@p),'Config not synced');
UPDATE ub_properties SET owner='F6_OWNER',ub_business_slot=1,locked=0,ub_business_open=1 WHERE id=@p;
INSERT INTO ub_job_work(citizenid,job,earnings,paydays) VALUES('F6_WORKER','drvosjeca',0,0),('F6_OWNER','drvosjeca',0,0);
UPDATE ub_job_work SET earnings=earnings+150 WHERE citizenid='F6_WORKER';
UPDATE ub_job_work SET earnings=earnings+150 WHERE citizenid='F6_OWNER';
UPDATE ub_job_work SET earnings=0 WHERE citizenid='F6_WORKER'; -- payday reset, not new income
CALL ub_f6_fixture_assert((SELECT COUNT(*)=1 FROM ub_job_company_work),'Own work/reset improperly credited');
SET @w=(SELECT MIN(id) FROM ub_job_company_work WHERE property_id=@p);
SET @before=(SELECT balance FROM ub_state_budget WHERE id=1);
CALL ub_job_company_settle(@w,@p);
CALL ub_job_company_settle(@w,@p);
CALL ub_f6_fixture_assert((SELECT ub_business_balance=18 FROM ub_properties WHERE id=@p),'12 percent or replay failed');
CALL ub_f6_fixture_assert((SELECT balance=@before+1 FROM ub_state_budget WHERE id=1),'Wrong company tax');
UPDATE ub_job_work SET earnings=earnings+150 WHERE citizenid='F6_WORKER';
SET @w2=(SELECT MAX(id) FROM ub_job_company_work WHERE property_id=@p);
CALL ub_job_company_settle(@w2,@p);
CALL ub_f6_fixture_assert((SELECT ub_business_balance=20 FROM ub_properties WHERE id=@p),'Hourly cap failed');
UPDATE ub_properties SET locked=1,ub_business_open=0 WHERE id=@p;
UPDATE ub_job_work SET earnings=earnings+150 WHERE citizenid='F6_WORKER';
CALL ub_f6_fixture_assert((SELECT earnings=300 FROM ub_job_work WHERE citizenid='F6_WORKER'),'Worker pay changed');
CALL ub_f6_fixture_assert((SELECT COUNT(*)=2 FROM ub_job_company_work),'Closed company improperly credited');
DROP PROCEDURE ub_f6_fixture_assert;
SELECT 'F6 LIVE FIXTURE PASSED' AS result;
