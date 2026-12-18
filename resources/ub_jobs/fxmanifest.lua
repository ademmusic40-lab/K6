fx_version 'cerulean'
-- E5.3 integration revision
game 'gta5'

name 'ub_jobs'
description 'United Balkan - Svi civilni (22) i ilegalni (8) poslovi'
version '1.2.0'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/*.lua'
}

client_scripts { '@ub_core/ui_bridge.lua', '@qbx_core/modules/playerdata.lua',
    'client/*.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/job_layout.lua','server/main.lua','server/logistics.lua','server/license_gate.lua','server/drvosjeca.lua','server/vrtlar.lua','server/handlers.lua','server/mechanic.lua','server/illegal_jobs.lua','server/illegal_supply.lua','server/armored.lua','server/civil_work.lua','server/security_contracts.lua'
}

lua54 'yes'

ui_page 'wood_audio/index.html'
files { 'wood_audio/index.html', 'wood_audio/freight.css', 'wood_audio/ub_theme.css', 'wood_audio/freight.js', 'wood_audio/hit.wav', 'wood_audio/crack.wav','wood_audio/dj_loop.wav' }

dependencies { 'ox_lib','oxmysql','ox_inventory','qbx_core','ub_core','ub_inventory_limits','ub_hud','ub_autoskola','ub_documents','qbx_vehiclekeys','ub_police','/onesync' }
