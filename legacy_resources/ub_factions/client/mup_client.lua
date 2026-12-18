-- ub_factions / client / mup_client.lua
-- Klijentski dio MUP alata: šiljci, radari, barikade, potjernice, /provjeri.
-- (Prije su ovi eventi slani, ali nikad primljeni, a serverski kod je ležao u client folderu.)

local Stingers = {}      -- { coords, expires }
local Radars = {}
local MyProps = {}       -- barikade/šiljci koje sam postavio
local burstCooldown = {}

local function IsPolice() return exports.ub_jobs:IsPlayerPolice() end

local function RequireMup()
    if not IsPolice() then
        lib.notify({ title = 'MUP', description = 'Ova komanda je samo za MUP.', type = 'error' })
        return false
    end
    return true
end

local function PlaceProp(model, dist)
    local ped = PlayerPedId()
    local hash = joaat(model)
    lib.requestModel(hash)
    local c = GetOffsetFromEntityInWorldCoords(ped, 0.0, dist or 3.0, 0.0)
    local obj = CreateObject(hash, c.x, c.y, c.z, true, true, false)
    PlaceObjectOnGroundProperly(obj)
    SetEntityHeading(obj, GetEntityHeading(ped))
    FreezeEntityPosition(obj, true)
    MyProps[#MyProps + 1] = obj
    return obj
end

-- ŠILJCI ------------------------------------------------------------------------
RegisterCommand('siljci', function()
    if not RequireMup() then return end
    local obj = PlaceProp('p_ld_stinger_s', 4.0)
    TriggerServerEvent('ub_factions:server:syncStinger', NetworkGetNetworkIdFromEntity(obj), GetEntityCoords(obj))
    lib.notify({ title = 'MUP', description = 'Šiljci postavljeni. Uklanjanje: /uklonibarikadu', type = 'success' })
end, false)

RegisterNetEvent('ub_factions:client:addStingerZone', function(netId, coords)
    Stingers[#Stingers + 1] = { coords = vec3(coords.x, coords.y, coords.z), expires = GetGameTimer() + 10 * 60 * 1000 }
end)

CreateThread(function()
    while true do
        local sleep = 1000
        if #Stingers > 0 then
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            local now = GetGameTimer()
            for i = #Stingers, 1, -1 do
                if Stingers[i].expires < now then table.remove(Stingers, i) end
            end
            if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
                local vc = GetEntityCoords(veh)
                for _, s in ipairs(Stingers) do
                    if #(vc - s.coords) < 3.2 and (not burstCooldown[veh] or now - burstCooldown[veh] > 5000) then
                        burstCooldown[veh] = now
                        for tyre = 0, 5 do SetVehicleTyreBurst(veh, tyre, true, 1000.0) end
                    end
                end
                sleep = 100
            end
        end
        Wait(sleep)
    end
end)

-- BARIKADE ------------------------------------------------------------------------
RegisterCommand('barikada', function()
    if not RequireMup() then return end
    PlaceProp('prop_barrier_work06a', 3.0)
    lib.notify({ title = 'MUP', description = 'Barikada postavljena.', type = 'success' })
end, false)

RegisterCommand('uklonibarikadu', function()
    if not RequireMup() then return end
    local pc = GetEntityCoords(PlayerPedId())
    for i = #MyProps, 1, -1 do
        local o = MyProps[i]
        if not DoesEntityExist(o) then
            table.remove(MyProps, i)
        elseif #(GetEntityCoords(o) - pc) < 6.0 then
            DeleteEntity(o)
            table.remove(MyProps, i)
            return lib.notify({ title = 'MUP', description = 'Uklonjeno.', type = 'success' })
        end
    end
    lib.notify({ title = 'MUP', description = 'Nema tvojih barikada/šiljaka u blizini.', type = 'error' })
end, false)

-- RADARI ---------------------------------------------------------------------------
RegisterCommand('radar', function(_, args)
    if not RequireMup() then return end
    local limit = tonumber(args[1]) or 80
    TriggerServerEvent('ub_factions:server:registerSpeedRadar', GetEntityCoords(PlayerPedId()), limit)
    lib.notify({ title = 'MUP', description = ('Radar postavljen (limit %d km/h).'):format(limit), type = 'success' })
end, false)

RegisterCommand('ukloniradar', function()
    if not RequireMup() then return end
    TriggerServerEvent('ub_factions:server:removeMyRadars')
    lib.notify({ title = 'MUP', description = 'Tvoji radari su uklonjeni.', type = 'success' })
end, false)

RegisterNetEvent('ub_factions:client:syncRadars', function(list) Radars = list or {} end)

CreateThread(function()
    while true do
        local sleep = 1500
        if #Radars > 0 and not IsPolice() then
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
                local vc = GetEntityCoords(veh)
                local kmh = GetEntitySpeed(veh) * 3.6
                for _, r in ipairs(Radars) do
                    if #(vc - vec3(r.coords.x, r.coords.y, r.coords.z)) < 35.0 and kmh > (r.limit or 80) + 5 then
                        TriggerServerEvent('ub_factions:server:radarFinePlayer')
                        break
                    end
                end
                sleep = 250
            end
        end
        Wait(sleep)
    end
end)

-- POTJERNICE ---------------------------------------------------------------------------
RegisterNetEvent('ub_factions:client:setWantedDirect', function(stars, reason)
    stars = math.max(0, math.min(5, tonumber(stars) or 0))
    SetPlayerWantedLevel(PlayerId(), stars, false)
    SetPlayerWantedLevelNow(PlayerId(), false)
    if stars > 0 then
        lib.notify({ title = 'Potjernica', description = ('Raspisana potjernica (%d★): %s'):format(stars, tostring(reason or '')), type = 'error' })
    else
        lib.notify({ title = 'Potjernica', description = 'Potjernica je skinuta.', type = 'success' })
    end
end)

-- /provjeri [ID] -----------------------------------------------------------------------------
RegisterCommand('provjeri', function(_, args)
    if not RequireMup() then return end
    local tid = tonumber(args[1])
    if not tid then return lib.notify({ title = 'MUP', description = 'Upotreba: /provjeri [ID]', type = 'error' }) end
    local r = lib.callback.await('ub_factions:server:checkCitizenRecord', false, tid)
    if not r then return lib.notify({ title = 'MUP', description = 'Igrač nije pronađen.', type = 'error' }) end
    local function yn(v) return v and '✅' or '❌' end
    lib.registerContext({
        id = 'ub_mup_record', title = 'Dosije: ' .. r.fullName,
        options = {
            { title = ('Level %d  |  Tel: %s'):format(r.level, r.phone), icon = 'id-card' },
            { title = ('Dozvole: A %s  B %s  C %s  Plovilo %s  Pilot %s'):format(yn(r.cat_a), yn(r.cat_b), yn(r.cat_c), yn(r.boat), yn(r.flight)), icon = 'car' },
            { title = ('Tražen: %d★'):format(r.wantedLevel or 0), description = r.wantedReason, icon = 'triangle-exclamation' }
        }
    })
    lib.showContext('ub_mup_record')
end, false)
