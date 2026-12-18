-- K6 read-only verification. First two queries must return zero rows.
SELECT expected.name AS missing_table FROM (
SELECT 'ub_estate_storage' AS name
UNION ALL SELECT 'ub_estate_safe_ops' AS name
UNION ALL SELECT 'player_vehicles' AS name
UNION ALL SELECT 'players' AS name
UNION ALL SELECT 'ub_admin_actions' AS name
UNION ALL SELECT 'ub_admin_duty' AS name
UNION ALL SELECT 'ub_admin_report_events' AS name
UNION ALL SELECT 'ub_admin_reports' AS name
UNION ALL SELECT 'ub_admin_sanctions' AS name
UNION ALL SELECT 'ub_admin_staff' AS name
UNION ALL SELECT 'ub_armored_crew' AS name
UNION ALL SELECT 'ub_armored_routes' AS name
UNION ALL SELECT 'ub_armored_shipments' AS name
UNION ALL SELECT 'ub_asset_leases' AS name
UNION ALL SELECT 'ub_asset_operations' AS name
UNION ALL SELECT 'ub_asset_rent_credits' AS name
UNION ALL SELECT 'ub_asset_rent_payments' AS name
UNION ALL SELECT 'ub_bank_accounts' AS name
UNION ALL SELECT 'ub_bank_heist_sites' AS name
UNION ALL SELECT 'ub_bank_heists' AS name
UNION ALL SELECT 'ub_bank_transfers' AS name
UNION ALL SELECT 'ub_business_finance' AS name
UNION ALL SELECT 'ub_business_history' AS name
UNION ALL SELECT 'ub_business_npc_sales' AS name
UNION ALL SELECT 'ub_business_orders' AS name
UNION ALL SELECT 'ub_business_prices' AS name
UNION ALL SELECT 'ub_business_retail' AS name
UNION ALL SELECT 'ub_business_stock' AS name
UNION ALL SELECT 'ub_business_stock_moves' AS name
UNION ALL SELECT 'ub_cash_origin' AS name
UNION ALL SELECT 'ub_character_profile' AS name
UNION ALL SELECT 'ub_civil_routes' AS name
UNION ALL SELECT 'ub_civil_work_receipts' AS name
UNION ALL SELECT 'ub_claim_approvals' AS name
UNION ALL SELECT 'ub_core_audit' AS name
UNION ALL SELECT 'ub_core_money' AS name
UNION ALL SELECT 'ub_core_tutorial' AS name
UNION ALL SELECT 'ub_court_notes' AS name
UNION ALL SELECT 'ub_court_probation' AS name
UNION ALL SELECT 'ub_court_reviews' AS name
UNION ALL SELECT 'ub_court_staff' AS name
UNION ALL SELECT 'ub_court_staff_history' AS name
UNION ALL SELECT 'ub_credit' AS name
UNION ALL SELECT 'ub_crime_wash' AS name
UNION ALL SELECT 'ub_crime_zone_history' AS name
UNION ALL SELECT 'ub_crime_zone_income' AS name
UNION ALL SELECT 'ub_crime_zone_mutex' AS name
UNION ALL SELECT 'ub_crime_zones' AS name
UNION ALL SELECT 'ub_dealership_vehicles' AS name
UNION ALL SELECT 'ub_dealerships' AS name
UNION ALL SELECT 'ub_documents' AS name
UNION ALL SELECT 'ub_domestic_recipes' AS name
UNION ALL SELECT 'ub_factions_armory' AS name
UNION ALL SELECT 'ub_factions_budgets' AS name
UNION ALL SELECT 'ub_factions_turfs' AS name
UNION ALL SELECT 'ub_factions_vehicles' AS name
UNION ALL SELECT 'ub_finance_operations' AS name
UNION ALL SELECT 'ub_finance_paydays' AS name
UNION ALL SELECT 'ub_freight_nodes' AS name
UNION ALL SELECT 'ub_freight_orders' AS name
UNION ALL SELECT 'ub_freight_routes' AS name
UNION ALL SELECT 'ub_freight_stock_audit' AS name
UNION ALL SELECT 'ub_fuel_cans' AS name
UNION ALL SELECT 'ub_fuel_operations' AS name
UNION ALL SELECT 'ub_fuel_purchases' AS name
UNION ALL SELECT 'ub_fuel_stock' AS name
UNION ALL SELECT 'ub_garage_payments' AS name
UNION ALL SELECT 'ub_garages' AS name
UNION ALL SELECT 'ub_illegal_job_receipts' AS name
UNION ALL SELECT 'ub_illegal_restitution_batches' AS name
UNION ALL SELECT 'ub_illegal_restitution_lines' AS name
UNION ALL SELECT 'ub_illegal_sites' AS name
UNION ALL SELECT 'ub_illegal_specializations' AS name
UNION ALL SELECT 'ub_illegal_supply_receipts' AS name
UNION ALL SELECT 'ub_illegal_supply_sites' AS name
UNION ALL SELECT 'ub_insurance_claims' AS name
UNION ALL SELECT 'ub_jewelry_catalog' AS name
UNION ALL SELECT 'ub_job_company_settings' AS name
UNION ALL SELECT 'ub_job_company_work' AS name
UNION ALL SELECT 'ub_job_fleet_control' AS name
UNION ALL SELECT 'ub_job_fleet_history' AS name
UNION ALL SELECT 'ub_job_fleet_layout' AS name
UNION ALL SELECT 'ub_job_work' AS name
UNION ALL SELECT 'ub_license_offences' AS name
UNION ALL SELECT 'ub_license_penalties' AS name
UNION ALL SELECT 'ub_licenses' AS name
UNION ALL SELECT 'ub_org_asset_points' AS name
UNION ALL SELECT 'ub_org_audit' AS name
UNION ALL SELECT 'ub_org_duty_shifts' AS name
UNION ALL SELECT 'ub_org_equipment_config' AS name
UNION ALL SELECT 'ub_org_equipment_loans' AS name
UNION ALL SELECT 'ub_org_finance' AS name
UNION ALL SELECT 'ub_org_members' AS name
UNION ALL SELECT 'ub_org_notices' AS name
UNION ALL SELECT 'ub_org_ops' AS name
UNION ALL SELECT 'ub_org_raids' AS name
UNION ALL SELECT 'ub_org_ranks' AS name
UNION ALL SELECT 'ub_org_ransoms' AS name
UNION ALL SELECT 'ub_org_uniforms' AS name
UNION ALL SELECT 'ub_org_vehicle_slots' AS name
UNION ALL SELECT 'ub_org_vehicles_config' AS name
UNION ALL SELECT 'ub_organizations' AS name
UNION ALL SELECT 'ub_payday_runs' AS name
UNION ALL SELECT 'ub_player_accessories' AS name
UNION ALL SELECT 'ub_player_pickpocket_returns' AS name
UNION ALL SELECT 'ub_player_pickpockets' AS name
UNION ALL SELECT 'ub_player_rever' AS name
UNION ALL SELECT 'ub_players_meta' AS name
UNION ALL SELECT 'ub_police_cases' AS name
UNION ALL SELECT 'ub_police_checks' AS name
UNION ALL SELECT 'ub_police_custody' AS name
UNION ALL SELECT 'ub_police_dispatch' AS name
UNION ALL SELECT 'ub_police_dispatch_history' AS name
UNION ALL SELECT 'ub_police_evidence' AS name
UNION ALL SELECT 'ub_police_investigation_events' AS name
UNION ALL SELECT 'ub_police_investigation_evidence' AS name
UNION ALL SELECT 'ub_police_investigation_links' AS name
UNION ALL SELECT 'ub_police_investigation_notes' AS name
UNION ALL SELECT 'ub_police_investigation_subjects' AS name
UNION ALL SELECT 'ub_police_investigations' AS name
UNION ALL SELECT 'ub_police_tows' AS name
UNION ALL SELECT 'ub_police_traffic_log' AS name
UNION ALL SELECT 'ub_police_vehicle_reports' AS name
UNION ALL SELECT 'ub_police_warrants' AS name
UNION ALL SELECT 'ub_prison_work_points' AS name
UNION ALL SELECT 'ub_prison_work_receipts' AS name
UNION ALL SELECT 'ub_properties' AS name
UNION ALL SELECT 'ub_registration_payments' AS name
UNION ALL SELECT 'ub_savings' AS name
UNION ALL SELECT 'ub_school_applications' AS name
UNION ALL SELECT 'ub_school_practical_attempts' AS name
UNION ALL SELECT 'ub_state_budget' AS name
UNION ALL SELECT 'ub_state_ledger' AS name
UNION ALL SELECT 'ub_vehicle_history' AS name
UNION ALL SELECT 'ub_vehicle_impounds' AS name
UNION ALL SELECT 'ub_vehicle_policies' AS name
UNION ALL SELECT 'ub_vehicle_sales' AS name
UNION ALL SELECT 'ub_vehicle_service' AS name
UNION ALL SELECT 'ub_vehicle_tuning_operations' AS name
UNION ALL SELECT 'ub_wholesale_depots' AS name
UNION ALL SELECT 'ub_wallet_moves' AS name
UNION ALL SELECT 'ub_k4_asset_price_history' AS name
UNION ALL SELECT 'ub_k4_history' AS name
UNION ALL SELECT 'ub_k4_settings' AS name
UNION ALL SELECT 'ub_job_map_control' AS name
UNION ALL SELECT 'ub_job_map_points' AS name
UNION ALL SELECT 'ub_job_map_history' AS name
) expected LEFT JOIN information_schema.TABLES t ON t.TABLE_SCHEMA=DATABASE() AND t.TABLE_NAME=expected.name WHERE t.TABLE_NAME IS NULL;
SELECT e.tbl,e.col AS missing_column FROM (
SELECT 'player_vehicles' AS tbl,'alarm_on' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'body_health' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'buy_price' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'citizenid' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'engine_health' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'hash' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'id' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'license' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'mods' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'park_w' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'park_x' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'park_y' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'park_z' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'plate' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'slot_cmd' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'state' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'stored_garage_id' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'ub_fuel_litres' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'ub_impound_id' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'ub_mechanical_fault' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'ub_mileage_km' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'ub_plate_key' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'ub_registered_until' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'ub_registration_revision' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'ub_service_km' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'ub_service_revision' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'ub_tuning_json' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'ub_tuning_revision' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'ub_tyre_mask' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'ub_vin' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'ub_window_mask' AS col
UNION ALL SELECT 'player_vehicles' AS tbl,'vehicle' AS col
UNION ALL SELECT 'players' AS tbl,'charinfo' AS col
UNION ALL SELECT 'players' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'action' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'actor_cid' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'actor_license' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'actor_name' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'actor_rank' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'after_amount' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'before_amount' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'delta_amount' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'details' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'duration_seconds' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'duty_key' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'id' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'request_key' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'review_note' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'status' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'target_cid' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'target_license' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'target_name' AS col
UNION ALL SELECT 'ub_admin_actions' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_admin_duty' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_admin_duty' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_admin_duty' AS tbl,'end_reason' AS col
UNION ALL SELECT 'ub_admin_duty' AS tbl,'ended_at' AS col
UNION ALL SELECT 'ub_admin_duty' AS tbl,'license' AS col
UNION ALL SELECT 'ub_admin_duty' AS tbl,'rank_no' AS col
UNION ALL SELECT 'ub_admin_duty' AS tbl,'session_key' AS col
UNION ALL SELECT 'ub_admin_duty' AS tbl,'started_at' AS col
UNION ALL SELECT 'ub_admin_report_events' AS tbl,'action' AS col
UNION ALL SELECT 'ub_admin_report_events' AS tbl,'actor_license' AS col
UNION ALL SELECT 'ub_admin_report_events' AS tbl,'actor_name' AS col
UNION ALL SELECT 'ub_admin_report_events' AS tbl,'actor_role' AS col
UNION ALL SELECT 'ub_admin_report_events' AS tbl,'body' AS col
UNION ALL SELECT 'ub_admin_report_events' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_admin_report_events' AS tbl,'id' AS col
UNION ALL SELECT 'ub_admin_report_events' AS tbl,'report_id' AS col
UNION ALL SELECT 'ub_admin_report_events' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'assigned_license' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'assigned_name' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'body' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'category' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'closed_at' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'id' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'reporter_cid' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'reporter_license' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'reporter_name' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'status' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'subject_cid' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'subject_license' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'subject_name' AS col
UNION ALL SELECT 'ub_admin_reports' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_admin_sanctions' AS tbl,'action_id' AS col
UNION ALL SELECT 'ub_admin_sanctions' AS tbl,'active_ban' AS col
UNION ALL SELECT 'ub_admin_sanctions' AS tbl,'close_reason' AS col
UNION ALL SELECT 'ub_admin_sanctions' AS tbl,'closed_at' AS col
UNION ALL SELECT 'ub_admin_sanctions' AS tbl,'closed_by' AS col
UNION ALL SELECT 'ub_admin_sanctions' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_admin_sanctions' AS tbl,'expires_at' AS col
UNION ALL SELECT 'ub_admin_sanctions' AS tbl,'id' AS col
UNION ALL SELECT 'ub_admin_sanctions' AS tbl,'issuer_rank' AS col
UNION ALL SELECT 'ub_admin_sanctions' AS tbl,'kind' AS col
UNION ALL SELECT 'ub_admin_sanctions' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_admin_sanctions' AS tbl,'status' AS col
UNION ALL SELECT 'ub_admin_sanctions' AS tbl,'target_cid' AS col
UNION ALL SELECT 'ub_admin_sanctions' AS tbl,'target_license' AS col
UNION ALL SELECT 'ub_admin_sanctions' AS tbl,'target_name' AS col
UNION ALL SELECT 'ub_admin_staff' AS tbl,'assigned_by' AS col
UNION ALL SELECT 'ub_admin_staff' AS tbl,'display_name' AS col
UNION ALL SELECT 'ub_admin_staff' AS tbl,'enabled' AS col
UNION ALL SELECT 'ub_admin_staff' AS tbl,'id' AS col
UNION ALL SELECT 'ub_admin_staff' AS tbl,'license' AS col
UNION ALL SELECT 'ub_admin_staff' AS tbl,'rank_no' AS col
UNION ALL SELECT 'ub_admin_staff' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_armored_crew' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_armored_crew' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_armored_crew' AS tbl,'pay_amount' AS col
UNION ALL SELECT 'ub_armored_crew' AS tbl,'qualified' AS col
UNION ALL SELECT 'ub_armored_crew' AS tbl,'request_key' AS col
UNION ALL SELECT 'ub_armored_crew' AS tbl,'seat_no' AS col
UNION ALL SELECT 'ub_armored_routes' AS tbl,'cash_chance' AS col
UNION ALL SELECT 'ub_armored_routes' AS tbl,'cooldown' AS col
UNION ALL SELECT 'ub_armored_routes' AS tbl,'enabled' AS col
UNION ALL SELECT 'ub_armored_routes' AS tbl,'id' AS col
UNION ALL SELECT 'ub_armored_routes' AS tbl,'label' AS col
UNION ALL SELECT 'ub_armored_routes' AS tbl,'max_value' AS col
UNION ALL SELECT 'ub_armored_routes' AS tbl,'min_value' AS col
UNION ALL SELECT 'ub_armored_routes' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_armored_routes' AS tbl,'x' AS col
UNION ALL SELECT 'ub_armored_routes' AS tbl,'y' AS col
UNION ALL SELECT 'ub_armored_routes' AS tbl,'z' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'active_driver' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'active_route' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'cargo' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'crew_size' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'driver_cid' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'driver_pay' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'finished_at' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'pay_rate' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'request_key' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'robber_cid' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'robber_org' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'route_id' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'route_revision' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'status' AS col
UNION ALL SELECT 'ub_armored_shipments' AS tbl,'value_amount' AS col
UNION ALL SELECT 'ub_asset_leases' AS tbl,'asset_id' AS col
UNION ALL SELECT 'ub_asset_leases' AS tbl,'asset_kind' AS col
UNION ALL SELECT 'ub_asset_leases' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_asset_leases' AS tbl,'id' AS col
UNION ALL SELECT 'ub_asset_leases' AS tbl,'landlord' AS col
UNION ALL SELECT 'ub_asset_leases' AS tbl,'price' AS col
UNION ALL SELECT 'ub_asset_leases' AS tbl,'status' AS col
UNION ALL SELECT 'ub_asset_leases' AS tbl,'tenant' AS col
UNION ALL SELECT 'ub_asset_operations' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_asset_operations' AS tbl,'asset_id' AS col
UNION ALL SELECT 'ub_asset_operations' AS tbl,'asset_kind' AS col
UNION ALL SELECT 'ub_asset_operations' AS tbl,'buyer' AS col
UNION ALL SELECT 'ub_asset_operations' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_asset_operations' AS tbl,'id' AS col
UNION ALL SELECT 'ub_asset_operations' AS tbl,'operation' AS col
UNION ALL SELECT 'ub_asset_operations' AS tbl,'seller' AS col
UNION ALL SELECT 'ub_asset_operations' AS tbl,'status' AS col
UNION ALL SELECT 'ub_asset_operations' AS tbl,'tax' AS col
UNION ALL SELECT 'ub_asset_operations' AS tbl,'ub_business_revision' AS col
UNION ALL SELECT 'ub_asset_operations' AS tbl,'ub_business_slot' AS col
UNION ALL SELECT 'ub_asset_rent_credits' AS tbl,'balance' AS col
UNION ALL SELECT 'ub_asset_rent_credits' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_asset_rent_payments' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_asset_rent_payments' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_asset_rent_payments' AS tbl,'hour_id' AS col
UNION ALL SELECT 'ub_asset_rent_payments' AS tbl,'id' AS col
UNION ALL SELECT 'ub_asset_rent_payments' AS tbl,'landlord' AS col
UNION ALL SELECT 'ub_asset_rent_payments' AS tbl,'lease_id' AS col
UNION ALL SELECT 'ub_asset_rent_payments' AS tbl,'status' AS col
UNION ALL SELECT 'ub_asset_rent_payments' AS tbl,'tenant' AS col
UNION ALL SELECT 'ub_bank_accounts' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_bank_accounts' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_bank_accounts' AS tbl,'id' AS col
UNION ALL SELECT 'ub_bank_heist_sites' AS tbl,'bank_type' AS col
UNION ALL SELECT 'ub_bank_heist_sites' AS tbl,'enabled' AS col
UNION ALL SELECT 'ub_bank_heist_sites' AS tbl,'entry_x' AS col
UNION ALL SELECT 'ub_bank_heist_sites' AS tbl,'entry_y' AS col
UNION ALL SELECT 'ub_bank_heist_sites' AS tbl,'entry_z' AS col
UNION ALL SELECT 'ub_bank_heist_sites' AS tbl,'id' AS col
UNION ALL SELECT 'ub_bank_heist_sites' AS tbl,'label' AS col
UNION ALL SELECT 'ub_bank_heist_sites' AS tbl,'panel_x' AS col
UNION ALL SELECT 'ub_bank_heist_sites' AS tbl,'panel_y' AS col
UNION ALL SELECT 'ub_bank_heist_sites' AS tbl,'panel_z' AS col
UNION ALL SELECT 'ub_bank_heist_sites' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_bank_heist_sites' AS tbl,'vault_x' AS col
UNION ALL SELECT 'ub_bank_heist_sites' AS tbl,'vault_y' AS col
UNION ALL SELECT 'ub_bank_heist_sites' AS tbl,'vault_z' AS col
UNION ALL SELECT 'ub_bank_heists' AS tbl,'actor' AS col
UNION ALL SELECT 'ub_bank_heists' AS tbl,'alert_phase' AS col
UNION ALL SELECT 'ub_bank_heists' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_bank_heists' AS tbl,'bank_type' AS col
UNION ALL SELECT 'ub_bank_heists' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_bank_heists' AS tbl,'hacker' AS col
UNION ALL SELECT 'ub_bank_heists' AS tbl,'id' AS col
UNION ALL SELECT 'ub_bank_heists' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_bank_heists' AS tbl,'request_key' AS col
UNION ALL SELECT 'ub_bank_heists' AS tbl,'site_id' AS col
UNION ALL SELECT 'ub_bank_heists' AS tbl,'site_revision' AS col
UNION ALL SELECT 'ub_bank_transfers' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_bank_transfers' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_bank_transfers' AS tbl,'fee' AS col
UNION ALL SELECT 'ub_bank_transfers' AS tbl,'id' AS col
UNION ALL SELECT 'ub_bank_transfers' AS tbl,'recipient' AS col
UNION ALL SELECT 'ub_bank_transfers' AS tbl,'sender' AS col
UNION ALL SELECT 'ub_bank_transfers' AS tbl,'status' AS col
UNION ALL SELECT 'ub_business_finance' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_business_finance' AS tbl,'balance_after' AS col
UNION ALL SELECT 'ub_business_finance' AS tbl,'balance_before' AS col
UNION ALL SELECT 'ub_business_finance' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_business_finance' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_business_finance' AS tbl,'id' AS col
UNION ALL SELECT 'ub_business_finance' AS tbl,'kind' AS col
UNION ALL SELECT 'ub_business_finance' AS tbl,'ownership_revision' AS col
UNION ALL SELECT 'ub_business_finance' AS tbl,'property_id' AS col
UNION ALL SELECT 'ub_business_finance' AS tbl,'status' AS col
UNION ALL SELECT 'ub_business_finance' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_business_history' AS tbl,'action' AS col
UNION ALL SELECT 'ub_business_history' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_business_history' AS tbl,'id' AS col
UNION ALL SELECT 'ub_business_history' AS tbl,'new_owner' AS col
UNION ALL SELECT 'ub_business_history' AS tbl,'previous_owner' AS col
UNION ALL SELECT 'ub_business_history' AS tbl,'property_id' AS col
UNION ALL SELECT 'ub_business_history' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'finance_id' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'id' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'item_label' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'owner_online' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'ownership_revision' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'property_id' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'quantity' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'seller' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'sku' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'slot_id' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'stock_after' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'stock_before' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'subtotal' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'tax' AS col
UNION ALL SELECT 'ub_business_npc_sales' AS tbl,'unit_cents' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'capacity' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'completed_at' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'cost' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'depot_id' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'depot_label' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'finance_id' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'id' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'item_label' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'ownership_revision' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'picked_at' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'pickup_x' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'pickup_y' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'pickup_z' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'property_id' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'quantity' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'raw_cargo' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'raw_node' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'raw_qty' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'refund_finance_id' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'request_key' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'sku' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'status' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'supply_source' AS col
UNION ALL SELECT 'ub_business_orders' AS tbl,'unit_cents' AS col
UNION ALL SELECT 'ub_business_prices' AS tbl,'ownership_revision' AS col
UNION ALL SELECT 'ub_business_prices' AS tbl,'price_cents' AS col
UNION ALL SELECT 'ub_business_prices' AS tbl,'property_id' AS col
UNION ALL SELECT 'ub_business_prices' AS tbl,'sku' AS col
UNION ALL SELECT 'ub_business_prices' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'buyer' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'finance_id' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'id' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'item_label' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'item_name' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'ownership_revision' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'property_id' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'quantity' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'request_key' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'seller' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'sku' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'status' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'stock_after' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'stock_before' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'subtotal' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'tax' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'total' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'unit_cents' AS col
UNION ALL SELECT 'ub_business_retail' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_business_stock' AS tbl,'ownership_revision' AS col
UNION ALL SELECT 'ub_business_stock' AS tbl,'property_id' AS col
UNION ALL SELECT 'ub_business_stock' AS tbl,'quantity' AS col
UNION ALL SELECT 'ub_business_stock' AS tbl,'sku' AS col
UNION ALL SELECT 'ub_business_stock' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_business_stock_moves' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_business_stock_moves' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_business_stock_moves' AS tbl,'delta' AS col
UNION ALL SELECT 'ub_business_stock_moves' AS tbl,'id' AS col
UNION ALL SELECT 'ub_business_stock_moves' AS tbl,'kind' AS col
UNION ALL SELECT 'ub_business_stock_moves' AS tbl,'npc_id' AS col
UNION ALL SELECT 'ub_business_stock_moves' AS tbl,'order_id' AS col
UNION ALL SELECT 'ub_business_stock_moves' AS tbl,'ownership_revision' AS col
UNION ALL SELECT 'ub_business_stock_moves' AS tbl,'property_id' AS col
UNION ALL SELECT 'ub_business_stock_moves' AS tbl,'quantity_after' AS col
UNION ALL SELECT 'ub_business_stock_moves' AS tbl,'quantity_before' AS col
UNION ALL SELECT 'ub_business_stock_moves' AS tbl,'retail_id' AS col
UNION ALL SELECT 'ub_business_stock_moves' AS tbl,'sku' AS col
UNION ALL SELECT 'ub_cash_origin' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_cash_origin' AS tbl,'illegal' AS col
UNION ALL SELECT 'ub_cash_origin' AS tbl,'legal' AS col
UNION ALL SELECT 'ub_cash_origin' AS tbl,'observed' AS col
UNION ALL SELECT 'ub_character_profile' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_character_profile' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_character_profile' AS tbl,'last_seen' AS col
UNION ALL SELECT 'ub_character_profile' AS tbl,'play_seconds' AS col
UNION ALL SELECT 'ub_character_profile' AS tbl,'profile_id' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'aw' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'ax' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'ay' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'az' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'bw' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'bx' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'by' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'bz' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'cw' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'cx' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'cy' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'cz' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'enabled' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'id' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'job' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'label' AS col
UNION ALL SELECT 'ub_civil_routes' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_civil_work_receipts' AS tbl,'bonus_pay' AS col
UNION ALL SELECT 'ub_civil_work_receipts' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_civil_work_receipts' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_civil_work_receipts' AS tbl,'job' AS col
UNION ALL SELECT 'ub_civil_work_receipts' AS tbl,'normal_pay' AS col
UNION ALL SELECT 'ub_civil_work_receipts' AS tbl,'request_key' AS col
UNION ALL SELECT 'ub_civil_work_receipts' AS tbl,'route_id' AS col
UNION ALL SELECT 'ub_civil_work_receipts' AS tbl,'route_revision' AS col
UNION ALL SELECT 'ub_civil_work_receipts' AS tbl,'units' AS col
UNION ALL SELECT 'ub_claim_approvals' AS tbl,'body_health' AS col
UNION ALL SELECT 'ub_claim_approvals' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_claim_approvals' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_claim_approvals' AS tbl,'engine_health' AS col
UNION ALL SELECT 'ub_claim_approvals' AS tbl,'id' AS col
UNION ALL SELECT 'ub_claim_approvals' AS tbl,'policy_id' AS col
UNION ALL SELECT 'ub_claim_approvals' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_claim_approvals' AS tbl,'reviewer' AS col
UNION ALL SELECT 'ub_claim_approvals' AS tbl,'vin' AS col
UNION ALL SELECT 'ub_core_audit' AS tbl,'action' AS col
UNION ALL SELECT 'ub_core_audit' AS tbl,'category' AS col
UNION ALL SELECT 'ub_core_audit' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_core_audit' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_core_audit' AS tbl,'details' AS col
UNION ALL SELECT 'ub_core_audit' AS tbl,'id' AS col
UNION ALL SELECT 'ub_core_money' AS tbl,'account' AS col
UNION ALL SELECT 'ub_core_money' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_core_money' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_core_money' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_core_money' AS tbl,'id' AS col
UNION ALL SELECT 'ub_core_money' AS tbl,'origin' AS col
UNION ALL SELECT 'ub_core_money' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_core_tutorial' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_core_tutorial' AS tbl,'completed_at' AS col
UNION ALL SELECT 'ub_court_notes' AS tbl,'author_cid' AS col
UNION ALL SELECT 'ub_court_notes' AS tbl,'body' AS col
UNION ALL SELECT 'ub_court_notes' AS tbl,'case_id' AS col
UNION ALL SELECT 'ub_court_notes' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_court_notes' AS tbl,'id' AS col
UNION ALL SELECT 'ub_court_notes' AS tbl,'role' AS col
UNION ALL SELECT 'ub_court_probation' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_court_probation' AS tbl,'case_id' AS col
UNION ALL SELECT 'ub_court_probation' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_court_probation' AS tbl,'decision_actor' AS col
UNION ALL SELECT 'ub_court_probation' AS tbl,'decision_note' AS col
UNION ALL SELECT 'ub_court_probation' AS tbl,'required_paydays' AS col
UNION ALL SELECT 'ub_court_probation' AS tbl,'start_hour' AS col
UNION ALL SELECT 'ub_court_probation' AS tbl,'status' AS col
UNION ALL SELECT 'ub_court_probation' AS tbl,'subject_cid' AS col
UNION ALL SELECT 'ub_court_probation' AS tbl,'suspended_seconds' AS col
UNION ALL SELECT 'ub_court_probation' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'appeal_reason' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'attended_at' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'bond_amount' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'bond_before' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'bond_state' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'bond_suspended' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'case_id' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'decided_at' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'decision' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'decision_reason' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'hearing_at' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'judge_cid' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'lawyer_cid' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'lawyer_requested' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'missed_online' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'original_fine' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'original_jail' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'requested_at' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'requested_by' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'status' AS col
UNION ALL SELECT 'ub_court_reviews' AS tbl,'subject_cid' AS col
UNION ALL SELECT 'ub_court_staff' AS tbl,'appointed_by' AS col
UNION ALL SELECT 'ub_court_staff' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_court_staff' AS tbl,'enabled' AS col
UNION ALL SELECT 'ub_court_staff' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_court_staff' AS tbl,'role' AS col
UNION ALL SELECT 'ub_court_staff' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_court_staff_history' AS tbl,'actor' AS col
UNION ALL SELECT 'ub_court_staff_history' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_court_staff_history' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_court_staff_history' AS tbl,'enabled' AS col
UNION ALL SELECT 'ub_court_staff_history' AS tbl,'id' AS col
UNION ALL SELECT 'ub_court_staff_history' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_court_staff_history' AS tbl,'role' AS col
UNION ALL SELECT 'ub_credit' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_credit' AS tbl,'installment' AS col
UNION ALL SELECT 'ub_credit' AS tbl,'missed' AS col
UNION ALL SELECT 'ub_credit' AS tbl,'principal' AS col
UNION ALL SELECT 'ub_credit' AS tbl,'remaining' AS col
UNION ALL SELECT 'ub_credit' AS tbl,'status' AS col
UNION ALL SELECT 'ub_crime_wash' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_crime_wash' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_crime_wash' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_crime_wash' AS tbl,'fee' AS col
UNION ALL SELECT 'ub_crime_wash' AS tbl,'hour_id' AS col
UNION ALL SELECT 'ub_crime_wash' AS tbl,'id' AS col
UNION ALL SELECT 'ub_crime_wash' AS tbl,'net' AS col
UNION ALL SELECT 'ub_crime_wash' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_crime_wash' AS tbl,'request_key' AS col
UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'action' AS col
UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'actor' AS col
UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'id' AS col
UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'new_org' AS col
UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'previous_org' AS col
UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'zone_id' AS col
UNION ALL SELECT 'ub_crime_zone_income' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_crime_zone_income' AS tbl,'due_at' AS col
UNION ALL SELECT 'ub_crime_zone_income' AS tbl,'id' AS col
UNION ALL SELECT 'ub_crime_zone_income' AS tbl,'income_epoch' AS col
UNION ALL SELECT 'ub_crime_zone_income' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_crime_zone_income' AS tbl,'rolled_amount' AS col
UNION ALL SELECT 'ub_crime_zone_income' AS tbl,'settled_at' AS col
UNION ALL SELECT 'ub_crime_zone_income' AS tbl,'status' AS col
UNION ALL SELECT 'ub_crime_zone_income' AS tbl,'zone_id' AS col
UNION ALL SELECT 'ub_crime_zone_income' AS tbl,'zone_label' AS col
UNION ALL SELECT 'ub_crime_zone_mutex' AS tbl,'id' AS col
UNION ALL SELECT 'ub_crime_zones' AS tbl,'captured_at' AS col
UNION ALL SELECT 'ub_crime_zones' AS tbl,'enabled' AS col
UNION ALL SELECT 'ub_crime_zones' AS tbl,'id' AS col
UNION ALL SELECT 'ub_crime_zones' AS tbl,'income_epoch' AS col
UNION ALL SELECT 'ub_crime_zones' AS tbl,'label' AS col
UNION ALL SELECT 'ub_crime_zones' AS tbl,'next_income_at' AS col
UNION ALL SELECT 'ub_crime_zones' AS tbl,'owner_org' AS col
UNION ALL SELECT 'ub_crime_zones' AS tbl,'radius' AS col
UNION ALL SELECT 'ub_crime_zones' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_crime_zones' AS tbl,'x' AS col
UNION ALL SELECT 'ub_crime_zones' AS tbl,'y' AS col
UNION ALL SELECT 'ub_crime_zones' AS tbl,'z' AS col
UNION ALL SELECT 'ub_dealership_vehicles' AS tbl,'dealership_id' AS col
UNION ALL SELECT 'ub_dealership_vehicles' AS tbl,'display_name' AS col
UNION ALL SELECT 'ub_dealership_vehicles' AS tbl,'id' AS col
UNION ALL SELECT 'ub_dealership_vehicles' AS tbl,'model' AS col
UNION ALL SELECT 'ub_dealership_vehicles' AS tbl,'price' AS col
UNION ALL SELECT 'ub_dealerships' AS tbl,'dealer_type' AS col
UNION ALL SELECT 'ub_dealerships' AS tbl,'id' AS col
UNION ALL SELECT 'ub_dealerships' AS tbl,'label' AS col
UNION ALL SELECT 'ub_dealerships' AS tbl,'menu_x' AS col
UNION ALL SELECT 'ub_dealerships' AS tbl,'menu_y' AS col
UNION ALL SELECT 'ub_dealerships' AS tbl,'menu_z' AS col
UNION ALL SELECT 'ub_dealerships' AS tbl,'preview_w' AS col
UNION ALL SELECT 'ub_dealerships' AS tbl,'preview_x' AS col
UNION ALL SELECT 'ub_dealerships' AS tbl,'preview_y' AS col
UNION ALL SELECT 'ub_dealerships' AS tbl,'preview_z' AS col
UNION ALL SELECT 'ub_dealerships' AS tbl,'spawn_w' AS col
UNION ALL SELECT 'ub_dealerships' AS tbl,'spawn_x' AS col
UNION ALL SELECT 'ub_dealerships' AS tbl,'spawn_y' AS col
UNION ALL SELECT 'ub_dealerships' AS tbl,'spawn_z' AS col
UNION ALL SELECT 'ub_documents' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_documents' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_documents' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_documents' AS tbl,'id' AS col
UNION ALL SELECT 'ub_documents' AS tbl,'kind' AS col
UNION ALL SELECT 'ub_documents' AS tbl,'status' AS col
UNION ALL SELECT 'ub_documents' AS tbl,'vehicle_plate' AS col
UNION ALL SELECT 'ub_documents' AS tbl,'vehicle_revision' AS col
UNION ALL SELECT 'ub_documents' AS tbl,'vin' AS col
UNION ALL SELECT 'ub_domestic_recipes' AS tbl,'cargo' AS col
UNION ALL SELECT 'ub_domestic_recipes' AS tbl,'discount_percent' AS col
UNION ALL SELECT 'ub_domestic_recipes' AS tbl,'node_key' AS col
UNION ALL SELECT 'ub_domestic_recipes' AS tbl,'sku' AS col
UNION ALL SELECT 'ub_domestic_recipes' AS tbl,'units_per_raw' AS col
UNION ALL SELECT 'ub_factions_armory' AS tbl,'gang_name' AS col
UNION ALL SELECT 'ub_factions_armory' AS tbl,'stock' AS col
UNION ALL SELECT 'ub_factions_armory' AS tbl,'weapon_name' AS col
UNION ALL SELECT 'ub_factions_budgets' AS tbl,'budget' AS col
UNION ALL SELECT 'ub_factions_budgets' AS tbl,'gang_name' AS col
UNION ALL SELECT 'ub_factions_turfs' AS tbl,'center_x' AS col
UNION ALL SELECT 'ub_factions_turfs' AS tbl,'center_y' AS col
UNION ALL SELECT 'ub_factions_turfs' AS tbl,'center_z' AS col
UNION ALL SELECT 'ub_factions_turfs' AS tbl,'name' AS col
UNION ALL SELECT 'ub_factions_turfs' AS tbl,'owner' AS col
UNION ALL SELECT 'ub_factions_turfs' AS tbl,'points' AS col
UNION ALL SELECT 'ub_factions_turfs' AS tbl,'price' AS col
UNION ALL SELECT 'ub_factions_vehicles' AS tbl,'body_health' AS col
UNION ALL SELECT 'ub_factions_vehicles' AS tbl,'buy_price' AS col
UNION ALL SELECT 'ub_factions_vehicles' AS tbl,'engine_health' AS col
UNION ALL SELECT 'ub_factions_vehicles' AS tbl,'gang_name' AS col
UNION ALL SELECT 'ub_factions_vehicles' AS tbl,'id' AS col
UNION ALL SELECT 'ub_factions_vehicles' AS tbl,'is_starter_van' AS col
UNION ALL SELECT 'ub_factions_vehicles' AS tbl,'model' AS col
UNION ALL SELECT 'ub_factions_vehicles' AS tbl,'plate' AS col
UNION ALL SELECT 'ub_factions_vehicles' AS tbl,'spawn_w' AS col
UNION ALL SELECT 'ub_factions_vehicles' AS tbl,'spawn_x' AS col
UNION ALL SELECT 'ub_factions_vehicles' AS tbl,'spawn_y' AS col
UNION ALL SELECT 'ub_factions_vehicles' AS tbl,'spawn_z' AS col
UNION ALL SELECT 'ub_finance_operations' AS tbl,'action' AS col
UNION ALL SELECT 'ub_finance_operations' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_finance_operations' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_finance_operations' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_finance_operations' AS tbl,'id' AS col
UNION ALL SELECT 'ub_finance_operations' AS tbl,'status' AS col
UNION ALL SELECT 'ub_finance_paydays' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_finance_paydays' AS tbl,'hour_id' AS col
UNION ALL SELECT 'ub_freight_nodes' AS tbl,'capacity' AS col
UNION ALL SELECT 'ub_freight_nodes' AS tbl,'cargo' AS col
UNION ALL SELECT 'ub_freight_nodes' AS tbl,'node_key' AS col
UNION ALL SELECT 'ub_freight_nodes' AS tbl,'reserved' AS col
UNION ALL SELECT 'ub_freight_nodes' AS tbl,'stock' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'cargo' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'contract_type' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'destination' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'finished_at' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'fuel_station' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'id' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'origin' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'paid' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'payout' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'quantity' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'request_key' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'route_key' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'status' AS col
UNION ALL SELECT 'ub_freight_orders' AS tbl,'worker' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'cargo' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'contract_type' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'destination' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'dx' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'dy' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'dz' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'enabled' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'fuel_station' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'label' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'model' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'origin' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'payout' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'ph' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'px' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'py' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'pz' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'quantity' AS col
UNION ALL SELECT 'ub_freight_routes' AS tbl,'route_key' AS col
UNION ALL SELECT 'ub_freight_stock_audit' AS tbl,'actor' AS col
UNION ALL SELECT 'ub_freight_stock_audit' AS tbl,'cargo' AS col
UNION ALL SELECT 'ub_freight_stock_audit' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_freight_stock_audit' AS tbl,'delta' AS col
UNION ALL SELECT 'ub_freight_stock_audit' AS tbl,'id' AS col
UNION ALL SELECT 'ub_freight_stock_audit' AS tbl,'node_key' AS col
UNION ALL SELECT 'ub_fuel_cans' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_fuel_cans' AS tbl,'fuel' AS col
UNION ALL SELECT 'ub_fuel_cans' AS tbl,'units' AS col
UNION ALL SELECT 'ub_fuel_operations' AS tbl,'action' AS col
UNION ALL SELECT 'ub_fuel_operations' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_fuel_operations' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_fuel_operations' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_fuel_operations' AS tbl,'fuel' AS col
UNION ALL SELECT 'ub_fuel_operations' AS tbl,'id' AS col
UNION ALL SELECT 'ub_fuel_operations' AS tbl,'station' AS col
UNION ALL SELECT 'ub_fuel_operations' AS tbl,'status' AS col
UNION ALL SELECT 'ub_fuel_operations' AS tbl,'units' AS col
UNION ALL SELECT 'ub_fuel_operations' AS tbl,'vin' AS col
UNION ALL SELECT 'ub_fuel_purchases' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_fuel_purchases' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_fuel_purchases' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_fuel_purchases' AS tbl,'id' AS col
UNION ALL SELECT 'ub_fuel_purchases' AS tbl,'litres' AS col
UNION ALL SELECT 'ub_fuel_purchases' AS tbl,'status' AS col
UNION ALL SELECT 'ub_fuel_purchases' AS tbl,'vin' AS col
UNION ALL SELECT 'ub_fuel_stock' AS tbl,'capacity' AS col
UNION ALL SELECT 'ub_fuel_stock' AS tbl,'fuel' AS col
UNION ALL SELECT 'ub_fuel_stock' AS tbl,'station' AS col
UNION ALL SELECT 'ub_fuel_stock' AS tbl,'stock' AS col
UNION ALL SELECT 'ub_garage_payments' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_garage_payments' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_garage_payments' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_garage_payments' AS tbl,'garage_id' AS col
UNION ALL SELECT 'ub_garage_payments' AS tbl,'id' AS col
UNION ALL SELECT 'ub_garage_payments' AS tbl,'impound_id' AS col
UNION ALL SELECT 'ub_garage_payments' AS tbl,'kind' AS col
UNION ALL SELECT 'ub_garage_payments' AS tbl,'status' AS col
UNION ALL SELECT 'ub_garage_payments' AS tbl,'vin' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'enter_w' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'enter_x' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'enter_y' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'enter_z' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'garage_type' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'id' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'label' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'linked_prop_id' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'min_level' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'owner' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'price' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'ub_domain' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'ub_locked' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'ub_public_key' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'ub_rent_price' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'ub_spawn_w' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'ub_spawn_x' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'ub_spawn_y' AS col
UNION ALL SELECT 'ub_garages' AS tbl,'ub_spawn_z' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'completed_at' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'id' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'item_metadata' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'item_name' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'item_slot' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'item_state' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'payday_key' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'restituted' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'role' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'site_id' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'site_label' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'status' AS col
UNION ALL SELECT 'ub_illegal_job_receipts' AS tbl,'task_key' AS col
UNION ALL SELECT 'ub_illegal_restitution_batches' AS tbl,'allocated' AS col
UNION ALL SELECT 'ub_illegal_restitution_batches' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_illegal_restitution_batches' AS tbl,'custody_id' AS col
UNION ALL SELECT 'ub_illegal_restitution_batches' AS tbl,'seized' AS col
UNION ALL SELECT 'ub_illegal_restitution_batches' AS tbl,'subject_cid' AS col
UNION ALL SELECT 'ub_illegal_restitution_lines' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_illegal_restitution_lines' AS tbl,'custody_id' AS col
UNION ALL SELECT 'ub_illegal_restitution_lines' AS tbl,'receipt_id' AS col
UNION ALL SELECT 'ub_illegal_sites' AS tbl,'drop_x' AS col
UNION ALL SELECT 'ub_illegal_sites' AS tbl,'drop_y' AS col
UNION ALL SELECT 'ub_illegal_sites' AS tbl,'drop_z' AS col
UNION ALL SELECT 'ub_illegal_sites' AS tbl,'enabled' AS col
UNION ALL SELECT 'ub_illegal_sites' AS tbl,'id' AS col
UNION ALL SELECT 'ub_illegal_sites' AS tbl,'label' AS col
UNION ALL SELECT 'ub_illegal_sites' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_illegal_sites' AS tbl,'role' AS col
UNION ALL SELECT 'ub_illegal_sites' AS tbl,'w' AS col
UNION ALL SELECT 'ub_illegal_sites' AS tbl,'x' AS col
UNION ALL SELECT 'ub_illegal_sites' AS tbl,'y' AS col
UNION ALL SELECT 'ub_illegal_sites' AS tbl,'z' AS col
UNION ALL SELECT 'ub_illegal_specializations' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_illegal_specializations' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_illegal_specializations' AS tbl,'role' AS col
UNION ALL SELECT 'ub_illegal_specializations' AS tbl,'selected_at' AS col
UNION ALL SELECT 'ub_illegal_supply_receipts' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_illegal_supply_receipts' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_illegal_supply_receipts' AS tbl,'completed_at' AS col
UNION ALL SELECT 'ub_illegal_supply_receipts' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_illegal_supply_receipts' AS tbl,'id' AS col
UNION ALL SELECT 'ub_illegal_supply_receipts' AS tbl,'item_name' AS col
UNION ALL SELECT 'ub_illegal_supply_receipts' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_illegal_supply_receipts' AS tbl,'payday_key' AS col
UNION ALL SELECT 'ub_illegal_supply_receipts' AS tbl,'quantity' AS col
UNION ALL SELECT 'ub_illegal_supply_receipts' AS tbl,'request_key' AS col
UNION ALL SELECT 'ub_illegal_supply_receipts' AS tbl,'site_id' AS col
UNION ALL SELECT 'ub_illegal_supply_receipts' AS tbl,'status' AS col
UNION ALL SELECT 'ub_illegal_supply_receipts' AS tbl,'unit_price' AS col
UNION ALL SELECT 'ub_illegal_supply_sites' AS tbl,'enabled' AS col
UNION ALL SELECT 'ub_illegal_supply_sites' AS tbl,'id' AS col
UNION ALL SELECT 'ub_illegal_supply_sites' AS tbl,'item_name' AS col
UNION ALL SELECT 'ub_illegal_supply_sites' AS tbl,'label' AS col
UNION ALL SELECT 'ub_illegal_supply_sites' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_illegal_supply_sites' AS tbl,'unit_price' AS col
UNION ALL SELECT 'ub_illegal_supply_sites' AS tbl,'w' AS col
UNION ALL SELECT 'ub_illegal_supply_sites' AS tbl,'x' AS col
UNION ALL SELECT 'ub_illegal_supply_sites' AS tbl,'y' AS col
UNION ALL SELECT 'ub_illegal_supply_sites' AS tbl,'z' AS col
UNION ALL SELECT 'ub_insurance_claims' AS tbl,'body_health' AS col
UNION ALL SELECT 'ub_insurance_claims' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_insurance_claims' AS tbl,'cost' AS col
UNION ALL SELECT 'ub_insurance_claims' AS tbl,'coverage' AS col
UNION ALL SELECT 'ub_insurance_claims' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_insurance_claims' AS tbl,'engine_health' AS col
UNION ALL SELECT 'ub_insurance_claims' AS tbl,'id' AS col
UNION ALL SELECT 'ub_insurance_claims' AS tbl,'policy_id' AS col
UNION ALL SELECT 'ub_insurance_claims' AS tbl,'status' AS col
UNION ALL SELECT 'ub_insurance_claims' AS tbl,'vin' AS col
UNION ALL SELECT 'ub_jewelry_catalog' AS tbl,'category' AS col
UNION ALL SELECT 'ub_jewelry_catalog' AS tbl,'drawable_id' AS col
UNION ALL SELECT 'ub_jewelry_catalog' AS tbl,'id' AS col
UNION ALL SELECT 'ub_jewelry_catalog' AS tbl,'item_name' AS col
UNION ALL SELECT 'ub_jewelry_catalog' AS tbl,'price' AS col
UNION ALL SELECT 'ub_jewelry_catalog' AS tbl,'texture_id' AS col
UNION ALL SELECT 'ub_job_company_settings' AS tbl,'enabled' AS col
UNION ALL SELECT 'ub_job_company_settings' AS tbl,'hourly_cap' AS col
UNION ALL SELECT 'ub_job_company_settings' AS tbl,'job' AS col
UNION ALL SELECT 'ub_job_company_settings' AS tbl,'label' AS col
UNION ALL SELECT 'ub_job_company_settings' AS tbl,'min_level' AS col
UNION ALL SELECT 'ub_job_company_settings' AS tbl,'price' AS col
UNION ALL SELECT 'ub_job_company_settings' AS tbl,'property_id' AS col
UNION ALL SELECT 'ub_job_company_settings' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_job_company_settings' AS tbl,'share_percent' AS col
UNION ALL SELECT 'ub_job_company_settings' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_job_company_work' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_job_company_work' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_job_company_work' AS tbl,'credited' AS col
UNION ALL SELECT 'ub_job_company_work' AS tbl,'finance_id' AS col
UNION ALL SELECT 'ub_job_company_work' AS tbl,'hour_id' AS col
UNION ALL SELECT 'ub_job_company_work' AS tbl,'hourly_cap' AS col
UNION ALL SELECT 'ub_job_company_work' AS tbl,'id' AS col
UNION ALL SELECT 'ub_job_company_work' AS tbl,'job' AS col
UNION ALL SELECT 'ub_job_company_work' AS tbl,'owner' AS col
UNION ALL SELECT 'ub_job_company_work' AS tbl,'ownership_revision' AS col
UNION ALL SELECT 'ub_job_company_work' AS tbl,'property_id' AS col
UNION ALL SELECT 'ub_job_company_work' AS tbl,'share_percent' AS col
UNION ALL SELECT 'ub_job_company_work' AS tbl,'status' AS col
UNION ALL SELECT 'ub_job_company_work' AS tbl,'tax' AS col
UNION ALL SELECT 'ub_job_company_work' AS tbl,'worker' AS col
UNION ALL SELECT 'ub_job_fleet_control' AS tbl,'id' AS col
UNION ALL SELECT 'ub_job_fleet_history' AS tbl,'actor' AS col
UNION ALL SELECT 'ub_job_fleet_history' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_job_fleet_history' AS tbl,'id' AS col
UNION ALL SELECT 'ub_job_fleet_history' AS tbl,'job' AS col
UNION ALL SELECT 'ub_job_fleet_history' AS tbl,'mode' AS col
UNION ALL SELECT 'ub_job_fleet_history' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_job_fleet_history' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_job_fleet_history' AS tbl,'slot_no' AS col
UNION ALL SELECT 'ub_job_fleet_history' AS tbl,'w' AS col
UNION ALL SELECT 'ub_job_fleet_history' AS tbl,'x' AS col
UNION ALL SELECT 'ub_job_fleet_history' AS tbl,'y' AS col
UNION ALL SELECT 'ub_job_fleet_history' AS tbl,'z' AS col
UNION ALL SELECT 'ub_job_fleet_layout' AS tbl,'job' AS col
UNION ALL SELECT 'ub_job_fleet_layout' AS tbl,'mode' AS col
UNION ALL SELECT 'ub_job_fleet_layout' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_job_fleet_layout' AS tbl,'slot_no' AS col
UNION ALL SELECT 'ub_job_fleet_layout' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_job_fleet_layout' AS tbl,'updated_by' AS col
UNION ALL SELECT 'ub_job_fleet_layout' AS tbl,'w' AS col
UNION ALL SELECT 'ub_job_fleet_layout' AS tbl,'x' AS col
UNION ALL SELECT 'ub_job_fleet_layout' AS tbl,'y' AS col
UNION ALL SELECT 'ub_job_fleet_layout' AS tbl,'z' AS col
UNION ALL SELECT 'ub_job_work' AS tbl,'bonus_earnings' AS col
UNION ALL SELECT 'ub_job_work' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_job_work' AS tbl,'earnings' AS col
UNION ALL SELECT 'ub_job_work' AS tbl,'freight_units' AS col
UNION ALL SELECT 'ub_job_work' AS tbl,'job' AS col
UNION ALL SELECT 'ub_job_work' AS tbl,'paydays' AS col
UNION ALL SELECT 'ub_license_offences' AS tbl,'category' AS col
UNION ALL SELECT 'ub_license_offences' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_license_offences' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_license_offences' AS tbl,'issuer' AS col
UNION ALL SELECT 'ub_license_offences' AS tbl,'offence' AS col
UNION ALL SELECT 'ub_license_offences' AS tbl,'points' AS col
UNION ALL SELECT 'ub_license_offences' AS tbl,'reference' AS col
UNION ALL SELECT 'ub_license_penalties' AS tbl,'anchor_paydays' AS col
UNION ALL SELECT 'ub_license_penalties' AS tbl,'category' AS col
UNION ALL SELECT 'ub_license_penalties' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_license_penalties' AS tbl,'points' AS col
UNION ALL SELECT 'ub_license_penalties' AS tbl,'suspended_until' AS col
UNION ALL SELECT 'ub_licenses' AS tbl,'boat' AS col
UNION ALL SELECT 'ub_licenses' AS tbl,'cat_a' AS col
UNION ALL SELECT 'ub_licenses' AS tbl,'cat_am' AS col
UNION ALL SELECT 'ub_licenses' AS tbl,'cat_b' AS col
UNION ALL SELECT 'ub_licenses' AS tbl,'cat_c' AS col
UNION ALL SELECT 'ub_licenses' AS tbl,'cat_ce' AS col
UNION ALL SELECT 'ub_licenses' AS tbl,'cat_d' AS col
UNION ALL SELECT 'ub_licenses' AS tbl,'cat_f' AS col
UNION ALL SELECT 'ub_licenses' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_licenses' AS tbl,'flight' AS col
UNION ALL SELECT 'ub_licenses' AS tbl,'heli' AS col
UNION ALL SELECT 'ub_org_asset_points' AS tbl,'kind' AS col
UNION ALL SELECT 'ub_org_asset_points' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_org_asset_points' AS tbl,'w' AS col
UNION ALL SELECT 'ub_org_asset_points' AS tbl,'x' AS col
UNION ALL SELECT 'ub_org_asset_points' AS tbl,'y' AS col
UNION ALL SELECT 'ub_org_asset_points' AS tbl,'z' AS col
UNION ALL SELECT 'ub_org_audit' AS tbl,'action' AS col
UNION ALL SELECT 'ub_org_audit' AS tbl,'actor' AS col
UNION ALL SELECT 'ub_org_audit' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_org_audit' AS tbl,'detail' AS col
UNION ALL SELECT 'ub_org_audit' AS tbl,'id' AS col
UNION ALL SELECT 'ub_org_audit' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_org_duty_shifts' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_org_duty_shifts' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_org_duty_shifts' AS tbl,'end_reason' AS col
UNION ALL SELECT 'ub_org_duty_shifts' AS tbl,'ended_at' AS col
UNION ALL SELECT 'ub_org_duty_shifts' AS tbl,'id' AS col
UNION ALL SELECT 'ub_org_duty_shifts' AS tbl,'last_seen_at' AS col
UNION ALL SELECT 'ub_org_duty_shifts' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_org_duty_shifts' AS tbl,'service_job' AS col
UNION ALL SELECT 'ub_org_duty_shifts' AS tbl,'started_at' AS col
UNION ALL SELECT 'ub_org_equipment_config' AS tbl,'item_name' AS col
UNION ALL SELECT 'ub_org_equipment_config' AS tbl,'min_rank' AS col
UNION ALL SELECT 'ub_org_equipment_config' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_org_equipment_config' AS tbl,'quantity' AS col
UNION ALL SELECT 'ub_org_equipment_loans' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_org_equipment_loans' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_org_equipment_loans' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_org_equipment_loans' AS tbl,'id' AS col
UNION ALL SELECT 'ub_org_equipment_loans' AS tbl,'item_name' AS col
UNION ALL SELECT 'ub_org_equipment_loans' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_org_equipment_loans' AS tbl,'status' AS col
UNION ALL SELECT 'ub_org_equipment_loans' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_org_finance' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_org_finance' AS tbl,'bucket' AS col
UNION ALL SELECT 'ub_org_finance' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_org_finance' AS tbl,'completed_at' AS col
UNION ALL SELECT 'ub_org_finance' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_org_finance' AS tbl,'hour_id' AS col
UNION ALL SELECT 'ub_org_finance' AS tbl,'id' AS col
UNION ALL SELECT 'ub_org_finance' AS tbl,'kind' AS col
UNION ALL SELECT 'ub_org_finance' AS tbl,'org_delta' AS col
UNION ALL SELECT 'ub_org_finance' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_org_finance' AS tbl,'request_key' AS col
UNION ALL SELECT 'ub_org_finance' AS tbl,'reserve_amount' AS col
UNION ALL SELECT 'ub_org_finance' AS tbl,'salary_hour' AS col
UNION ALL SELECT 'ub_org_finance' AS tbl,'state_delta' AS col
UNION ALL SELECT 'ub_org_finance' AS tbl,'status' AS col
UNION ALL SELECT 'ub_org_members' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_org_members' AS tbl,'joined_at' AS col
UNION ALL SELECT 'ub_org_members' AS tbl,'leader_slot' AS col
UNION ALL SELECT 'ub_org_members' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_org_members' AS tbl,'rank_no' AS col
UNION ALL SELECT 'ub_org_notices' AS tbl,'author_cid' AS col
UNION ALL SELECT 'ub_org_notices' AS tbl,'author_name' AS col
UNION ALL SELECT 'ub_org_notices' AS tbl,'body' AS col
UNION ALL SELECT 'ub_org_notices' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_org_notices' AS tbl,'id' AS col
UNION ALL SELECT 'ub_org_notices' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'arrest_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'case_manage_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'chat_color' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'detain_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'dispatch_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'documents_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'duty_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'evidence_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'fine_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'gps_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'history_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'identify_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'impound_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'investigate_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'notice_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'panic_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'radar_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'radio_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'record_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'search_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'sentence_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'shared_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'traffic_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'transport_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'vehicle_search_mask' AS col
UNION ALL SELECT 'ub_org_ops' AS tbl,'warrant_mask' AS col
UNION ALL SELECT 'ub_org_raids' AS tbl,'actor' AS col
UNION ALL SELECT 'ub_org_raids' AS tbl,'attacker_org' AS col
UNION ALL SELECT 'ub_org_raids' AS tbl,'cash' AS col
UNION ALL SELECT 'ub_org_raids' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_org_raids' AS tbl,'id' AS col
UNION ALL SELECT 'ub_org_raids' AS tbl,'request_key' AS col
UNION ALL SELECT 'ub_org_raids' AS tbl,'victim_org' AS col
UNION ALL SELECT 'ub_org_raids' AS tbl,'weapons' AS col
UNION ALL SELECT 'ub_org_ranks' AS tbl,'label' AS col
UNION ALL SELECT 'ub_org_ranks' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_org_ranks' AS tbl,'permissions' AS col
UNION ALL SELECT 'ub_org_ranks' AS tbl,'rank_no' AS col
UNION ALL SELECT 'ub_org_ranks' AS tbl,'salary' AS col
UNION ALL SELECT 'ub_org_ransoms' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_org_ransoms' AS tbl,'actor' AS col
UNION ALL SELECT 'ub_org_ransoms' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_org_ransoms' AS tbl,'answered_by' AS col
UNION ALL SELECT 'ub_org_ransoms' AS tbl,'attacker_org' AS col
UNION ALL SELECT 'ub_org_ransoms' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_org_ransoms' AS tbl,'expires_at' AS col
UNION ALL SELECT 'ub_org_ransoms' AS tbl,'finished_at' AS col
UNION ALL SELECT 'ub_org_ransoms' AS tbl,'id' AS col
UNION ALL SELECT 'ub_org_ransoms' AS tbl,'model' AS col
UNION ALL SELECT 'ub_org_ransoms' AS tbl,'request_key' AS col
UNION ALL SELECT 'ub_org_ransoms' AS tbl,'slot_id' AS col
UNION ALL SELECT 'ub_org_ransoms' AS tbl,'status' AS col
UNION ALL SELECT 'ub_org_ransoms' AS tbl,'victim_org' AS col
UNION ALL SELECT 'ub_org_uniforms' AS tbl,'appearance' AS col
UNION ALL SELECT 'ub_org_uniforms' AS tbl,'id' AS col
UNION ALL SELECT 'ub_org_uniforms' AS tbl,'label' AS col
UNION ALL SELECT 'ub_org_uniforms' AS tbl,'min_rank' AS col
UNION ALL SELECT 'ub_org_uniforms' AS tbl,'model' AS col
UNION ALL SELECT 'ub_org_uniforms' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_org_vehicle_slots' AS tbl,'id' AS col
UNION ALL SELECT 'ub_org_vehicle_slots' AS tbl,'model' AS col
UNION ALL SELECT 'ub_org_vehicle_slots' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_org_vehicle_slots' AS tbl,'slot_no' AS col
UNION ALL SELECT 'ub_org_vehicle_slots' AS tbl,'w' AS col
UNION ALL SELECT 'ub_org_vehicle_slots' AS tbl,'x' AS col
UNION ALL SELECT 'ub_org_vehicle_slots' AS tbl,'y' AS col
UNION ALL SELECT 'ub_org_vehicle_slots' AS tbl,'z' AS col
UNION ALL SELECT 'ub_org_vehicles_config' AS tbl,'min_rank' AS col
UNION ALL SELECT 'ub_org_vehicles_config' AS tbl,'model' AS col
UNION ALL SELECT 'ub_org_vehicles_config' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_org_vehicles_config' AS tbl,'quantity' AS col
UNION ALL SELECT 'ub_org_vehicles_config' AS tbl,'rank_mask' AS col
UNION ALL SELECT 'ub_org_vehicles_config' AS tbl,'spawn_w' AS col
UNION ALL SELECT 'ub_org_vehicles_config' AS tbl,'spawn_x' AS col
UNION ALL SELECT 'ub_org_vehicles_config' AS tbl,'spawn_y' AS col
UNION ALL SELECT 'ub_org_vehicles_config' AS tbl,'spawn_z' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'authority_cid' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'authority_mode' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'balance' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'code' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'enabled' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'hq_w' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'hq_x' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'hq_y' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'hq_z' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'id' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'illegal_balance' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'kind' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'label' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'member_limit' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'min_level' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'payroll_cap' AS col
UNION ALL SELECT 'ub_organizations' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_payday_runs' AS tbl,'base_pay' AS col
UNION ALL SELECT 'ub_payday_runs' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_payday_runs' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_payday_runs' AS tbl,'hour_id' AS col
UNION ALL SELECT 'ub_payday_runs' AS tbl,'job_key' AS col
UNION ALL SELECT 'ub_payday_runs' AS tbl,'org_pay' AS col
UNION ALL SELECT 'ub_payday_runs' AS tbl,'stage' AS col
UNION ALL SELECT 'ub_payday_runs' AS tbl,'status' AS col
UNION ALL SELECT 'ub_payday_runs' AS tbl,'task_pay' AS col
UNION ALL SELECT 'ub_payday_runs' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_player_accessories' AS tbl,'category' AS col
UNION ALL SELECT 'ub_player_accessories' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_player_accessories' AS tbl,'drawable_id' AS col
UNION ALL SELECT 'ub_player_accessories' AS tbl,'equipped' AS col
UNION ALL SELECT 'ub_player_accessories' AS tbl,'id' AS col
UNION ALL SELECT 'ub_player_accessories' AS tbl,'item_name' AS col
UNION ALL SELECT 'ub_player_accessories' AS tbl,'location' AS col
UNION ALL SELECT 'ub_player_accessories' AS tbl,'location_id' AS col
UNION ALL SELECT 'ub_player_accessories' AS tbl,'price' AS col
UNION ALL SELECT 'ub_player_accessories' AS tbl,'texture_id' AS col
UNION ALL SELECT 'ub_player_pickpocket_returns' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_player_pickpocket_returns' AS tbl,'completed_at' AS col
UNION ALL SELECT 'ub_player_pickpocket_returns' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_player_pickpocket_returns' AS tbl,'custody_id' AS col
UNION ALL SELECT 'ub_player_pickpocket_returns' AS tbl,'id' AS col
UNION ALL SELECT 'ub_player_pickpocket_returns' AS tbl,'illegal_part' AS col
UNION ALL SELECT 'ub_player_pickpocket_returns' AS tbl,'legal_part' AS col
UNION ALL SELECT 'ub_player_pickpocket_returns' AS tbl,'pickpocket_id' AS col
UNION ALL SELECT 'ub_player_pickpocket_returns' AS tbl,'status' AS col
UNION ALL SELECT 'ub_player_pickpocket_returns' AS tbl,'victim' AS col
UNION ALL SELECT 'ub_player_pickpockets' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_player_pickpockets' AS tbl,'attacker' AS col
UNION ALL SELECT 'ub_player_pickpockets' AS tbl,'attacker_before' AS col
UNION ALL SELECT 'ub_player_pickpockets' AS tbl,'completed_at' AS col
UNION ALL SELECT 'ub_player_pickpockets' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_player_pickpockets' AS tbl,'id' AS col
UNION ALL SELECT 'ub_player_pickpockets' AS tbl,'illegal_part' AS col
UNION ALL SELECT 'ub_player_pickpockets' AS tbl,'legal_part' AS col
UNION ALL SELECT 'ub_player_pickpockets' AS tbl,'payday_key' AS col
UNION ALL SELECT 'ub_player_pickpockets' AS tbl,'restituted' AS col
UNION ALL SELECT 'ub_player_pickpockets' AS tbl,'status' AS col
UNION ALL SELECT 'ub_player_pickpockets' AS tbl,'task_key' AS col
UNION ALL SELECT 'ub_player_pickpockets' AS tbl,'victim' AS col
UNION ALL SELECT 'ub_player_pickpockets' AS tbl,'victim_before' AS col
UNION ALL SELECT 'ub_player_rever' AS tbl,'ammo' AS col
UNION ALL SELECT 'ub_player_rever' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_player_rever' AS tbl,'slot_id' AS col
UNION ALL SELECT 'ub_player_rever' AS tbl,'weapon_name' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'casino_chips' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'diamonds' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'extra_air_slots' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'extra_bike_slots' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'extra_boat_slots' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'extra_car_slots' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'gold_grams' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'has_phonebook' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'jail_seconds' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'level' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'married_to' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'org_ban_paydays' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'payday_minutes' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'phone_credit' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'rented_prop_id' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'respect' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'spawn_type' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'vip_expires' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'vip_plate_used' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'vip_tier' AS col
UNION ALL SELECT 'ub_players_meta' AS tbl,'warns' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'check_id' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'court_state' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'custody_id' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'fine_amount' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'fine_review_at' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'fine_review_note' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'fine_state' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'jail_active' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'jail_end_reason' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'jail_ended_at' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'jail_exit_at' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'jail_generation' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'jail_remaining' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'jail_total' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'kind' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'license_category' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'offense_code' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'offense_label' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'officer_cid' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'officer_rank' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'paid_at' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'points_code' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'points_state' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'prison_work_credit' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'radar_id' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_police_cases' AS tbl,'subject_cid' AS col
UNION ALL SELECT 'ub_police_checks' AS tbl,'action' AS col
UNION ALL SELECT 'ub_police_checks' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_police_checks' AS tbl,'finished_at' AS col
UNION ALL SELECT 'ub_police_checks' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_checks' AS tbl,'officer_cid' AS col
UNION ALL SELECT 'ub_police_checks' AS tbl,'officer_rank' AS col
UNION ALL SELECT 'ub_police_checks' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_police_checks' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_police_checks' AS tbl,'result_summary' AS col
UNION ALL SELECT 'ub_police_checks' AS tbl,'started_at' AS col
UNION ALL SELECT 'ub_police_checks' AS tbl,'status' AS col
UNION ALL SELECT 'ub_police_checks' AS tbl,'subject_cid' AS col
UNION ALL SELECT 'ub_police_custody' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_police_custody' AS tbl,'arrest_reason' AS col
UNION ALL SELECT 'ub_police_custody' AS tbl,'arrest_state' AS col
UNION ALL SELECT 'ub_police_custody' AS tbl,'arrested_at' AS col
UNION ALL SELECT 'ub_police_custody' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_custody' AS tbl,'officer_cid' AS col
UNION ALL SELECT 'ub_police_custody' AS tbl,'officer_rank' AS col
UNION ALL SELECT 'ub_police_custody' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_police_custody' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_police_custody' AS tbl,'release_reason' AS col
UNION ALL SELECT 'ub_police_custody' AS tbl,'released_at' AS col
UNION ALL SELECT 'ub_police_custody' AS tbl,'review_note' AS col
UNION ALL SELECT 'ub_police_custody' AS tbl,'reviewed_at' AS col
UNION ALL SELECT 'ub_police_custody' AS tbl,'started_at' AS col
UNION ALL SELECT 'ub_police_custody' AS tbl,'subject_cid' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'assigned_at' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'assigned_cid' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'assigned_org' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'assignment_slot' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'caller_cid' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'close_reason' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'closed_at' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'crime_ref' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'expires_at' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'message' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'status' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'x' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'y' AS col
UNION ALL SELECT 'ub_police_dispatch' AS tbl,'z' AS col
UNION ALL SELECT 'ub_police_dispatch_history' AS tbl,'changed_at' AS col
UNION ALL SELECT 'ub_police_dispatch_history' AS tbl,'dispatch_id' AS col
UNION ALL SELECT 'ub_police_dispatch_history' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_dispatch_history' AS tbl,'new_status' AS col
UNION ALL SELECT 'ub_police_dispatch_history' AS tbl,'officer_cid' AS col
UNION ALL SELECT 'ub_police_dispatch_history' AS tbl,'old_status' AS col
UNION ALL SELECT 'ub_police_dispatch_history' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_police_dispatch_history' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_police_evidence' AS tbl,'before_count' AS col
UNION ALL SELECT 'ub_police_evidence' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_police_evidence' AS tbl,'custody_id' AS col
UNION ALL SELECT 'ub_police_evidence' AS tbl,'evidence_key' AS col
UNION ALL SELECT 'ub_police_evidence' AS tbl,'finished_at' AS col
UNION ALL SELECT 'ub_police_evidence' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_evidence' AS tbl,'item_metadata' AS col
UNION ALL SELECT 'ub_police_evidence' AS tbl,'item_name' AS col
UNION ALL SELECT 'ub_police_evidence' AS tbl,'item_slot' AS col
UNION ALL SELECT 'ub_police_evidence' AS tbl,'kind' AS col
UNION ALL SELECT 'ub_police_evidence' AS tbl,'quantity' AS col
UNION ALL SELECT 'ub_police_evidence' AS tbl,'status' AS col
UNION ALL SELECT 'ub_police_investigation_events' AS tbl,'action' AS col
UNION ALL SELECT 'ub_police_investigation_events' AS tbl,'actor_cid' AS col
UNION ALL SELECT 'ub_police_investigation_events' AS tbl,'category' AS col
UNION ALL SELECT 'ub_police_investigation_events' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_police_investigation_events' AS tbl,'detail' AS col
UNION ALL SELECT 'ub_police_investigation_events' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_investigation_events' AS tbl,'investigation_id' AS col
UNION ALL SELECT 'ub_police_investigation_events' AS tbl,'reference_id' AS col
UNION ALL SELECT 'ub_police_investigation_events' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_police_investigation_evidence' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_police_investigation_evidence' AS tbl,'evidence_id' AS col
UNION ALL SELECT 'ub_police_investigation_evidence' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_investigation_evidence' AS tbl,'investigation_id' AS col
UNION ALL SELECT 'ub_police_investigation_evidence' AS tbl,'item_name' AS col
UNION ALL SELECT 'ub_police_investigation_evidence' AS tbl,'kind' AS col
UNION ALL SELECT 'ub_police_investigation_evidence' AS tbl,'last_by' AS col
UNION ALL SELECT 'ub_police_investigation_evidence' AS tbl,'last_reason' AS col
UNION ALL SELECT 'ub_police_investigation_evidence' AS tbl,'quantity' AS col
UNION ALL SELECT 'ub_police_investigation_evidence' AS tbl,'registered_by' AS col
UNION ALL SELECT 'ub_police_investigation_evidence' AS tbl,'status' AS col
UNION ALL SELECT 'ub_police_investigation_evidence' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_police_investigation_links' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_police_investigation_links' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_investigation_links' AS tbl,'investigation_id' AS col
UNION ALL SELECT 'ub_police_investigation_links' AS tbl,'linked_by' AS col
UNION ALL SELECT 'ub_police_investigation_links' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_police_investigation_links' AS tbl,'source_id' AS col
UNION ALL SELECT 'ub_police_investigation_links' AS tbl,'source_kind' AS col
UNION ALL SELECT 'ub_police_investigation_links' AS tbl,'summary' AS col
UNION ALL SELECT 'ub_police_investigation_notes' AS tbl,'author_cid' AS col
UNION ALL SELECT 'ub_police_investigation_notes' AS tbl,'body' AS col
UNION ALL SELECT 'ub_police_investigation_notes' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_police_investigation_notes' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_investigation_notes' AS tbl,'investigation_id' AS col
UNION ALL SELECT 'ub_police_investigation_notes' AS tbl,'kind' AS col
UNION ALL SELECT 'ub_police_investigation_notes' AS tbl,'x' AS col
UNION ALL SELECT 'ub_police_investigation_notes' AS tbl,'y' AS col
UNION ALL SELECT 'ub_police_investigation_notes' AS tbl,'z' AS col
UNION ALL SELECT 'ub_police_investigation_subjects' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_police_investigation_subjects' AS tbl,'added_by' AS col
UNION ALL SELECT 'ub_police_investigation_subjects' AS tbl,'check_id' AS col
UNION ALL SELECT 'ub_police_investigation_subjects' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_police_investigation_subjects' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_investigation_subjects' AS tbl,'investigation_id' AS col
UNION ALL SELECT 'ub_police_investigation_subjects' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_police_investigation_subjects' AS tbl,'role' AS col
UNION ALL SELECT 'ub_police_investigation_subjects' AS tbl,'subject_cid' AS col
UNION ALL SELECT 'ub_police_investigation_subjects' AS tbl,'subject_name' AS col
UNION ALL SELECT 'ub_police_investigation_subjects' AS tbl,'withdraw_reason' AS col
UNION ALL SELECT 'ub_police_investigation_subjects' AS tbl,'withdrawn_at' AS col
UNION ALL SELECT 'ub_police_investigation_subjects' AS tbl,'withdrawn_by' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'assigned_cid' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'assigned_name' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'close_reason' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'closed_at' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'closed_by' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'created_by' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'description' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'offense_code' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'offense_label' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'outcome' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'priority' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'status' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'title' AS col
UNION ALL SELECT 'ub_police_investigations' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'assigned_at' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'closed_at' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'expires_at' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'impound_id' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'loaded_at' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'officer_cid' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'owner_cid' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'plate' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'reward' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'status' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'vin' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'worker_cid' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'worker_slot' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'x' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'y' AS col
UNION ALL SELECT 'ub_police_tows' AS tbl,'z' AS col
UNION ALL SELECT 'ub_police_traffic_log' AS tbl,'action' AS col
UNION ALL SELECT 'ub_police_traffic_log' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_police_traffic_log' AS tbl,'driver_cid' AS col
UNION ALL SELECT 'ub_police_traffic_log' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_traffic_log' AS tbl,'officer_cid' AS col
UNION ALL SELECT 'ub_police_traffic_log' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_police_traffic_log' AS tbl,'plate' AS col
UNION ALL SELECT 'ub_police_traffic_log' AS tbl,'posted_kmh' AS col
UNION ALL SELECT 'ub_police_traffic_log' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_police_traffic_log' AS tbl,'speed_kmh' AS col
UNION ALL SELECT 'ub_police_traffic_log' AS tbl,'summary' AS col
UNION ALL SELECT 'ub_police_traffic_log' AS tbl,'vin' AS col
UNION ALL SELECT 'ub_police_vehicle_reports' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_police_vehicle_reports' AS tbl,'close_reason' AS col
UNION ALL SELECT 'ub_police_vehicle_reports' AS tbl,'closed_at' AS col
UNION ALL SELECT 'ub_police_vehicle_reports' AS tbl,'closed_by' AS col
UNION ALL SELECT 'ub_police_vehicle_reports' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_police_vehicle_reports' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_vehicle_reports' AS tbl,'owner_cid' AS col
UNION ALL SELECT 'ub_police_vehicle_reports' AS tbl,'plate' AS col
UNION ALL SELECT 'ub_police_vehicle_reports' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_police_vehicle_reports' AS tbl,'status' AS col
UNION ALL SELECT 'ub_police_vehicle_reports' AS tbl,'vin' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'check_id' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'close_reason' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'closed_at' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'closed_by' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'expires_at' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'id' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'officer_cid' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'org_id' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'served_custody_id' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'severity' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'status' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'subject_cid' AS col
UNION ALL SELECT 'ub_police_warrants' AS tbl,'subject_name' AS col
UNION ALL SELECT 'ub_prison_work_points' AS tbl,'enabled' AS col
UNION ALL SELECT 'ub_prison_work_points' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_prison_work_points' AS tbl,'slot' AS col
UNION ALL SELECT 'ub_prison_work_points' AS tbl,'x' AS col
UNION ALL SELECT 'ub_prison_work_points' AS tbl,'y' AS col
UNION ALL SELECT 'ub_prison_work_points' AS tbl,'z' AS col
UNION ALL SELECT 'ub_prison_work_receipts' AS tbl,'case_id' AS col
UNION ALL SELECT 'ub_prison_work_receipts' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_prison_work_receipts' AS tbl,'reduction' AS col
UNION ALL SELECT 'ub_prison_work_receipts' AS tbl,'request_key' AS col
UNION ALL SELECT 'ub_prison_work_receipts' AS tbl,'subject_cid' AS col
UNION ALL SELECT 'ub_prison_work_receipts' AS tbl,'work_kind' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'alarm_active' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'enter_w' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'enter_x' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'enter_y' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'enter_z' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'has_alarm' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'id' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'label' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'locked' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'min_level' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'owner' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'price' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'rent_price' AS col
UNION ALL SELECT 'ub_estate_storage' AS tbl,'property_id' AS col
UNION ALL SELECT 'ub_estate_storage' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_estate_safe_ops' AS tbl,'id' AS col
UNION ALL SELECT 'ub_estate_safe_ops' AS tbl,'property_id' AS col
UNION ALL SELECT 'ub_estate_safe_ops' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_estate_safe_ops' AS tbl,'action' AS col
UNION ALL SELECT 'ub_estate_safe_ops' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_estate_safe_ops' AS tbl,'legal_amount' AS col
UNION ALL SELECT 'ub_estate_safe_ops' AS tbl,'status' AS col
UNION ALL SELECT 'ub_estate_safe_ops' AS tbl,'active_slot' AS col
UNION ALL SELECT 'ub_estate_safe_ops' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'safe_cash_legal' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'safe_cash' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'safe_diamonds' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'safe_gold' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'slot_cmd' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'stock' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'sub_type' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'ub_business_balance' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'ub_business_open' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'ub_business_revision' AS col
UNION ALL SELECT 'ub_properties' AS tbl,'ub_business_slot' AS col
UNION ALL SELECT 'ub_registration_payments' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_registration_payments' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_registration_payments' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_registration_payments' AS tbl,'id' AS col
UNION ALL SELECT 'ub_registration_payments' AS tbl,'new_plate' AS col
UNION ALL SELECT 'ub_registration_payments' AS tbl,'operation' AS col
UNION ALL SELECT 'ub_registration_payments' AS tbl,'status' AS col
UNION ALL SELECT 'ub_registration_payments' AS tbl,'vin' AS col
UNION ALL SELECT 'ub_savings' AS tbl,'balance' AS col
UNION ALL SELECT 'ub_savings' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_savings' AS tbl,'interest_paid' AS col
UNION ALL SELECT 'ub_savings' AS tbl,'paydays' AS col
UNION ALL SELECT 'ub_savings' AS tbl,'week_id' AS col
UNION ALL SELECT 'ub_school_applications' AS tbl,'category' AS col
UNION ALL SELECT 'ub_school_applications' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_school_applications' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_school_applications' AS tbl,'practical_retry_at' AS col
UNION ALL SELECT 'ub_school_applications' AS tbl,'quoted_price' AS col
UNION ALL SELECT 'ub_school_applications' AS tbl,'status' AS col
UNION ALL SELECT 'ub_school_applications' AS tbl,'theory_retry_at' AS col
UNION ALL SELECT 'ub_school_applications' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_school_practical_attempts' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_school_practical_attempts' AS tbl,'category' AS col
UNION ALL SELECT 'ub_school_practical_attempts' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_school_practical_attempts' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_school_practical_attempts' AS tbl,'id' AS col
UNION ALL SELECT 'ub_school_practical_attempts' AS tbl,'score' AS col
UNION ALL SELECT 'ub_school_practical_attempts' AS tbl,'status' AS col
UNION ALL SELECT 'ub_state_budget' AS tbl,'balance' AS col
UNION ALL SELECT 'ub_state_budget' AS tbl,'id' AS col
UNION ALL SELECT 'ub_state_budget' AS tbl,'reserve_total' AS col
UNION ALL SELECT 'ub_state_ledger' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_state_ledger' AS tbl,'category' AS col
UNION ALL SELECT 'ub_state_ledger' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_state_ledger' AS tbl,'reference' AS col
UNION ALL SELECT 'ub_state_ledger' AS tbl,'reserve_amount' AS col
UNION ALL SELECT 'ub_state_ledger' AS tbl,'resource_name' AS col
UNION ALL SELECT 'ub_vehicle_history' AS tbl,'action' AS col
UNION ALL SELECT 'ub_vehicle_history' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_vehicle_history' AS tbl,'id' AS col
UNION ALL SELECT 'ub_vehicle_history' AS tbl,'new_owner' AS col
UNION ALL SELECT 'ub_vehicle_history' AS tbl,'old_owner' AS col
UNION ALL SELECT 'ub_vehicle_history' AS tbl,'plate' AS col
UNION ALL SELECT 'ub_vehicle_history' AS tbl,'vin' AS col
UNION ALL SELECT 'ub_vehicle_impounds' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_vehicle_impounds' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_vehicle_impounds' AS tbl,'fee' AS col
UNION ALL SELECT 'ub_vehicle_impounds' AS tbl,'id' AS col
UNION ALL SELECT 'ub_vehicle_impounds' AS tbl,'officer' AS col
UNION ALL SELECT 'ub_vehicle_impounds' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_vehicle_impounds' AS tbl,'released_at' AS col
UNION ALL SELECT 'ub_vehicle_impounds' AS tbl,'status' AS col
UNION ALL SELECT 'ub_vehicle_impounds' AS tbl,'vin' AS col
UNION ALL SELECT 'ub_vehicle_policies' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_vehicle_policies' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_vehicle_policies' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_vehicle_policies' AS tbl,'expires_at' AS col
UNION ALL SELECT 'ub_vehicle_policies' AS tbl,'id' AS col
UNION ALL SELECT 'ub_vehicle_policies' AS tbl,'status' AS col
UNION ALL SELECT 'ub_vehicle_policies' AS tbl,'vin' AS col
UNION ALL SELECT 'ub_vehicle_sales' AS tbl,'buyer' AS col
UNION ALL SELECT 'ub_vehicle_sales' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_vehicle_sales' AS tbl,'id' AS col
UNION ALL SELECT 'ub_vehicle_sales' AS tbl,'kind' AS col
UNION ALL SELECT 'ub_vehicle_sales' AS tbl,'plate' AS col
UNION ALL SELECT 'ub_vehicle_sales' AS tbl,'price' AS col
UNION ALL SELECT 'ub_vehicle_sales' AS tbl,'seller' AS col
UNION ALL SELECT 'ub_vehicle_sales' AS tbl,'status' AS col
UNION ALL SELECT 'ub_vehicle_sales' AS tbl,'tax' AS col
UNION ALL SELECT 'ub_vehicle_service' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_vehicle_service' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_vehicle_service' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_vehicle_service' AS tbl,'id' AS col
UNION ALL SELECT 'ub_vehicle_service' AS tbl,'mechanic' AS col
UNION ALL SELECT 'ub_vehicle_service' AS tbl,'mechanic_share' AS col
UNION ALL SELECT 'ub_vehicle_service' AS tbl,'repair_health' AS col
UNION ALL SELECT 'ub_vehicle_service' AS tbl,'service_km' AS col
UNION ALL SELECT 'ub_vehicle_service' AS tbl,'status' AS col
UNION ALL SELECT 'ub_vehicle_service' AS tbl,'vin' AS col
UNION ALL SELECT 'ub_vehicle_tuning_operations' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_vehicle_tuning_operations' AS tbl,'citizenid' AS col
UNION ALL SELECT 'ub_vehicle_tuning_operations' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_vehicle_tuning_operations' AS tbl,'id' AS col
UNION ALL SELECT 'ub_vehicle_tuning_operations' AS tbl,'mechanic' AS col
UNION ALL SELECT 'ub_vehicle_tuning_operations' AS tbl,'mechanic_share' AS col
UNION ALL SELECT 'ub_vehicle_tuning_operations' AS tbl,'new_tuning' AS col
UNION ALL SELECT 'ub_vehicle_tuning_operations' AS tbl,'old_revision' AS col
UNION ALL SELECT 'ub_vehicle_tuning_operations' AS tbl,'shop' AS col
UNION ALL SELECT 'ub_vehicle_tuning_operations' AS tbl,'status' AS col
UNION ALL SELECT 'ub_vehicle_tuning_operations' AS tbl,'vin' AS col
UNION ALL SELECT 'ub_wholesale_depots' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_wholesale_depots' AS tbl,'enabled' AS col
UNION ALL SELECT 'ub_wholesale_depots' AS tbl,'id' AS col
UNION ALL SELECT 'ub_wholesale_depots' AS tbl,'label' AS col
UNION ALL SELECT 'ub_wholesale_depots' AS tbl,'x' AS col
UNION ALL SELECT 'ub_wholesale_depots' AS tbl,'y' AS col
UNION ALL SELECT 'ub_wholesale_depots' AS tbl,'z' AS col
UNION ALL SELECT 'ub_wallet_moves' AS tbl,'id' AS col
UNION ALL SELECT 'ub_wallet_moves' AS tbl,'sender' AS col
UNION ALL SELECT 'ub_wallet_moves' AS tbl,'recipient' AS col
UNION ALL SELECT 'ub_wallet_moves' AS tbl,'from_account' AS col
UNION ALL SELECT 'ub_wallet_moves' AS tbl,'to_account' AS col
UNION ALL SELECT 'ub_wallet_moves' AS tbl,'amount' AS col
UNION ALL SELECT 'ub_wallet_moves' AS tbl,'fee' AS col
UNION ALL SELECT 'ub_wallet_moves' AS tbl,'sender_before' AS col
UNION ALL SELECT 'ub_wallet_moves' AS tbl,'recipient_before' AS col
UNION ALL SELECT 'ub_wallet_moves' AS tbl,'status' AS col
UNION ALL SELECT 'ub_wallet_moves' AS tbl,'review_stage' AS col
UNION ALL SELECT 'ub_wallet_moves' AS tbl,'caller' AS col
UNION ALL SELECT 'ub_wallet_moves' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_wallet_moves' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_k4_settings' AS tbl,'config_key' AS col
UNION ALL SELECT 'ub_k4_settings' AS tbl,'default_value' AS col
UNION ALL SELECT 'ub_k4_settings' AS tbl,'min_value' AS col
UNION ALL SELECT 'ub_k4_settings' AS tbl,'max_value' AS col
UNION ALL SELECT 'ub_k4_settings' AS tbl,'active_value' AS col
UNION ALL SELECT 'ub_k4_settings' AS tbl,'desired_value' AS col
UNION ALL SELECT 'ub_k4_settings' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_k4_settings' AS tbl,'active_revision' AS col
UNION ALL SELECT 'ub_k4_history' AS tbl,'id' AS col
UNION ALL SELECT 'ub_k4_history' AS tbl,'config_key' AS col
UNION ALL SELECT 'ub_k4_history' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_k4_history' AS tbl,'old_value' AS col
UNION ALL SELECT 'ub_k4_history' AS tbl,'new_value' AS col
UNION ALL SELECT 'ub_k4_history' AS tbl,'actor' AS col
UNION ALL SELECT 'ub_k4_history' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_k4_history' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_k4_asset_price_history' AS tbl,'id' AS col
UNION ALL SELECT 'ub_k4_asset_price_history' AS tbl,'asset_kind' AS col
UNION ALL SELECT 'ub_k4_asset_price_history' AS tbl,'asset_id' AS col
UNION ALL SELECT 'ub_k4_asset_price_history' AS tbl,'old_price' AS col
UNION ALL SELECT 'ub_k4_asset_price_history' AS tbl,'new_price' AS col
UNION ALL SELECT 'ub_k4_asset_price_history' AS tbl,'actor' AS col
UNION ALL SELECT 'ub_k4_asset_price_history' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_k4_asset_price_history' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_job_map_control' AS tbl,'id' AS col
UNION ALL SELECT 'ub_job_map_history' AS tbl,'actor' AS col
UNION ALL SELECT 'ub_job_map_history' AS tbl,'created_at' AS col
UNION ALL SELECT 'ub_job_map_history' AS tbl,'id' AS col
UNION ALL SELECT 'ub_job_map_history' AS tbl,'job' AS col
UNION ALL SELECT 'ub_job_map_history' AS tbl,'mode' AS col
UNION ALL SELECT 'ub_job_map_history' AS tbl,'point_kind' AS col
UNION ALL SELECT 'ub_job_map_history' AS tbl,'reason' AS col
UNION ALL SELECT 'ub_job_map_history' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_job_map_history' AS tbl,'slot_no' AS col
UNION ALL SELECT 'ub_job_map_history' AS tbl,'w' AS col
UNION ALL SELECT 'ub_job_map_history' AS tbl,'x' AS col
UNION ALL SELECT 'ub_job_map_history' AS tbl,'y' AS col
UNION ALL SELECT 'ub_job_map_history' AS tbl,'z' AS col
UNION ALL SELECT 'ub_job_map_points' AS tbl,'job' AS col
UNION ALL SELECT 'ub_job_map_points' AS tbl,'mode' AS col
UNION ALL SELECT 'ub_job_map_points' AS tbl,'point_kind' AS col
UNION ALL SELECT 'ub_job_map_points' AS tbl,'revision' AS col
UNION ALL SELECT 'ub_job_map_points' AS tbl,'slot_no' AS col
UNION ALL SELECT 'ub_job_map_points' AS tbl,'updated_at' AS col
UNION ALL SELECT 'ub_job_map_points' AS tbl,'updated_by' AS col
UNION ALL SELECT 'ub_job_map_points' AS tbl,'w' AS col
UNION ALL SELECT 'ub_job_map_points' AS tbl,'x' AS col
UNION ALL SELECT 'ub_job_map_points' AS tbl,'y' AS col
UNION ALL SELECT 'ub_job_map_points' AS tbl,'z' AS col
) e LEFT JOIN information_schema.COLUMNS c ON c.TABLE_SCHEMA=DATABASE() AND c.TABLE_NAME=e.tbl AND c.COLUMN_NAME=e.col WHERE c.COLUMN_NAME IS NULL;
SELECT UPPER(REPLACE(plate,' ','')) AS duplicate_plate,COUNT(*) AS n FROM player_vehicles GROUP BY UPPER(REPLACE(plate,' ','')) HAVING COUNT(*)>1;
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_state_post'; -- expects one row
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME IN ('ub_vehicle_vin','ub_vehicle_created','ub_vehicle_changed','ub_vehicle_deleted','ub_vehicle_revision','ub_policy_transfer','ub_policy_removed','ub_business_revision_update','ub_business_owner_changed','ub_business_revision_insert','ub_business_owner_created','ub_business_owned_delete','ub_business_clear_before_transfer','ub_business_stock_before_transfer','ub_business_retail_before_transfer','ub_job_company_capture','ub_job_company_before_transfer'); -- expects seventeen rows

-- Unresolved service operations are for administrator reconciliation, not automatic retries.
SELECT id,vin,citizenid,mechanic,amount,mechanic_share,status,created_at FROM ub_vehicle_service WHERE status NOT IN ('complete','cancelled');

-- Garages & impound diagnostics: empty invalid state/ambiguous payment results expected.
SELECT v.id,v.plate,v.state,v.stored_garage_id,v.ub_impound_id FROM player_vehicles v
 LEFT JOIN ub_garages g ON g.id=v.stored_garage_id LEFT JOIN ub_vehicle_impounds i ON i.id=v.ub_impound_id
 WHERE (v.stored_garage_id IS NOT NULL AND (g.id IS NULL OR v.state<>1 OR v.ub_impound_id IS NOT NULL))
 OR (v.ub_impound_id IS NOT NULL AND (i.id IS NULL OR i.status<>'held' OR i.vin<>v.ub_vin OR i.citizenid<>v.citizenid OR v.state<>2));
SELECT id,kind,citizenid,garage_id,vin,amount,status,created_at FROM ub_garage_payments WHERE status NOT IN ('complete','cancelled');
SELECT id,vin,officer,status,created_at FROM ub_vehicle_impounds WHERE status='pending';
-- Existing private garage spawn markers may need manual configuration.
SELECT id,label FROM ub_garages WHERE ub_spawn_x IS NULL OR ub_spawn_y IS NULL OR ub_spawn_z IS NULL;

-- E7.1 read-only review queues; do not clear pending journal without reconciliation.
SELECT id,asset_kind,asset_id,operation,buyer,seller,amount,tax,status FROM ub_asset_operations WHERE status NOT IN ('complete','cancelled');
SELECT id,lease_id,hour_id,tenant,amount,status FROM ub_asset_rent_payments WHERE status NOT IN ('complete','cancelled');
SELECT asset_kind,asset_id,COUNT(*) AS active_leases FROM ub_asset_leases WHERE status='active' GROUP BY asset_kind,asset_id HAVING COUNT(*)>1;

-- Tuning read-only review. Do not retry or remove ambiguous payment journals.
SELECT id,vin,citizenid,mechanic,amount,mechanic_share,status,created_at
 FROM ub_vehicle_tuning_operations WHERE status NOT IN ('complete','cancelled');
SELECT id,plate,ub_tuning_revision FROM player_vehicles
 WHERE (ub_tuning_revision>0 AND (ub_tuning_json IS NULL OR JSON_VALID(ub_tuning_json)=0))
 OR (ub_tuning_json IS NOT NULL AND JSON_VALID(ub_tuning_json)=0);

-- E9 additional review: run after stopping active transactions.
SELECT citizenid,hour_id,stage,job_key,base_pay,task_pay,created_at,updated_at FROM ub_payday_runs WHERE status='pending';
SELECT id,citizenid,action,amount,status,created_at FROM ub_finance_operations WHERE status='pending';
SELECT id,sender,recipient,amount,fee,status,created_at FROM ub_bank_transfers WHERE status IN ('debiting','crediting');
-- 'pending' B3 transfer normally waits for recipient login; do not manually credit it.
SELECT id,kind,buyer,seller,plate,price,tax,status FROM ub_vehicle_sales WHERE status NOT IN ('complete','cancelled');
SELECT id,vin,citizenid,operation,amount,status FROM ub_registration_payments WHERE status NOT IN ('complete','cancelled');
SELECT id,vin,citizenid,amount,status FROM ub_vehicle_policies WHERE status IN ('pending','debited','review');
SELECT id,vin,citizenid,cost,coverage,status FROM ub_insurance_claims WHERE status NOT IN ('complete','cancelled');
SELECT id,vin,citizenid,amount,status FROM ub_fuel_purchases WHERE status NOT IN ('complete','cancelled');
SELECT id,citizenid,station,action,amount,status FROM ub_fuel_operations WHERE status NOT IN ('complete','cancelled');
SELECT id,citizenid,kind,amount,status FROM ub_documents WHERE status IN ('pending','paid','review');
SELECT id,citizenid,category,amount,status FROM ub_school_practical_attempts WHERE status IN ('pending','paid','review');
SELECT citizenid,category,status,quoted_price FROM ub_school_applications WHERE status IN ('payment_review','review');
-- Invariants / inspection only. Unexpected rows require manual review.
SELECT citizenid,job,earnings,paydays FROM ub_job_work WHERE earnings<0 OR paydays<0;
SELECT citizenid,legal,illegal,observed FROM ub_cash_origin WHERE legal<0 OR illegal<0 OR legal+illegal>observed;
SELECT id,plate,ub_vin FROM player_vehicles WHERE ub_vin IS NULL OR ub_vin='';
SELECT station,fuel,stock,capacity FROM ub_fuel_stock WHERE stock>capacity;
SELECT * FROM ub_state_budget WHERE id=1; -- expects one row, not necessarily $500000 on existing DB.
SELECT TABLE_NAME,ENGINE FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND (LEFT(TABLE_NAME,3)='ub_' OR TABLE_NAME IN ('players','player_vehicles')) AND ENGINE<>'InnoDB';

-- F1 business slot / history / journal review (read-only).
SELECT owner,COUNT(*) AS companies FROM ub_properties WHERE slot_cmd='bizz' AND owner IS NOT NULL AND owner<>'' GROUP BY owner HAVING COUNT(*)>3;
SELECT id,owner,ub_business_slot FROM ub_properties WHERE (slot_cmd='bizz' AND owner IS NOT NULL AND owner<>'' AND (ub_business_slot IS NULL OR ub_business_slot NOT BETWEEN 1 AND 3)) OR ((slot_cmd<>'bizz' OR owner IS NULL OR owner='') AND ub_business_slot IS NOT NULL);
SELECT owner,ub_business_slot,COUNT(*) AS n FROM ub_properties WHERE ub_business_slot IS NOT NULL GROUP BY owner,ub_business_slot HAVING COUNT(*)>1;
SELECT INDEX_NAME,COLUMN_NAME,SEQ_IN_INDEX,NON_UNIQUE FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_properties' AND INDEX_NAME='ub_business_owner_slot'; -- 2 rows, owner then ub_business_slot, both NON_UNIQUE=0
SELECT CONSTRAINT_NAME FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_properties' AND CONSTRAINT_NAME='ub_business_slot_rule'; -- one row
SELECT p.id,p.owner,p.ub_business_revision FROM ub_properties p LEFT JOIN ub_business_history h ON h.property_id=p.id AND h.revision=p.ub_business_revision WHERE p.slot_cmd='bizz' AND p.ub_business_revision>0 AND (h.id IS NULL OR NOT(p.owner<=>h.new_owner));
SELECT j.id,j.asset_id,j.buyer,j.seller,j.amount,j.tax,j.ub_business_slot,j.ub_business_revision,j.status FROM ub_asset_operations j JOIN ub_properties p ON p.id=j.asset_id WHERE j.asset_kind='property' AND p.slot_cmd='bizz' AND j.status NOT IN ('complete','cancelled');

-- F2 business operating state, finance and price schema.
SELECT id,owner,slot_cmd,locked,ub_business_open,ub_business_balance FROM ub_properties
 WHERE ub_business_open NOT IN (0,1) OR ub_business_balance>1000000
 OR (ub_business_open=1 AND locked<>0)
 OR ((slot_cmd<>'bizz' OR owner IS NULL OR owner='') AND (ub_business_open<>0 OR ub_business_balance<>0));
SELECT CONSTRAINT_NAME FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_properties' AND CONSTRAINT_NAME='ub_business_state_rule'; -- one row
SELECT TABLE_NAME,INDEX_NAME,COLUMN_NAME,SEQ_IN_INDEX FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN ('ub_business_prices','ub_business_finance') AND INDEX_NAME='PRIMARY';
SELECT id,property_id,citizenid,ownership_revision,kind,amount,balance_before,balance_after,status,created_at FROM ub_business_finance WHERE status NOT IN ('complete','cancelled');
SELECT j.id,j.property_id,j.citizenid,j.ownership_revision,j.status FROM ub_business_finance j LEFT JOIN ub_properties p ON p.id=j.property_id WHERE j.status NOT IN ('complete','cancelled') AND (p.id IS NULL OR NOT(p.owner<=>j.citizenid) OR p.ub_business_revision<>j.ownership_revision);
SELECT id,kind,amount,balance_before,balance_after FROM ub_business_finance WHERE kind IN ('capital_in','capital_out') AND (amount=0 OR (kind='capital_in' AND balance_before+amount<>balance_after) OR (kind='capital_out' AND balance_after+amount<>balance_before));

-- F3 supply integrity (read only).
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN ('ub_supply_create','ub_supply_transition','ub_supply_writeoff'); -- 3
SELECT TABLE_NAME,CONSTRAINT_NAME FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND CONSTRAINT_NAME IN ('ub_stock_quantity_rule','ub_order_active_rule'); -- 2
SELECT TABLE_NAME,INDEX_NAME,COLUMN_NAME,SEQ_IN_INDEX FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN ('ub_business_stock','ub_business_orders','ub_business_stock_moves') AND NON_UNIQUE=0;
SELECT s.property_id,s.ownership_revision,s.sku,s.quantity FROM ub_business_stock s LEFT JOIN ub_properties p ON p.id=s.property_id WHERE s.quantity>0 AND (p.id IS NULL OR p.owner IS NULL OR p.slot_cmd<>'bizz' OR p.ub_business_revision<>s.ownership_revision);
SELECT o.id,o.property_id,o.status,o.citizenid,o.ownership_revision FROM ub_business_orders o LEFT JOIN ub_properties p ON p.id=o.property_id WHERE o.active_slot=1 AND (p.id IS NULL OR NOT(p.owner<=>o.citizenid) OR p.ub_business_revision<>o.ownership_revision);
SELECT o.id,o.status,o.finance_id,o.refund_finance_id FROM ub_business_orders o LEFT JOIN ub_business_finance f ON f.id=o.finance_id LEFT JOIN ub_business_finance r ON r.id=o.refund_finance_id WHERE f.id IS NULL OR f.status<>'complete' OR f.kind<>'expense' OR f.amount<>o.cost OR f.property_id<>o.property_id OR f.ownership_revision<>o.ownership_revision OR (o.status='cancelled' AND (r.id IS NULL OR r.status<>'complete' OR r.kind<>'expense_refund' OR r.amount<>o.cost)) OR (o.status<>'cancelled' AND o.refund_finance_id IS NOT NULL);
SELECT o.id,o.status,m.id AS movement FROM ub_business_orders o LEFT JOIN ub_business_stock_moves m ON m.order_id=o.id WHERE (o.status='delivered' AND (m.id IS NULL OR m.delta<>o.quantity)) OR (o.status<>'delivered' AND m.id IS NOT NULL);
SELECT id,sku,delta,quantity_before,quantity_after FROM ub_business_stock_moves WHERE CAST(quantity_before AS SIGNED)+delta<>CAST(quantity_after AS SIGNED);
-- Active orders are normal gameplay, not ambiguous payment journals. They survive reconnect/restart.
SELECT id,property_id,sku,quantity,cost,status,depot_label,created_at FROM ub_business_orders WHERE active_slot=1 ORDER BY id;

-- F4 retail: read-only reconciliation. Do not retry debiting/granting rows.
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN ('ub_retail_reserve','ub_retail_cancel','ub_retail_finalize'); -- 3
SELECT CONSTRAINT_NAME FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_retail' AND CONSTRAINT_NAME='ub_retail_state_rule'; -- 1
SELECT TABLE_NAME,INDEX_NAME,COLUMN_NAME,SEQ_IN_INDEX FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN ('ub_business_retail','ub_business_stock_moves') AND NON_UNIQUE=0;
SELECT id,request_key,property_id,ownership_revision,seller,buyer,item_name,quantity,subtotal,tax,total,status,stock_before,stock_after,created_at FROM ub_business_retail WHERE active_slot=1;
SELECT r.id,r.status,m.id AS reserved_move FROM ub_business_retail r LEFT JOIN ub_business_stock_moves m ON m.retail_id=r.id AND m.kind='retail_reserve' WHERE m.id IS NULL OR m.delta<>-CAST(r.quantity AS SIGNED) OR m.quantity_after<>r.stock_after OR m.quantity_before<>r.stock_before;
SELECT r.id,r.status,m.id AS released_move FROM ub_business_retail r LEFT JOIN ub_business_stock_moves m ON m.retail_id=r.id AND m.kind='retail_release' WHERE (r.status='cancelled' AND (m.id IS NULL OR m.delta<>r.quantity)) OR (r.status<>'cancelled' AND m.id IS NOT NULL);
SELECT r.id,r.seller,r.buyer,r.status,r.finance_id FROM ub_business_retail r LEFT JOIN ub_business_finance f ON f.id=r.finance_id WHERE (r.status='complete' AND (f.id IS NULL OR f.kind<>'revenue' OR f.status<>'complete' OR f.amount<>r.subtotal OR f.citizenid<>r.seller OR f.property_id<>r.property_id OR f.ownership_revision<>r.ownership_revision)) OR (r.status<>'complete' AND r.finance_id IS NOT NULL);
SELECT r.id,r.status,r.tax,l.amount AS posted_tax FROM ub_business_retail r LEFT JOIN ub_state_ledger l ON l.reference=CONCAT('ub_vehicles:retail_',r.id) WHERE (r.status='complete' AND r.tax>0 AND (l.reference IS NULL OR l.amount<>r.tax OR l.category<>'business_tax')) OR ((r.status<>'complete' OR r.tax=0) AND l.reference IS NOT NULL);
SELECT r.id,r.status,r.property_id,r.ownership_revision FROM ub_business_retail r LEFT JOIN ub_properties p ON p.id=r.property_id WHERE r.active_slot=1 AND (p.id IS NULL OR NOT(p.owner<=>r.seller) OR p.ub_business_revision<>r.ownership_revision);

-- F5 NPC atomic receipt verification (read-only). All mismatch queries should be empty.
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_npc_sale'; -- 1
SELECT CONSTRAINT_NAME FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_business_npc_sales' AND CONSTRAINT_NAME='ub_npc_sale_rule'; -- 1
SELECT TABLE_NAME,INDEX_NAME,COLUMN_NAME,SEQ_IN_INDEX FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN('ub_business_npc_sales','ub_business_stock_moves') AND NON_UNIQUE=0;
SELECT property_id,slot_id,COUNT(*) AS n FROM ub_business_npc_sales GROUP BY property_id,slot_id HAVING COUNT(*)>1;
SELECT id,property_id,slot_id,owner_online FROM ub_business_npc_sales WHERE owner_online NOT IN(0,1) OR (owner_online=0 AND MOD(slot_id,5)<>MOD(property_id,5));
SELECT n.id,n.finance_id FROM ub_business_npc_sales n LEFT JOIN ub_business_finance f ON f.id=n.finance_id WHERE f.id IS NULL OR f.kind<>'revenue' OR f.status<>'complete' OR f.amount<>n.subtotal OR f.citizenid<>n.seller OR f.property_id<>n.property_id OR f.ownership_revision<>n.ownership_revision OR f.balance_after<>f.balance_before+f.amount;
SELECT n.id,m.id AS move_id FROM ub_business_npc_sales n LEFT JOIN ub_business_stock_moves m ON m.npc_id=n.id WHERE m.id IS NULL OR m.kind<>'npc_sale' OR m.delta<>-CAST(n.quantity AS SIGNED) OR m.quantity_before<>n.stock_before OR m.quantity_after<>n.stock_after OR m.property_id<>n.property_id OR m.ownership_revision<>n.ownership_revision OR m.sku<>n.sku OR m.citizenid<>n.seller;
SELECT n.id,n.tax,l.amount AS posted_tax FROM ub_business_npc_sales n LEFT JOIN ub_state_ledger l ON l.reference=CONCAT('ub_vehicles:npc_',n.id) WHERE (n.tax>0 AND (l.reference IS NULL OR l.amount<>n.tax OR l.category<>'business_tax')) OR (n.tax=0 AND l.reference IS NOT NULL);
SELECT n.id,n.sku,n.subtotal FROM ub_business_npc_sales n WHERE n.subtotal<>CEIL(CAST(n.unit_cents AS DECIMAL(20,0))*n.quantity/100) OR n.tax<>FLOOR(n.subtotal*0.05+0.5);
SELECT property_id,FLOOR(slot_id/5) AS hour_id,COUNT(*) AS npc_sales,SUM(subtotal) AS revenue,SUM(CASE WHEN owner_online=0 THEN subtotal ELSE 0 END) AS offline_revenue FROM ub_business_npc_sales GROUP BY property_id,FLOOR(slot_id/5) ORDER BY hour_id DESC,property_id LIMIT 100;

-- F6: read-only settings and commission integrity.
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN('ub_job_company_map','ub_job_company_configure','ub_job_company_settle');
SELECT COUNT(*) AS settings_count FROM ub_job_company_settings; -- 22
SELECT s.job,s.property_id,s.min_level,s.price,p.id FROM ub_job_company_settings s LEFT JOIN ub_properties p ON p.id=s.property_id WHERE s.property_id IS NOT NULL AND (p.id IS NULL OR p.slot_cmd<>'bizz' OR p.sub_type<>CONCAT('work_',s.job) OR p.price<>s.price OR p.min_level<>s.min_level);
SELECT p.id,p.sub_type FROM ub_properties p LEFT JOIN ub_job_company_settings s ON s.property_id=p.id WHERE p.slot_cmd='bizz' AND LEFT(p.sub_type,5)='work_' AND s.job IS NULL;
SELECT id,property_id,ownership_revision,owner,worker,amount,share_percent,hourly_cap,created_at FROM ub_job_company_work WHERE status='pending' ORDER BY id;
SELECT w.id,w.property_id,w.owner FROM ub_job_company_work w LEFT JOIN ub_properties p ON p.id=w.property_id WHERE w.status='pending' AND (p.id IS NULL OR NOT(p.owner<=>w.owner) OR p.ub_business_revision<>w.ownership_revision);
SELECT w.id,w.credited,w.tax FROM ub_job_company_work w LEFT JOIN ub_business_finance f ON f.id=w.finance_id LEFT JOIN ub_state_ledger l ON l.reference=CONCAT('ub_vehicles:job_company_',w.id) WHERE w.status='complete' AND ((w.credited>0 AND (f.id IS NULL OR f.amount<>w.credited OR f.citizenid<>w.owner OR f.property_id<>w.property_id OR f.ownership_revision<>w.ownership_revision OR f.kind<>'revenue' OR f.status<>'complete')) OR (w.credited=0 AND f.id IS NOT NULL) OR (w.tax>0 AND (l.reference IS NULL OR l.amount<>w.tax OR l.category<>'business_tax')) OR (w.tax=0 AND l.reference IS NOT NULL));

-- F7 structures and reconciliation. First two additional missing-object queries must return zero rows.
SELECT expected.name AS missing_table FROM (SELECT 'ub_freight_nodes' AS name UNION ALL SELECT 'ub_freight_orders' AS name UNION ALL SELECT 'ub_freight_routes' AS name UNION ALL SELECT 'ub_freight_stock_audit' AS name) expected LEFT JOIN information_schema.TABLES t ON t.TABLE_SCHEMA=DATABASE() AND t.TABLE_NAME=expected.name WHERE t.TABLE_NAME IS NULL;
SELECT expected.tbl,expected.col AS missing_column FROM (SELECT 'ub_freight_nodes' AS tbl,'capacity' AS col UNION ALL SELECT 'ub_freight_nodes' AS tbl,'cargo' AS col UNION ALL SELECT 'ub_freight_nodes' AS tbl,'node_key' AS col UNION ALL SELECT 'ub_freight_nodes' AS tbl,'reserved' AS col UNION ALL SELECT 'ub_freight_nodes' AS tbl,'stock' AS col UNION ALL SELECT 'ub_freight_orders' AS tbl,'active_slot' AS col UNION ALL SELECT 'ub_freight_orders' AS tbl,'cargo' AS col UNION ALL SELECT 'ub_freight_orders' AS tbl,'created_at' AS col UNION ALL SELECT 'ub_freight_orders' AS tbl,'destination' AS col UNION ALL SELECT 'ub_freight_orders' AS tbl,'finished_at' AS col UNION ALL SELECT 'ub_freight_orders' AS tbl,'fuel_station' AS col UNION ALL SELECT 'ub_freight_orders' AS tbl,'id' AS col UNION ALL SELECT 'ub_freight_orders' AS tbl,'origin' AS col UNION ALL SELECT 'ub_freight_orders' AS tbl,'paid' AS col UNION ALL SELECT 'ub_freight_orders' AS tbl,'payout' AS col UNION ALL SELECT 'ub_freight_orders' AS tbl,'quantity' AS col UNION ALL SELECT 'ub_freight_orders' AS tbl,'request_key' AS col UNION ALL SELECT 'ub_freight_orders' AS tbl,'route_key' AS col UNION ALL SELECT 'ub_freight_orders' AS tbl,'status' AS col UNION ALL SELECT 'ub_freight_orders' AS tbl,'worker' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'cargo' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'destination' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'dx' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'dy' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'dz' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'enabled' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'fuel_station' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'label' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'model' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'origin' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'payout' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'ph' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'px' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'py' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'pz' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'quantity' AS col UNION ALL SELECT 'ub_freight_routes' AS tbl,'route_key' AS col UNION ALL SELECT 'ub_freight_stock_audit' AS tbl,'actor' AS col UNION ALL SELECT 'ub_freight_stock_audit' AS tbl,'cargo' AS col UNION ALL SELECT 'ub_freight_stock_audit' AS tbl,'created_at' AS col UNION ALL SELECT 'ub_freight_stock_audit' AS tbl,'delta' AS col UNION ALL SELECT 'ub_freight_stock_audit' AS tbl,'id' AS col UNION ALL SELECT 'ub_freight_stock_audit' AS tbl,'node_key' AS col UNION ALL SELECT 'ub_job_work','freight_units') expected LEFT JOIN information_schema.COLUMNS c ON c.TABLE_SCHEMA=DATABASE() AND c.TABLE_NAME=expected.tbl AND c.COLUMN_NAME=expected.col WHERE c.COLUMN_NAME IS NULL;
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME='ub_freight_production'; -- 1
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN ('ub_freight_reserve','ub_freight_cancel','ub_freight_complete','ub_freight_adjust'); -- 4
SELECT * FROM ub_freight_nodes WHERE stock+reserved>capacity;
SELECT n.node_key,n.cargo,n.reserved,
 COALESCE((SELECT SUM(o.quantity) FROM ub_freight_orders o WHERE o.origin=n.node_key AND o.cargo=n.cargo AND o.status='reserved' AND o.contract_type='stock'),0)
 +COALESCE((SELECT SUM(b.raw_qty) FROM ub_business_orders b WHERE b.raw_node=n.node_key AND b.raw_cargo=n.cargo AND b.status='ordered' AND b.supply_source='domestic'),0) AS expected
 FROM ub_freight_nodes n HAVING n.reserved<>expected;

-- F7.1: must return two columns, 15 seeded NPC routes, no invalid NPC orders.
SELECT TABLE_NAME,COLUMN_NAME FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN ('ub_freight_orders','ub_freight_routes') AND COLUMN_NAME='contract_type';
SELECT COUNT(*) AS npc_route_count FROM ub_freight_routes WHERE contract_type='npc';
SELECT * FROM ub_freight_orders WHERE contract_type='npc' AND (origin<>'npc_sender' OR destination<>'npc_customer' OR quantity<>1 OR fuel_station IS NOT NULL);
SELECT route_key,label,enabled FROM ub_freight_routes WHERE contract_type='npc' ORDER BY route_key;
SELECT CONSTRAINT_NAME FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND CONSTRAINT_NAME IN ('ub_freight_route_npc_rule','ub_freight_order_npc_rule') AND CONSTRAINT_TYPE='CHECK'; -- 2
SELECT INDEX_NAME,COLUMN_NAME,SEQ_IN_INDEX FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_freight_orders' AND INDEX_NAME='ub_freight_npc_history' ORDER BY SEQ_IN_INDEX; -- 4 columns

-- F8 structural checks and local orders.
SELECT TABLE_NAME,COLUMN_NAME FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND ((TABLE_NAME='ub_business_orders' AND COLUMN_NAME IN ('supply_source','raw_node','raw_cargo','raw_qty')) OR TABLE_NAME='ub_domestic_recipes'); -- 9
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME='ub_domestic_release'; -- 1
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_supply_create_local'; -- 1
SELECT CONSTRAINT_NAME FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND CONSTRAINT_NAME IN ('ub_domestic_recipe_rule','ub_supply_source_rule') AND CONSTRAINT_TYPE='CHECK'; -- 2
SELECT r.sku FROM ub_domestic_recipes r LEFT JOIN ub_freight_nodes n ON n.node_key=r.node_key AND n.cargo=r.cargo WHERE n.node_key IS NULL; -- 0

-- G1: zero missing columns, seven routines, no invalid members.
SELECT e.tbl,e.col AS missing_column FROM (SELECT 'ub_org_audit' AS tbl,'action' AS col UNION ALL SELECT 'ub_org_audit','actor' UNION ALL SELECT 'ub_org_audit','created_at' UNION ALL SELECT 'ub_org_audit','detail' UNION ALL SELECT 'ub_org_audit','id' UNION ALL SELECT 'ub_org_audit','org_id' UNION ALL SELECT 'ub_org_equipment_config','item_name' UNION ALL SELECT 'ub_org_equipment_config','min_rank' UNION ALL SELECT 'ub_org_equipment_config','org_id' UNION ALL SELECT 'ub_org_equipment_config','quantity' UNION ALL SELECT 'ub_org_members','citizenid' UNION ALL SELECT 'ub_org_members','joined_at' UNION ALL SELECT 'ub_org_members','leader_slot' UNION ALL SELECT 'ub_org_members','org_id' UNION ALL SELECT 'ub_org_members','rank_no' UNION ALL SELECT 'ub_org_ranks','label' UNION ALL SELECT 'ub_org_ranks','org_id' UNION ALL SELECT 'ub_org_ranks','permissions' UNION ALL SELECT 'ub_org_ranks','rank_no' UNION ALL SELECT 'ub_org_ranks','salary' UNION ALL SELECT 'ub_org_vehicles_config','min_rank' UNION ALL SELECT 'ub_org_vehicles_config','model' UNION ALL SELECT 'ub_org_vehicles_config','org_id' UNION ALL SELECT 'ub_org_vehicles_config','quantity' UNION ALL SELECT 'ub_org_vehicles_config','spawn_w' UNION ALL SELECT 'ub_org_vehicles_config','spawn_x' UNION ALL SELECT 'ub_org_vehicles_config','spawn_y' UNION ALL SELECT 'ub_org_vehicles_config','spawn_z' UNION ALL SELECT 'ub_organizations','balance' UNION ALL SELECT 'ub_organizations','code' UNION ALL SELECT 'ub_organizations','created_at' UNION ALL SELECT 'ub_organizations','enabled' UNION ALL SELECT 'ub_organizations','hq_w' UNION ALL SELECT 'ub_organizations','hq_x' UNION ALL SELECT 'ub_organizations','hq_y' UNION ALL SELECT 'ub_organizations','hq_z' UNION ALL SELECT 'ub_organizations','id' UNION ALL SELECT 'ub_organizations','kind' UNION ALL SELECT 'ub_organizations','label' UNION ALL SELECT 'ub_organizations','member_limit' UNION ALL SELECT 'ub_organizations','min_level' UNION ALL SELECT 'ub_organizations','payroll_cap' UNION ALL SELECT 'ub_organizations','revision') e LEFT JOIN information_schema.COLUMNS c ON c.TABLE_SCHEMA=DATABASE() AND c.TABLE_NAME=e.tbl AND c.COLUMN_NAME=e.col WHERE c.COLUMN_NAME IS NULL;
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_TYPE='PROCEDURE' AND ROUTINE_NAME IN('ub_org_create','ub_org_configure','ub_org_hq','ub_org_rank','ub_org_member','ub_org_vehicle','ub_org_equipment'); -- 7
SELECT m.citizenid FROM ub_org_members m LEFT JOIN players p ON p.citizenid=m.citizenid WHERE p.citizenid IS NULL; -- 0

-- G2: member-authorized procedure required; one row.
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_TYPE='PROCEDURE' AND ROUTINE_NAME='ub_org_member_manage';

-- G3: zero missing columns, three procedures, one trigger, no illegal balance in legal orgs.
SELECT e.tbl,e.col AS missing_column FROM (SELECT 'ub_org_finance' AS tbl,'amount' AS col UNION ALL SELECT 'ub_org_finance','bucket' UNION ALL SELECT 'ub_org_finance','citizenid' UNION ALL SELECT 'ub_org_finance','completed_at' UNION ALL SELECT 'ub_org_finance','created_at' UNION ALL SELECT 'ub_org_finance','hour_id' UNION ALL SELECT 'ub_org_finance','id' UNION ALL SELECT 'ub_org_finance','kind' UNION ALL SELECT 'ub_org_finance','org_delta' UNION ALL SELECT 'ub_org_finance','org_id' UNION ALL SELECT 'ub_org_finance','request_key' UNION ALL SELECT 'ub_org_finance','reserve_amount' UNION ALL SELECT 'ub_org_finance','salary_hour' UNION ALL SELECT 'ub_org_finance','state_delta' UNION ALL SELECT 'ub_org_finance','status' UNION ALL SELECT 'ub_organizations','illegal_balance' UNION ALL SELECT 'ub_payday_runs','org_pay') e LEFT JOIN information_schema.COLUMNS c ON c.TABLE_SCHEMA=DATABASE() AND c.TABLE_NAME=e.tbl AND c.COLUMN_NAME=e.col WHERE c.COLUMN_NAME IS NULL;
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_TYPE='PROCEDURE' AND ROUTINE_NAME IN('ub_org_finance_prepare','ub_org_pay_prepare','ub_org_finance_finish'); -- 3
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME='ub_org_finance_type_guard'; -- 1
SELECT id,code,illegal_balance FROM ub_organizations WHERE kind IN('police','justice','government','legal') AND illegal_balance<>0; -- 0
SELECT org_id,citizenid,id,kind,bucket,amount,org_delta,state_delta,reserve_amount,status,created_at FROM ub_org_finance WHERE status IN('pending','review') ORDER BY id; -- review outstanding; never replay blindly

-- G3.1: 2 columns, 1 procedure, 1 trigger, 1 check, 0 invalid/missing owners.
SELECT COLUMN_NAME FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_organizations' AND COLUMN_NAME IN('authority_cid','authority_mode');
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_org_authority_set';
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME='ub_org_authority_type_guard';
SELECT CONSTRAINT_NAME FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_organizations' AND CONSTRAINT_NAME='ub_org_authority_rule';
SELECT o.id,o.code,o.authority_cid,o.authority_mode FROM ub_organizations o LEFT JOIN players p ON p.citizenid=o.authority_cid WHERE o.authority_cid IS NOT NULL AND p.citizenid IS NULL;

-- G4: asset registry, procedures, stock and loan consistency.
SELECT TABLE_NAME FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN('ub_org_asset_points','ub_org_vehicle_slots','ub_org_uniforms','ub_org_equipment_loans'); -- 4
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN('ub_org_asset_map','ub_org_slot_remove','ub_org_uniform_set','ub_org_loan_begin','ub_org_loan_step'); -- 5
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME IN('ub_org_gear_qty_guard','ub_org_gear_delete_guard','ub_org_vehicle_qty_guard'); -- 3
SELECT INDEX_NAME,COLUMN_NAME FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_org_equipment_loans' AND INDEX_NAME='ub_org_loan_active' ORDER BY SEQ_IN_INDEX; -- 3
SELECT l.org_id,l.item_name,COUNT(*) AS outstanding,e.quantity FROM ub_org_equipment_loans l LEFT JOIN ub_org_equipment_config e ON e.org_id=l.org_id AND e.item_name=l.item_name WHERE l.active_slot=1 GROUP BY l.org_id,l.item_name,e.quantity HAVING e.quantity IS NULL OR COUNT(*)>e.quantity; -- 0
SELECT * FROM ub_org_equipment_loans WHERE status IN('pending','returning','review'); -- manual review

-- G4.1: inspect the new schema and any over-cap rosters.
SHOW COLUMNS FROM ub_org_vehicles_config LIKE 'rank_mask';
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_org_vehicle_rank_set';
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME IN ('ub_org_rank_vehicle_guard','ub_org_rank_vehicle_cleanup');
SELECT o.id,o.label,o.member_limit,COUNT(m.citizenid) AS members FROM ub_organizations o LEFT JOIN ub_org_members m ON m.org_id=o.id GROUP BY o.id,o.label,o.member_limit HAVING members>o.member_limit;

-- G5 operations schema; inspect any orphan shifts on a stopped server.
SHOW CREATE TABLE ub_org_ops;
SHOW CREATE TABLE ub_org_duty_shifts;
SHOW CREATE TABLE ub_org_notices;
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN ('ub_org_ops_configure','ub_org_duty_begin','ub_org_notice_post');
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME='ub_org_ops_rank_cleanup';
SELECT COUNT(*) AS open_duty_shifts FROM ub_org_duty_shifts WHERE active_slot=1;

-- G6.1 police check ledger and MUP-specific ACL.
SHOW CREATE TABLE ub_police_checks;
SHOW COLUMNS FROM ub_org_ops WHERE Field IN ('identify_mask','documents_mask','search_mask');
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME='ub_org_police_acl_rank_cleanup';
SELECT COUNT(*) AS incomplete_police_checks FROM ub_police_checks WHERE status='pending';

-- G6.2 custody and evidence journals. Never replay external mutations.
SHOW CREATE TABLE ub_police_custody;
SHOW CREATE TABLE ub_police_evidence;
SHOW COLUMNS FROM ub_org_ops WHERE Field IN ('detain_mask','transport_mask','arrest_mask');
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME='ub_org_custody_acl_rank_cleanup';
SELECT id,org_id,arrest_state,active_slot FROM ub_police_custody WHERE active_slot=1 OR (arrest_state IN('pending','review') AND reviewed_at IS NULL);
SELECT id,custody_id,kind,item_name,quantity,status FROM ub_police_evidence WHERE status IN('pending','review') AND custody_id IN (SELECT id FROM ub_police_custody WHERE reviewed_at IS NULL);

-- G6.3 cases, jail, fines and state revenue.
SHOW CREATE TABLE ub_police_cases;
SHOW COLUMNS FROM ub_org_ops WHERE Field IN ('fine_mask','sentence_mask','record_mask');
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_police_fine_settle';
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME='ub_org_sentence_acl_rank_cleanup';
SELECT id,subject_cid,fine_state,points_state,jail_remaining,jail_active FROM ub_police_cases WHERE fine_state IN('debiting','debited','review') OR points_state IN('pending','review') OR jail_active=1;
SELECT id FROM ub_police_cases WHERE fine_state='paid' AND NOT EXISTS(SELECT 1 FROM ub_state_ledger WHERE reference=CONCAT('ub_police:fine:',ub_police_cases.id) AND amount=ub_police_cases.fine_amount AND category='fine');

-- G6.4 warrants and dispatch.
SHOW CREATE TABLE ub_police_warrants;
SHOW CREATE TABLE ub_police_dispatch;
SHOW CREATE TABLE ub_police_dispatch_history;
SHOW COLUMNS FROM ub_org_ops WHERE Field IN ('warrant_mask','dispatch_mask');
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME IN ('ub_org_dispatch_acl_rank_cleanup','ub_warrant_serve_arrest','ub_dispatch_history_update');
SELECT id,status,severity,expires_at FROM ub_police_warrants WHERE status='active';
SELECT id,status,expires_at FROM ub_police_dispatch WHERE status IN('open','assigned');

-- G6.5 traffic/tow integration
SHOW CREATE TABLE ub_police_vehicle_reports;
SHOW CREATE TABLE ub_police_traffic_log;
SHOW CREATE TABLE ub_police_tows;
SHOW COLUMNS FROM ub_org_ops WHERE Field IN ('traffic_mask','vehicle_search_mask','radar_mask','impound_mask');
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME IN ('ub_org_traffic_acl_rank_cleanup','ub_stolen_transfer','ub_stolen_remove','ub_stolen_impound');
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_police_tow_finish';
SELECT id,status,impound_id,reward FROM ub_police_tows WHERE active_slot=1;
SELECT c.id,c.radar_id,t.id AS confirmed_radar FROM ub_police_cases c LEFT JOIN ub_police_traffic_log t ON t.id=c.radar_id WHERE c.radar_id IS NOT NULL;
SELECT q.id,q.status,q.impound_id,i.status AS impound_status,v.state AS vehicle_state FROM ub_police_tows q LEFT JOIN ub_vehicle_impounds i ON i.id=q.impound_id LEFT JOIN player_vehicles v ON v.ub_vin=q.vin WHERE q.status IN('loaded','review');

-- G6.6 criminal investigations and evidence.
SHOW CREATE TABLE ub_police_investigations;
SHOW CREATE TABLE ub_police_investigation_events;
SHOW CREATE TABLE ub_police_investigation_notes;
SHOW CREATE TABLE ub_police_investigation_subjects;
SHOW CREATE TABLE ub_police_investigation_links;
SHOW CREATE TABLE ub_police_investigation_evidence;
SHOW COLUMNS FROM ub_org_ops WHERE Field IN ('investigate_mask','case_manage_mask','evidence_mask');
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME IN ('ub_org_investigation_acl_rank_cleanup','ub_investigation_created');
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_inv_write';
SELECT id,status,revision FROM ub_police_investigations i WHERE NOT EXISTS(SELECT 1 FROM ub_police_investigation_events e WHERE e.investigation_id=i.id AND e.revision=i.revision);
SELECT i.id AS investigation_id,v.evidence_id FROM ub_police_investigation_evidence v JOIN ub_police_investigations i ON i.id=v.investigation_id WHERE i.status='closed' AND v.status='secured';

-- G7 structure; first SELECT missing-column result is empty, following lists must contain specified objects.
SELECT e.tbl,e.col AS missing_column FROM (SELECT 'ub_crime_zone_mutex' AS tbl,'id' AS col UNION ALL SELECT 'ub_crime_zones' AS tbl,'id' AS col UNION ALL SELECT 'ub_crime_zones' AS tbl,'label' AS col UNION ALL SELECT 'ub_crime_zones' AS tbl,'x' AS col UNION ALL SELECT 'ub_crime_zones' AS tbl,'y' AS col UNION ALL SELECT 'ub_crime_zones' AS tbl,'z' AS col UNION ALL SELECT 'ub_crime_zones' AS tbl,'radius' AS col UNION ALL SELECT 'ub_crime_zones' AS tbl,'enabled' AS col UNION ALL SELECT 'ub_crime_zones' AS tbl,'owner_org' AS col UNION ALL SELECT 'ub_crime_zones' AS tbl,'captured_at' AS col UNION ALL SELECT 'ub_crime_zones' AS tbl,'revision' AS col UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'id' AS col UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'zone_id' AS col UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'revision' AS col UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'actor' AS col UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'action' AS col UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'previous_org' AS col UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'new_org' AS col UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'reason' AS col UNION ALL SELECT 'ub_crime_zone_history' AS tbl,'created_at' AS col UNION ALL SELECT 'ub_crime_wash' AS tbl,'id' AS col UNION ALL SELECT 'ub_crime_wash' AS tbl,'request_key' AS col UNION ALL SELECT 'ub_crime_wash' AS tbl,'org_id' AS col UNION ALL SELECT 'ub_crime_wash' AS tbl,'citizenid' AS col UNION ALL SELECT 'ub_crime_wash' AS tbl,'hour_id' AS col UNION ALL SELECT 'ub_crime_wash' AS tbl,'amount' AS col UNION ALL SELECT 'ub_crime_wash' AS tbl,'fee' AS col UNION ALL SELECT 'ub_crime_wash' AS tbl,'net' AS col UNION ALL SELECT 'ub_crime_wash' AS tbl,'created_at' AS col) e LEFT JOIN information_schema.COLUMNS c ON c.TABLE_SCHEMA=DATABASE() AND c.TABLE_NAME=e.tbl AND c.COLUMN_NAME=e.col WHERE c.COLUMN_NAME IS NULL;
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME='ub_crime_org_kind_guard';
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN('ub_crime_zone_admin','ub_crime_zone_capture','ub_crime_wash_funds');
SELECT TABLE_NAME,INDEX_NAME,COLUMN_NAME,SEQ_IN_INDEX FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND NON_UNIQUE=0 AND ((TABLE_NAME='ub_crime_zone_history' AND INDEX_NAME='ub_crime_zone_revision') OR (TABLE_NAME='ub_crime_wash' AND INDEX_NAME='request_key'));
SELECT TABLE_NAME,CONSTRAINT_NAME FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND CONSTRAINT_NAME IN('ub_crime_zone_mutex_rule','ub_crime_zone_rule','ub_crime_wash_rule');
SELECT id FROM ub_crime_zone_mutex WHERE id=1;
SELECT id,label,owner_org,enabled,revision FROM ub_crime_zones;
-- G7.0.1: territory income
SELECT e.tbl,e.col AS missing_column FROM (SELECT 'ub_crime_zones' AS tbl,'income_epoch' AS col UNION ALL SELECT 'ub_crime_zones','next_income_at' UNION ALL SELECT 'ub_crime_zone_income','id' UNION ALL SELECT 'ub_crime_zone_income','zone_id' UNION ALL SELECT 'ub_crime_zone_income','org_id' UNION ALL SELECT 'ub_crime_zone_income','income_epoch' UNION ALL SELECT 'ub_crime_zone_income','due_at' UNION ALL SELECT 'ub_crime_zone_income','settled_at' UNION ALL SELECT 'ub_crime_zone_income','zone_label' UNION ALL SELECT 'ub_crime_zone_income','rolled_amount' UNION ALL SELECT 'ub_crime_zone_income','amount' UNION ALL SELECT 'ub_crime_zone_income','status') e LEFT JOIN information_schema.COLUMNS c ON c.TABLE_SCHEMA=DATABASE() AND c.TABLE_NAME=e.tbl AND c.COLUMN_NAME=e.col WHERE c.COLUMN_NAME IS NULL;
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME='ub_crime_income_schedule';
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_crime_income_settle';
SELECT TABLE_NAME,INDEX_NAME,COLUMN_NAME,SEQ_IN_INDEX FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND NON_UNIQUE=0 AND TABLE_NAME='ub_crime_zone_income' AND INDEX_NAME='ub_crime_income_once';
SELECT id,label,owner_org,enabled,next_income_at FROM ub_crime_zones;
SELECT id,zone_id,org_id,due_at,settled_at,amount,status FROM ub_crime_zone_income ORDER BY id DESC LIMIT 100;
-- G7.1 selection schema
SELECT e.tbl,e.col AS missing_column FROM (SELECT 'ub_illegal_specializations' AS tbl,'citizenid' AS col UNION ALL SELECT 'ub_illegal_specializations','role' UNION ALL SELECT 'ub_illegal_specializations','selected_at' UNION ALL SELECT 'ub_illegal_specializations','revision') e LEFT JOIN information_schema.COLUMNS c ON c.TABLE_SCHEMA=DATABASE() AND c.TABLE_NAME=e.tbl AND c.COLUMN_NAME=e.col WHERE c.COLUMN_NAME IS NULL;
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME IN('ub_illegal_role_member_join','ub_illegal_role_member_change','ub_illegal_role_org_type');
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_illegal_role_choose';
-- G8: NPC contracts, durable payout and virtual restitution
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN('ub_illegal_job_prepare','ub_illegal_npc_restitution');
SELECT TABLE_NAME,INDEX_NAME,COLUMN_NAME,SEQ_IN_INDEX FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND NON_UNIQUE=0 AND ((TABLE_NAME='ub_illegal_job_receipts' AND INDEX_NAME='task_key') OR (TABLE_NAME='ub_illegal_restitution_batches' AND INDEX_NAME='PRIMARY') OR (TABLE_NAME='ub_illegal_restitution_lines' AND INDEX_NAME='PRIMARY'));
SELECT TABLE_NAME,CONSTRAINT_NAME FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND CONSTRAINT_NAME IN('ub_illegal_site_rule','ub_illegal_receipt_rule','ub_illegal_restitution_batch_rule','ub_illegal_restitution_line_rule');
SELECT id,role,label,enabled,revision FROM ub_illegal_sites;
SELECT id,role,amount,status,item_state FROM ub_illegal_job_receipts WHERE status IN('pending','crediting','review');
SELECT custody_id,seized,allocated FROM ub_illegal_restitution_batches ORDER BY custody_id DESC LIMIT 100;

-- G8.0.1
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_player_pickpocket_prepare';
SELECT TABLE_NAME,CONSTRAINT_NAME FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND CONSTRAINT_NAME IN('ub_pickpocket_rule','ub_pickpocket_return_rule');
SELECT TABLE_NAME,INDEX_NAME,COLUMN_NAME,SEQ_IN_INDEX FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND NON_UNIQUE=0 AND ((TABLE_NAME='ub_player_pickpockets' AND INDEX_NAME='task_key') OR (TABLE_NAME='ub_player_pickpocket_returns' AND INDEX_NAME='ub_pickpocket_return_once'));
SELECT id,attacker,victim,amount,status FROM ub_player_pickpockets WHERE status IN('reserved','debiting','debited','crediting','review');
SELECT id,victim,amount,status FROM ub_player_pickpocket_returns WHERE status<>'completed';

-- G8.1
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN('ub_org_ransom_prepare','ub_org_ransom_answer');
SELECT TABLE_NAME,CONSTRAINT_NAME FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND CONSTRAINT_NAME='ub_ransom_rule';
SELECT TABLE_NAME,INDEX_NAME,COLUMN_NAME,SEQ_IN_INDEX FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND NON_UNIQUE=0 AND TABLE_NAME='ub_org_ransoms';
SELECT id,attacker_org,victim_org,slot_id,amount,status,expires_at FROM ub_org_ransoms ORDER BY id DESC LIMIT 100;

-- G8.2-G8.4
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN('ub_org_raid_commit','ub_bank_heist_settle','ub_illegal_supply_prepare');
SELECT TABLE_NAME,CONSTRAINT_NAME FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND CONSTRAINT_NAME IN('ub_org_raid_rule','ub_bank_heist_site_rule','ub_bank_heist_rule','ub_supply_rp_site_rule','ub_supply_rp_receipt_rule');
SELECT TABLE_NAME,INDEX_NAME,COLUMN_NAME,SEQ_IN_INDEX FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND NON_UNIQUE=0 AND TABLE_NAME IN('ub_org_raids','ub_bank_heists','ub_illegal_supply_receipts');
SELECT id,attacker_org,victim_org,weapons,cash FROM ub_org_raids ORDER BY id DESC LIMIT 100;
SELECT id,site_id,org_id,amount,alert_phase FROM ub_bank_heists ORDER BY id DESC LIMIT 100;
SELECT id,citizenid,amount,status FROM ub_illegal_supply_receipts WHERE status IN('reserved','debiting','debited','granting','review');

-- G8.5.1
SELECT id,label,bank_type,enabled,revision FROM ub_bank_heist_sites ORDER BY id;
SELECT id,site_id,org_id,bank_type,amount,alert_phase FROM ub_bank_heists ORDER BY id DESC LIMIT 100;
SELECT TABLE_NAME,COLUMN_NAME,COLUMN_TYPE FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN('ub_bank_heists','ub_bank_heist_sites') AND COLUMN_NAME='bank_type';
SELECT SPECIFIC_NAME,COUNT(*) AS expected_six_parameters FROM information_schema.PARAMETERS WHERE SPECIFIC_SCHEMA=DATABASE() AND SPECIFIC_NAME='ub_bank_heist_settle' GROUP BY SPECIFIC_NAME;
SELECT e.tbl,e.col AS missing_column FROM (SELECT 'ub_bank_heist_sites' AS tbl,'bank_type' AS col UNION ALL SELECT 'ub_bank_heists','bank_type') e LEFT JOIN information_schema.COLUMNS c ON c.TABLE_SCHEMA=DATABASE() AND c.TABLE_NAME=e.tbl AND c.COLUMN_NAME=e.col WHERE c.COLUMN_NAME IS NULL;

-- G9
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN('ub_armored_start','ub_armored_deliver','ub_armored_rob');
SELECT TABLE_NAME,CONSTRAINT_NAME FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND CONSTRAINT_NAME IN('ub_armored_route_rule','ub_armored_shipment_rule');
SELECT TABLE_NAME,INDEX_NAME,COLUMN_NAME FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_armored_shipments' AND NON_UNIQUE=0;
SELECT id,label,cash_chance,min_value,max_value,cooldown,enabled,revision FROM ub_armored_routes ORDER BY id;
SELECT request_key,driver_cid,cargo,value_amount,status,crew_size,pay_rate,driver_pay,robber_org,created_at,finished_at FROM ub_armored_shipments ORDER BY created_at DESC LIMIT 100;

SELECT request_key,citizenid,seat_no,qualified,pay_amount,active_slot FROM ub_armored_crew ORDER BY request_key,seat_no LIMIT 100;
SELECT s.request_key,s.status,c.citizenid,c.active_slot FROM ub_armored_shipments s JOIN ub_armored_crew c ON c.request_key=s.request_key WHERE (s.status='in_transit' AND c.active_slot IS NULL) OR (s.status<>'in_transit' AND c.active_slot IS NOT NULL);

-- H
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_civil_work_finish';
SELECT TABLE_NAME,CONSTRAINT_NAME FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA=DATABASE() AND CONSTRAINT_NAME IN('ub_civil_receipt_rule','ub_civil_route_rule');
SELECT job,COUNT(*) AS routes,SUM(enabled) AS enabled FROM ub_civil_routes GROUP BY job;
SELECT citizenid,job,earnings,bonus_earnings FROM ub_job_work WHERE bonus_earnings>0;

-- I
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN('ub_court_withdraw','ub_court_open','ub_court_decide','ub_court_bond_settle','ub_court_probation_update','ub_prison_work_finish');
SELECT p.id,p.court_state,r.status,r.decision,r.bond_state,r.bond_amount FROM ub_court_reviews r JOIN ub_police_cases p ON p.id=r.case_id ORDER BY p.id DESC LIMIT 100;
SELECT case_id,bond_state,bond_amount,bond_before FROM ub_court_reviews WHERE bond_state IN('debiting','debited','refunding','review_debit','review_refund');
SELECT case_id,status,suspended_seconds,required_paydays FROM ub_court_probation ORDER BY case_id DESC LIMIT 100;
SELECT slot,x,y,z,enabled,revision FROM ub_prison_work_points ORDER BY slot;
SELECT p.id,p.prison_work_credit,COALESCE(SUM(w.reduction),0) AS receipt_credit FROM ub_police_cases p LEFT JOIN ub_prison_work_receipts w ON w.case_id=p.id GROUP BY p.id,p.prison_work_credit HAVING p.prison_work_credit<>receipt_credit;

-- J: only read-only health, no actor licenses shown.
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN('ub_admin_sanction','ub_admin_revoke_sanction','ub_admin_staff_set','ub_admin_report_action');
SELECT action,status,COUNT(*) AS total FROM ub_admin_actions GROUP BY action,status;
SELECT id,action,status,before_amount,after_amount,delta_amount,review_note FROM ub_admin_actions WHERE status IN('prepared','executing','review');
SELECT kind,status,COUNT(*) AS total FROM ub_admin_sanctions GROUP BY kind,status;
SELECT status,COUNT(*) AS total FROM ub_admin_reports GROUP BY status;
-- K1/K2
SELECT job,slot_no,mode,x,y,z,w,revision FROM ub_job_fleet_layout ORDER BY job,slot_no;
SELECT job,slot_no,revision,mode,created_at FROM ub_job_fleet_history ORDER BY id DESC LIMIT 100;
SELECT l.job,l.slot_no,l.revision FROM ub_job_fleet_layout l LEFT JOIN ub_job_fleet_history h ON h.job=l.job AND h.slot_no=l.slot_no AND h.revision=l.revision WHERE h.id IS NULL;
SELECT a.job,a.slot_no,b.org_id,b.slot_no AS org_slot FROM ub_job_fleet_layout a JOIN ub_org_vehicle_slots b ON POW(a.x-b.x,2)+POW(a.y-b.y,2)+POW(a.z-b.z,2)<16 WHERE a.mode='mapped';

-- K3: current desired locations, history consistency (must return zero rows).
SELECT job,point_kind,slot_no,mode,x,y,z,w,revision FROM ub_job_map_points ORDER BY job,point_kind,slot_no;
SELECT p.job,p.point_kind,p.slot_no,p.revision FROM ub_job_map_points p LEFT JOIN ub_job_map_history h ON h.job=p.job AND h.point_kind=p.point_kind AND h.slot_no=p.slot_no AND h.revision=p.revision WHERE h.id IS NULL;
SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_job_map_save' AND ROUTINE_TYPE='PROCEDURE';

-- K4: verify seed count, pending settings and audit revision.
SELECT COUNT(*) AS k4_settings_expected_262 FROM ub_k4_settings;
SELECT config_key,active_value,desired_value,revision,active_revision FROM ub_k4_settings WHERE active_revision<>revision ORDER BY config_key;
SELECT s.config_key,s.revision FROM ub_k4_settings s LEFT JOIN ub_k4_history h ON h.config_key=s.config_key AND h.revision=s.revision WHERE s.revision>0 AND h.id IS NULL;

SELECT id,asset_kind,asset_id,old_price,new_price,actor,reason FROM ub_k4_asset_price_history ORDER BY id DESC LIMIT 50;

-- K5: read-only, unfinished wallet moves require human reconciliation.
SELECT status,COUNT(*) AS total FROM ub_wallet_moves GROUP BY status;
SELECT id,sender,recipient,amount,fee,status,review_stage FROM ub_wallet_moves WHERE status NOT IN('completed','rejected') ORDER BY id LIMIT 50;

-- K6 unresolved transactions: do not replay or manually compensate without reconciling cash.
SELECT id,property_id,citizenid,action,amount,legal_amount,status,created_at FROM ub_estate_safe_ops WHERE active_slot=1 ORDER BY id LIMIT 50;
