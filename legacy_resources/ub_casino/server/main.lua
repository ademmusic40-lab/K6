local ActiveBlackjack = {}

local function GetPlayerChipsAndLimit(src)
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return 0, 200, nil end
    local cid = p.PlayerData.citizenid
    local row = MySQL.single.await('SELECT level, casino_chips FROM ub_players_meta WHERE citizenid = ?', { cid })
    local lvl = row and row.level or 1
    local chips = row and row.casino_chips or 0
    local limits = exports.ub_core:GetEconomy().CasinoMaxBetByLevel
    local maxBet = limits[math.min(5, lvl)] or 200
    return chips, maxBet, cid
end

lib.callback.register('ub_casino:server:getInfo', function(src)
    local chips, maxBet = GetPlayerChipsAndLimit(src)
    return chips, maxBet
end)

RegisterNetEvent('ub_casino:server:buyChips', function(amount)
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    amount = math.floor(tonumber(amount) or 0)
    if not p or amount < 1 or (p.PlayerData.money.cash or 0) < amount then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Blagajna', description = 'Nemaš dovoljno keša!', type = 'error' })
    end
    p.Functions.RemoveMoney('cash', amount, 'ub-casino-buy')
    MySQL.update.await('UPDATE ub_players_meta SET casino_chips = casino_chips + ? WHERE citizenid = ?', { amount, p.PlayerData.citizenid })
    TriggerClientEvent('ox_lib:notify', src, { title = 'Blagajna', description = 'Kupio si ' .. amount .. ' žetona.', type = 'success' })
end)

RegisterNetEvent('ub_casino:server:cashoutChips', function(amount)
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    local chips, _, cid = GetPlayerChipsAndLimit(src)
    amount = math.floor(tonumber(amount) or 0)
    if not p or amount < 1 or chips < amount then return end

    MySQL.update.await('UPDATE ub_players_meta SET casino_chips = casino_chips - ? WHERE citizenid = ?', { amount, cid })
    p.Functions.AddMoney('cash', amount, 'ub-casino-cashout')
    TriggerClientEvent('ox_lib:notify', src, { title = 'Isplata', description = 'Zamijenio si žetone za +$' .. amount .. ' keša!', type = 'success' })
end)

RegisterNetEvent('ub_casino:server:playSlots', function(bet)
    local src = source
    local chips, maxBet, cid = GetPlayerChipsAndLimit(src)
    bet = math.floor(tonumber(bet) or 0)
    if bet < 10 or bet > maxBet or chips < bet then return end

    local symbols = { '🍒', '🍋', '🍇', '🔔', '💎', '7️⃣' }
    local s1, s2, s3 = symbols[math.random(#symbols)], symbols[math.random(#symbols)], symbols[math.random(#symbols)]
    local win = 0

    if s1 == '7️⃣' and s2 == '7️⃣' and s3 == '7️⃣' then win = bet * 25
    elseif s1 == '💎' and s2 == '💎' and s3 == '💎' then win = bet * 10
    elseif s1 == s2 and s2 == s3 then win = bet * 5
    elseif s1 == s2 or s2 == s3 or s1 == s3 then win = bet * 2 end

    MySQL.update.await('UPDATE ub_players_meta SET casino_chips = casino_chips + ? WHERE citizenid = ?', { win - bet, cid })
    local line = string.format('[ %s | %s | %s ]', s1, s2, s3)
    if win > 0 then
        TriggerClientEvent('ox_lib:notify', src, { title = 'DOBITAK NA SLOTU!', description = line .. ' — Osvojio si ' .. win .. ' žetona!', type = 'success' })
    else
        TriggerClientEvent('ox_lib:notify', src, { title = 'Slot Mašina', description = line .. ' — Više sreće drugi put (-' .. bet .. ').', type = 'error' })
    end
end)

RegisterNetEvent('ub_casino:server:playRoulette', function(bet, betType, exactNum)
    local src = source
    local chips, maxBet, cid = GetPlayerChipsAndLimit(src)
    bet = math.floor(tonumber(bet) or 0)
    if bet < 10 or bet > maxBet or chips < bet then return end

    local roll = math.random(0, 36)
    local redNums = { [1]=true,[3]=true,[5]=true,[7]=true,[9]=true,[12]=true,[14]=true,[16]=true,[18]=true,[19]=true,[21]=true,[23]=true,[25]=true,[27]=true,[30]=true,[32]=true,[34]=true,[36]=true }
    local colorLabel = (roll == 0) and '🟢 ZELENA' or (redNums[roll] and '🔴 CRVENA' or '⚫ CRNA')
    local mult = 0

    if betType == 'zero' and roll == 0 then mult = 14
    elseif betType == 'exact' and roll == exactNum then mult = 35
    elseif betType == 'red' and roll > 0 and redNums[roll] then mult = 2
    elseif betType == 'black' and roll > 0 and not redNums[roll] then mult = 2
    elseif betType == 'even' and roll > 0 and (roll % 2 == 0) then mult = 2
    elseif betType == 'odd' and roll > 0 and (roll % 2 == 1) then mult = 2 end

    local win = bet * mult
    MySQL.update.await('UPDATE ub_players_meta SET casino_chips = casino_chips + ? WHERE citizenid = ?', { win - bet, cid })
    if win > 0 then
        TriggerClientEvent('ox_lib:notify', src, { title = 'Rulet Pogodak!', description = string.format('Pao je broj %d (%s) — Dobitak: +%d žetona!', roll, colorLabel, win), type = 'success' })
    else
        TriggerClientEvent('ox_lib:notify', src, { title = 'Rulet', description = string.format('Pao je broj %d (%s) — Izgubio si %d žetona.', roll, colorLabel, bet), type = 'error' })
    end
end)

local function DrawCard()
    local vals = { 2, 3, 4, 5, 6, 7, 8, 9, 10, 10, 10, 10, 11 }
    return vals[math.random(#vals)]
end

local function CalcHand(cards)
    local sum, aces = 0, 0
    for _, v in ipairs(cards) do
        sum = sum + v
        if v == 11 then aces = aces + 1 end
    end
    while sum > 21 and aces > 0 do sum = sum - 10 aces = aces - 1 end
    return sum
end

RegisterNetEvent('ub_casino:server:startBlackjack', function(bet)
    local src = source
    local chips, maxBet, cid = GetPlayerChipsAndLimit(src)
    bet = math.floor(tonumber(bet) or 0)
    if bet < 10 or bet > maxBet or chips < bet then return end

    MySQL.update.await('UPDATE ub_players_meta SET casino_chips = casino_chips - ? WHERE citizenid = ?', { bet, cid })
    local pCards = { DrawCard(), DrawCard() }
    local dCards = { DrawCard(), DrawCard() }
    local pSum = CalcHand(pCards)

    if pSum == 21 then
        local bjWin = math.floor(bet * 2.5)
        MySQL.update.await('UPDATE ub_players_meta SET casino_chips = casino_chips + ? WHERE citizenid = ?', { bjWin, cid })
        return TriggerClientEvent('ox_lib:notify', src, { title = 'BLACKJACK 21!', description = 'Odmah 21! Osvojio si ' .. bjWin .. ' žetona!', type = 'success' })
    end

    ActiveBlackjack[src] = { bet = bet, cid = cid, pCards = pCards, dCards = dCards }
    TriggerClientEvent('ub_casino:client:blackjackTurn', src, pCards, pSum, dCards[1], bet)
end)

RegisterNetEvent('ub_casino:server:bjAction', function(action)
    local src = source
    local game = ActiveBlackjack[src]
    if not game then return end

    if action == 'hit' then
        game.pCards[#game.pCards + 1] = DrawCard()
        local pSum = CalcHand(game.pCards)
        if pSum > 21 then
            ActiveBlackjack[src] = nil
            return TriggerClientEvent('ox_lib:notify', src, { title = 'Blackjack — Bust!', description = 'Zbir: ' .. pSum .. ' — Izgubio si ' .. game.bet .. ' žetona.', type = 'error' })
        end
        TriggerClientEvent('ub_casino:client:blackjackTurn', src, game.pCards, pSum, game.dCards[1], game.bet)
    elseif action == 'stand' then
        ActiveBlackjack[src] = nil
        local pSum = CalcHand(game.pCards)
        local dSum = CalcHand(game.dCards)
        while dSum < 17 do
            game.dCards[#game.dCards + 1] = DrawCard()
            dSum = CalcHand(game.dCards)
        end
        if dSum > 21 or pSum > dSum then
            local win = game.bet * 2
            MySQL.update.await('UPDATE ub_players_meta SET casino_chips = casino_chips + ? WHERE citizenid = ?', { win, game.cid })
            TriggerClientEvent('ox_lib:notify', src, { title = 'Pobjeda u Blackjacku!', description = string.format('Ti: %d | Djelitelj: %d — Dobitak: +%d žetona!', pSum, dSum, win), type = 'success' })
        elseif pSum == dSum then
            MySQL.update.await('UPDATE ub_players_meta SET casino_chips = casino_chips + ? WHERE citizenid = ?', { game.bet, game.cid })
            TriggerClientEvent('ox_lib:notify', src, { title = 'Neriješeno (Push)', description = 'Ulog vraćen.', type = 'inform' })
        else
            TriggerClientEvent('ox_lib:notify', src, { title = 'Djelitelj pobijedio', description = string.format('Ti: %d | Djelitelj: %d — Izgubljeno %d žetona.', pSum, dSum, game.bet), type = 'error' })
        end
    end
end)

RegisterNetEvent('ub_casino:server:playPoker', function(bet)
    local src = source
    local chips, maxBet, cid = GetPlayerChipsAndLimit(src)
    bet = math.floor(tonumber(bet) or 0)
    if bet < 10 or bet > maxBet or chips < bet then return end

    local pRank, dRank = math.random(1, 100), math.random(1, 100)
    local mult = (pRank >= 92) and 5 or ((pRank >= 75) and 3 or ((pRank > dRank) and 2 or 0))
    local win = bet * mult

    MySQL.update.await('UPDATE ub_players_meta SET casino_chips = casino_chips + ? WHERE citizenid = ?', { win - bet, cid })
    if win > 0 then
        TriggerClientEvent('ox_lib:notify', src, { title = 'Poker Pobjeda!', description = 'Osvojio si +' .. win .. ' žetona!', type = 'success' })
    else
        TriggerClientEvent('ox_lib:notify', src, { title = 'Poker Poraz', description = 'Djelitelj je imao jaču ruku (-' .. bet .. ').', type = 'error' })
    end
end)

RegisterNetEvent('ub_casino:server:playHorseRace', function(horseId, bet)
    local src = source
    local chips, maxBet, cid = GetPlayerChipsAndLimit(src)
    bet = math.floor(tonumber(bet) or 0)
    if bet < 10 or bet > maxBet or chips < bet or horseId < 1 or horseId > 6 then return end

    local horses = {
        { name = 'Munja Balkana',    mult = 2,  weight = 42 },
        { name = 'Srebrni Vjetar',   mult = 3,  weight = 27 },
        { name = 'Crni Biser',       mult = 5,  weight = 15 },
        { name = 'Zlatni Grom',      mult = 8,  weight = 9  },
        { name = 'Divlji Vranac',    mult = 15, weight = 5  },
        { name = 'Autsajder Srećko', mult = 25, weight = 2  }
    }

    local roll = math.random(1, 100)
local cum, winnerId = 0, 1
for i, h in ipairs(horses) do
cum = cum + h.weight
if roll <= cum then winnerId = i break end
end
local winAmount = (winnerId == horseId) and (bet * horses[horseId].mult) or 0
MySQL.update.await('UPDATE ub_players_meta SET casino_chips = casino_chips + ? WHERE citizenid = ?', { winAmount - bet, cid })
if winAmount > 0 then
TriggerClientEvent('ox_lib:notify', src, { title = 'POBJEDA NA TRKAMA!', description = string.format('Prvi je #%d %s! Dobitak: +%d žetona!', winnerId, horses[winnerId].name, winAmount), type = 'success' })
else
TriggerClientEvent('ox_lib:notify', src, { title = 'Inside Track Rezultat', description = string.format('Pobijedio je #%d %s (-%d žetona).', winnerId, horses[winnerId].name, bet), type = 'error' })
end
end)