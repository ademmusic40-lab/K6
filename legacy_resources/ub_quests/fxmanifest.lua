fx_version 'cerulean'
game 'gta5'

name 'ub_quests'
description 'United Balkan - Kriminalni Questovi (Level 15+, MUP uslov, WL 3-5)'
version '1.0.0'

shared_scripts { '@ox_lib/init.lua' }
client_scripts { 'client/*.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/*.lua' }
lua54 'yes'