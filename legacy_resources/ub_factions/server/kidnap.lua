RegisterCommand('vezi', function(src, args)
    if exports.ub_jobs:IsServerPolice(src) then return end
    local tid = tonumber(args[1])
    if not tid or tid == src or not GetPlayerPed(tid) then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(GetPlayerPed(tid))) > 3.0 then return end
    if exports.ox_inventory:GetItemCount(src, 'rope') < 1 then return end
    exports.ox_inventory:RemoveItem(src, 'rope', 1)
    TriggerClientEvent('ub_factions:client:setTiedState', tid, true)
end, false)

RegisterCommand('odvezi', function(_, args)
    local tid = tonumber(args[1])
    if tid and GetPlayerPed(tid) then TriggerClientEvent('ub_factions:client:setTiedState', tid, false) TriggerClientEvent('ub_factions:client:setBlindfold', tid, false) end
end, false)

RegisterCommand('povez', function(_, args)
    local tid = tonumber(args[1])
    if tid and GetPlayerPed(tid) then TriggerClientEvent('ub_factions:client:toggleBlindfold', tid) end
end, false)

RegisterCommand('ubaciuauto', function(_, args)
    local tid = tonumber(args[1])
    if tid and GetPlayerPed(tid) then TriggerClientEvent('ub_factions:client:putInNearestVehicle', tid) end
end, false)
