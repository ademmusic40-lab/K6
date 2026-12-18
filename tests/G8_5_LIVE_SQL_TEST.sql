-- DISPOSABLE database after framework tables (including standard ox_inventory) and all 60 UB migrations.
-- These SQL fixtures exercise accounting only and never use the actual provider.
CALL ub_org_create('g85test','g85_a','G85 Attack','gang',30,0,0);
CALL ub_org_create('g85test','g85_v','G85 Rival','mafia',30,0,0);
SET @a=(SELECT id FROM ub_organizations WHERE code='g85_a');
SET @v=(SELECT id FROM ub_organizations WHERE code='g85_v');
UPDATE ub_organizations SET enabled=1,illegal_balance=1000 WHERE id=@a;
UPDATE ub_organizations SET enabled=1,illegal_balance=10000 WHERE id=@v;
INSERT INTO ub_players_meta(citizenid,level) VALUES('G85_RAIDER',6),('G85_HACKER',10),('G85_DEALER',6);
INSERT INTO ub_org_members(citizenid,org_id,rank_no,leader_slot) VALUES('G85_RAIDER',@a,1,NULL),('G85_HACKER',@a,10,1),('G85_DEALER',@a,1,NULL);
CALL ub_illegal_role_choose('G85_RAIDER','provalnik',0);
CALL ub_illegal_role_choose('G85_HACKER','haker',0);
CALL ub_illegal_role_choose('G85_DEALER','diler_droge',0);
INSERT INTO ub_org_asset_points(org_id,kind,x,y,z,w) VALUES(@a,'equipment',100,0,0,0),(@v,'equipment',300,0,0,0);
SET @old='[{"name":"WEAPON_PISTOL","count":1,"slot":1,"metadata":{"serial":"G85_FIXTURE"}}]';
INSERT INTO ox_inventory(owner,name,data) VALUES('',CONCAT('ub_org_shared_',@a),'[]'),('',CONCAT('ub_org_shared_',@v),@old);
CALL ub_org_raid_commit('g85-raid','G85_RAIDER',@a,@v,@old,'[]','[]',@old,1);
SELECT (SELECT illegal_balance FROM ub_organizations WHERE id=@a)=1500 AND (SELECT illegal_balance FROM ub_organizations WHERE id=@v)=9500 AS raid_cash_conserved;
SELECT data='[]' AS victim_empty FROM ox_inventory WHERE owner='' AND name=CONCAT('ub_org_shared_',@v);
SELECT data=@old AS original_weapon_moved FROM ox_inventory WHERE owner='' AND name=CONCAT('ub_org_shared_',@a);
-- Must fail separately for same receipt, cooldown and changed data.
-- CALL ub_org_raid_commit('g85-raid','G85_RAIDER',@a,@v,@old,'[]','[]',@old,1);
INSERT INTO ub_bank_heist_sites(label,entry_x,entry_y,entry_z,panel_x,panel_y,panel_z,vault_x,vault_y,vault_z,enabled)
 VALUES('G85 SQL bank',100,0,0,110,0,0,120,0,0,1);
SET @bank=LAST_INSERT_ID();
SET @budget=(SELECT balance FROM ub_state_budget WHERE id=1);
CALL ub_bank_heist_settle('g85-bank',@a,'G85_HACKER','G85_HACKER',@bank,1);
SELECT bank_type='rural' AND amount BETWEEN 5000 AND 8000 AND alert_phase='vault' AS hacked_receipt FROM ub_bank_heists WHERE request_key='g85-bank';
SET @rural=(SELECT amount FROM ub_bank_heists WHERE request_key='g85-bank');
SELECT (SELECT illegal_balance FROM ub_organizations WHERE id=@a)=1500+@rural AND (SELECT balance FROM ub_state_budget WHERE id=1)=@budget-@rural AS heist_conserved;
-- Independent city bank/organization so existing cooldown remains in effect.
INSERT INTO ub_players_meta(citizenid,level) VALUES('G85_URBAN',10);
INSERT INTO ub_org_members(citizenid,org_id,rank_no,leader_slot) VALUES('G85_URBAN',@v,1,NULL);
INSERT INTO ub_bank_heist_sites(label,entry_x,entry_y,entry_z,panel_x,panel_y,panel_z,vault_x,vault_y,vault_z,enabled,bank_type)
 VALUES('G85 urban SQL bank',200,0,0,210,0,0,220,0,0,1,'urban');
SET @urbanbank=LAST_INSERT_ID();
CALL ub_bank_heist_settle('g85-urban',@v,'G85_URBAN','',@urbanbank,1);
SELECT bank_type='urban' AND amount BETWEEN 18000 AND 25000 AND alert_phase='entry' AS urban_receipt FROM ub_bank_heists WHERE request_key='g85-urban';
SET @urban=(SELECT amount FROM ub_bank_heists WHERE request_key='g85-urban');
SELECT (SELECT illegal_balance FROM ub_organizations WHERE id=@v)=9500+@urban AND (SELECT balance FROM ub_state_budget WHERE id=1)=@budget-@rural-@urban AS both_heists_conserved;
-- Separate negative check: stale revision / replay must fail.
-- CALL ub_bank_heist_settle('g85-urban-stale',@v,'G85_URBAN','',@urbanbank,0);
-- Must fail separately when repeated:
-- CALL ub_bank_heist_settle('g85-bank',@a,'G85_HACKER','G85_HACKER',@bank,1);
INSERT INTO ub_crime_zones(label,x,y,z,radius,enabled,owner_org) VALUES('G85 supply zone',100,0,0,50,1,@a);
INSERT INTO ub_illegal_supply_sites(label,x,y,z,w,item_name,unit_price,enabled) VALUES('G85 supply fixture',100,0,0,0,'weed_bag',55,1);
SET @site=LAST_INSERT_ID();
CALL ub_illegal_supply_prepare('g85-supply-1','G85_DEALER',@a,@site,1,5);
SELECT amount=275 AND quantity=5 AND status='reserved' AS exact_quote FROM ub_illegal_supply_receipts WHERE request_key='g85-supply-1';
-- Direct fake completion ONLY to test SQL quota; does not move any Qbox cash or provider item.
UPDATE ub_illegal_supply_receipts SET status='completed',completed_at=UNIX_TIMESTAMP() WHERE request_key='g85-supply-1';
CALL ub_illegal_supply_prepare('g85-supply-2','G85_DEALER',@a,@site,1,5);
UPDATE ub_illegal_supply_receipts SET status='completed',completed_at=UNIX_TIMESTAMP() WHERE request_key='g85-supply-2';
CALL ub_illegal_supply_prepare('g85-supply-3','G85_DEALER',@a,@site,1,5);
UPDATE ub_illegal_supply_receipts SET status='completed',completed_at=UNIX_TIMESTAMP() WHERE request_key='g85-supply-3';
-- Must fail separately before completed payday:
-- CALL ub_illegal_supply_prepare('g85-supply-4','G85_DEALER',@a,@site,1,1);
