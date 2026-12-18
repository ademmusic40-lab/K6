fx_version 'cerulean'
-- E5.3 integration revision
game 'gta5'
lua54 'yes'

name 'ub_core'
description 'United Balkan - Core, Ekonomija, PayDay, Rever, Admin'
version '1.7.0'
dependencies { 'qbx_core', 'ox_lib', 'oxmysql','ox_inventory','/onesync' }

shared_scripts {
    '@ox_lib/init.lua',
    'shared/core_config.lua','shared/economy.lua','shared/economy_policy.lua','shared/business.lua','shared/job_companies.lua','shared/business_catalog.lua','shared/consumables.lua','shared/organizations.lua','shared/organization_assets.lua','shared/organization_ops.lua','shared/organization_crime.lua','shared/illegal_specializations.lua','shared/bank_heists.lua','shared/admin_config.lua'
}

client_scripts { 'ui_bridge.lua',
    'client/*.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/k4_catalog.lua','server/k4_config.lua','server/e9_schema_contract.lua','server/e9_preflight.lua','server/organizations.lua','server/organization_finance.lua','server/organization_assets.lua','server/organization_ops.lua','server/organization_crime.lua','server/organization_crime_income.lua','server/illegal_specializations.lua','server/organization_stash.lua','server/bank_heists.lua','server/main.lua','server/scoreboard.lua','server/k5_wallet.lua','server/finance.lua','server/credit.lua','server/treasury.lua','server/economy_policy.lua','server/profile.lua','server/registry.lua','server/admin.lua','server/fleet_control.lua','server/admin_vehicle.lua','server/command_suggestions.lua','server/admin_and_rp.lua','server/consumables.lua','server/retail_items.lua','server/rever.lua','server/yub_extras.lua'
}

ui_page 'html/index.html'
files { 'html/index.html','html/style.css','html/ub_theme.css','html/app.js','ui_bridge.lua' }
