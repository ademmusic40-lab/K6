fx_version 'cerulean'
game 'gta5'

name 'ub_vehicles'
description 'United Balkan - Upravljanje vozilima (/v, /mo, /plovilo, /letjelica), Pretinac i Gepek'
version '1.9.6'

shared_scripts { '@ox_lib/init.lua','@ub_core/shared/business.lua','@ub_core/shared/job_companies.lua','@ub_core/shared/business_catalog.lua', 'shared_fuel.lua', 'shared_maintenance.lua','shared_garages.lua','shared_tuning.lua' }
client_scripts { '@ub_core/ui_bridge.lua', 'client/*.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/catalog.lua','server/business_supply.lua','server/business_retail.lua','server/business_npc.lua','server/job_companies.lua','server/commerce.lua','server/owner_menu.lua' }
ui_page 'html/index.html'
files { 'html/index.html', 'html/style.css','html/ub_theme.css', 'html/app.js','html/tuning.js','html/keyboard.js' }
lua54 'yes'
dependencies {'ub_core','ub_inventory_limits','qbx_core','oxmysql','ox_lib','ox_inventory','qbx_vehiclekeys','/onesync'}
