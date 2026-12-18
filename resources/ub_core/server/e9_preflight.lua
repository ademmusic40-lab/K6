-- E9: read-only health check. Never grants money, modifies schema, or clears journals.
local required={'chat','qbx_core','oxmysql','ox_lib','ox_inventory','qbx_vehiclekeys','ub_core','ub_hud','ub_autoskola','ub_documents','ub_police','ub_banking','ub_vehicles','ub_properties','ub_jobs','ub_vip'}
local blockedLegacy={'ub_blackmarket','ub_casino','ub_dmzona','ub_events','ub_factions','ub_minigames','ub_phones','ub_quests','ub_showdown'}
local competing={'qbx_garages','qb-garages','ox_fuel','LegacyFuel','ps-fuel','qb-fuel','qb-vehicleshop','qbx_vehicleshop','qb-mechanicjob','qb-customs','qb-bennys'}
local state={ok=false,at=0}
local function add(t,msg) t[#t+1]=msg end
local running=false
local lastSignature=nil
local function rows(q,args)
 local r=MySQL.query.await(q,args)
 if type(r)~='table' then error('SQL diagnostics query not confirmed')end
 return r
end
local function batches(names,limit,query,collect)
 for i=1,#names,limit do
  local params,marks={},{}
  for k=i,math.min(i+limit-1,#names)do params[#params+1]=names[k];marks[#marks+1]='?'end
  for _,r in ipairs(rows(query..' ('..table.concat(marks,',')..')',params))do collect(r)end
 end
end
local function safetyMessages(warnings)
 if UBConsumables then
  local okay,r=pcall(function()return exports.ub_inventory_limits:GetStatus()end)
  if not okay or type(r)~='table' or not r.ready then add(warnings,'K5.1 limiti inventara nisu potvrđeni; provjeri ub_inventory_limits i ox_inventory.')end
  if GetResourceState('ox_inventory')=='started' then
   local missing={}
   for name in pairs(UBConsumables.rp)do
    local good,item=pcall(function()return exports.ox_inventory:Items(name)end)
    if not good or type(item)~='table' or item.consume~=1 then missing[#missing+1]=name end
   end
   if #missing>0 then table.sort(missing);add(warnings,'K5.1: spoji item definicije: '..table.concat(missing,', '))end
  end
 end
 if GetResourceState('ub_police')=='started' then
  local ok,r=pcall(function()return exports.ub_police:GetInventoryProtectionStatus()end)
  if not ok or type(r)~='table' or not r.hooks or not r.registry then add(warnings,'MUP: inventory zaštita nije potvrđena; UB pretres/pritvor zavisi od zaštite. Provjeri ox_inventory.')end
 end
 if GetConvarInt('ub_org_stash_enabled',0)==1 then
  local ok,r=pcall(function()return exports.ub_core:GetStashProtectionStatus()end)
  if not ok or type(r)~='table' or not r.hooks then add(warnings,'Skladišta organizacija zaključana: inventory hook nije potvrđen.')end
 end
 for _,n in ipairs({'npwd','qbx_npwd','npwd_qbx','npwd_qb','npwd_qbx_phone'})do
  if GetResourceState(n)=='started' then add(warnings,'Telefon '..n..' aktivan; ako prvi spawn visi, provjeri zasebno (K5 ga ne pokreće).')end
 end
end
local function resourceIssues(errors,warnings)
 for _,r in ipairs(required) do if GetResourceState(r)~='started' then add(errors,r..' nije started') end end
 for _,r in ipairs(blockedLegacy) do if GetResourceState(r)=='started' then add(errors,'Legacy resurs aktivan: '..r) end end
 for _,r in ipairs(competing) do if GetResourceState(r)=='started' then add(errors,'Konfliktni resurs aktivan: '..r) end end
 if GetConvar('onesync','off')=='off' then add(errors,'OneSync nije uključen') end
 if GetConvarInt('ub_jobs_fleet_enabled',0)==0 then add(warnings,'Flota isključena konfiguracijom') end
 if GetConvarInt('ub_jobs_draft_slots',0)==1 then add(warnings,'Flota koristi probne koordinate') end
 if GetConvarInt('ub_school_draft_routes',0)==1 then add(warnings,'Autoškola koristi probne rute') end
 if GetConvarInt('ub_business_npc_enabled',0)==0 then add(warnings,'NPC prodaja isključena konfiguracijom') end
 if GetConvarInt('ub_insurance_claims_enabled',0)==0 then add(warnings,'Isplata osiguranja isključena konfiguracijom') end
 if GetConvarInt('ub_org_voice_enabled',1)==1 and GetResourceState('pma-voice')~='started' then add(warnings,'G5 opcionalni pma-voice nije pokrenut; /f radi bez njega') end
 if GetResourceState('xsound')~='started' then add(warnings,'Opcionalni xsound nije pokrenut (VIP audio)') end
end
local function inspect()
 local errors,warnings={},{}
 resourceIssues(errors,warnings)
 safetyMessages(warnings)
 local ok,err=pcall(function()
  local names={};for name in pairs(UBSchemaContract)do names[#names+1]=name end;table.sort(names)
  local has={}
  batches(names,12,'SELECT TABLE_NAME AS tbl,COLUMN_NAME AS col FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN',function(r)
   has[r.tbl]=has[r.tbl] or {};has[r.tbl][r.col]=true
  end)
  for table,expected in pairs(UBSchemaContract) do
   if not has[table] then add(errors,'Nedostaje tabela '..table)
   else for _,col in ipairs(expected) do if not has[table][col] then add(errors,'Nedostaje '..table..'.'..col) end end end
  end
  local engines={}
  batches(names,24,'SELECT TABLE_NAME AS tbl,ENGINE AS engine FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN',function(r)engines[r.tbl]=r.engine end)
  for _,name in ipairs(names)do if has[name] and engines[name]~='InnoDB' then add(errors,'Nije InnoDB: '..name)end end
  local triggers={}
  local triggerNames={'ub_org_slot_civil_insert','ub_org_slot_civil_update','ub_court_staff_created','ub_court_staff_changed','ub_vehicle_vin','ub_vehicle_created','ub_vehicle_changed','ub_vehicle_deleted','ub_vehicle_revision','ub_policy_transfer','ub_policy_removed','ub_business_revision_update','ub_business_owner_changed','ub_business_revision_insert','ub_business_owner_created','ub_business_owned_delete','ub_business_clear_before_transfer','ub_business_stock_before_transfer','ub_business_retail_before_transfer','ub_job_company_capture','ub_job_company_before_transfer','ub_freight_production','ub_domestic_release','ub_org_finance_type_guard','ub_org_authority_type_guard','ub_org_gear_qty_guard','ub_org_gear_delete_guard','ub_org_vehicle_qty_guard','ub_org_rank_vehicle_guard','ub_org_rank_vehicle_cleanup','ub_org_ops_rank_cleanup','ub_org_police_acl_rank_cleanup','ub_org_custody_acl_rank_cleanup','ub_org_sentence_acl_rank_cleanup','ub_org_dispatch_acl_rank_cleanup','ub_warrant_serve_arrest','ub_dispatch_history_update','ub_org_traffic_acl_rank_cleanup','ub_stolen_transfer','ub_stolen_remove','ub_stolen_impound','ub_org_investigation_acl_rank_cleanup','ub_investigation_created','ub_crime_org_kind_guard','ub_crime_income_schedule','ub_illegal_role_member_join','ub_illegal_role_member_change','ub_illegal_role_org_type'}
  batches(triggerNames,24,'SELECT TRIGGER_NAME AS name FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME IN',function(r)triggers[r.name]=true end)
  for _,name in ipairs(triggerNames)do if not triggers[name] then add(errors,'Nedostaje trigger '..name)end end
  local idx={}
  batches(names,12,'SELECT TABLE_NAME AS tbl,INDEX_NAME AS idx,COLUMN_NAME AS col,SEQ_IN_INDEX AS seq FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND NON_UNIQUE=0 AND TABLE_NAME IN',function(r)
   local key=r.tbl..'.'..r.idx;idx[key]=idx[key] or {};idx[key][tonumber(r.seq)]=r.col or '<expression>'
  end)
  local checks={['ub_estate_storage.PRIMARY']='property_id',['ub_estate_safe_ops.PRIMARY']='id',['ub_estate_safe_ops.ub_estate_safe_active']='property_id,active_slot',['ub_wallet_moves.PRIMARY']='id',['ub_k4_asset_price_history.PRIMARY']='id',['ub_k4_settings.PRIMARY']='config_key',['ub_k4_history.PRIMARY']='id',['ub_k4_history.ub_k4_history_revision']='config_key,revision',['ub_job_map_control.PRIMARY']='id',['ub_job_map_points.PRIMARY']='job,point_kind,slot_no',['ub_job_map_history.PRIMARY']='id',['ub_job_map_history.ub_job_map_history_revision']='job,point_kind,slot_no,revision',['ub_job_fleet_control.PRIMARY']='id',['ub_job_fleet_layout.PRIMARY']='job,slot_no',['ub_job_fleet_history.PRIMARY']='id',['ub_job_fleet_history.ub_fleet_history_revision']='job,slot_no,revision',['ub_admin_staff.PRIMARY']='id',['ub_admin_staff.license']='license',['ub_admin_duty.PRIMARY']='session_key',['ub_admin_duty.ub_admin_duty_active']='license,active_slot',['ub_admin_actions.PRIMARY']='id',['ub_admin_actions.request_key']='request_key',['ub_admin_sanctions.PRIMARY']='id',['ub_admin_sanctions.action_id']='action_id',['ub_admin_sanctions.ub_admin_one_ban']='target_license,active_ban',['ub_admin_reports.PRIMARY']='id',['ub_admin_reports.ub_admin_one_report']='reporter_license,active_slot',['ub_admin_report_events.PRIMARY']='id',['ub_admin_report_events.ub_admin_report_revision']='report_id,revision',['ub_court_staff.PRIMARY']='citizenid',['ub_court_reviews.PRIMARY']='case_id',['ub_court_probation.PRIMARY']='case_id',['ub_court_probation.ub_court_probation_active']='subject_cid,active_slot',['ub_prison_work_receipts.PRIMARY']='request_key',['ub_prison_work_points.PRIMARY']='slot',['ub_civil_work_receipts.PRIMARY']='request_key',['ub_armored_crew.PRIMARY']='request_key,citizenid',['ub_armored_crew.ub_armored_crew_active']='citizenid,active_slot',['ub_armored_crew.ub_armored_crew_seat']='request_key,seat_no',['ub_armored_shipments.PRIMARY']='request_key',['ub_armored_shipments.ub_armored_driver_active']='active_driver',['ub_armored_shipments.ub_armored_route_active']='active_route',['ub_org_raids.request_key']='request_key',['ub_bank_heists.request_key']='request_key',['ub_illegal_supply_receipts.request_key']='request_key',['ub_org_ransoms.request_key']='request_key',['ub_org_ransoms.ub_ransom_vehicle_active']='slot_id,active_slot',['ub_org_ransoms.ub_ransom_attacker_active']='attacker_org,active_slot',['ub_org_ransoms.ub_ransom_victim_active']='victim_org,active_slot',['ub_player_pickpockets.task_key']='task_key',['ub_player_pickpocket_returns.ub_pickpocket_return_once']='custody_id,pickpocket_id',['ub_illegal_job_receipts.task_key']='task_key',['ub_illegal_restitution_batches.PRIMARY']='custody_id',['ub_illegal_restitution_lines.PRIMARY']='custody_id,receipt_id',['ub_illegal_specializations.PRIMARY']='citizenid',['ub_crime_zone_income.ub_crime_income_once']='zone_id,income_epoch,due_at',['ub_crime_zone_history.ub_crime_zone_revision']='zone_id,revision',['ub_crime_wash.request_key']='request_key',['ub_police_investigation_events.ub_investigation_event_once']='investigation_id,revision',['ub_police_investigation_subjects.ub_inv_subject_role']='investigation_id,subject_cid,role,active_slot',['ub_police_investigation_links.ub_inv_link_once']='investigation_id,source_kind,source_id',['ub_police_investigation_evidence.ub_inv_evidence_once']='evidence_id',['ub_police_cases.ub_case_radar_once']='radar_id',['ub_police_vehicle_reports.ub_stolen_active']='vin,active_slot',['ub_police_tows.ub_tow_vehicle_active']='vin,active_slot',['ub_police_tows.ub_tow_worker_active']='worker_cid,worker_slot',['ub_police_tows.ub_tow_impound']='impound_id',['ub_police_warrants.ub_warrant_subject_active']='subject_cid,active_slot',['ub_police_warrants.ub_warrant_check_once']='check_id',['ub_police_dispatch.ub_dispatch_caller_active']='caller_cid,active_slot',['ub_police_dispatch.ub_dispatch_officer_active']='assigned_cid,assignment_slot',['ub_police_dispatch.ub_dispatch_crime_once']='crime_ref',['ub_police_cases.PRIMARY']='id',['ub_police_cases.ub_police_case_check']='check_id',['ub_police_cases.ub_police_case_custody']='custody_id',['ub_police_cases.ub_police_case_active']='subject_cid,jail_active',['ub_police_custody.PRIMARY']='id',['ub_police_custody.ub_custody_subject_active']='subject_cid,active_slot',['ub_police_custody.ub_custody_officer_active']='officer_cid,active_slot',['ub_police_evidence.PRIMARY']='id',['ub_police_evidence.ub_evidence_once']='custody_id,evidence_key',['ub_police_checks.PRIMARY']='id',['ub_police_checks.ub_police_officer_active']='officer_cid,active_slot',['ub_police_checks.ub_police_subject_active']='subject_cid,active_slot',['ub_org_ops.PRIMARY']='org_id',['ub_org_duty_shifts.PRIMARY']='id',['ub_org_duty_shifts.ub_org_one_active_shift']='citizenid,active_slot',['ub_org_notices.PRIMARY']='id',['player_vehicles.ub_unique_vin']='ub_vin',['player_vehicles.ub_unique_plate']='ub_plate_key',['ub_payday_runs.PRIMARY']='citizenid,hour_id',['ub_finance_paydays.PRIMARY']='citizenid,hour_id',['ub_job_work.PRIMARY']='citizenid',['ub_state_ledger.PRIMARY']='reference',['ub_asset_rent_payments.lease_hour']='lease_id,hour_id',['ub_fuel_stock.PRIMARY']='station,fuel',['ub_garages.ub_public_key_unique']='ub_public_key',['ub_properties.ub_business_owner_slot']='owner,ub_business_slot',['ub_business_history.ub_business_history_revision']='property_id,revision',['ub_business_prices.PRIMARY']='property_id,ownership_revision,sku',['ub_business_finance.PRIMARY']='id',['ub_business_stock.PRIMARY']='property_id,ownership_revision,sku',['ub_business_orders.ub_order_active']='property_id,active_slot',['ub_business_orders.ub_order_request']='request_key',['ub_business_orders.ub_order_finance']='finance_id',['ub_business_orders.ub_order_refund']='refund_finance_id',['ub_business_stock_moves.ub_stock_order_once']='order_id',['ub_business_retail.ub_retail_request']='request_key',['ub_business_retail.ub_retail_property_active']='property_id,active_slot',['ub_business_retail.ub_retail_buyer_active']='buyer,active_slot',['ub_business_retail.ub_retail_finance']='finance_id',['ub_business_stock_moves.ub_stock_retail_once']='retail_id,kind',['ub_business_npc_sales.ub_npc_property_slot']='property_id,slot_id',['ub_business_npc_sales.ub_npc_finance']='finance_id',['ub_business_stock_moves.ub_stock_npc_once']='npc_id',['ub_job_company_settings.PRIMARY']='job',['ub_job_company_settings.ub_job_company_property']='property_id',['ub_job_company_work.ub_job_company_finance']='finance_id',['ub_freight_orders.ub_freight_worker_slot']='worker,active_slot',['ub_freight_orders.ub_freight_pickup_slot']='route_key,active_slot',['ub_freight_orders.request_key']='request_key',['ub_freight_nodes.PRIMARY']='node_key,cargo',['ub_organizations.code']='code',['ub_org_members.PRIMARY']='citizenid',['ub_org_members.ub_org_one_leader']='org_id,leader_slot',['ub_org_ranks.PRIMARY']='org_id,rank_no',['ub_org_vehicles_config.PRIMARY']='org_id,model',['ub_org_equipment_config.PRIMARY']='org_id,item_name',['ub_org_finance.PRIMARY']='id',['ub_org_finance.request_key']='request_key',['ub_org_finance.ub_org_salary_once']='citizenid,salary_hour',['ub_org_asset_points.PRIMARY']='org_id,kind',['ub_org_vehicle_slots.PRIMARY']='id',['ub_org_vehicle_slots.ub_org_slot_number']='org_id,model,slot_no',['ub_org_uniforms.PRIMARY']='id',['ub_org_equipment_loans.PRIMARY']='id',['ub_org_equipment_loans.ub_org_loan_active']='citizenid,item_name,active_slot'}
  for key,signature in pairs(checks)do local ok,sig=pcall(table.concat,idx[key] or {},',');if not ok or sig~=signature then add(errors,'Nedostaje jedinstveni indeks '..key)end end
  local routines={'ub_estate_safe_prepare','ub_estate_safe_finish','ub_state_post','ub_k4_asset_price','ub_k4_save','ub_job_map_save','ub_job_fleet_map','ub_admin_sanction','ub_admin_revoke_sanction','ub_admin_staff_set','ub_admin_report_action','ub_court_withdraw','ub_court_open','ub_court_bond_settle','ub_court_decide','ub_court_probation_update','ub_prison_work_finish','ub_civil_work_finish','ub_armored_start','ub_armored_deliver','ub_armored_rob','ub_supply_create','ub_supply_transition','ub_supply_writeoff','ub_retail_reserve','ub_retail_cancel','ub_retail_finalize','ub_npc_sale','ub_job_company_settle','ub_job_company_map','ub_job_company_configure','ub_freight_reserve','ub_freight_cancel','ub_freight_complete','ub_freight_adjust','ub_supply_create_local','ub_org_create','ub_org_configure','ub_org_hq','ub_org_rank','ub_org_member','ub_org_vehicle','ub_org_equipment','ub_org_member_manage','ub_org_finance_prepare','ub_org_pay_prepare','ub_org_finance_finish','ub_org_authority_set','ub_org_asset_map','ub_org_slot_remove','ub_org_uniform_set','ub_org_loan_begin','ub_org_loan_step','ub_org_vehicle_rank_set','ub_org_ops_configure','ub_police_fine_settle','ub_police_tow_finish','ub_inv_write','ub_crime_zone_admin','ub_crime_zone_capture','ub_crime_wash_funds','ub_crime_income_settle','ub_illegal_role_choose','ub_illegal_job_prepare','ub_player_pickpocket_prepare','ub_org_ransom_prepare','ub_org_ransom_answer','ub_org_raid_commit','ub_bank_heist_settle','ub_illegal_supply_prepare','ub_illegal_npc_restitution','ub_org_duty_begin','ub_org_notice_post'}
  local found={}
  batches(routines,24,"SELECT ROUTINE_NAME AS name FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_TYPE='PROCEDURE' AND ROUTINE_NAME IN",function(r)found[r.name]=true end)
  for _,name in ipairs(routines)do if not found[name] then add(errors,'Nedostaje procedura '..name)end end
  local constraints={{'ub_estate_safe_ops','ub_estate_safe_amount'},{'ub_wallet_moves','ub_wallet_moves_rule'},{'ub_properties','ub_business_slot_rule'},{'ub_properties','ub_business_state_rule'},{'ub_k4_asset_price_history','ub_k4_asset_price_rule'},{'ub_k4_settings','ub_k4_setting_rule'},{'ub_job_map_control','ub_job_map_control_rule'},{'ub_job_map_points','ub_job_map_point_rule'},{'ub_job_fleet_control','ub_fleet_control_rule'},{'ub_job_fleet_layout','ub_fleet_layout_rule'},{'ub_admin_staff','ub_admin_staff_rule'},{'ub_admin_duty','ub_admin_duty_rule'},{'ub_admin_actions','ub_admin_action_rule'},{'ub_admin_sanctions','ub_admin_sanction_rule'},{'ub_admin_reports','ub_admin_report_rule'},{'ub_court_staff','ub_court_staff_rule'},{'ub_court_reviews','ub_court_review_rule'},{'ub_court_probation','ub_court_probation_rule'},{'ub_prison_work_receipts','ub_prison_work_rule'},{'ub_prison_work_points','ub_prison_work_point_rule'},{'ub_civil_work_receipts','ub_civil_receipt_rule'},{'ub_civil_routes','ub_civil_route_rule'},{'ub_armored_crew','ub_armored_crew_rule'},{'ub_armored_routes','ub_armored_route_rule'},{'ub_armored_shipments','ub_armored_shipment_rule'},{'ub_org_raids','ub_org_raid_rule'},{'ub_bank_heist_sites','ub_bank_heist_site_rule'},{'ub_bank_heists','ub_bank_heist_rule'},{'ub_illegal_supply_sites','ub_supply_rp_site_rule'},{'ub_illegal_supply_receipts','ub_supply_rp_receipt_rule'},{'ub_org_ransoms','ub_ransom_rule'},{'ub_player_pickpockets','ub_pickpocket_rule'},{'ub_player_pickpocket_returns','ub_pickpocket_return_rule'},{'ub_illegal_sites','ub_illegal_site_rule'},{'ub_illegal_job_receipts','ub_illegal_receipt_rule'},{'ub_illegal_restitution_batches','ub_illegal_restitution_batch_rule'},{'ub_illegal_restitution_lines','ub_illegal_restitution_line_rule'},{'ub_illegal_specializations','ub_illegal_role_revision'},{'ub_crime_zones','ub_crime_income_schedule_rule'},{'ub_crime_zone_income','ub_crime_income_receipt_rule'},{'ub_crime_zone_mutex','ub_crime_zone_mutex_rule'},{'ub_crime_zones','ub_crime_zone_rule'},{'ub_crime_wash','ub_crime_wash_rule'},{'ub_business_stock','ub_stock_quantity_rule'},{'ub_business_orders','ub_order_active_rule'},{'ub_business_retail','ub_retail_state_rule'},{'ub_business_npc_sales','ub_npc_sale_rule'},{'ub_job_company_settings','ub_job_company_setting_rule'},{'ub_job_company_work','ub_job_company_work_rule'},{'ub_freight_nodes','ub_freight_capacity'},{'ub_freight_orders','ub_freight_state'},{'ub_freight_orders','ub_freight_order_npc_rule'},{'ub_freight_routes','ub_freight_route_npc_rule'},{'ub_business_orders','ub_supply_source_rule'},{'ub_domestic_recipes','ub_domestic_recipe_rule'},{'ub_organizations','ub_org_limits'},{'ub_org_ranks','ub_org_rank_rule'},{'ub_org_members','ub_org_member_rule'},{'ub_org_vehicles_config','ub_org_vehicle_rule'},{'ub_org_vehicles_config','ub_org_vehicle_mask_rule'},{'ub_org_ops','ub_org_ops_mask_rule'},{'ub_org_ops','ub_org_police_acl_rule'},{'ub_police_checks','ub_police_check_rule'},{'ub_org_ops','ub_org_custody_acl_rule'},{'ub_police_custody','ub_custody_state_rule'},{'ub_police_evidence','ub_evidence_state_rule'},{'ub_org_ops','ub_org_sentence_acl_rule'},{'ub_org_ops','ub_org_dispatch_acl_rule'},{'ub_police_warrants','ub_warrant_rule'},{'ub_police_dispatch','ub_dispatch_rule'},{'ub_org_ops','ub_org_traffic_acl_rule'},{'ub_org_ops','ub_org_investigation_acl_rule'},{'ub_police_investigations','ub_investigation_rule'},{'ub_police_investigation_notes','ub_investigation_note_rule'},{'ub_police_investigation_subjects','ub_inv_subject_rule'},{'ub_police_investigation_evidence','ub_inv_evidence_rule'},{'ub_police_vehicle_reports','ub_stolen_rule'},{'ub_police_traffic_log','ub_traffic_log_rule'},{'ub_police_cases','ub_case_radar_rule'},{'ub_police_tows','ub_tow_rule'},{'ub_police_cases','ub_police_case_rule'},{'ub_org_duty_shifts','ub_org_duty_shift_rule'},{'ub_org_equipment_config','ub_org_equipment_rule'},{'ub_organizations','ub_org_illegal_balance_rule'},{'ub_organizations','ub_org_authority_rule'},{'ub_org_finance','ub_org_finance_amount_rule'},{'ub_org_finance','ub_org_finance_salary_rule'},{'ub_org_finance','ub_org_finance_state_rule'},{'ub_org_vehicle_slots','ub_org_slot_rule'},{'ub_org_uniforms','ub_org_uniform_json'},{'ub_org_equipment_loans','ub_org_loan_state'}}
  local checkTables,seen,foundChecks={},{},{}
  for _,c in ipairs(constraints)do if not seen[c[1]] then seen[c[1]]=true;checkTables[#checkTables+1]=c[1]end end
  batches(checkTables,16,"SELECT TABLE_NAME AS tbl,CONSTRAINT_NAME AS name FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND CONSTRAINT_TYPE='CHECK' AND TABLE_NAME IN",function(r)foundChecks[r.tbl..'.'..r.name]=true end)
  for _,c in ipairs(constraints)do if not foundChecks[c[1]..'.'..c[2]] then add(errors,'Nedostaje poslovno ograničenje '..c[2])end end
  if has.ub_job_company_settings then
   local settings={}
   for _,r in ipairs(rows('SELECT job,property_id FROM ub_job_company_settings')) do settings[r.job]=true end
   for job in pairs(UBJobCompanyConfig.byJob) do if not settings[job] then add(errors,'Nedostaje F6 konfiguracija '..job) end end
  end
  if has.ub_freight_routes and tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM ub_freight_routes WHERE enabled=1 AND contract_type=\'stock\'') or 0)==0 then add(warnings,'F7: nema aktiviranih poslovnih ruta; /teretpunkt i /teretaktiv') end
  if has.ub_freight_routes and tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM ub_freight_routes WHERE contract_type='npc'") or 0)~=15 then add(warnings,'F7.1: očekivano 15 NPC ruta') end
  if has.ub_wholesale_depots and tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM ub_wholesale_depots WHERE enabled=1') or 0)==0 then add(warnings,'Nema veleprodajnih skladišta: /kreirajveleprodaju') end
  if has.ub_state_budget and not MySQL.scalar.await('SELECT id FROM ub_state_budget WHERE id=1') then add(errors,'Nedostaje državni budžet id=1') end
  if has.ub_dealerships and tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM ub_dealerships') or 0)==0 then add(warnings,'Nema kreiranih autosalona') end
  if has.ub_dealership_vehicles and tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM ub_dealership_vehicles') or 0)==0 then add(warnings,'Nema vozila u katalogu autosalona') end
  if has.ub_properties and tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM ub_properties WHERE slot_cmd='bizz'") or 0)==0 then add(warnings,'Nema mapiranih firmi: /kreirajfirmu') end
  if has.ub_properties and tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM ub_properties') or 0)==0 then add(warnings,'Nema kreiranih nekretnina') end
  if has.ub_fuel_stock then
   local got={}
   for _,row in ipairs(rows('SELECT station,fuel FROM ub_fuel_stock')) do got[row.station..':'..row.fuel]=true end
   for station,fuels in pairs({route68={'petrol','diesel','electric'},davis={'petrol','diesel','electric'},little_seoul={'petrol','diesel','electric'},el_rancho={'petrol','diesel','electric'},sandy={'petrol','diesel'},puerto={'petrol','diesel'},alamo={'petrol'},lsia={'aviation'},sandy_air={'aviation'}}) do
    for _,fuel in ipairs(fuels) do if not got[station..':'..fuel] then add(errors,'Nedostaje zaliha '..station..':'..fuel) end end
   end
  end
  if GetResourceState('ox_inventory')=='started' then
   if not exports.ox_inventory:Items('ub_document') then add(errors,'Nedostaje ox_inventory item ub_document') end
   for sku in pairs(UBBusinessCatalog.retail) do if not exports.ox_inventory:Items('ub_shop_'..sku) then add(errors,'Nedostaje ox_inventory item ub_shop_'..sku) end end
  end
 end)
 if not ok then add(errors,'SQL/zavisnost: '..tostring(err)) end
 table.sort(errors);table.sort(warnings)
 state={ok=#errors==0,at=os.time(),errors=errors,warnings=warnings}
 return state
end
-- Recheck resource availability immediately; schema result must be recent.
function UBPaydayReady()
 if (UBK4Ready and not UBK4Ready()) or not state.ok or os.time()-state.at>150 then return false end
 local errors,warnings={},{};resourceIssues(errors,warnings)
 if #errors~=0 then return false end
 if UBK4Ready then
  local ok,ready=pcall(function()return exports.ub_jobs:IsJobRulesReady()end)
  if not ok or ready~=true then return false end
 end
 return true
end
local function check(verbose)
 if running then return end;running=true
 local ok,q=pcall(inspect);running=false
 if not ok then state={ok=false,at=os.time()};print('[UB K] Provjera neuspješna: '..tostring(q));return end
 local sig=tostring(q.ok)..'|'..table.concat(q.errors,'|')..'|'..table.concat(q.warnings,'|')
 if verbose or lastSignature~=sig then
  print(('[UB K] %s | %d grešaka, %d upozorenja. Payday: %s'):format(q.ok and 'STRUKTURA OK' or 'BLOKIRAN',#q.errors,#q.warnings,q.ok and 'spreman' or 'pauza'))
  for _,e in ipairs(q.errors) do print('[UB G7 ERROR] '..e) end
  for _,w in ipairs(q.warnings) do print('[UB G7 WARN] '..w) end
  print('[UB K] Ovo nije potvrda da su SQL transakcije i gameplay testirani.')
 end
 lastSignature=sig
 return q
end
RegisterCommand('ubcheck',function(src)
 if src~=0 and not IsPlayerAceAllowed(src,'ub.diagnostics') then return end
 local q=check(true)
 if src>0 then TriggerClientEvent('ox_lib:notify',src,{title='UB G3 provjera',description=q and ('Greške: %d | Upozorenja: %d. Detalji u serverskoj konzoli.'):format(#q.errors,#q.warnings) or 'Provjera u toku ili nije dostupna.',type=q and q.ok and 'success' or 'warning'}) end
end,false)
local pending={{'ub_estate_safe_ops','active_slot=1'},{'ub_wallet_moves',"status NOT IN('completed','rejected')"},{'ub_admin_actions',"status IN('prepared','executing','review')"},{'ub_court_reviews',"bond_state IN('debiting','debited','refunding','review_debit','review_refund')"},{'ub_armored_shipments',"status='in_transit'"},{'ub_illegal_supply_receipts',"status IN('reserved','debiting','debited','granting','review')"},{'ub_org_ransoms',"active_slot=1"},{'ub_player_pickpockets',"status IN('reserved','debiting','debited','crediting','review')"},{'ub_player_pickpocket_returns',"status IN('pending','crediting','review')"},{'ub_illegal_job_receipts',"status IN('pending','crediting','review')"},
 {'ub_payday_runs',"status='pending'"},{'ub_finance_operations',"status='pending'"},
 {'ub_bank_transfers',"status IN ('debiting','crediting')"},{'ub_documents',"status IN ('pending','paid','review')"},
 {'ub_school_practical_attempts',"status IN ('pending','paid','review')"},{'ub_vehicle_sales',"status NOT IN ('complete','cancelled')"},
 {'ub_registration_payments',"status NOT IN ('complete','cancelled')"},{'ub_vehicle_policies',"status IN ('pending','debited','review')"},
 {'ub_insurance_claims',"status NOT IN ('complete','cancelled')"},{'ub_fuel_purchases',"status NOT IN ('complete','cancelled')"},
 {'ub_fuel_operations',"status NOT IN ('complete','cancelled')"},{'ub_vehicle_service',"status NOT IN ('complete','cancelled')"},
 {'ub_garage_payments',"status NOT IN ('complete','cancelled')"},{'ub_vehicle_impounds',"status IN('pending','transport')"},{'ub_police_tows',"status IN('loaded','review')"},
 {'ub_asset_operations',"status NOT IN ('complete','cancelled')"},{'ub_asset_rent_payments',"status NOT IN ('complete','cancelled')"},
 {'ub_vehicle_tuning_operations',"status NOT IN ('complete','cancelled')"},{'ub_business_finance',"status NOT IN ('complete','cancelled')"},{'ub_business_retail',"status NOT IN ('complete','cancelled')"},{'ub_job_company_work',"status='pending'"},{'ub_freight_orders',"status='reserved'"},{'ub_org_finance',"status IN ('pending','review')"},{'ub_org_equipment_loans',"status IN ('pending','returning','review')"},{'ub_police_checks',"status='pending'"},{'ub_police_custody',"active_slot=1 OR (arrest_state IN('pending','review') AND reviewed_at IS NULL)"},{'ub_police_evidence',"status IN('pending','review') AND custody_id IN (SELECT id FROM ub_police_custody WHERE reviewed_at IS NULL)"},{'ub_police_cases',"fine_state IN('debiting','debited','review') OR points_state IN('pending','review')"}
}
local function statusText()
 local errors,warnings={},{}
 resourceIssues(errors,warnings);safetyMessages(warnings)
 local ready=UBPaydayReady()
 local age=state.at>0 and math.max(0,os.time()-state.at) or -1
 local n=#(state.errors or {})
 return ('Payday: %s | SQL provjera: %s | Starost: %ds | Greške strukture: %d | Greške resursa: %d | Upozorenja: %d'):format(
  ready and 'SPREMAN' or 'PAUZA',state.ok and 'OK' or 'NEPOTVRĐENO',age,n,#errors,#warnings),errors,warnings
end
RegisterCommand('ubhealth',function(src)
 if src~=0 and not IsPlayerAceAllowed(src,'ub.diagnostics') and not IsPlayerAceAllowed(src,'ub.org.head') and not IsPlayerAceAllowed(src,'ub.admin.head') then return end
 local msg,errors,warnings=statusText()
 if src==0 then print('[UB K5] '..msg);for _,v in ipairs(errors)do print('[UB K5 ERROR] '..v)end;for _,v in ipairs(warnings)do print('[UB K5 WARN] '..v)end
 else TriggerClientEvent('ox_lib:notify',src,{title='UnitedBalkan | Stabilnost',description=msg,type=UBPaydayReady() and 'success' or 'warning'})end
end,false)
RegisterCommand('ubpending',function(src)
 if src~=0 then return end -- journal totals only in server console
 local total=0;local failed=0
 for _,q in ipairs(pending) do
  local ok,n=pcall(MySQL.scalar.await,'SELECT COUNT(*) FROM '..q[1]..' WHERE '..q[2])
  if ok and tonumber(n) then total=total+tonumber(n);print(('[UB K] %s: %s'):format(q[1],n))
  else failed=failed+1;print('[UB K] Nije moguće provjeriti '..q[1]) end
 end
 print(('[UB K] %d neriješenih zapisa (mogu uključiti aktivne operacije); %d neprovjerljivih tabela. Ne ponavljaj i ne briši bez usklađivanja.'):format(total,failed))
end,false)
CreateThread(function()
 Wait(15000)
 check(true)
 while true do Wait(60000);check(false) end
end)
