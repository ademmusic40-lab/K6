local ActiveMatches = {}

lib.callback.register('ub_minigames:server:paySoloEntry', function(src, fee)
    local p = exports.qbx_core:GetPlayer(src)
    if not p or (p.PlayerData.money.cash or 0) < fee then return false end
    p.Functions.RemoveMoney('cash', fee, 'ub-minigame-fee')
    return true
end)

RegisterNetEvent('ub_minigames:server:finishSoloGame', function(label, won)
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return end
    if won then
        p.Functions.AddMoney('cash', 95, 'ub-minigame-win')
        TriggerClientEvent('ox_lib:notify', src, { title = label, description = 'Pobijedio si NPC-a (+$95)!', type = 'success' })
    else
        TriggerClientEvent('ox_lib:notify', src, { title = label, description = 'Izgubio si partiju (-$50).', type = 'error' })
    end
end)

RegisterNetEvent('ub_minigames:server:finishRange', function(hits)
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return end
    if hits >= 4 then
        p.Functions.AddMoney('cash', 110, 'ub-range-win')
        TriggerClientEvent('ox_lib:notify', src, { title = 'Streljana', description = string.format('Pogodio si %d/5 meta (+$110)!', hits), type = 'success' })
    else
        TriggerClientEvent('ox_lib:notify', src, { title = 'Streljana', description = string.format('Pogodio si %d/5 meta (potrebno 4).', hits), type = 'error' })
    end
end)

RegisterNetEvent('ub_minigames:server:challengePlayer', function(gameType, gameLabel, targetId, bet)
    local src = source
    if src == targetId or bet < 10 then return end
    local p1, p2 = exports.qbx_core:GetPlayer(src), exports.qbx_core:GetPlayer(targetId)
    if not p1 or not p2 then return end

    local lvl = exports.ub_core:GetPlayerLevelByCid(p1.PlayerData.citizenid) or 1
    local maxBet = exports.ub_core:GetEconomy().CasinoMaxBetByLevel[math.min(5, lvl)] or 200
    if bet > maxBet then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(GetPlayerPed(targetId))) > 8.0 then return end

    local cName = p1.PlayerData.charinfo.firstname .. '_' .. p1.PlayerData.charinfo.lastname
    TriggerClientEvent('ub_minigames:client:receiveChallenge', targetId, src, cName, gameType, gameLabel, bet)
end)

RegisterNetEvent('ub_minigames:server:acceptChallenge', function(challengerId, gameType, gameLabel, bet)
    local p2Src = source
    local p1, p2 = exports.qbx_core:GetPlayer(challengerId), exports.qbx_core:GetPlayer(p2Src)
    if not p1 or not p2 or (p1.PlayerData.money.cash or 0) < bet or (p2.PlayerData.money.cash or 0) < bet then return end

    p1.Functions.RemoveMoney('cash', bet, 'ub-pvp-mg')
    p2.Functions.RemoveMoney('cash', bet, 'ub-pvp-mg')
    local matchId = challengerId .. '_' .. p2Src .. '_' .. os.time()
    ActiveMatches[matchId] = { p1 = challengerId, p2 = p2Src, bet = bet, label = gameLabel, scores = {} }
    TriggerClientEvent('ub_minigames:client:startPvpRound', challengerId, matchId)
    TriggerClientEvent('ub_minigames:client:startPvpRound', p2Src, matchId)
end)

RegisterNetEvent('ub_minigames:server:submitPvpScore', function(matchId, score)
    local src = source
    local m = ActiveMatches[matchId]
    if not m then return end
    m.scores[src] = score

    if m.scores[m.p1] ~= nil and m.scores[m.p2] ~= nil then
        local s1, s2 = m.scores[m.p1], m.scores[m.p2]
        local pot = m.bet * 2
        if s1 > s2 then
            exports.qbx_core:GetPlayer(m.p1).Functions.AddMoney('cash', pot, 'ub-pvp-win')
            TriggerClientEvent('ox_lib:notify', m.p1, { title = m.label, description = 'Pobjeda (+$' .. pot .. ')!', type = 'success' })
        elseif s2 > s1 then
            exports.qbx_core:GetPlayer(m.p2).Functions.AddMoney('cash', pot, 'ub-pvp-win')
            TriggerClientEvent('ox_lib:notify', m.p2, { title = m.label, description = 'Pobjeda (+$' .. pot .. ')!', type = 'success' })
        else
            exports.qbx_core:GetPlayer(m.p1).Functions.AddMoney('cash', m.bet, 'ub-pvp-draw')
            exports.qbx_core:GetPlayer(m.p2).Functions.AddMoney('cash', m.bet, 'ub-pvp-draw')
        end
        ActiveMatches[matchId] = nil
    end
end)