fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'ub_police'
description 'UnitedBalkan I: police, court, prison, traffic and investigations'
version '1.1.0'
dependencies {'ox_lib','oxmysql','qbx_core','ox_inventory','ub_core','ub_autoskola','ub_documents','/onesync'}
shared_scripts {'@ox_lib/init.lua','config.lua'}
client_scripts {'@ub_core/ui_bridge.lua','client/main.lua','client/custody.lua','client/sentences.lua','client/dispatch.lua','client/traffic.lua','client/investigations.lua','client/court.lua','client/prison_work.lua'}
server_scripts {'@oxmysql/lib/MySQL.lua','server/main.lua','server/custody.lua','server/sentences.lua','server/dispatch.lua','server/traffic.lua','server/investigations.lua','server/court.lua','server/prison_work.lua'}
