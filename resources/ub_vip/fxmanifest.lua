fx_version 'cerulean'
-- E5.3 integration revision
game 'gta5'

name 'ub_vip'
description 'United Balkan - Gold & Platinum VIP Sistem'
version '1.0.0'

shared_scripts { '@ox_lib/init.lua', 'shared/*.lua' }
client_scripts { '@ub_core/ui_bridge.lua', 'client/*.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/*.lua' }
lua54 'yes'
dependencies {'ub_core','ub_vehicles','qbx_core','oxmysql','ox_lib'}
