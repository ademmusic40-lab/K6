local cfg = DrvosjecaConfig
local treeState, chopSessions, loadSessions = {}, {}, {}
local toolCooldown, toolGranted = {}, {}
local cargo,unloading={},{}
function GetWoodCargo(v) return cargo[v] or 0 end
function ClearWoodCargo(v)
 cargo[v]=nil
 if DoesEntityExist(v) then Entity(v).state:set('ubWoodLogs',0,true) end
end
local function setCargo(v,n)
 cargo[v]=n>0 and n or nil
 Entity(v).state:set('ubWoodLogs',n,true)
end

for i = 1, #cfg.forest do treeState[i] = 'standing' end

local function notify(src, msg, typ)
    TriggerClientEvent('ox_lib:notify', src, { title = 'Drvosječa', description = msg, type = typ or 'inform' })
end

local function isLumberjack(src)
    return IsCurrentJobSession(src,'drvosjeca') and CheckJobLicense(src,'drvosjeca')
end

local function getPlayerCoords(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 or GetEntityHealth(ped)<=0 or GetPlayerRoutingBucket(src)~=0 or GetVehiclePedIsIn(ped,false)~=0 then return nil end
    return GetEntityCoords(ped)
end

local function nearPoint(src, point, radius)
    local pos = getPlayerCoords(src)
    if not pos then return false end
    local dx, dy = pos.x - point.x, pos.y - point.y
    return (dx * dx + dy * dy) <= (radius * radius)
end

local function getTruck(src, netId)
    local veh = netId and NetworkGetEntityFromNetworkId(tonumber(netId)) or 0
    if veh == 0 or not DoesEntityExist(veh) or GetEntityModel(veh) ~= joaat(JobsConfig.List.drvosjeca.vehicle) then return nil end
    if not IsPlayersJobVehicle(src, veh) then return nil end
    local playerPos = getPlayerCoords(src)
    if not playerPos or #(playerPos - GetEntityCoords(veh)) > cfg.vehicleDistance then return nil end
    return veh
end

local function broadcast(index, state)
    treeState[index] = state
    TriggerClientEvent('ub_jobs:client:woodState', -1, index, state)
end

RegisterNetEvent('ub_jobs:server:woodRequestSync', function()
    if UBJobMapReady and not UBJobMapReady() then return end
    TriggerClientEvent('ub_jobs:client:woodSync', source, treeState)
end)

lib.callback.register('ub_jobs:server:woodTakeTool', function(src, netId)
    if not isLumberjack(src) then return false, 'Moraš biti zaposlen kao drvosječa.' end
    local veh = getTruck(src, netId)
    if not veh then return false, 'Moraš biti pored službenog Bobcat XL kamiona.' end
    local pedPos = getPlayerCoords(src)
    local pos = GetEntityCoords(veh)
    local heading = math.rad(GetEntityHeading(veh))
    local rear = vector3(pos.x + math.sin(heading) * 2.5, pos.y - math.cos(heading) * 2.5, pos.z)
    if not pedPos or #(pedPos - rear) > 5.0 then return false, 'Alat preuzimaš kod zadnjeg dijela kamiona.' end
    if toolCooldown[src] and os.time() - toolCooldown[src] < 2 then return false, 'Sačekaj trenutak.' end
    toolCooldown[src] = os.time()
    toolGranted[src] = true
    return true
end)

lib.callback.register('ub_jobs:server:woodStartChop', function(src, index)
    index = tonumber(index)
    if not isLumberjack(src) then return false, 'Nisi zaposlen kao drvosječa.' end
    if not index or not cfg.forest[index] then return false, 'Neispravno stablo.' end
    if not toolGranted[src] then return false, 'Prvo preuzmi sjekiru kod službenog kamiona (/sjekira).' end
    if treeState[index] ~= 'standing' then return false, 'Stablo nije dostupno.' end
    if not nearPoint(src, cfg.forest[index], cfg.interactDistance + 1.5) then return false, 'Predaleko si od stabla.' end
    if chopSessions[src] or loadSessions[src] then return false, 'Već obavljaš radnju.' end
    treeState[index] = 'chopping'
    chopSessions[src] = { index = index, started = GetGameTimer() }
    TriggerClientEvent('ub_jobs:client:woodState', -1, index, 'chopping')
    return true
end)

lib.callback.register('ub_jobs:server:woodFinishChop', function(src, index)
    local session = chopSessions[src]
    index = tonumber(index)
    if not session or session.index ~= index or not isLumberjack(src) or chopSessions[src]~=session then return false, 'Nema aktivne sječe.' end
    if GetGameTimer() - session.started < cfg.chopSeconds*1000 then return false, 'Sječa nije trajala dovoljno dugo.' end
    if not nearPoint(src, cfg.forest[index], cfg.interactDistance + 2.0) then return false, 'Udaljio si se od stabla.' end
    chopSessions[src] = nil
    broadcast(index, 'fallen')
    SetTimeout(cfg.respawnSeconds * 1000, function()
        if treeState[index] == 'fallen' then broadcast(index, 'standing') end
    end)
    return true
end)

RegisterNetEvent('ub_jobs:server:woodCancelChop', function(index)
    local src = source
    local session = chopSessions[src]
    if session and session.index == tonumber(index) then
        chopSessions[src] = nil
        broadcast(session.index, 'standing')
    end
end)

lib.callback.register('ub_jobs:server:woodStartLoad', function(src, index, netId)
    index = tonumber(index)
    if not isLumberjack(src) then return false, 'Nisi zaposlen kao drvosječa.' end
    if not index or treeState[index] ~= 'fallen' then return false, 'Stablo nije oboreno ili je već utovareno.' end
    if not nearPoint(src, cfg.forest[index], 5.0) then return false, 'Moraš biti pored oborenog stabla.' end
    local veh = getTruck(src, netId)
    if not veh then return false, 'Službeni kamion mora biti blizu stabla.' end
    if GetWoodCargo(veh) + cfg.logsPerTree > cfg.maxLogs then return false, 'Tovarni prostor je pun. Istovari drva u bazi.' end
    if loadSessions[src] or chopSessions[src] then return false, 'Već obavljaš radnju.' end
    treeState[index] = 'loading'
    loadSessions[src] = { index = index, started = GetGameTimer(), netId = tonumber(netId) }
    TriggerClientEvent('ub_jobs:client:woodState', -1, index, 'loading')
    return true
end)

lib.callback.register('ub_jobs:server:woodFinishLoad', function(src, index)
    local session = loadSessions[src]
    index = tonumber(index)
    if not session or session.index ~= index or not isLumberjack(src) or loadSessions[src]~=session then return false, 'Nema aktivnog utovara.' end
    if GetGameTimer() - session.started < cfg.loadSeconds*1000 then return false, 'Utovar nije trajao dovoljno dugo.' end
    if not nearPoint(src, cfg.forest[index], 5.0) or not getTruck(src, session.netId) then return false, 'Moraš ostati pored stabla i službenog kamiona.' end
    local vehicle = NetworkGetEntityFromNetworkId(session.netId)
    if vehicle == 0 or not DoesEntityExist(vehicle) or not IsPlayersJobVehicle(src, vehicle) then
        loadSessions[src] = nil
        broadcast(index, 'fallen')
        return false, 'Službeni kamion više nije dostupan.'
    end
    if GetWoodCargo(vehicle) + cfg.logsPerTree > cfg.maxLogs then
        loadSessions[src] = nil
        broadcast(index, 'fallen')
        return false, 'Tovarni prostor je pun.'
    end
    -- Cargo is the authoritative truck load, not an extra tradable inventory copy.
    local total=GetWoodCargo(vehicle)+cfg.logsPerTree
    setCargo(vehicle,total)
    loadSessions[src] = nil
    broadcast(index, 'loaded')
    SetTimeout(cfg.respawnSeconds * 1000, function()
        if treeState[index] == 'loaded' then broadcast(index, 'standing') end
    end)
    return true, total
end)

RegisterNetEvent('ub_jobs:server:woodCancelLoad', function(index)
    local src = source
    local session = loadSessions[src]
    if session and session.index == tonumber(index) then
        loadSessions[src] = nil
        broadcast(session.index, 'fallen')
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    if chopSessions[src] then broadcast(chopSessions[src].index, 'standing') end
    if loadSessions[src] then broadcast(loadSessions[src].index, 'fallen') end
    chopSessions[src], loadSessions[src], toolCooldown[src], toolGranted[src] = nil, nil, nil, nil
end)

AddEventHandler('ub_jobs:server:jobEnded', function(src)
    if not src then return end
    toolGranted[src] = nil
    if chopSessions[src] then
        broadcast(chopSessions[src].index, 'standing')
        chopSessions[src] = nil
    end
    if loadSessions[src] then
        broadcast(loadSessions[src].index, 'fallen')
        loadSessions[src] = nil
    end
end)


-- Istovar drveta u bazi: uklanja teret sa službenog vozila.
lib.callback.register('ub_jobs:server:woodUnload', function(src, netId)
    if not isLumberjack(src) then
        return false, 'Moraš biti zaposlen kao drvosječa.'
    end

    local jobCfg = JobsConfig.List and JobsConfig.List.drvosjeca
    if not jobCfg or not jobCfg.base or not nearPoint(src, jobCfg.base, 12.0) then
        return false, 'Istovar je moguć samo u bazi drvosječe.'
    end

    local veh = getTruck(src, netId)
    if not veh then
        return false, 'Moraš koristiti svoj službeni Bobcat XL kamion.'
    end

    local logs = GetWoodCargo(veh)
    if logs <= 0 then
        return false, 'Kamion nema utovarenih drva.'
    end

    if unloading[veh] then return false,'Istovar je već u toku.' end
    unloading[veh]=true
    local ok,paid=pcall(PayJobServer,src,'drvosjeca',math.floor(logs/cfg.logsPerTree)*jobCfg.taskPay,'wood',logs)
    unloading[veh]=nil
    if not ok or not paid then return false,'Zarada nije potvrđena; pokušaj kasnije.' end
    if DoesEntityExist(veh) then setCargo(veh,0) else cargo[veh]=nil end
    return true, logs
end)

CreateThread(function()
 while true do
  Wait(500)
  for src,q in pairs(chopSessions) do
   if not IsCurrentJobSession(src,'drvosjeca') or not nearPoint(src,cfg.forest[q.index],cfg.interactDistance+2.0) or GetGameTimer()-q.started>(cfg.chopSeconds+15)*1000 then
    chopSessions[src]=nil; broadcast(q.index,'standing')
   end
  end
  for src,q in pairs(loadSessions) do
   if not IsCurrentJobSession(src,'drvosjeca') or not nearPoint(src,cfg.forest[q.index],5.0) or not getTruck(src,q.netId) or GetGameTimer()-q.started>(cfg.loadSeconds+15)*1000 then
    loadSessions[src]=nil; broadcast(q.index,'fallen')
   end
  end
  for v,n in pairs(cargo) do if not DoesEntityExist(v) then cargo[v]=nil elseif Entity(v).state.ubWoodLogs~=n then Entity(v).state:set('ubWoodLogs',n,true) end end
 end
end)
function HasWoodWork(src)return chopSessions[src]~=nil or loadSessions[src]~=nil or unloading[src]~=nil end
