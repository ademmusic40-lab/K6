local cfg = DrvosjecaConfig
local trees, treeObjects, forestBlips = {}, {}, {}
local hasTool, chopping, loading = false, false, false
local currentTree = nil
local toolHash = `WEAPON_HATCHET`
local chopDict, chopAnim = 'melee@large_wpn@streamed_core', 'plyr_0_attack_0'

local function notify(msg, typ)
    lib.notify({ title = 'Drvosječa', description = msg, type = typ or 'inform' })
end

local function isLumberjack()
    return exports.ub_jobs:GetCurrentUbJob() == 'drvosjeca'
end

local function loadModel(model)
    if not IsModelInCdimage(model) then return false end
    lib.requestModel(model, 10000)
    return HasModelLoaded(model)
end

local function groundPosition(x, y, fallbackZ)
    RequestCollisionAtCoord(x, y, fallbackZ)
    local found, z = GetGroundZFor_3dCoord(x, y, fallbackZ + 80.0, false)
    if not found then found, z = GetGroundZFor_3dCoord(x, y, fallbackZ + 250.0, false) end
    return vector3(x, y, found and z or fallbackZ)
end

local function clearTreeObject(index)
    local obj = treeObjects[index]
    if obj and DoesEntityExist(obj) then DeleteEntity(obj) end
    treeObjects[index] = nil
end

local function createTree(index, fallen)
    clearTreeObject(index)
    local point = cfg.forest[index]
    if not point then return end
    local model = fallen and cfg.fallenModel or cfg.standingModel
    if not loadModel(model) then
        model = fallen and `prop_tree_fallen_01` or `prop_tree_pine_02`
        if not loadModel(model) then
            print('[ub_jobs] Drvosjeca: nije moguce ucitati model stabla.')
            return
        end
    end
    local pos = groundPosition(point.x, point.y, point.z)
    local obj = CreateObject(model, pos.x, pos.y, pos.z - 0.15, false, false, false)
    if obj == 0 then return end
    SetEntityHeading(obj, point.w)
    PlaceObjectOnGroundProperly(obj)
    FreezeEntityPosition(obj, true)
    SetEntityAsMissionEntity(obj, true, true)
    treeObjects[index] = obj
    SetModelAsNoLongerNeeded(model)
end

AddEventHandler('ub_jobs:client:jobChanged', function(jobKey)
    for _, blip in ipairs(forestBlips) do if DoesBlipExist(blip) then RemoveBlip(blip) end end
    forestBlips = {}
    if jobKey == 'drvosjeca' then
        local first = cfg.forest[1]
        CreateThread(function() Wait(250); SetNewWaypoint(first.x, first.y) end)
        for i, point in ipairs(cfg.forest) do
            local blip = AddBlipForCoord(point.x, point.y, point.z)
            SetBlipSprite(blip, 1)
            SetBlipScale(blip, 0.48)
            SetBlipColour(blip, 25)
            SetBlipAsShortRange(blip, true)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentString(('Stablo za sječu %d'):format(i))
            EndTextCommandSetBlipName(blip)
            forestBlips[#forestBlips + 1] = blip
        end
        notify('GPS vodi do šume. Uzmi sjekiru kod zadnjeg dijela kamiona: /sjekira.', 'inform')
    else
        hasTool = false
        RemoveWeaponFromPed(PlayerPedId(), toolHash)
    end
end)

local function woodSound(name, pos)
    local distance = #(GetEntityCoords(PlayerPedId()) - pos)
    if distance > 35.0 then return end
    SendNUIMessage({ action = 'woodSound', sound = name, volume = 0.85 * (1.0 - distance / 35.0) })
end

local function animateTreeFall(index)
    local obj = treeObjects[index]
    local point = cfg.forest[index]
    if point then woodSound('crack', vector3(point.x, point.y, point.z)) end
    if not obj or not DoesEntityExist(obj) or not point then
        createTree(index, true)
        return
    end
    CreateThread(function()
        FreezeEntityPosition(obj, false)
        for step = 1, 15 do
            if not DoesEntityExist(obj) then break end
            SetEntityRotation(obj, 0.0, step * 5.5, point.w, 2, true)
            Wait(80)
        end
        clearTreeObject(index)
        createTree(index, true)
    end)
end

RegisterNetEvent('ub_jobs:client:woodState', function(index, state)
    if UBJobClientMapReady and not UBJobClientMapReady() then return end
    trees[index] = state
    if state == 'standing' then createTree(index, false)
    elseif state == 'fallen' then animateTreeFall(index)
    elseif state == 'loaded' then clearTreeObject(index) end
end)

RegisterNetEvent('ub_jobs:client:woodSync', function(states)
    if UBJobClientMapReady and not UBJobClientMapReady() then return end
    for i = 1, #cfg.forest do
        local state = states[i] or 'standing'
        trees[i] = state
        createTree(i, state == 'fallen' or state == 'loading')
        if state == 'loaded' then clearTreeObject(i) end
    end
end)

CreateThread(function()
    Wait(1500)
    while UBJobClientMapReady and not UBJobClientMapReady() do Wait(1000) end
    TriggerServerEvent('ub_jobs:server:woodRequestSync')
end)

local function getNearestTree()
    local p = GetEntityCoords(PlayerPedId())
    local best, bestDist
    for i, point in ipairs(cfg.forest) do
        local pos = groundPosition(point.x, point.y, point.z)
        local dist = #(p - pos)
        if not bestDist or dist < bestDist then best, bestDist = i, dist end
    end
    return best, bestDist
end

local function getJobTruck()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 and GetEntityModel(veh) == joaat(JobsConfig.List.drvosjeca.vehicle) and Entity(veh).state.ubWoodOwner == GetPlayerServerId(PlayerId()) then return veh end
    local p = GetEntityCoords(ped)
    local vehs = GetGamePool('CVehicle')
    local nearest, nearestDist
    for _, v in ipairs(vehs) do
        if DoesEntityExist(v) and GetEntityModel(v) == joaat(JobsConfig.List.drvosjeca.vehicle) and Entity(v).state.ubWoodOwner == GetPlayerServerId(PlayerId()) then
            local d = #(p - GetEntityCoords(v))
            if not nearestDist or d < nearestDist then nearest, nearestDist = v, d end
        end
    end
    if nearest and nearestDist <= cfg.vehicleDistance then return nearest end
end

local function isAtRearOfTruck(veh)
    if not veh or veh == 0 then return false end
    local pedPos = GetEntityCoords(PlayerPedId())
    local rear = GetOffsetFromEntityInWorldCoords(veh, 0.0, -2.5, 0.0)
    return #(pedPos - rear) <= 4.5 or #(pedPos - GetEntityCoords(veh)) <= 5.5
end

local function requestTool()
    if not isLumberjack() then return notify('Moraš biti zaposlen kao drvosječa.', 'error') end
    local veh = getJobTruck()
    if not veh or not isAtRearOfTruck(veh) then
        return notify('Priđi zadnjem dijelu službenog Bobcat XL kamiona da preuzmeš alat.', 'error')
    end
    local netId = NetworkGetNetworkIdFromEntity(veh)
    local ok, reason = lib.callback.await('ub_jobs:server:woodTakeTool', false, netId)
    if not ok then return notify(reason or 'Ne možeš preuzeti alat.', 'error') end
    GiveWeaponToPed(PlayerPedId(), toolHash, 1, false, true)
    SetCurrentPedWeapon(PlayerPedId(), toolHash, true)
    hasTool = true
    notify('Preuzeo si sjekiru. Idi do označenog stabla.', 'success')
end

RegisterCommand('sjekira', requestTool, false)
RegisterCommand('testera', requestTool, false)

RegisterCommand('sijeci', function()
    if not isLumberjack() then return notify('Nisi zaposlen kao drvosječa.', 'error') end
    if not hasTool or not HasPedGotWeapon(PlayerPedId(), toolHash, false) then
        return notify('Prvo uzmi sjekiru kod zadnjeg dijela službenog kamiona: /sjekira.', 'error')
    end
    if chopping or loading then return end
    local index, dist = getNearestTree()
    if not index or dist > cfg.interactDistance then return notify('Priđi jednom od stabala u šumi.', 'error') end
    if trees[index] == 'fallen' or trees[index] == 'chopping' or trees[index] == 'loading' then
        return notify('Ovo stablo trenutno nije dostupno.', 'error')
    end
    if not treeObjects[index] or not DoesEntityExist(treeObjects[index]) then createTree(index,false) end
    if not treeObjects[index] or not DoesEntityExist(treeObjects[index]) then return notify('Stablo nije učitano. Pokušaj ponovo.', 'error') end
    local started, reason = lib.callback.await('ub_jobs:server:woodStartChop', false, index)
    if not started then return notify(reason or 'Ne možeš započeti sječu.', 'error') end

    chopping, currentTree = true, index
    local ped = PlayerPedId()
    local point = cfg.forest[index]
    local pos = GetEntityCoords(ped)
    SetEntityHeading(ped, GetHeadingFromVector_2d(point.x - pos.x, point.y - pos.y))
    SetCurrentPedWeapon(ped, toolHash, true)
    RequestAnimDict(chopDict)
    local deadline = GetGameTimer() + 5000
    while not HasAnimDictLoaded(chopDict) and GetGameTimer() < deadline do Wait(20) end
    local duration = HasAnimDictLoaded(chopDict) and GetAnimDuration(chopDict, chopAnim) or 0
    if duration <= 0 then
        chopping, currentTree = false, nil
        TriggerServerEvent('ub_jobs:server:woodCancelChop', index)
        return notify('Animacija sjekire nije dostupna.', 'error')
    end
    TaskPlayAnim(ped, chopDict, chopAnim, 4.0, 2.0, -1, 1, 0.0, false, false, false)
    CreateThread(function()
        local played = false
        while chopping and currentTree == index do
            if IsEntityPlayingAnim(ped, chopDict, chopAnim, 3) then
                local phase = GetEntityAnimCurrentTime(ped, chopDict, chopAnim)
                if phase < 0.20 then played = false end
                if phase >= 0.40 and not played then
                    played = true
                    woodSound('hit', vector3(point.x, point.y, point.z))
                end
            end
            Wait(25)
        end
    end)
    local success = lib.progressCircle({
        duration = cfg.chopSeconds * 1000,
        label = 'Siječeš stablo...',
        position = 'bottom',
        useWhileDead = false,
        canCancel = true,
        disable = { move = true, car = true, combat = true }
    })
    ClearPedTasks(PlayerPedId())
    RemoveAnimDict(chopDict)
    chopping, currentTree = false, nil
    if not success then
        TriggerServerEvent('ub_jobs:server:woodCancelChop', index)
        return notify('Prekinuo si sječu.', 'error')
    end
    local done, msg = lib.callback.await('ub_jobs:server:woodFinishChop', false, index)
    if not done then return notify(msg or 'Sječa nije potvrđena.', 'error') end
    notify('Stablo je oboreno! Sada priđi deblu i koristi /utovaridrva.', 'success')
end, false)

RegisterCommand('utovaridrva', function()
    if not isLumberjack() then return notify('Nisi zaposlen kao drvosječa.', 'error') end
    if loading or chopping then return end
    local index, dist = getNearestTree()
    if not index or dist > 4.0 or trees[index] ~= 'fallen' then
        return notify('Priđi oborenom stablu da utovariš drva.', 'error')
    end
    local veh = getJobTruck()
    if not veh then return notify('Službeni kamion mora biti blizu oborenog stabla.', 'error') end
    if not treeObjects[index] or not DoesEntityExist(treeObjects[index]) then createTree(index,true) end
    if not treeObjects[index] or not DoesEntityExist(treeObjects[index]) then return notify('Deblo nije učitano. Pokušaj ponovo.', 'error') end
    local started, reason = lib.callback.await('ub_jobs:server:woodStartLoad', false, index, NetworkGetNetworkIdFromEntity(veh))
    if not started then return notify(reason or 'Ne možeš utovariti drva.', 'error') end

    loading = true
    TaskStartScenarioInPlace(PlayerPedId(), 'PROP_HUMAN_BUM_BIN', 0, true)
    local success = lib.progressCircle({
        duration = cfg.loadSeconds * 1000,
        label = 'Utovaraš drva u kamion...',
        position = 'bottom',
        useWhileDead = false,
        canCancel = true,
        disable = { move = true, car = true, combat = true }
    })
    ClearPedTasks(PlayerPedId())
    loading = false
    if not success then
        TriggerServerEvent('ub_jobs:server:woodCancelLoad', index)
        return notify('Prekinuo si utovar.', 'error')
    end
    local done, result = lib.callback.await('ub_jobs:server:woodFinishLoad', false, index)
    if not done then return notify(result or 'Utovar nije potvrđen.', 'error') end
    notify(('Drva su utovarena! Kamion sada prevozi %d trupaca. Dobio si 3 komada drveta.'):format(result or 0), 'success')
end, false)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for i = 1, #cfg.forest do clearTreeObject(i) end
end)


-- Lokalni prikaz tereta; stanje se čita sa službenog vozila.
local cargoVisuals = {}
local cargo = cfg.cargo
local function clearCargoVisual(id)
    local entry = cargoVisuals[id]
    if not entry then return end
    for _, obj in ipairs(entry.objects) do if DoesEntityExist(obj) then DeleteEntity(obj) end end
    cargoVisuals[id] = nil
end
local function refreshCargoVisual(vehicle)
    if not DoesEntityExist(vehicle) or GetEntityModel(vehicle) ~= joaat(JobsConfig.List.drvosjeca.vehicle) then return end
    local id = NetworkGetNetworkIdFromEntity(vehicle)
    if id == 0 then return end
    local count = math.floor(math.max(0, math.min(tonumber(Entity(vehicle).state.ubWoodLogs) or 0, cfg.maxLogs)))
    local old = cargoVisuals[id]
    if old and old.count == count and old.vehicle == vehicle then return end
    clearCargoVisual(id)
    if count == 0 then return end
    local ok, loaded = pcall(loadModel, cargo.model)
    if not ok or not loaded or not DoesEntityExist(vehicle) then return end
    local entry = { vehicle = vehicle, count = count, objects = {} }
    cargoVisuals[id] = entry
    local mn, mx = GetModelDimensions(cargo.model)
    local rot = (mx.x - mn.x > mx.y - mn.y) and 90.0 or 0.0
    for i = 1, count do
        local layer = math.floor((i - 1) / 3)
        local x = ((i - 1) % 3 - 1) * cargo.spacing
        local obj = CreateObjectNoOffset(cargo.model, 0.0, 0.0, 0.0, false, false, false)
        if obj ~= 0 then
            SetEntityCollision(obj, false, false)
            AttachEntityToEntity(obj, vehicle, 0, x, cargo.y, cargo.z + layer * cargo.layerHeight, 0.0, 0.0, rot, false, false, false, false, 2, true)
            entry.objects[#entry.objects + 1] = obj
        end
    end
    SetModelAsNoLongerNeeded(cargo.model)
end
CreateThread(function()
    while true do
        local pos = GetEntityCoords(PlayerPedId())
        local seen = {}
        for _, v in ipairs(GetGamePool('CVehicle')) do
            if GetEntityModel(v) == joaat(JobsConfig.List.drvosjeca.vehicle) and #(GetEntityCoords(v) - pos) < 120.0 then
                local id = NetworkGetNetworkIdFromEntity(v)
                seen[id] = true
                refreshCargoVisual(v)
            end
        end
        for id in pairs(cargoVisuals) do if not seen[id] then clearCargoVisual(id) end end
        Wait(500)
    end
end)
-- Dvije narandžaste gurtne: proceduralne trake, bez dodatnog modela.
CreateThread(function()
    while true do
        local active = false
        local pos = GetEntityCoords(PlayerPedId())
        for _, e in pairs(cargoVisuals) do
            if DoesEntityExist(e.vehicle) and #(GetEntityCoords(e.vehicle) - pos) < 45.0 then
                active = true
                local top = cargo.z + math.floor((e.count - 1) / 3) * cargo.layerHeight + 0.22
                for _, offset in ipairs({-cargo.strapY, cargo.strapY}) do
                    for k = -3, 3 do
                        local y = cargo.y + offset + k * 0.009
                        local a = GetOffsetFromEntityInWorldCoords(e.vehicle, -0.72, y, cargo.z - 0.18)
                        local b = GetOffsetFromEntityInWorldCoords(e.vehicle, -0.64, y, top)
                        local c = GetOffsetFromEntityInWorldCoords(e.vehicle, 0.64, y, top)
                        local d = GetOffsetFromEntityInWorldCoords(e.vehicle, 0.72, y, cargo.z - 0.18)
                        DrawLine(a.x,a.y,a.z,b.x,b.y,b.z,235,125,25,255)
                        DrawLine(b.x,b.y,b.z,c.x,c.y,c.z,235,125,25,255)
                        DrawLine(c.x,c.y,c.z,d.x,d.y,d.z,235,125,25,255)
                    end
                end
            end
        end
        Wait(active and 0 or 250)
    end
end)
AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for id in pairs(cargoVisuals) do clearCargoVisual(id) end
end)

-- Istovar na bazi drvosječe: server prazni state bag, pa trupci nestaju svima.
RegisterCommand('istovaridrva', function()
    if not isLumberjack() then
        return notify('Moraš biti zaposlen kao drvosječa.', 'error')
    end
    local vehicle = getJobTruck()
    if not vehicle then
        return notify('Priđi svom službenom Bobcat XL kamionu.', 'error')
    end

    local ok, result = lib.callback.await(
        'ub_jobs:server:woodUnload',
        false,
        NetworkGetNetworkIdFromEntity(vehicle)
    )
    if not ok then
        return notify(result or 'Istovar nije uspio.', 'error')
    end

    notify(('Uspješno si istovario %d komada drveta. Teret je uklonjen s kamiona.'):format(result), 'success')
end, false)
