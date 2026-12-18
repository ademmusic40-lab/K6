"""Verify cumulative SQL contains each exact ordered migration, and active profile is G4."""
import pathlib,re
r=pathlib.Path(__file__).resolve().parents[1]
order=[x.split(' ',1)[1] for x in (r/'sql/MIGRATION_ORDER.txt').read_text().splitlines() if re.match(r'^\d+ ',x)]
assert len(order)==69 and len(set(order))==69
fresh=(r/'sql/INSTALL_FRESH_K6.sql').read_text()
start=fresh.index('-- === '+order[0]+' ===')
expected='\n'.join('-- === '+p+' ===\n'+(r/p).read_text().rstrip()+'\n' for p in order)
assert fresh[start:]==expected,'fresh SQL not equal to ordered migrations'
assert not (r/'ub_e9.cfg').exists()
assert (r/'sql/VERIFY_K5.sql').exists()
assert len(list((r/'resources').glob('*/fxmanifest.lua')))==11
assert len(list((r/'legacy_resources').glob('*/fxmanifest.lua')))==9
print('K cumulative SQL exact migration sequence and active/quarantined layout verified')

config=(r/'resources/ub_core/shared/bank_heists.lua').read_text()
settle=(r/'resources/ub_core/sql/ub_bank_heist_types_G8_5_1.sql').read_text()
for bank,lo,hi in [('rural',5000,8000),('urban',18000,25000)]:
    assert re.search(rf'{bank}=\{{[^}}]*minReward={lo},maxReward={hi}',config)
    assert f"btype='{bank}' THEN SET lo={lo};SET hi={hi};" in settle
    assert f"bank_type='{bank}' AND amount BETWEEN {lo} AND {hi}" in settle
assert 'SET n=lo+FLOOR(RAND()*(hi-lo+1));' in settle
assert 'p_min' not in settle and 'p_max' not in settle
print('Bank reward range contract verified across display, SQL constraints and settlement')

armored=(r/'resources/ub_jobs/sql/ub_armored_transport_G9.sql').read_text()
armored_ui=(r/'resources/ub_jobs/shared/armored_config.lua').read_text()
assert 'payByCrew={[1]=525,[2]=438,[3]=350}' in armored_ui
assert 'CASE crew_n WHEN 1 THEN 525 WHEN 2 THEN 438 ELSE 350 END' in armored
assert 'LEAST(wage,GREATEST(0,1900-w.earnings))' in armored
assert 'UNIQUE KEY ub_armored_crew_active(citizenid,active_slot)' in armored
assert "cargo_kind<>'cash'" in armored
print('G9 crew tariff, individual payday cap, active-slot and protected cargo contracts verified')

civil=(r/'resources/ub_jobs/sql/ub_civil_work_H.sql').read_text()
cfg=(r/'resources/ub_jobs/shared/jobs_config.lua').read_text()
jobs=re.findall(r"WHEN '([a-z_]+)' THEN SET wage=(\d+)(?:\*p_units)?;SET cap=(\d+);",civil)
assert len(jobs)==19
for key,wage,cap in jobs:
    line=next(x for x in cfg.splitlines() if f'local j=JobsConfig.List.{key};' in x)
    assert f'j.taskPay={wage};' in line and f'j.cap={cap};' in line,(key,line)
assert civil.count("'Nacrt 1'")==19 and civil.count("'Nacrt 2'")==19
assert 'bonus_earnings=bonus_earnings+bonus' in civil and 'SET bonus=IF(paid>0,p_bonus,0)' in civil
assert 'request_key VARCHAR(36) PRIMARY KEY' in civil
print('H 19 canonical job tariffs/caps, 38 draft routes, separate bonus and idempotent receipt verified')

court=(r/'resources/ub_police/sql/ub_police_I.sql').read_text()
for name in ('ub_court_open','ub_court_withdraw','ub_court_bond_settle','ub_court_decide','ub_court_probation_update','ub_prison_work_finish'):
    assert 'CREATE PROCEDURE '+name in court
assert "UNIQUE KEY ub_court_probation_active(subject_cid,active_slot)" in court
assert 'request_key VARCHAR(36) PRIMARY KEY' in court
assert "status='completed' AND hour_id>v_hour" in court
assert 'jail_generation=jail_generation+1' in court
assert "bond_state='held'" in court and "WHEN bond_state='held' THEN 'refundable'" in court
assert "v_missed<180" in court and "p_kind='defaulted'" in court
assert 'LEAST(60,FLOOR(v_total/5))' in court
assert "fine_state='unpaid' AND court_state<>'pending' AND fine_amount=?" in (r/'resources/ub_core/server/finance.lua').read_text()
print('I court procedures, one probation, online payday contract, prison generations, bail conditions, work cap and fine CAS verified')

admin=(r/'resources/ub_core/sql/ub_admin_J.sql').read_text()
for proc in ('ub_admin_sanction','ub_admin_revoke_sanction','ub_admin_staff_set','ub_admin_report_action'):
 assert 'CREATE PROCEDURE '+proc in admin
for index in ('ub_admin_duty_active(license,active_slot)','ub_admin_one_ban(target_license,active_ban)','ub_admin_one_report(reporter_license,active_slot)','ub_admin_report_revision(report_id,revision)'):
 assert 'UNIQUE KEY '+index in admin
assert 'v_rev<>p_rev' in admin and "v_state<>'prepared'" in admin
assert 'set ub_admin_enabled 1' in (r/'ub_k5.cfg').read_text()
server=(r/'resources/ub_core/server/admin.lua').read_text()
assert 'GetPlayerIdentifiers' in server and 'UBAdminBankCorrection' in server and 'playerConnecting' in server
assert 'exports(\'IsUBHeadAdmin\'' in server
assert not any(re.search(r"IsPlayerAceAllowed\([^,]+,\s*['\"]command['\"]",p.read_text()) for p in (r/'resources').rglob('*.lua') if 'tests' not in p.parts)
print('J durable staff duty, sanction, report revision, explicit head ACL and migration contract verified')

fleet=(r/'resources/ub_jobs/sql/ub_fleet_layout_K1_K2.sql').read_text()
assert 'CREATE PROCEDURE ub_job_fleet_map' in fleet
assert 'UNIQUE KEY ub_fleet_history_revision(job,slot_no,revision)' in fleet
assert 'p_expected<>v_rev' in fleet and 'FOR UPDATE' in fleet
assert 'CREATE TRIGGER ub_org_slot_civil_insert' in fleet and 'CREATE TRIGGER ub_org_slot_civil_update' in fleet
assert 'setr ub_jobs_fleet_layout_enabled 1' in (r/'ub_k5.cfg').read_text()
print('K mapping revision, history, cross-fleet validated parking, config and SQL ordering verified')

map_sql=(r/'resources/ub_jobs/sql/ub_job_layout_K3.sql').read_text()
assert 'CREATE PROCEDURE ub_job_map_save' in map_sql
assert 'UNIQUE KEY ub_job_map_history_revision(job,point_kind,slot_no,revision)' in map_sql
assert 'IF p_expected<>v_rev THEN SIGNAL' in map_sql
assert 'setr ub_job_layout_enabled 1' in (r/'ub_k5.cfg').read_text()
assert "'server/job_layout.lua','server/main.lua'" in (r/'resources/ub_jobs/fxmanifest.lua').read_text()
print('K3 map CAS/history, activation profile and boot ordering verified')

k4=(r/'resources/ub_core/sql/ub_config_K4.sql').read_text()
spec=(r/'resources/ub_core/server/k4_catalog.lua').read_text()
seed=re.findall(r"\('([\w.]+)',(\d+),(\d+),(\d+),(\d+),(\d+)\)",k4)
catalog=re.findall(r"\['([\w.]+)'\]=\{[^\n]+default=(\d+),min=(\d+),max=(\d+),unit=",spec)
assert len(seed)==len(catalog)==262
assert {k:(n,lo,hi,n,n) for k,n,lo,hi in catalog}=={k:(n,lo,hi,a,d) for k,n,lo,hi,a,d in seed}
assert 'SELECT active_value INTO wage' in k4 and 'SELECT active_value INTO cap' in k4 and '1900-w.earnings' not in k4.split('CREATE PROCEDURE ub_armored_deliver')[1]
assert 'CREATE PROCEDURE ub_k4_asset_price' in k4 and 'COALESCE(v_owner' in k4 and 'v_rev<>p_revision' in k4
assert 'setr ub_k4_enabled 1' in (r/'ub_k5.cfg').read_text()
print('K4 canonical setting seed, bounds, H/G9 settlement and state asset price CAS contracts verified')

profile=(r/'ub_k5.cfg').read_text().splitlines()
first=next(i for i,line in enumerate(profile) if line.startswith('ensure '))
assert not any(re.match(r'^setr?\s',line) for line in profile[first:])
assert not any(re.match(r'^ensure\s+.*npwd',line,re.I) for line in profile)
assert order[-2]=='resources/ub_core/sql/ub_stability_K5.sql'
wallet=(r/order[-2]).read_text()
assert 'ENGINE=InnoDB' in wallet and 'CONSTRAINT ub_wallet_moves_rule CHECK' in wallet
assert "ENUM('prepared','debiting','debited','crediting','credited','completed','rejected','review')" in wallet
manifest=(r/'resources/ub_core/fxmanifest.lua').read_text()
assert manifest.index('server/k5_wallet.lua')<manifest.index('server/finance.lua')
print('K5 convar ordering, no NPWD ensure, durable wallet migration and boot order verified')

assert 'ensure ub_inventory_limits' in (r/'ub_k5.cfg').read_text()
assert profile.index('ensure ub_core')<profile.index('ensure ub_inventory_limits')<profile.index('ensure ub_vehicles')
assert "food=5,drink=5,drugs=2000,firstaid=3" in (r/'resources/ub_inventory_limits/config.lua').read_text()
assert "'server/consumables.lua','server/retail_items.lua'" in manifest
for f in ('resources/ub_vehicles/server/business_retail.lua','resources/ub_jobs/server/illegal_supply.lua'):
 assert 'exports.ub_inventory_limits:CanAdd(' in (r/f).read_text() and 'exports.ub_inventory_limits:AddItem(' in (r/f).read_text()
html=(r/'resources/ub_hud/ui/index.html').read_text()
assert '<span>LEVEL</span>' in html
print('K5.1 personal category config, item grant gate, boot ordering and TAB LEVEL header verified')

assert order[-1]=='resources/ub_properties/sql/ub_estate_storage_K6.sql'
k6=(r/order[-1]).read_text()
assert 'UNIQUE KEY ub_estate_safe_active(property_id,active_slot)' in k6
assert 'FOR UPDATE' in k6 and 'safe_cash_legal' in k6 and "s='wallet_done'" in k6
assert 'set ub_estate_storage_enabled 1' in (r/'ub_k5.cfg').read_text()
assert 'IsEstateStorageEmpty' in (r/'resources/ub_vehicles/server/commerce.lua').read_text()
print('K6 private stash, sale guard, active journal, provenance and SQL order verified')
