local isTied, isBlindfolded = false, false

RegisterNetEvent('ub_factions:client:setTiedState', function(state)
    isTied = state
    local ped = PlayerPedId()
    SetEnableHandcuffs(ped, state)
    if state then lib.requestAnimDict('mp_arresting') TaskPlayAnim(ped, 'mp_arresting', 'idle', 8.0, -8, -1, 49, 0, false, false, false)
    else ClearPedTasks(ped) end
end)

RegisterNetEvent('ub_factions:client:toggleBlindfold', function() isBlindfolded = not isBlindfolded end)
RegisterNetEvent('ub_factions:client:setBlindfold', function(s) isBlindfolded = s end)
RegisterNetEvent('ub_factions:client:putInNearestVehicle', function()
    local ped = PlayerPedId()
    local veh = lib.getClosestVehicle(GetEntityCoords(ped), 5.0, false)
    if veh then for s = 1, 3 do if IsVehicleSeatFree(veh, s) then TaskWarpPedIntoVehicle(ped, veh, s) break end end end
end)

CreateThread(function()
    while true do
        local sleep = 500
        if isTied or isBlindfolded then
            sleep = 0
            if isTied then DisableControlAction(0, 24, true) DisableControlAction(0, 25, true) DisableControlAction(0, 75, true) end
            if isBlindfolded then DrawRect(0.5, 0.5, 1.0, 1.0, 0, 0, 0, 255) end
        end
        Wait(sleep)
    end
end)