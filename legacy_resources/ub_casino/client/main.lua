local CasinoEntrance = vec3(935.8, 46.8, 81.1)
local CasinoExit     = vec3(1089.6, 206.0, -49.0)
local CashierCoords  = vec3(1116.0, 219.8, -49.4)
local TablesCoords   = vec3(1148.8, 269.2, -51.8)

CreateThread(function()
    local blip = AddBlipForCoord(CasinoEntrance.x, CasinoEntrance.y, CasinoEntrance.z)
    SetBlipSprite(blip, 679)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, 0.85)
    SetBlipColour(blip, 5)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString('Diamond Casino')
    EndTextCommandSetBlipName(blip)

    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        local c = GetEntityCoords(ped)

        if #(c - CasinoEntrance) < 15.0 then
            sleep = 0
            DrawMarker(27, CasinoEntrance.x, CasinoEntrance.y, CasinoEntrance.z - 0.95, 0,0,0, 0,0,0, 1.5,1.5,1.0, 255,200,0,180, false,true,2,false,nil,nil,false)
            if #(c - CasinoEntrance) < 1.8 then
                lib.showTextUI('[E] Uđi u Diamond Casino')
                if IsControlJustReleased(0, 38) then
                    lib.hideTextUI()
                    SetEntityCoords(ped, CasinoExit.x, CasinoExit.y, CasinoExit.z, false, false, false, false)
                end
            else
                lib.hideTextUI()
            end
        end

        if #(c - CasinoExit) < 15.0 then
            sleep = 0
            DrawMarker(27, CasinoExit.x, CasinoExit.y, CasinoExit.z - 0.95, 0,0,0, 0,0,0, 1.5,1.5,1.0, 255,80,80,180, false,true,2,false,nil,nil,false)
            if #(c - CasinoExit) < 1.8 then
                lib.showTextUI('[E] Izađi iz Casina')
                if IsControlJustReleased(0, 38) then
                    lib.hideTextUI()
                    SetEntityCoords(ped, CasinoEntrance.x, CasinoEntrance.y, CasinoEntrance.z, false, false, false, false)
                end
            else
                lib.hideTextUI()
            end
        end

        if #(c - CashierCoords) < 12.0 then
            sleep = 0
            DrawMarker(27, CashierCoords.x, CashierCoords.y, CashierCoords.z - 0.95, 0,0,0, 0,0,0, 1.4,1.4,1.0, 50,220,100,180, false,true,2,false,nil,nil,false)
            if #(c - CashierCoords) < 1.8 then
                lib.showTextUI('[E] Kazino Blagajna (Žetoni)')
                if IsControlJustReleased(0, 38) then
                    OpenCashierMenu()
                end
            else
                lib.hideTextUI()
            end
        end

        if #(c - TablesCoords) < 22.0 then
            sleep = 0
            DrawMarker(27, TablesCoords.x, TablesCoords.y, TablesCoords.z - 0.95, 0,0,0, 0,0,0, 2.2,2.2,1.0, 255,200,0,180, false,true,2,false,nil,nil,false)
            if #(c - TablesCoords) < 2.5 then
                lib.showTextUI('[E] Kazino Igre (Blackjack, Rulet, Poker, Slotovi, Konjske trke)')
                if IsControlJustReleased(0, 38) then
                    OpenCasinoGamesMenu()
                end
            else
                lib.hideTextUI()
            end
        end

        Wait(sleep)
    end
end)

function OpenCashierMenu()
    local chips, maxBet = lib.callback.await('ub_casino:server:getInfo', false)
    lib.registerContext({
        id = 'ub_casino_cashier',
        title = string.format('🏦 Blagajna | Žetoni: %d | Max ulog: $%d', chips, maxBet),
        options = {
            {
                title = '💵 Kupi žetone za keš (1 Žeton = $1)',
                icon = 'coins',
                onSelect = function()
                    local inp = lib.inputDialog('Kupovina žetona', { { type = 'number', label = 'Količina žetona', min = 10, required = true } })
                    if inp and inp[1] then TriggerServerEvent('ub_casino:server:buyChips', tonumber(inp[1])) end
                end
            },
            {
                title = '💰 Zamijeni žetone za keš (1 Žeton = $1)',
                icon = 'money-bill-wave',
                onSelect = function()
                    local inp = lib.inputDialog('Isplata žetona (Stanje: ' .. chips .. ')', { { type = 'number', label = 'Količina žetona', min = 1, max = math.max(1, chips), required = true } })
                    if inp and inp[1] then TriggerServerEvent('ub_casino:server:cashoutChips', tonumber(inp[1])) end
                end
            }
        }
    })
    lib.showContext('ub_casino_cashier')
end

function OpenCasinoGamesMenu()
    local chips, maxBet = lib.callback.await('ub_casino:server:getInfo', false)
    lib.registerContext({
        id = 'ub_casino_games',
        title = string.format('🎰 Diamond Casino | Žetoni: %d (Max: %d)', chips, maxBet),
        options = {
            {
                title = '🎰 Slot Mašine',
                description = 'Brzo okretanje (2x, 5x, 10x i Jackpot 25x!)',
                icon = 'dice',
                onSelect = function()
                    local inp = lib.inputDialog('Slot Mašina (Max ulog: ' .. maxBet .. ')', { { type = 'number', label = 'Ulog u žetonima', min = 10, max = maxBet, required = true } })
                    if inp and inp[1] then TriggerServerEvent('ub_casino:server:playSlots', tonumber(inp[1])) end
                end
            },
            {
                title = '🎡 Rulet (Roulette)',
                description = 'Crveno/Crno (2x), Par/Nepar (2x), Zelena 0 (14x) ili Broj 0-36 (35x)',
                icon = 'circle-dot',
                onSelect = function() OpenRouletteMenu(maxBet) end
            },
            {
                title = '🃏 Blackjack (21)',
                description = 'Igraj protiv djelitelja — vuci kartu ili stani (Isplata 2x / Blackjack 2.5x)',
                icon = 'diamond',
                onSelect = function()
                    local inp = lib.inputDialog('Blackjack Ulog (Max: ' .. maxBet .. ')', { { type = 'number', label = 'Ulog u žetonima', min = 10, max = maxBet, required = true } })
                    if inp and inp[1] then TriggerServerEvent('ub_casino:server:startBlackjack', tonumber(inp[1])) end
                end
            },
            {
                title = '♠️ Three Card Poker',
                description = 'Odigraj ruku protiv djelitelja (Par, Boja, Kenta, Triling)',
                icon = 'club',
                onSelect = function()
                    local inp = lib.inputDialog('Poker Ulog (Max: ' .. maxBet .. ')', { { type = 'number', label = 'Ulog u žetonima', min = 10, max = maxBet, required = true } })
                    if inp and inp[1] then TriggerServerEvent('ub_casino:server:playPoker', tonumber(inp[1])) end
                end
            },
            {
                title = '🐎 Inside Track — Konjske Trke',
                description = 'Kladi se na 6 konja sa različitim kvotama (2x do 25x)',
                icon = 'horse',
                onSelect = function() OpenHorseRacingMenu(maxBet) end
            }
        }
    })
    lib.showContext('ub_casino_games')
end

function OpenHorseRacingMenu(maxBet)
    local inp = lib.inputDialog('🐎 Inside Track — Konjske Trke (Max: ' .. maxBet .. ')', {
        {
            type = 'select',
            label = 'Izaberi grlo i kvotu',
            options = {
                { value = 1, label = '#1 Munja Balkana (Favorit — Kvota 2x)' },
                { value = 2, label = '#2 Srebrni Vjetar (Kvota 3x)' },
                { value = 3, label = '#3 Crni Biser (Kvota 5x)' },
                { value = 4, label = '#4 Zlatni Grom (Kvota 8x)' },
                { value = 5, label = '#5 Divlji Vranac (Kvota 15x)' },
                { value = 6, label = '#6 Autsajder Srećko (Kvota 25x)' }
            },
            required = true
        },
        { type = 'number', label = 'Ulog u žetonima', min = 10, max = maxBet, required = true }
    })
    if inp and inp[1] and inp[2] then
        if lib.progressBar({ duration = 5000, label = 'Trka je u toku! Konji jure ka cilju...', useWhileDead = false }) then
            TriggerServerEvent('ub_casino:server:playHorseRace', tonumber(inp[1]), tonumber(inp[2]))
        end
    end
end

function OpenRouletteMenu(maxBet)
    local inp = lib.inputDialog('Rulet Opklada (Max: ' .. maxBet .. ')', {
        { type = 'number', label = 'Ulog u žetonima', min = 10, max = maxBet, required = true },
        {
            type = 'select',
            label = 'Tip opklade',
            options = {
                { value = 'red',   label = '🔴 Crveno (Isplata 2x)' },
                { value = 'black', label = '⚫ Crno (Isplata 2x)' },
                { value = 'even',  label = '🔢 Parni brojevi (Isplata 2x)' },
                { value = 'odd',   label = '🔢 Neparni brojevi (Isplata 2x)' },
                { value = 'zero',  label = '🟢 Zelena Nula [0] (Isplata 14x)' },
                { value = 'exact', label = '🎯 Tačan broj 0 - 36 (Isplata 35x)' }
            },
            required = true
        },
        { type = 'number', label = 'Ako si izabrao Tačan broj, upiši broj (0-36)', min = 0, max = 36, default = 7 }
    })
    if inp and inp[1] and inp[2] then
        TriggerServerEvent('ub_casino:server:playRoulette', tonumber(inp[1]), inp[2], tonumber(inp[3]) or 0)
    end
end

RegisterNetEvent('ub_casino:client:blackjackTurn', function(pCards, pSum, dShowCard, bet)
    lib.registerContext({
        id = 'ub_bj_turn',
        title = string.format('🃏 Blackjack | Tvoj zbir: %d | Djelitelj: %d + ?', pSum, dShowCard),
        canClose = false,
        options = {
            {
                title = '➕ Vuci kartu (Hit)',
                description = 'Tvoje karte: ' .. table.concat(pCards, ', '),
                icon = 'plus',
                onSelect = function() TriggerServerEvent('ub_casino:server:bjAction', 'hit') end
            },
            {
                title = '✋ Stani (Stand)',
                description = 'Zadrži ' .. pSum .. ' i neka djelitelj otvori karte',
                icon = 'hand',
onSelect = function() TriggerServerEvent('ub_casino:server:bjAction', 'stand') end
}
}
})
lib.showContext('ub_bj_turn')
end)