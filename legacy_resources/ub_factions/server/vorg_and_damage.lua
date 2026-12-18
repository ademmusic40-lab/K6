lib.callback.register('ub_factions:server:getOrgVehiclesList', function(_, gangName)
    return MySQL.query.await('SELECT * FROM ub_factions_vehicles WHERE gang_name = ?', { gangName }) or {}
end)

RegisterNetEvent('ub_factions:server:locateOrgVehicle', function(vehId)
    local src = source
    local row = MySQL.single.await('SELECT * FROM ub_factions_vehicles WHERE id = ?', { vehId })
    if not row then return end
    TriggerClientEvent('ox_lib:notify', src, { title = 'GPS Lokator', description = 'Vozilo [' .. row.plate .. '] označeno na GPS-u!', type = 'inform' })
    TriggerClientEvent('ub_factions:client:mupWaypoint', src, vec3(row.spawn_x, row.spawn_y, row.spawn_z))
end)

RegisterNetEvent('ub_factions:server:respawnSingleOrgVeh', function(vehId)
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    local v = MySQL.single.await('SELECT * FROM ub_factions_vehicles WHERE id = ?', { vehId })
    if not p or not v or not p.PlayerData.gang or p.PlayerData.gang.name ~= v.gang_name then return end

    for _, vehEnt in ipairs(GetAllVehicles()) do
        if Entity(vehEnt).state.ubOrgVehId == vehId then DeleteEntity(vehEnt) end
    end

    local style = GangStyles[v.gang_name] or GangStyles.none
    local newVeh = CreateVehicleServerSetter(GetHashKey(v.model), 'automobile', v.spawn_x, v.spawn_y, v.spawn_z, v.spawn_w)
    if newVeh and newVeh ~= 0 then
        SetVehicleNumberPlateText(newVeh, v.plate)
        SetVehicleColours(newVeh, style.vehPrimary, style.vehSecondary)
        Entity(newVeh).state:set('ubOrgOwner', v.gang_name, true)
        Entity(newVeh).state:set('ubOrgVehId', v.id, true)
        local netId = NetworkGetNetworkIdFromEntity(newVeh)
        TriggerClientEvent('ub_vehicles:client:applySavedDamage', -1, netId, v.engine_health, v.body_health)
        TriggerClientEvent('ox_lib:notify', src, { title = 'Respawn vozila', description = 'Vozilo [' .. v.plate .. '] vraćeno na spawn (šteta ostaje dok ga mehaničar ne popravi).', type = 'inform' })
    end
end)

RegisterNetEvent('ub_factions:server:parkOrgVehicle', function(vehId, coords, engHp, bodyHp)
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    if not p or not p.PlayerData.gang or (p.PlayerData.gang.grade.level or 0) < 5 then return end
    local gangName = p.PlayerData.gang.name
    local baseCoords = ArmoryConfig.GangArmories[gangName]
    if baseCoords and #(vec3(coords.x, coords.y, coords.z) - baseCoords) > 150.0 then return end

    MySQL.update.await('UPDATE ub_factions_vehicles SET spawn_x=?, spawn_y=?, spawn_z=?, spawn_w=?, engine_health=?, body_health=? WHERE id=? AND gang_name=?', {
        coords.x, coords.y, coords.z, coords.w, engHp, bodyHp, vehId, gangName
    })
    TriggerClientEvent('ox_lib:notify', src, { title = 'Parkirano', description = 'Nova spawn pozicija vozila organizacije je sačuvana!', type = 'success' })
end)

RegisterNetEvent('ub_factions:server:sellOrgVehToState', function(vehId)
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    if not p or not p.PlayerData.gang or (p.PlayerData.gang.grade.level or 0) < 6 then return end
    local gangName = p.PlayerData.gang.name
    local v = MySQL.single.await('SELECT * FROM ub_factions_vehicles WHERE id = ? AND gang_name = ?', { vehId, gangName })
    if not v or v.is_starter_van == 1 then return end

    for _, vehEnt in ipairs(GetAllVehicles()) do
        if Entity(vehEnt).state.ubOrgVehId == vehId then DeleteEntity(vehEnt) end
    end
    local payout = math.floor((v.buy_price or 3000) * 0.5)
    MySQL.update.await('DELETE FROM ub_factions_vehicles WHERE id = ?', { vehId })
    exports.ub_factions:AddOrgBudget(gangName, payout)
    TriggerClientEvent('ox_lib:notify', src, { title = 'Prodato', description = 'Prodato u pola cijene (+$' .. payout .. ' u budžet)!', type = 'success' })
end)

RegisterNetEvent('ub_factions:server:offerOrgVehToLeader', function(vehId, targetLeaderId, price)
    local src = source
    local seller, buyer = exports.qbx_core:GetPlayer(src), exports.qbx_core:GetPlayer(targetLeaderId)
    if not seller or not buyer or src == targetLeaderId or price < 100 then return end
    if (seller.PlayerData.gang.grade.level or 0) < 6 or (buyer.PlayerData.gang.grade.level or 0) < 6 then return end
    local v = MySQL.single.await('SELECT * FROM ub_factions_vehicles WHERE id = ? AND gang_name = ?', { vehId, seller.PlayerData.gang.name })
    if not v or v.is_starter_van == 1 then return end
    TriggerClientEvent('ub_factions:client:receiveLeaderVehOffer', targetLeaderId, src, seller.PlayerData.gang.label, v.model, v.plate, vehId, price)
end)

RegisterNetEvent('ub_factions:server:acceptLeaderVehOffer', function(sellerSrc, vehId, price)
    local buyerSrc = source
    local seller, buyer = exports.qbx_core:GetPlayer(sellerSrc), exports.qbx_core:GetPlayer(buyerSrc)
    if not seller or not buyer then return end
    local sGang, bGang = seller.PlayerData.gang.name, buyer.PlayerData.gang.name
    local bRow = MySQL.single.await('SELECT budget FROM ub_factions_budgets WHERE gang_name = ?', { bGang })
    if not bRow or bRow.budget < price then return end

    local newBase = ArmoryConfig.GangArmories[bGang] or vec3(105.4, -1941.2, 20.8)
    MySQL.update.await('UPDATE ub_factions_budgets SET budget = budget - ? WHERE gang_name = ?', { price, bGang })
    exports.ub_factions:AddOrgBudget(sGang, price)
    MySQL.update.await('UPDATE ub_factions_vehicles SET gang_name=?, spawn_x=?, spawn_y=?, spawn_z=?, buy_price=? WHERE id=?', {
        bGang, newBase.x, newBase.y, newBase.z, price, vehId
    })
    TriggerClientEvent('ox_lib:notify', buyerSrc, { title = 'Kupljeno!', description = 'Vozilo prebačeno u tvoju organizaciju! Koristi /vorg.', type = 'success' })
    TriggerClientEvent('ox_lib:notify', sellerSrc, { title = 'Prodato!', description = 'Vozilo prodato za +$' .. price .. ' u budžet!', type = 'success' })
end)

exports('RepairVehiclePermanent', function(plate, orgVehId)
    if orgVehId then
        MySQL.update.await('UPDATE ub_factions_vehicles SET engine_health = 1000.0, body_health = 1000.0 WHERE id = ?', { orgVehId })
    elseif plate and plate ~= '' then
        MySQL.update.await('UPDATE player_vehicles SET engine_health = 1000.0, body_health = 1000.0 WHERE plate = ?', { plate })
    end
end)