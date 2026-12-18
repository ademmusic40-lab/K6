fx_version 'cerulean'
-- E5.3 integration revision
game 'gta5'

name 'ub_properties'
description 'United Balkan - Nekretnine, Garaze, Saloni, Juvelirnica, Optika, Rent-a-Car, Sefovi'
version '1.4.4'

shared_scripts {
    '@ox_lib/init.lua','@ub_core/shared/business.lua','@ub_core/shared/job_companies.lua',
    'shared/*.lua'
}

client_scripts { '@ub_core/ui_bridge.lua',
    'client/*.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/*.lua'
}

lua54 'yes'
dependency 'ub_vehicles'

ui_page 'html/index.html'
files {'html/index.html','html/style.css','html/ub_theme.css','html/app.js','html/estate.js','html/keyboard.js' }

dependencies {'ub_autoskola','ub_documents','qbx_core','ub_core','ox_lib','oxmysql','ox_inventory','qbx_vehiclekeys','/onesync'}
