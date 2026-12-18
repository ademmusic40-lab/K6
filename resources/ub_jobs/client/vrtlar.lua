local ubDialog = UBUI or lib
-- ub_jobs / client / vrtlar.lua
-- VRTLAR: izaberi teren (/kosi), vozi kosilicu po travi, prati pokrivenost, predaj posao.

local VR = JobsConfig.Vrtlar
local mow = nil   -- { terrain, cells = {}, total, covered, lastCheck }

local function HudTask(data) TriggerEvent('ub_hud:client:setTask', data) end

local function CellKey(ix, iy) return ix .. ':' .. iy end

local function BuildTerrain(t)
    -- koliko ćelija mreže pada unutar kruga terena
    local total = 0
    local n = math.ceil(t.radius / VR.CellSize)
    for ix = -n, n do
        for iy = -n, n do
            local cx, cy = ix * VR.CellSize, iy * VR.CellSize
            if (cx * cx + cy * cy) <= (t.radius * t.radius) then total = total + 1 end
        end
    end
    return total
end

local function StopMow(msg)
    if not mow then return end
    mow = nil
    TriggerServerEvent('ub_jobs:server:cancelMow')
    HudTask(nil)
    if msg then lib.notify({ title = 'Vrtlar', description = msg, type = 'inform' }) end
end

RegisterCommand('kosi', function()
    if GetCurrentUbJob() ~= 'vrtlar' then
        return lib.notify({ title = 'Vrtlar', description = 'Nisi zaposlen kao vrtlar! Kucaj /poslovi.', type = 'error' })
    end
    if mow then
        return lib.notify({ title = 'Vrtlar', description = 'Već kosiš teren. (/otkazikosenje)', type = 'warning' })
    end

    local terrains = lib.callback.await('ub_jobs:server:getTerrains', false) or {}
    if #terrains == 0 then
        return lib.notify({ title = 'Vrtlar', description = 'Nema definisanih terena.', type = 'error' })
    end
    table.sort(terrains, function(a, b) return a.area < b.area end)

    local options = {}
    for _, t in ipairs(terrains) do
        options[#options + 1] = {
            title = string.format('%s — %s teren', t.name, t.class),
            description = string.format('Površina: %d m²  |  Plata do: $%d', t.area, t.pay),
            icon = 'seedling',
            onSelect = function()
                local info = lib.callback.await('ub_jobs:server:startMow', false, t.id)
                if not info then
                    return lib.notify({ title = 'Vrtlar', description = 'Teren nije dostupan.', type = 'error' })
                end
                mow = { terrain = info, cells = {}, covered = 0, total = BuildTerrain(info), started = GetGameTimer() }
                SetNewWaypoint(info.x, info.y)
                lib.notify({ title = 'Vrtlar', description = 'Dođi do terena kosilicom i pokosi ga (cilj ' .. math.floor(VR.TargetCoverage * 100) .. '%).', type = 'success' })
            end
        }
    end
    ubDialog.registerContext({ id = 'ub_vrtlar_menu', title = '🌱 Vrtlar — izaberi teren', options = options })
    ubDialog.showContext('ub_vrtlar_menu')
end, false)

RegisterCommand('otkazikosenje', function() StopMow('Košenje otkazano.') end, false)

AddEventHandler('ub_jobs:client:jobChanged', function(jKey)
    if mow and jKey ~= 'vrtlar' then StopMow() end
end)

RegisterNetEvent('ub_jobs:client:mowCoverage',function(covered,total)if mow then mow.covered=covered;mow.total=total end end)

CreateThread(function()
    local lastTick = 0
    while true do
        local sleep = 1000
        if mow then
            local t = mow.terrain
            local ped = PlayerPedId()
            local p = GetEntityCoords(ped)
            local dx, dy = p.x - t.x, p.y - t.y
            local dist = math.sqrt(dx * dx + dy * dy)
            local veh = GetVehiclePedIsIn(ped, false)
            local inMower = veh ~= 0 and GetEntityModel(veh) == joaat('mower')

            if dist < t.radius + 80.0 then
                sleep = 0
                -- obruč terena
                local gz = select(2, GetGroundZFor_3dCoord(t.x, t.y, t.z + 50.0, false)) or t.z
                DrawMarker(1, t.x, t.y, (gz or t.z) - 1.0, 0,0,0, 0,0,0, t.radius * 2.0, t.radius * 2.0, 1.2, 60,200,90,45, false,false,2,false,nil,nil,false)
            end

            local cov = math.min(1.0, mow.covered / math.max(1, mow.total))
            local pct = math.floor(cov * 100)
            local sub
            if not inMower then sub = 'Sjedi u kosilicu!'
            elseif dist > t.radius then sub = string.format('Idi na teren (%d m)', math.floor(dist - t.radius))
            else sub = string.format('Pokošeno: %d%% (cilj %d%%)', pct, math.floor(VR.TargetCoverage * 100)) end
            HudTask({ title = 'Vrtlar — ' .. t.name, sub = sub, progress = pct, extra = string.format('Plata do $%d', t.pay) })

            if cov >= VR.TargetCoverage and inMower and dist <= t.radius and GetGameTimer()-lastTick>3000 then
                lastTick=GetGameTimer()
                local ok=lib.callback.await('ub_jobs:server:finishMow',false)
                if ok then mow=nil;HudTask(nil);lib.notify({title='Vrtlar',description='Teren je pokošen! Zarada ide na payday.',type='success'}) end
            end
        end
        Wait(sleep)
    end
end)
