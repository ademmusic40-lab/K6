-- MariaDB integration test; only on a disposable test copy with FXServer stopped.
-- Existing F7_LIVE_SQL_TEST.sql still tests actual inventory transfer and recovery.
INSERT INTO ub_job_work(citizenid,job,earnings) VALUES ('F71_TEST_DRIVER','kamiondzija',1750);
-- Snapshot both stock tables; every assertion below should leave them unchanged.
CREATE TEMPORARY TABLE f71_nodes_before AS SELECT * FROM ub_freight_nodes;
CREATE TEMPORARY TABLE f71_fuel_before AS SELECT * FROM ub_fuel_stock;
SET @f71a=UUID();
CALL ub_freight_reserve(@f71a,'F71_TEST_DRIVER','npc_cars',1850);
SELECT 'npc receipt reserved' test,'reserved' expected,status actual,contract_type FROM ub_freight_orders WHERE request_key=@f71a;
CALL ub_freight_complete(@f71a,'F71_TEST_DRIVER',1850);
CALL ub_freight_complete(@f71a,'F71_TEST_DRIVER',1850);
CALL ub_freight_cancel(@f71a);
SELECT 'cap once' test,100 expected,paid actual,status,active_slot FROM ub_freight_orders WHERE request_key=@f71a;
SELECT 'combined cap' test,1850 expected,earnings actual FROM ub_job_work WHERE citizenid='F71_TEST_DRIVER';
SET @f71b=UUID();
CALL ub_freight_reserve(@f71b,'F71_TEST_DRIVER','npc_mail',1850);
SELECT 'cap blocks another order' test,0 expected,COUNT(*) actual FROM ub_freight_orders WHERE request_key=@f71b;
UPDATE ub_job_work SET earnings=0,paydays=paydays+1 WHERE citizenid='F71_TEST_DRIVER';
SET @f71c=UUID();
CALL ub_freight_reserve(@f71c,'F71_TEST_DRIVER','npc_mail',1850);
CALL ub_freight_cancel(@f71c);
CALL ub_freight_cancel(@f71c);
SELECT 'cancel no payout' test,0 expected,paid actual,status,active_slot FROM ub_freight_orders WHERE request_key=@f71c;
SET @f71d=UUID();
CALL ub_freight_reserve(@f71d,'F71_TEST_DRIVER','npc_parts',1850);
SELECT 'persistent cancel cooldown' test,0 expected,COUNT(*) actual FROM ub_freight_orders WHERE request_key=@f71d;
SELECT 'nodes unchanged' test,0 expected,COUNT(*) actual FROM ub_freight_nodes n
 JOIN f71_nodes_before b USING(node_key,cargo) WHERE n.stock<>b.stock OR n.reserved<>b.reserved OR n.capacity<>b.capacity;
SELECT 'fuel unchanged' test,0 expected,COUNT(*) actual FROM ub_fuel_stock n
 JOIN f71_fuel_before b USING(station,fuel) WHERE n.stock<>b.stock OR n.capacity<>b.capacity;
DROP TEMPORARY TABLE f71_nodes_before;
DROP TEMPORARY TABLE f71_fuel_before;
-- Disposable DB only. Test records intentionally retained for examination.
