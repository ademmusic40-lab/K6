fx_version 'cerulean'
game 'gta5'

name 'ub_casino'
description 'United Balkan - Diamond Casino (Blackjack, Rulet, Poker, Slotovi, Konjske trke)'
version '1.0.0'

shared_scripts { '@ox_lib/init.lua' }
client_scripts { 'client/*.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/*.lua' }
lua54 'yes'