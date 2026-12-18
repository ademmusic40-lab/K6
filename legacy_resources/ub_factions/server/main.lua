local Turfs = {}
local ActiveWar = nil
local PaydayAttacks = {}
local ArmoryCooldowns = {}

local function LoadTurfs()
    local rows = MySQL.query.await('SELECT * FROM ub_factions_turfs') or {}
    Turfs = {}
    for _, r in ipairs(rows) do
        r.points = json.decode(r.points) or {}
        Turfs[r.id] = r
    end
    TriggerClientEvent('ub_factions:client:syncTurfs', -1, Turfs, ActiveWar)
end

CreateThread(function() Wait(1500) LoadTurfs() end)
RegisterNetEvent('ub_factions:server:requestTurfs', function() TriggerClientEvent('ub_factions:client:syncTurfs', source, Turfs, ActiveWar) end)

exports('ResetPaydayTurfAttacks', function() PaydayAttacks = {} end)
exports('AddOrgBudget', function(gangName, amt) MySQL.update.await('UPDATE ub_factions_budgets SET budget = budget + ? WHERE gang_name = ?', { amt, gangName }) end)
exports('GetTurfAtCoords', function(c)
    for _, t in pairs(Turfs) do
        if #(vec3(c.x, c.y, c.z) - vec3(t.center_x, t.center_y, t.center_z)) < 85.0 then return t.owner, t.name end
    end
    return 'none', nil
end)

RegisterNetEvent('ub_factions:server:alertMup', function(title, msg, coords)
    for _, idStr in ipairs(GetPlayers()) do
        local id = tonumber(idStr)
        if exports.ub_jobs:IsServerPolice(id) then
            TriggerClientEvent('ox_lib:notify', id, { title = title, description = msg, type = 'error', duration = 10000 })
            if coords then TriggerClientEvent('ub_factions:client:mupWaypoint', id, coords) end
        end
    end
end)

RegisterNetEvent('ub_factions:server:saveCreatedTurf', function(name, price, pts)
    local src = source
    if not IsPlayerAceAllowed(src, 'command') or #pts < 3 then return end
    local sx, sy, sz = 0, 0, 0
    for _, v in ipairs(pts) do sx = sx + v.x sy = sy + v.y sz = sz + v.z end
    MySQL.insert.await('INSERT INTO ub_factions_turfs (name, owner, points, center_x, center_y, center_z, price) VALUES (?, "none", ?, ?, ?, ?, ?)', {
        name, json.encode(pts), sx / #pts, sy / #pts, sz / #pts, price
    })
    LoadTurfs()
end)

RegisterCommand('kupiteritoriju', function(src)
    local p = exports.qbx_core:GetPlayer(src)
    if not p or p.PlayerData.gang.name == 'none' or (p.PlayerData.gang.grade.level or 0) < 6 then return end
    local g = p.PlayerData.gang.name
    local c = GetEntityCoords(GetPlayerPed(src))
    for id, t in pairs(Turfs) do
        if t.owner == 'none' and #(c - vec3(t.center_x, t.center_y, t.center_z)) < 50.0 then
            local b = MySQL.single.await('SELECT budget FROM ub_factions_budgets WHERE gang_name = ?', { g })
            if not b or b.budget < t.price then return end
            MySQL.update.await('UPDATE ub_factions_budgets SET budget = budget - ? WHERE gang_name = ?', { t.price, g })
            MySQL.update.await('UPDATE ub_factions_turfs SET owner = ? WHERE id = ?', { g, id })
            LoadTurfs()
            return
        end
    end
end, false)

RegisterCommand('zauzmi', function(src)
    local p = exports.qbx_core:GetPlayer(src)
    if not p or p.PlayerData.gang.name == 'none' or ActiveWar then return end
    local att = p.PlayerData.gang.name
    if (PaydayAttacks[att] or 0) >= TurfConfig.MaxAttacksPerPayday then return end

    local c = GetEntityCoords(GetPlayerPed(src))
    for id, t in pairs(Turfs) do
        if t.owner ~= 'none' and t.owner ~= att and #(c - vec3(t.center_x, t.center_y, t.center_z)) < 50.0 then
            PaydayAttacks[att] = (PaydayAttacks[att] or 0) + 1
            ActiveWar = { turfId = id, attacker = att, defender = t.owner, attScore = 0, defScore = 0 }
            TriggerClientEvent('ub_factions:client:syncTurfs', -1, Turfs, ActiveWar)

            for _, idStr in ipairs(GetPlayers()) do
                local pid = tonumber(idStr)
                local gp = exports.qbx_core:GetPlayer(pid)
                local gName = gp and gp.PlayerData.gang and gp.PlayerData.gang.name or 'none'
                if gName == att or gName == t.owner then
                    TriggerClientEvent('ub_hud:client:setTurfHud', pid, {
                        zoneName = t.name, attacker = att, defender = t.owner, attScore = 0, defScore = 0, timeLeft = TurfConfig.DurationSeconds
                    })
                end
            end

            SetTimeout(TurfConfig.DurationSeconds * 1000, function()
                if ActiveWar and ActiveWar.turfId == id then
                    if ActiveWar.attScore > ActiveWar.defScore then
                        MySQL.update.await('UPDATE ub_factions_turfs SET owner = ? WHERE id = ?', { ActiveWar.attacker, id })
                    end
                    ActiveWar = nil
                    TriggerClientEvent('ub_hud:client:setTurfHud', -1, nil)
                    LoadTurfs()
                end
            end)
            return
        end
    end
end, false)

RegisterNetEvent('ub_factions:server:reportTurfKill', function(killerSrc)
    if not ActiveWar then return end
    local k = exports.qbx_core:GetPlayer(killerSrc)
    if not k then return end
    local kg = k.PlayerData.gang.name
    if kg == ActiveWar.attacker then ActiveWar.attScore = ActiveWar.attScore + 1
    elseif kg == ActiveWar.defender then ActiveWar.defScore = ActiveWar.defScore + 1 end
    TriggerClientEvent('ub_hud:client:updateTurfHudScore', -1, ActiveWar.attScore, ActiveWar.defScore)
end)

RegisterNetEvent('ub_factions:server:buyOrgWeapons', function(wep, qty)
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    if not p or p.PlayerData.gang.name == 'none' then return end
    local g = p.PlayerData.gang.name
    local price = 500
    for _, w in ipairs(ArmoryConfig.WeaponPrices) do if w.weapon == wep then price = w.price break end end
    local total = price * qty
    local b = MySQL.single.await('SELECT budget FROM ub_factions_budgets WHERE gang_name = ?', { g })
    if not b or b.budget < total then return end
    MySQL.update.await('UPDATE ub_factions_budgets SET budget = budget - ? WHERE gang_name = ?', { total, g })
    TriggerClientEvent('ub_factions:client:giveVanCargo', src, wep, qty)
end)

RegisterNetEvent('ub_factions:server:depositArmoryCargo', function(wep, qty)
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    if not p or p.PlayerData.gang.name == 'none' then return end
    MySQL.query.await('INSERT INTO ub_factions_armory (gang_name, weapon_name, stock) VALUES (?,?,?) ON DUPLICATE KEY UPDATE stock = stock + VALUES(stock)', {
        p.PlayerData.gang.name, wep, qty
    })
end)

RegisterNetEvent('ub_factions:server:withdrawArmoryWeapon', function(wep)
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    if not p or p.PlayerData.gang.name == 'none' then return end
    local cid = p.PlayerData.citizenid
    if ArmoryCooldowns[cid] and os.time() - ArmoryCooldowns[cid] < ArmoryConfig.WithdrawCooldown then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Oružarnica', description = 'Cooldown 450s nije istekao!', type = 'error' })
    end
    local g = p.PlayerData.gang.name
    local row = MySQL.single.await('SELECT stock FROM ub_factions_armory WHERE gang_name = ? AND weapon_name = ?', { g, wep })
    if not row or row.stock < 1 then return end
    MySQL.update.await('UPDATE ub_factions_armory SET stock = stock - 1 WHERE gang_name = ? AND weapon_name = ?', { g, wep })
    ArmoryCooldowns[cid] = os.time()
    exports.ox_inventory:AddItem(src, wep:lower(), 1)
end)