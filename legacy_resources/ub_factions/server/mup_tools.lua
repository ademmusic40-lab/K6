local ServerRadars = {}
local ActiveWarrants = {}

RegisterNetEvent('ub_factions:server:syncStinger', function(netId, coords)
    if exports.ub_jobs:IsServerPolice(source) then TriggerClientEvent('ub_factions:client:addStingerZone', -1, netId, coords) end
end)

RegisterNetEvent('ub_factions:server:registerSpeedRadar', function(coords, limit)
    local src = source
    if not exports.ub_jobs:IsServerPolice(src) then return end
    limit = math.max(30, math.min(200, math.floor(tonumber(limit) or 80)))
    ServerRadars[#ServerRadars + 1] = { ownerSrc = src, coords = coords, limit = limit }
    TriggerClientEvent('ub_factions:client:syncRadars', -1, ServerRadars)
end)

RegisterNetEvent('ub_factions:server:removeMyRadars', function()
    local src = source
    for i = #ServerRadars, 1, -1 do if ServerRadars[i].ownerSrc == src then table.remove(ServerRadars, i) end end
    TriggerClientEvent('ub_factions:client:syncRadars', -1, ServerRadars)
end)

local RadarCooldown = {}

-- Server sam računa brzinu i najbliži radar (klijent više ne šalje brzinu/limit)
RegisterNetEvent('ub_factions:server:radarFinePlayer', function()
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    if not p or exports.ub_jobs:IsServerPolice(src) then return end
    if RadarCooldown[src] and (os.time() - RadarCooldown[src]) < 30 then return end

    local ped = GetPlayerPed(src)
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 or GetPedInVehicleSeat(veh, -1) ~= ped then return end
    local pc = GetEntityCoords(ped)

    local radar
    for _, r in ipairs(ServerRadars) do
        if #(pc - vec3(r.coords.x, r.coords.y, r.coords.z)) < 40.0 then radar = r break end
    end
    if not radar then return end

    local speed = math.floor(GetEntitySpeed(veh) * 3.6)
    local limit = radar.limit
    if speed <= limit + 5 then return end
    RadarCooldown[src] = os.time()

    local over = speed - limit
    local fine = (over >= 60) and 220 or ((over >= 40) and 120 or 60)
    if over >= 60 then TriggerClientEvent('ub_core:client:addWanted', src, 1, 'Ekstremna brzina na radaru!') end
    p.Functions.RemoveMoney('bank', fine, 'ub-radar')
    local plate = (GetVehicleNumberPlateText(veh) or ''):gsub('%s+', '')
    TriggerClientEvent('ox_lib:notify', src, { title = 'RADAR KAZNA!', description = string.format('%d/%d km/h [%s] | -$%d sa banke', speed, limit, plate, fine), type = 'error' })
    local officer = exports.qbx_core:GetPlayer(radar.ownerSrc)
    if officer then officer.Functions.AddMoney('bank', math.floor(fine * 0.25), 'ub-radar-bonus') end
end)

lib.callback.register('ub_factions:server:checkCitizenRecord', function(src, targetId)
    if not exports.ub_jobs:IsServerPolice(src) then return nil end
    local target = exports.qbx_core:GetPlayer(targetId)
    if not target then return nil end
    local cid = target.PlayerData.citizenid
    local lic = MySQL.single.await('SELECT * FROM ub_licenses WHERE citizenid = ?', { cid }) or {}
    local warrant = ActiveWarrants[cid]
    local wl = GetPlayerWantedLevel(GetPlayerPed(targetId))
    return {
        fullName = target.PlayerData.charinfo.firstname .. '_' .. target.PlayerData.charinfo.lastname,
        level = exports.ub_core:GetPlayerLevelByCid(cid) or 1,
        phone = target.PlayerData.charinfo.phone or 'Nema',
        cat_a = lic.cat_a == 1, cat_b = lic.cat_b == 1, cat_c = lic.cat_c == 1, boat = lic.boat == 1, flight = lic.flight == 1,
        wantedLevel = wl, wantedReason = warrant and warrant.reason or (wl > 0 and 'Aktivna potjera' or 'Čist dosije')
    }
end)

RegisterNetEvent('ub_factions:server:issueWarrant', function(targetId, stars, reason)
    local src = source
    if not exports.ub_jobs:IsServerPolice(src) then return end
    local target = exports.qbx_core:GetPlayer(targetId)
    if not target then return end
    ActiveWarrants[target.PlayerData.citizenid] = { stars = stars, reason = reason }
    TriggerClientEvent('ub_factions:client:setWantedDirect', targetId, stars, reason)
end)

RegisterNetEvent('ub_factions:server:clearWarrant', function(targetId)
    local src = source
    if not exports.ub_jobs:IsServerPolice(src) then return end
    local target = exports.qbx_core:GetPlayer(targetId)
    if target then ActiveWarrants[target.PlayerData.citizenid] = nil TriggerClientEvent('ub_factions:client:setWantedDirect', targetId, 0, '') end
end)

RegisterCommand('potjernica', function(src, args)
    if exports.ub_jobs:IsServerPolice(src) and args[1] and args[3] then
        TriggerEvent('ub_factions:server:issueWarrant', tonumber(args[1]), tonumber(args[2]) or 1, table.concat(args, ' ', 3))
    end
end, false)