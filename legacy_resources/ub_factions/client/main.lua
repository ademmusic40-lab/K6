local AllTurfs = {}
local CurrentWar = nil
local TurfBlips = {}
local vanCargo = nil
local draftPoints = {}
local creatingTurf = false

local function PointInPolygon(pt, poly)
    local inside = false
    local j = #poly
    for i = 1, #poly do
        local xi, yi = poly[i].x, poly[i].y
        local xj, yj = poly[j].x, poly[j].y
        if ((yi > pt.y) ~= (yj > pt.y)) and (pt.x < (xj - xi) * (pt.y - yi) / ((yj - yi) + 0.0001) + xi) then
            inside = not inside
        end
        j = i
    end
    return inside
end

local function RebuildTurfBlips()
    for _, b in pairs(TurfBlips) do
        if DoesBlipExist(b) then RemoveBlip(b) end
    end
    TurfBlips = {}

    for id, t in pairs(AllTurfs) do
        local st = GangStyles[t.owner] or GangStyles.none
        local b = AddBlipForRadius(t.center_x, t.center_y, t.center_z, 85.0)
        SetBlipColour(b, st.blipColor)
        SetBlipAlpha(b, 140)
        SetBlipFlashes(b, CurrentWar ~= nil and CurrentWar.turfId == id)
        TurfBlips[id] = b
    end
end

RegisterNetEvent('ub_factions:client:syncTurfs', function(turfs, war)
    AllTurfs = turfs or {}
    CurrentWar = war
    RebuildTurfBlips()
end)

CreateThread(function()
    Wait(2500)
    TriggerServerEvent('ub_factions:server:requestTurfs')
end)

-- In-game kreator poligonalnih teritorija iz tačaka
RegisterCommand('kreirajteritoriju', function()
    creatingTurf = not creatingTurf
    draftPoints = {}
    lib.notify({
        title = 'Kreator Teritorija',
        description = creatingTurf and 'Mod uključen! Dodaj tačke sa /dodajtacku, pa /sacuvajteritoriju [Cijena] [Naziv]' or 'Mod ugašen.',
        type = 'inform'
    })
end, false)

RegisterCommand('dodajtacku', function()
    if not creatingTurf then return end
    local c = GetEntityCoords(PlayerPedId())
    draftPoints[#draftPoints + 1] = { x = c.x, y = c.y, z = c.z }
    lib.notify({ title = 'Tačka #' .. #draftPoints, description = 'Dodana tačka poligona.', type = 'success' })
end, false)

RegisterCommand('sacuvajteritoriju', function(_, args)
    if not creatingTurf or #draftPoints < 3 then return end
    local price = tonumber(args[1]) or 2500
    local name = table.concat(args, ' ', 2)
    if name == '' then name = 'Teritorija #' .. math.random(10, 99) end
    TriggerServerEvent('ub_factions:server:saveCreatedTurf', name, price, draftPoints)
    creatingTurf = false
    draftPoints = {}
end, false)

RegisterCommand('svercorg', function()
    SetNewWaypoint(ArmoryConfig.SmugglePickup.x, ArmoryConfig.SmugglePickup.y)
    lib.notify({ title = 'Šverc oružja', description = 'GPS označen! Idi kombijem na /kupioruzjeorg.', type = 'inform' })
end, false)

RegisterCommand('kupioruzjeorg', function(_, args)
    local wep = (args[1] or 'WEAPON_PISTOL'):upper()
    local qty = tonumber(args[2]) or 3
    if #(GetEntityCoords(PlayerPedId()) - ArmoryConfig.SmugglePickup) > 15.0 then return end
    TriggerServerEvent('ub_factions:server:buyOrgWeapons', wep, qty)
end, false)

RegisterNetEvent('ub_factions:client:giveVanCargo', function(wep, qty)
    vanCargo = { weapon = wep, qty = qty }
    lib.notify({ title = 'Utovareno', description = 'Vrati kombi u bazu i kucaj /istovarioruzje!', type = 'success' })
end)

RegisterCommand('istovarioruzje', function()
    if not vanCargo then return end
    local pData = (QBX and QBX.PlayerData)
    local g = pData and pData.gang and pData.gang.name or 'none'
    local base = ArmoryConfig.GangArmories[g]
    if base and #(GetEntityCoords(PlayerPedId()) - base) < 20.0 then
        TriggerServerEvent('ub_factions:server:depositArmoryCargo', vanCargo.weapon, vanCargo.qty)
        vanCargo = nil
        lib.notify({ title = 'Oružarnica', description = 'Oružje je prebačeno u sef organizacije!', type = 'success' })
    end
end, false)

RegisterNetEvent('ub_factions:client:mupWaypoint', function(coords)
    SetNewWaypoint(coords.x, coords.y)
end)

-- Crtanje linija poligona teritorija u prostoru i provjera zabrana tokom rata
CreateThread(function()
    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        local pCoords = GetEntityCoords(ped)

        if creatingTurf and #draftPoints > 0 then
            sleep = 0
            for i = 1, #draftPoints do
                local p1 = draftPoints[i]
                local p2 = draftPoints[(i % #draftPoints) + 1]
                DrawMarker(1, p1.x, p1.y, p1.z - 1.0, 0,0,0, 0,0,0, 0.5,0.5,2.0, 255,255,0,200, false,true,2,false,nil,nil,false)
                if #draftPoints > 1 then
                    DrawLine(p1.x, p1.y, p1.z + 0.5, p2.x, p2.y, p2.z + 0.5, 255, 255, 0, 255)
                end
            end
        end

        for id, t in pairs(AllTurfs) do
            if #(pCoords - vec3(t.center_x, t.center_y, t.center_z)) < 150.0 then
                sleep = 0
                local st = GangStyles[t.owner] or GangStyles.none
                local pts = t.points or {}
                for i = 1, #pts do
                    local p1 = pts[i]
                    local p2 = pts[(i % #pts) + 1]
                    DrawLine(p1.x, p1.y, p1.z + 0.4, p2.x, p2.y, p2.z + 0.4, st.rgb[1], st.rgb[2], st.rgb[3], 220)
                end

                if CurrentWar and CurrentWar.turfId == id and PointInPolygon(pCoords, pts) then
                    if GetPedArmour(ped) > 0 then SetPedArmour(ped, 0) end
                    local _, curWep = GetCurrentPedWeapon(ped, true)
                    if not TurfConfig.AllowedWeapons[curWep] then
                        SetCurrentPedWeapon(ped, GetHashKey('WEAPON_UNARMED'), true)
                    end
                end
            end
        end

        Wait(sleep)
    end
end)