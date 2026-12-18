fx_version 'cerulean'
-- E5.3 integration revision
game 'gta5'
name 'ub_autoskola'
version '1.5.0'
shared_scripts { '@ox_lib/init.lua', 'shared/config.lua', 'shared/practical.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/questions.lua', 'server/penalties.lua', 'server/main.lua' }
client_scripts { '@ub_core/ui_bridge.lua', 'client/main.lua', 'client/practical.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'ub_core' }
ui_page 'html/index.html'
files { 'html/index.html', 'html/app.js', 'html/style.css','html/ub_theme.css','html/keyboard.js' }
