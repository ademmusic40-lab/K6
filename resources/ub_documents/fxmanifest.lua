fx_version 'cerulean'
-- E5.3 integration revision
game 'gta5'
version '1.0.1'
shared_scripts {'@ox_lib/init.lua','config.lua'}
server_scripts {'@oxmysql/lib/MySQL.lua','server/main.lua'}
client_scripts { '@ub_core/ui_bridge.lua','client/main.lua' }
dependencies {'ox_lib','oxmysql','qbx_core','ox_inventory','ub_core','ub_autoskola'}
