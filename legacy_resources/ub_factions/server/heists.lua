local HeistCooldowns = { bank = 0, jewelry = 0 }

lib.callback.register('ub_factions:server:startHeist', function(src, heistType)
    local p = exports.qbx_core:GetPlayer(src)
    if not p or not p.PlayerData.gang or p.PlayerData.gang.name == 'none' then return false, 'Samo za bande!' end
    local mup = 0
    for _, idStr in ipairs(GetPlayers()) do if exports.ub_jobs:IsServerPolice(tonumber(idStr)) then mup = mup + 1 end end
    if mup < 2 then return false, 'Potrebna su min. 2 online MUP-a!' end
    if (os.time() - (HeistCooldowns[heistType] or 0)) < 3600 then return false, 'Sef je nedavno opljačkan!' end

    HeistCooldowns[heistType] = os.time()
    local title = (heistType == 'bank') and 'PLJAČKA GLAVNE BANKE!' or 'PLJAČKA JUVELIRNICE!'
    TriggerClientEvent('ub_core:client:addWanted', src, (heistType == 'bank') and 5 or 4, title)
    TriggerEvent('ub_factions:server:alertMup', title, 'Banda pljačka objekat!')
    return true, 'Pljačka započeta! Ostani 60s dok se sef otvori!'
end)

RegisterNetEvent('ub_factions:server:finishHeist', function(heistType)
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    if not p or p.PlayerData.gang.name == 'none' then return end
    if heistType == 'bank' then
        local loot = math.random(1200, 2200)
        local cut = math.floor(loot * 0.4)
        p.Functions.AddMoney('cash', loot - cut, 'ub-bank-heist')
        exports.ub_factions:AddOrgBudget(p.PlayerData.gang.name, cut)
    else
        p.Functions.AddMoney('cash', math.random(600, 1100), 'ub-jewel-heist')
        MySQL.update.await('UPDATE ub_players_meta SET diamonds = diamonds + ? WHERE citizenid = ?', { math.random(2, 4), p.PlayerData.citizenid })
    end
end)