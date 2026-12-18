local activeDrop, dropBlip, smuggleBoat, carriedCrateId, carriedProp = nil, nil, nil, nil, nil
local AllowedOrgVans = {
    [GetHashKey('burrito3')] = true, [GetHashKey('burrito')] = true, [GetHashKey('gburrito')] = true,
    [GetHashKey('gburrito2')] = true, [GetHashKey('rumpo')] = true, [GetHashKey('youga')] = true, [GetHashKey('speedo')] = true
}

local function ClearCarriedCrate()
    carriedCrateId = nil
    if DoesEntityExist(carriedProp) then DeleteEntity(carriedProp) carriedProp = nil end
    ClearPedTasks(PlayerPedId())
end

RegisterNetEvent('ub_factions:client:smugglingStarted', function(dropData)
    activeDrop = dropData
    if dropBlip and DoesBlipExist(dropBlip) then RemoveBlip(dropBlip) end
    local c = dropData.location.cratesCenter
    dropBlip = AddBlipForRadius(c.x, c.y, c.z, 90.0)
    SetBlipColour(dropBlip, 1)
    SetBlipAlpha(dropBlip, 150)
    SetBlipFlashes(dropBlip, true)
    SetNewWaypoint(c.x, c.y)

    local b = dropData.location.boatCoords
    lib.requestModel('dinghy')
    smuggleBoat = CreateVehicle(GetHashKey('dinghy'), b.x, b.y, b.z, b.w, false, false)
    FreezeEntityPosition(smuggleBoat, true)
end)

RegisterNetEvent('ub_factions:client:updateSmuggleCrates', function(crates) if activeDrop then activeDrop.crates = crates end end)
RegisterNetEvent('ub_factions:client:smugglingEnded', function()
    activeDrop = nil
    ClearCarriedCrate()
    if dropBlip and DoesBlipExist(dropBlip) then RemoveBlip(dropBlip) dropBlip = nil end
    if DoesEntityExist(smuggleBoat) then DeleteEntity(smuggleBoat) smuggleBoat = nil end
end)

RegisterNetEvent('ub_factions:client:attachCrateProp', function(crateId)
    carriedCrateId = crateId
    local ped = PlayerPedId()
    lib.requestModel('prop_box_ammo03a')
    carriedProp = CreateObject(GetHashKey('prop_box_ammo03a'), 0, 0, 0, true, true, false)
    AttachEntityToEntity(carriedProp, ped, GetPedBoneIndex(ped, 60309), 0.025, 0.08, 0.255, -145.0, 290.0, 0.0, true, true, false, true, 1, true)
    lib.requestAnimDict('anim@heists@box_carry@')
    TaskPlayAnim(ped, 'anim@heists@box_carry@', 'idle', 8.0, -8.0, -1, 49, 0, false, false, false)
end)

CreateThread(function()
    while true do
        local sleep = 1000
        if activeDrop then
            sleep = 0
            local ped = PlayerPedId()
            local pCoords = GetEntityCoords(ped)

            if carriedCrateId and IsEntityDead(ped) then
                TriggerServerEvent('ub_factions:server:dropSmuggleCrate', carriedCrateId, pCoords)
                ClearCarriedCrate()
            end

            if IsPedShooting(ped) and #(pCoords - activeDrop.location.cratesCenter) < 150.0 then
                TriggerServerEvent('ub_factions:server:smugglingGunshot', pCoords)
            end

            if not carriedCrateId and not IsPedInAnyVehicle(ped, false) then
                for _, crate in ipairs(activeDrop.crates) do
                    if crate.state == 'ground' then
                        local dist = #(pCoords - vec3(crate.coords.x, crate.coords.y, crate.coords.z))
                        if dist < 25.0 then
                            DrawMarker(20, crate.coords.x, crate.coords.y, crate.coords.z + 0.5, 0,0,0, 0,0,0, 0.6,0.6,0.6, 255,180,0,200, false,true,2,false,nil,nil,false)
                            if dist < 2.0 then
                                lib.showTextUI('[E] Preuzmi sanduk oružja i droge')
                                if IsControlJustReleased(0, 38) then
                                    lib.hideTextUI()
                                    TriggerServerEvent('ub_factions:server:pickupSmuggleCrate', crate.id)
                                end
                            end
                        end
                    end
                end
            end

            local nearVeh = lib.getClosestVehicle(pCoords, 4.5, false)
            if nearVeh and AllowedOrgVans[GetEntityModel(nearVeh)] and not IsPedInAnyVehicle(ped, false) then
                if carriedCrateId then
                    lib.showTextUI('[E] Utovari sanduk u kombi')
                    if IsControlJustReleased(0, 38) then
                        lib.hideTextUI()
                        local idToLoad = carriedCrateId
                        ClearCarriedCrate()
                        TriggerServerEvent('ub_factions:server:loadCrateIntoVan', idToLoad, NetworkGetNetworkIdFromEntity(nearVeh))
                    end
                else
                    lib.showTextUI('[G] Izvuci / Otmi kutiju iz kombija')
                    if IsControlJustReleased(0, 47) then
                        lib.hideTextUI()
                        if lib.progressBar({ duration = 3500, label = 'Izvlačenje sanduka...', useWhileDead = false }) then
                            TriggerServerEvent('ub_factions:server:stealCrateFromVan', NetworkGetNetworkIdFromEntity(nearVeh))
                        end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

RegisterCommand('istovariposiljku', function()
    local pData = (QBX and QBX.PlayerData)
    local gangName = pData and pData.gang and pData.gang.name or 'none'
    if gangName == 'none' then return end
    local baseCoords = ArmoryConfig.GangArmories[gangName]
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 or not AllowedOrgVans[GetEntityModel(veh)] then return end
    if baseCoords and #(GetEntityCoords(ped) - baseCoords) > 20.0 then return end
    if lib.progressBar({ duration = 4000, label = 'Istovar sanduka u bazu...', useWhileDead = false }) then
        TriggerServerEvent('ub_factions:server:deliverVanCrates', NetworkGetNetworkIdFromEntity(veh))
    end
end, false)