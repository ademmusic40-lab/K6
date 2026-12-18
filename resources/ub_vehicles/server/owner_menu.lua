lib.callback.register('ub_vehicles:server:getVehicleBySlot', function(source, slotCmd)
    local p = exports.qbx_core:GetPlayer(source)
    if not p then return nil end
    return MySQL.single.await('SELECT * FROM player_vehicles WHERE citizenid = ? AND slot_cmd = ? LIMIT 1', {
        p.PlayerData.citizenid, slotCmd
    })
end)

RegisterNetEvent('ub_vehicles:server:toggleAlarm', function(plate)
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return end

    local row = MySQL.single.await('SELECT alarm_on FROM player_vehicles WHERE citizenid = ? AND plate = ?', { p.PlayerData.citizenid, plate })
    if not row then return end

    local newState = (row.alarm_on == 1) and 0 or 1
    MySQL.update.await('UPDATE player_vehicles SET alarm_on = ? WHERE citizenid = ? AND plate = ?', { newState, p.PlayerData.citizenid, plate })

    TriggerClientEvent('ox_lib:notify', src, {
        title = 'Alarm vozila',
        description = newState == 1 and 'Alarm je UKLJUČEN.' or 'Alarm je ISKLJUČEN.',
        type = 'inform'
    })
end)

