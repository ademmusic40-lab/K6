-- Runtime-readiness contract, with fake SQL and resource states.
local commands,threads={},{}
local missingResource,missingColumn,missingIndex,missingRoutine,missingConstraint,missingEngine,missingTrigger
local maxShape=0
local t=os.time()
function GetResourceState(r)
 if r==missingResource then return 'stopped' end
 if r=='qbx_garages' and missingIndex=='conflict' then return 'started' end
 if r:match('^ub_') and not ({ub_core=true,ub_police=true,ub_hud=true,ub_autoskola=true,ub_documents=true,ub_banking=true,ub_vehicles=true,ub_properties=true,ub_jobs=true,ub_vip=true})[r] then return 'missing' end
 if ({chat=true,qbx_core=true,oxmysql=true,ox_lib=true,ox_inventory=true,qbx_vehiclekeys=true})[r] or r:match('^ub_') then return 'started' end
 return 'missing'
end
function GetConvar()return 'on'end
function GetConvarInt()return 0 end
function RegisterCommand(n,f)commands[n]=f end
function CreateThread(f)threads[#threads+1]=f end
function IsPlayerAceAllowed()return false end
function TriggerClientEvent()error('unauthorised diagnostics')end
exports={ox_inventory={Items=function()return true end}}
dofile('resources/ub_core/shared/business.lua');dofile('resources/ub_core/shared/job_companies.lua');dofile('resources/ub_core/shared/business_catalog.lua');dofile('resources/ub_core/server/e9_schema_contract.lua')
local index={['ub_estate_storage.PRIMARY']={'property_id'},['ub_estate_safe_ops.PRIMARY']={'id'},['ub_estate_safe_ops.ub_estate_safe_active']={'property_id','active_slot'},['ub_wallet_moves.PRIMARY']={'id'},['ub_k4_asset_price_history.PRIMARY']={'id'},['ub_k4_settings.PRIMARY']={'config_key'},['ub_k4_history.PRIMARY']={'id'},['ub_k4_history.ub_k4_history_revision']={'config_key','revision'},['ub_job_map_control.PRIMARY']={'id'},['ub_job_map_points.PRIMARY']={'job','point_kind','slot_no'},['ub_job_map_history.PRIMARY']={'id'},['ub_job_map_history.ub_job_map_history_revision']={'job','point_kind','slot_no','revision'},['ub_job_fleet_control.PRIMARY']={'id'},['ub_job_fleet_layout.PRIMARY']={'job','slot_no'},['ub_job_fleet_history.PRIMARY']={'id'},['ub_job_fleet_history.ub_fleet_history_revision']={'job','slot_no','revision'},['ub_admin_staff.PRIMARY']={'id'},['ub_admin_staff.license']={'license'},['ub_admin_duty.PRIMARY']={'session_key'},['ub_admin_duty.ub_admin_duty_active']={'license','active_slot'},['ub_admin_actions.PRIMARY']={'id'},['ub_admin_actions.request_key']={'request_key'},['ub_admin_sanctions.PRIMARY']={'id'},['ub_admin_sanctions.action_id']={'action_id'},['ub_admin_sanctions.ub_admin_one_ban']={'target_license','active_ban'},['ub_admin_reports.PRIMARY']={'id'},['ub_admin_reports.ub_admin_one_report']={'reporter_license','active_slot'},['ub_admin_report_events.PRIMARY']={'id'},['ub_admin_report_events.ub_admin_report_revision']={'report_id','revision'},['ub_court_staff.PRIMARY']={'citizenid'},['ub_court_reviews.PRIMARY']={'case_id'},['ub_court_probation.PRIMARY']={'case_id'},['ub_court_probation.ub_court_probation_active']={'subject_cid','active_slot'},['ub_prison_work_receipts.PRIMARY']={'request_key'},['ub_prison_work_points.PRIMARY']={'slot'},['ub_civil_work_receipts.PRIMARY']={'request_key'},['ub_armored_crew.PRIMARY']={'request_key','citizenid'},['ub_armored_crew.ub_armored_crew_active']={'citizenid','active_slot'},['ub_armored_crew.ub_armored_crew_seat']={'request_key','seat_no'},['ub_armored_shipments.PRIMARY']={'request_key'},['ub_armored_shipments.ub_armored_driver_active']={'active_driver'},['ub_armored_shipments.ub_armored_route_active']={'active_route'},['ub_org_raids.request_key']={'request_key'},['ub_bank_heists.request_key']={'request_key'},['ub_illegal_supply_receipts.request_key']={'request_key'},['ub_org_ransoms.request_key']={'request_key'},['ub_org_ransoms.ub_ransom_vehicle_active']={'slot_id','active_slot'},['ub_org_ransoms.ub_ransom_attacker_active']={'attacker_org','active_slot'},['ub_org_ransoms.ub_ransom_victim_active']={'victim_org','active_slot'},['ub_player_pickpockets.task_key']={'task_key'},['ub_player_pickpocket_returns.ub_pickpocket_return_once']={'custody_id','pickpocket_id'},['ub_illegal_job_receipts.task_key']={'task_key'},['ub_illegal_restitution_batches.PRIMARY']={'custody_id'},['ub_illegal_restitution_lines.PRIMARY']={'custody_id','receipt_id'},['ub_illegal_specializations.PRIMARY']={'citizenid'},['ub_crime_zone_income.ub_crime_income_once']={'zone_id','income_epoch','due_at'},['ub_crime_zone_history.ub_crime_zone_revision']={'zone_id','revision'},['ub_crime_wash.request_key']={'request_key'},['ub_police_investigation_events.ub_investigation_event_once']={'investigation_id','revision'},['ub_police_investigation_subjects.ub_inv_subject_role']={'investigation_id','subject_cid','role','active_slot'},['ub_police_investigation_links.ub_inv_link_once']={'investigation_id','source_kind','source_id'},['ub_police_investigation_evidence.ub_inv_evidence_once']={'evidence_id'},['ub_police_cases.ub_case_radar_once']={'radar_id'},['ub_police_vehicle_reports.ub_stolen_active']={'vin','active_slot'},['ub_police_tows.ub_tow_vehicle_active']={'vin','active_slot'},['ub_police_tows.ub_tow_worker_active']={'worker_cid','worker_slot'},['ub_police_tows.ub_tow_impound']={'impound_id'},['ub_police_warrants.ub_warrant_subject_active']={'subject_cid','active_slot'},['ub_police_warrants.ub_warrant_check_once']={'check_id'},['ub_police_dispatch.ub_dispatch_caller_active']={'caller_cid','active_slot'},['ub_police_dispatch.ub_dispatch_officer_active']={'assigned_cid','assignment_slot'},['ub_police_dispatch.ub_dispatch_crime_once']={'crime_ref'},['ub_police_cases.PRIMARY']={'id'},['ub_police_cases.ub_police_case_check']={'check_id'},['ub_police_cases.ub_police_case_custody']={'custody_id'},['ub_police_cases.ub_police_case_active']={'subject_cid','jail_active'},['ub_police_custody.PRIMARY']={'id'},['ub_police_custody.ub_custody_subject_active']={'subject_cid','active_slot'},['ub_police_custody.ub_custody_officer_active']={'officer_cid','active_slot'},['ub_police_evidence.PRIMARY']={'id'},['ub_police_evidence.ub_evidence_once']={'custody_id','evidence_key'},['ub_police_checks.PRIMARY']={'id'},['ub_police_checks.ub_police_officer_active']={'officer_cid','active_slot'},['ub_police_checks.ub_police_subject_active']={'subject_cid','active_slot'},['ub_org_ops.PRIMARY']={'org_id'},['ub_org_duty_shifts.PRIMARY']={'id'},['ub_org_duty_shifts.ub_org_one_active_shift']={'citizenid','active_slot'},['ub_org_notices.PRIMARY']={'id'},
 ['player_vehicles.ub_unique_vin']={'ub_vin'},['player_vehicles.ub_unique_plate']={'ub_plate_key'},['ub_payday_runs.PRIMARY']={'citizenid','hour_id'},
 ['ub_finance_paydays.PRIMARY']={'citizenid','hour_id'},['ub_job_work.PRIMARY']={'citizenid'},['ub_state_ledger.PRIMARY']={'reference'},['ub_asset_rent_payments.lease_hour']={'lease_id','hour_id'},['ub_fuel_stock.PRIMARY']={'station','fuel'},['ub_garages.ub_public_key_unique']={'ub_public_key'},['ub_properties.ub_business_owner_slot']={'owner','ub_business_slot'},['ub_business_history.ub_business_history_revision']={'property_id','revision'},['ub_business_prices.PRIMARY']={'property_id','ownership_revision','sku'},['ub_business_finance.PRIMARY']={'id'},['ub_business_stock.PRIMARY']={'property_id','ownership_revision','sku'},['ub_business_orders.ub_order_active']={'property_id','active_slot'},['ub_business_orders.ub_order_request']={'request_key'},['ub_business_orders.ub_order_finance']={'finance_id'},['ub_business_orders.ub_order_refund']={'refund_finance_id'},['ub_business_stock_moves.ub_stock_order_once']={'order_id'},['ub_business_retail.ub_retail_request']={'request_key'},['ub_business_retail.ub_retail_property_active']={'property_id','active_slot'},['ub_business_retail.ub_retail_buyer_active']={'buyer','active_slot'},['ub_business_retail.ub_retail_finance']={'finance_id'},['ub_business_stock_moves.ub_stock_retail_once']={'retail_id','kind'},['ub_business_npc_sales.ub_npc_property_slot']={'property_id','slot_id'},['ub_business_npc_sales.ub_npc_finance']={'finance_id'},['ub_business_stock_moves.ub_stock_npc_once']={'npc_id'},['ub_job_company_settings.PRIMARY']={'job'},['ub_job_company_settings.ub_job_company_property']={'property_id'},['ub_job_company_work.ub_job_company_finance']={'finance_id'},['ub_freight_orders.ub_freight_worker_slot']={'worker','active_slot'},['ub_freight_orders.ub_freight_pickup_slot']={'route_key','active_slot'},['ub_freight_orders.request_key']={'request_key'},['ub_freight_nodes.PRIMARY']={'node_key','cargo'},['ub_organizations.code']={'code'},['ub_org_members.PRIMARY']={'citizenid'},['ub_org_members.ub_org_one_leader']={'org_id','leader_slot'},['ub_org_ranks.PRIMARY']={'org_id','rank_no'},['ub_org_vehicles_config.PRIMARY']={'org_id','model'},['ub_org_equipment_config.PRIMARY']={'org_id','item_name'},['ub_org_finance.PRIMARY']={'id'},['ub_org_finance.request_key']={'request_key'},['ub_org_finance.ub_org_salary_once']={'citizenid','salary_hour'},['ub_org_asset_points.PRIMARY']={'org_id','kind'},['ub_org_vehicle_slots.PRIMARY']={'id'},['ub_org_vehicle_slots.ub_org_slot_number']={'org_id','model','slot_no'},['ub_org_uniforms.PRIMARY']={'id'},['ub_org_equipment_loans.PRIMARY']={'id'},['ub_org_equipment_loans.ub_org_loan_active']={'citizenid','item_name','active_slot'}
}
local sourceText=assert(io.open('resources/ub_core/server/e9_preflight.lua')):read('*a')
local function allPairs()
 local cs={}
 local body=assert(sourceText:match('local constraints=(.-)\n  local checkTables'))
 for tableName,name in body:gmatch("{'([^']+)','([^']+)'}")do cs[#cs+1]={tbl=tableName,name=name}end
 return cs
end
MySQL={query={await=function(q,params)
 local rows={}
 local scope={}
 for _,v in ipairs(params or {})do scope[v]=true end
 if q:find('information_schema.',1,true) then
  assert(params and #params>0 and #params<=24,'Unbounded schema query '..q)
  maxShape=math.max(maxShape,#params)
 end
 if q:find('information_schema.COLUMNS',1,true) then
  for tbl,cols in pairs(UBSchemaContract) do if scope[tbl] then for _,col in ipairs(cols) do if tbl..'.'..col~=missingColumn then rows[#rows+1]={tbl=tbl,col=col} end end end end
 elseif q:find('information_schema.TABLES',1,true) then
  for tbl in pairs(UBSchemaContract) do if scope[tbl] then rows[#rows+1]={tbl=tbl,engine=tbl==missingEngine and 'MyISAM' or 'InnoDB'}end end
 elseif q:find('information_schema.TRIGGERS',1,true) then
  for _,name in ipairs(params)do if name~=missingTrigger then rows[#rows+1]={name=name}end end
 elseif q:find('information_schema.ROUTINES',1,true) then
  for _,name in ipairs(params)do if name~=missingRoutine then rows[#rows+1]={name=name}end end
 elseif q:find('information_schema.TABLE_CONSTRAINTS',1,true) then
  for _,c in ipairs(allPairs())do if scope[c.tbl] and c.name~=missingConstraint then rows[#rows+1]=c end end
 elseif q:find('information_schema.STATISTICS',1,true) then
  for key,cols in pairs(index) do if key~=missingIndex then local tbl,idx=key:match('(.+)%.(.+)');if scope[tbl] then for i,col in ipairs(cols) do rows[#rows+1]={tbl=tbl,idx=idx,col=col,seq=i} end end end end
 elseif q:find('SELECT station,fuel FROM ub_fuel_stock',1,true) then
  for station,fuels in pairs({route68={'petrol','diesel','electric'},davis={'petrol','diesel','electric'},little_seoul={'petrol','diesel','electric'},el_rancho={'petrol','diesel','electric'},sandy={'petrol','diesel'},puerto={'petrol','diesel'},alamo={'petrol'},lsia={'aviation'},sandy_air={'aviation'}}) do for _,fuel in ipairs(fuels) do rows[#rows+1]={station=station,fuel=fuel} end end
 elseif q:find('SELECT job,property_id FROM ub_job_company_settings',1,true) then
  for job in pairs(UBJobCompanyConfig.byJob) do rows[#rows+1]={job=job} end
 else error('unexpected SQL '..q) end
 return rows
end},scalar={await=function(q,p) if q:find('information_schema.ROUTINES',1,true) and p and p[1]==missingRoutine then return nil end;return 1 end}}
dofile('resources/ub_core/server/e9_preflight.lua')
assert(not UBPaydayReady())
commands.ubcheck(10);assert(not UBPaydayReady()) -- non-admin cannot run
commands.ubcheck(0);assert(UBPaydayReady())
missingResource='ub_vehicles';assert(not UBPaydayReady());missingResource=nil
missingColumn='ub_payday_runs.stage';commands.ubcheck(0);assert(not UBPaydayReady());missingColumn=nil
missingIndex='ub_payday_runs.PRIMARY';commands.ubcheck(0);assert(not UBPaydayReady());missingIndex=nil
missingRoutine='ub_org_member_manage';commands.ubcheck(0);assert(not UBPaydayReady());missingRoutine=nil
missingRoutine='ub_org_pay_prepare';commands.ubcheck(0);assert(not UBPaydayReady());missingRoutine=nil
missingRoutine='ub_org_duty_begin';commands.ubcheck(0);assert(not UBPaydayReady());missingRoutine=nil
missingIndex='ub_police_warrants.ub_warrant_subject_active';commands.ubcheck(0);assert(not UBPaydayReady());missingIndex=nil
missingIndex='ub_police_cases.ub_case_radar_once';commands.ubcheck(0);assert(not UBPaydayReady());missingIndex=nil
missingRoutine='ub_inv_write';commands.ubcheck(0);assert(not UBPaydayReady());missingRoutine=nil
missingRoutine='ub_crime_wash_funds';commands.ubcheck(0);assert(not UBPaydayReady());missingRoutine=nil
missingColumn='ub_org_ops.investigate_mask';commands.ubcheck(0);assert(not UBPaydayReady());missingColumn=nil
missingIndex='ub_police_investigation_evidence.ub_inv_evidence_once';commands.ubcheck(0);assert(not UBPaydayReady());missingIndex=nil
missingRoutine='ub_police_tow_finish';commands.ubcheck(0);assert(not UBPaydayReady());missingRoutine=nil
missingColumn='ub_org_ops.warrant_mask';commands.ubcheck(0);assert(not UBPaydayReady());missingColumn=nil
missingColumn='ub_org_ops.sentence_mask';commands.ubcheck(0);assert(not UBPaydayReady());missingColumn=nil
missingIndex='ub_police_cases.ub_police_case_active';commands.ubcheck(0);assert(not UBPaydayReady());missingIndex=nil
missingRoutine='ub_police_fine_settle';commands.ubcheck(0);assert(not UBPaydayReady());missingRoutine=nil
missingColumn='ub_org_ops.arrest_mask';commands.ubcheck(0);assert(not UBPaydayReady());missingColumn=nil
missingIndex='ub_police_evidence.ub_evidence_once';commands.ubcheck(0);assert(not UBPaydayReady());missingIndex=nil
missingColumn='ub_org_ops.radio_mask';commands.ubcheck(0);assert(not UBPaydayReady());missingColumn=nil
missingRoutine='ub_org_vehicle_rank_set';commands.ubcheck(0);assert(not UBPaydayReady());missingRoutine=nil
missingColumn='ub_org_vehicles_config.rank_mask';commands.ubcheck(0);assert(not UBPaydayReady());missingColumn=nil
missingRoutine='ub_org_loan_begin';commands.ubcheck(0);assert(not UBPaydayReady());missingRoutine=nil
missingRoutine='ub_org_authority_set';commands.ubcheck(0);assert(not UBPaydayReady());missingRoutine=nil
missingColumn='ub_organizations.authority_cid';commands.ubcheck(0);assert(not UBPaydayReady());missingColumn=nil
missingColumn='players.charinfo';commands.ubcheck(0);assert(not UBPaydayReady());missingColumn=nil
commands.ubcheck(0);assert(UBPaydayReady())
missingIndex='conflict';assert(not UBPaydayReady())
print('E9 preflight readiness, permission, missing migration/index, dependency and conflict tests passed')

missingIndex=nil
missingConstraint='ub_wallet_moves_rule';commands.ubcheck(0);assert(not UBPaydayReady());missingConstraint=nil
missingEngine='ub_wallet_moves';commands.ubcheck(0);assert(not UBPaydayReady());missingEngine=nil
missingTrigger='ub_vehicle_vin';commands.ubcheck(0);assert(not UBPaydayReady());missingTrigger=nil
commands.ubcheck(0);assert(UBPaydayReady() and maxShape<=24)
print('K5 schema health: bounded table/routine/constraint batches and missing engine/trigger/constraint detection passed')
