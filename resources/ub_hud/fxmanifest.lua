fx_version 'cerulean'
-- E5.3 integration revision
game 'gta5'
lua54 'yes'

name 'ub_hud'
description 'United Balkan - NUI HUD, Vodič (F1), TAB lista, /stats i Biro Rada'
version '2.1.0'

ui_page 'ui/index.html'

files {
    'ui/index.html',
    'ui/style.css','ui/ub_theme.css',
    'ui/app.js'
}

shared_scripts { '@ox_lib/init.lua' }
client_scripts { '@qbx_core/modules/playerdata.lua', 'client/main.lua' }

dependencies {'ox_lib','qbx_core','ub_core'}
