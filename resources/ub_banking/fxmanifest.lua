fx_version 'cerulean'
-- E5.3 integration revision
game 'gta5'

name 'ub_banking'
description 'United Balkan - Banka i Bankomati (/bankomat)'
version '1.2.0'
dependencies { 'ub_core', 'qbx_core', 'ox_lib', 'oxmysql' }

shared_scripts { '@ox_lib/init.lua' }
client_scripts { 'client/*.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/*.lua' }
lua54 'yes'
ui_page 'html/index.html'
files { 'html/index.html', 'html/style.css','html/ub_theme.css', 'html/app.js','html/keyboard.js' }
