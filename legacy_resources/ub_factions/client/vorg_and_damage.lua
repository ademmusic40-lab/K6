RegisterCommand('vorg', function()
    local pData = (QBX and QBX.PlayerData)
    local gang = pData and pData.gang
    if not gang or gang.name == 'none' then return end

    local grade = gang.grade and gang.grade.level or 1
    local vehicles = lib.callback.await('ub_factions:server:getOrgVehiclesList', false, gang.name)
    if not vehicles or #vehicles == 0 then return end

    local options = {}
    for _, v in ipairs(vehicles) do
        local engPct = math.max(0, math.floor((v.engine_health or 1000.0) / 10))
        options[#options + 1] = {
            title = string.format('🚐 %s [%s] — Motor: %d%%', v.model:upper(), v.plate, engPct),
            onSelect = function() OpenOrgVehicleActions(v, gang, grade) end
        }
    end
    lib.registerContext({ id = 'ub_vorg_list', title = '🏴 Vozila Organizacije — ' .. gang.label, options = options })
    lib.showContext('ub_vorg_list')
end, false)

function OpenOrgVehicleActions(v, gang, grade)
    local actions = {
        { title = '📍 Lociraj vozilo na GPS-u', onSelect = function() TriggerServerEvent('ub_factions:server:locateOrgVehicle', v.id) end },
        { title = '🔄 Vrati vozilo na parking baze (Respawn)', onSelect = function() TriggerServerEvent('ub_factions:server:respawnSingleOrgVeh', v.id) end }
    }
    if grade >= 5 then
        actions[#actions + 1] = {
            title = '🅿️ [Rank 5+] Parkiraj vozilo (max 150m od baze)',
            onSelect = function()
                local veh = GetVehiclePedIsIn(PlayerPedId(), false)
                if veh == 0 or Entity(veh).state.ubOrgVehId ~= v.id then return end
                local baseCoords = ArmoryConfig.GangArmories[gang.name]
                local c, h = GetEntityCoords(veh), GetEntityHeading(veh)
                if baseCoords and #(c - baseCoords) > 150.0 then return lib.notify({ title = 'Parking', description = 'Max 150m od baze!', type = 'error' }) end
                TriggerServerEvent('ub_factions:server:parkOrgVehicle', v.id, vec4(c.x, c.y, c.z, h), GetVehicleEngineHealth(veh), GetVehicleBodyHealth(veh))
            end
        }
    end
    if grade >= 6 then
        actions[#actions + 1] = {
            title = '🤝 [Lider] Prodaj vozilo drugom Lideru',
            onSelect = function()
                if v.is_starter_van == 1 then return end
                local inp = lib.inputDialog('Prodaja Lideru', { { type = 'number', label = 'ID Lidera', min = 1, required = true }, { type = 'number', label = 'Cijena ($)', min = 100, required = true } })
                if inp then TriggerServerEvent('ub_factions:server:offerOrgVehToLeader', v.id, tonumber(inp[1]), tonumber(inp[2])) end
            end
        }
        actions[#actions + 1] = {
            title = '🏛️ [Lider] Prodaj na auto-pijacu (50% cijene)',
            onSelect = function() if v.is_starter_van ~= 1 then TriggerServerEvent('ub_factions:server:sellOrgVehToState', v.id) end end
        }
    end
    lib.registerContext({ id = 'ub_vorg_act_' .. v.id, title = v.model:upper() .. ' [' .. v.plate .. ']', menu = 'ub_vorg_list', options = actions })
    lib.showContext('ub_vorg_act_' .. v.id)
end

RegisterNetEvent('ub_vehicles:client:applySavedDamage', function(netId, engHp, bodyHp)
    local t = 0
    while not NetworkDoesNetworkIdExist(netId) and t < 50 do Wait(50) t = t + 1 end
    local veh = NetworkGetEntityFromNetworkId(netId)
    if DoesEntityExist(veh) then
        SetVehicleEngineHealth(veh, engHp or 1000.0)
        SetVehicleBodyHealth(veh, bodyHp or 1000.0)
    end
end)

CreateThread(function()
    local lastVeh = 0
    while true do
        Wait(500)
        local ped = PlayerPedId()
        local curVeh = GetVehiclePedIsIn(ped, false)
        if curVeh ~= 0 and GetPedInVehicleSeat(curVeh, -1) == ped then lastVeh = curVeh
        elseif curVeh == 0 and lastVeh ~= 0 then
            if DoesEntityExist(lastVeh) then
                TriggerServerEvent('ub_vehicles:server:saveVehicleDamage', GetVehicleNumberPlateText(lastVeh):gsub('%s+', ''), Entity(lastVeh).state.ubOrgVehId, GetVehicleEngineHealth(lastVeh), GetVehicleBodyHealth(lastVeh))
            end
            lastVeh = 0
        end
    end
end)

RegisterNetEvent('ub_factions:client:receiveLeaderVehOffer', function(sellerSrc, sLabel, model, plate, vehId, price)
    local res = lib.alertDialog({ header = 'Ponuda Lidera', content = string.format('%s nudi %s [%s] za $%d?', sLabel, model:upper(), plate, price), centered = true, cancel = true })
    if res == 'confirm' then TriggerServerEvent('ub_factions:server:acceptLeaderVehOffer', sellerSrc, vehId, price) end
end)