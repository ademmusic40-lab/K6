local ubDialog = UBUI or lib
RegisterCommand('izaberispawn', function()
    ubDialog.registerContext({
        id = 'ub_spawn_selector',
        title = '📍 Izaberi mjesto spawna (/izaberispawn)',
        options = {
            { title = '🚌 Autobuska stanica Harmony (Početni spawn)', onSelect = function() TriggerServerEvent('ub_core:server:setSpawnType', 'harmony') end },
            { title = '🏴 Baza organizacije / MUP stanica',          onSelect = function() TriggerServerEvent('ub_core:server:setSpawnType', 'faction') end },
            { title = '🏠 Moja Kuća / Stan / Vikendica / Rent',      onSelect = function() TriggerServerEvent('ub_core:server:setSpawnType', 'property') end },
            { title = '📌 Zadnja lokacija izlaska sa servera',       onSelect = function() TriggerServerEvent('ub_core:server:setSpawnType', 'last') end }
        }
    })
    ubDialog.showContext('ub_spawn_selector')
end, false)

RegisterCommand('trafika', function()
    ubDialog.registerContext({
        id = 'ub_kiosk_menu',
        title = 'Trafika — Kiosk ponuda',
        options = {
            { title = '📱 Dopuna kredita za mobitel (+50) — $30', icon = 'sim-card', onSelect = function() TriggerServerEvent('ub_core:server:buyKioskItem', 'kredit') end },
            { title = '📖 Telefonski Imenik (/broj) — $50', icon = 'address-book', onSelect = function() TriggerServerEvent('ub_core:server:buyKioskItem', 'imenik') end },
            { title = '⛽ Kanister za gorivo — $40', icon = 'gas-pump', onSelect = function() TriggerServerEvent('ub_core:server:buyKioskItem', 'kanister') end },
            { title = '🪢 Uže za vezanje — $80', icon = 'link', onSelect = function() TriggerServerEvent('ub_core:server:buyKioskItem', 'uze') end }
        }
    })
    ubDialog.showContext('ub_kiosk_menu')
end, false)

-- Old client-only jail teleport retired; persistent intake follows later.
