-- Only on disposable F7 database with server STOPPED. Test IDs intentionally artificial.
-- Expect checks to show expected=actual; never run in production.
INSERT INTO ub_job_work(citizenid,job,earnings) VALUES ('F7_TEST_WOOD','drvosjeca',0),('F7_TEST_DRIVER','kamiondzija',0);
UPDATE ub_freight_nodes SET stock=0,reserved=0 WHERE node_key IN ('wood_base','sawmill') AND cargo='wood';
UPDATE ub_freight_routes SET enabled=1,px=0,py=0,pz=0,ph=0,dx=500,dy=0,dz=0 WHERE route_key='wood';
UPDATE ub_job_work SET earnings=earnings+300,freight_units=freight_units+6 WHERE citizenid='F7_TEST_WOOD';
SELECT 'production' test,6 expected,stock actual FROM ub_freight_nodes WHERE node_key='wood_base' AND cargo='wood';
UPDATE ub_job_work SET earnings=0,paydays=paydays+1 WHERE citizenid='F7_TEST_WOOD';
SELECT 'payday no production' test,6 expected,stock actual FROM ub_freight_nodes WHERE node_key='wood_base' AND cargo='wood';
SET @f7a=UUID(); CALL ub_freight_reserve(@f7a,'F7_TEST_DRIVER','wood',1850);
SELECT 'reservation' test,0 expected,stock actual,6 expected_reserved,reserved FROM ub_freight_nodes WHERE node_key='wood_base' AND cargo='wood';
CALL ub_freight_cancel(@f7a); CALL ub_freight_cancel(@f7a);
SELECT 'cancel once' test,6 expected,stock actual,0 expected_reserved,reserved FROM ub_freight_nodes WHERE node_key='wood_base' AND cargo='wood';
SET @f7b=UUID(); CALL ub_freight_reserve(@f7b,'F7_TEST_DRIVER','wood',1850);
CALL ub_freight_complete(@f7b,'F7_TEST_DRIVER',1850); CALL ub_freight_complete(@f7b,'F7_TEST_DRIVER',1850); CALL ub_freight_cancel(@f7b);
SELECT 'delivery once' test,6 expected,stock actual FROM ub_freight_nodes WHERE node_key='sawmill' AND cargo='wood';
SELECT 'driver once' test,350 expected,earnings actual FROM ub_job_work WHERE citizenid='F7_TEST_DRIVER';
UPDATE ub_freight_routes SET enabled=1,px=100,py=0,pz=0,ph=0,dx=500,dy=0,dz=0 WHERE route_key='diesel68';
UPDATE ub_fuel_stock SET stock=10000 WHERE station='route68' AND fuel='diesel';
UPDATE ub_freight_nodes SET stock=6000,reserved=0 WHERE node_key='refinery' AND cargo='diesel';
SET @f7c=UUID(); CALL ub_freight_reserve(@f7c,'F7_TEST_DRIVER','diesel68',1850);
UPDATE ub_job_work SET earnings=1800 WHERE citizenid='F7_TEST_DRIVER';
CALL ub_freight_complete(@f7c,'F7_TEST_DRIVER',1850);
SELECT 'fuel delivered' test,11000 expected,stock actual FROM ub_fuel_stock WHERE station='route68' AND fuel='diesel';
SELECT 'clipped salary' test,1850 expected,earnings actual FROM ub_job_work WHERE citizenid='F7_TEST_DRIVER';
SELECT 'clipped receipt' test,50 expected,paid actual FROM ub_freight_orders WHERE request_key=@f7c;
-- This is a disposable database; rows intentionally retained for examination.
