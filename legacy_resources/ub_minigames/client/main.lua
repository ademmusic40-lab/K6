local MiniGameSpots = {
    { type = 'pool',  label = '🎱 Kafanski Bilijar (Yellow Jack Inn)', coords = vec3(1986.5, 3050.8, 47.2), blip = 106 },
    { type = 'darts', label = '🎯 Pikado (Yellow Jack Inn)',           coords = vec3(1992.2, 3054.4, 47.2), blip = 103 },
    { type = 'arm',   label = '💪 Obaranje ruke (Vespucci Plaža)',     coords = vec3(-1202.4, -1566.8, 4.6), blip = 311 },
    { type = 'range', label = '🔫 Streljana (Ammu-Nation Pillbox)',    coords = vec3(13.5, -1097.2, 29.8),  blip = 119 }
}

CreateThread(function()
    for _, spot in ipairs(MiniGameSpots) do
        local b = AddBlipForCoord(spot.coords.x, spot.coords.y, spot.coords.z)
        SetBlipSprite(b, spot.blip)
        SetBlipScale(b, 0.75)
        SetBlipColour(b, 2)
        SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentString(spot.label)
        EndTextCommandSetBlipName(b)
    end

    while true do
        local sleep = 1000
        local c = GetEntityCoords(PlayerPedId())

        for _, spot in ipairs(MiniGameSpots) do
            local dist = #(c - spot.coords)
            if dist < 12.0 then
                sleep = 0
                DrawMarker(27, spot.coords.x, spot.coords.y, spot.coords.z - 0.95, 0,0,0, 0,0,0, 1.3,1.3,1.0, 50,200,255,180, false,true,2,false,nil,nil,false)
                if dist < 1.8 then
                    lib.showTextUI('[E] ' .. spot.label)
                    if IsControlJustReleased(0, 38) then
                        OpenMiniGameMenu(spot)
                    end
                else
                    lib.hideTextUI()
                end
            end
        end
        Wait(sleep)
    end
end)

function OpenMiniGameMenu(spot)
    local options = {}

    if spot.type == 'range' then
        options[#options + 1] = {
            title = '🎯 Započni trening na Streljani ($50 kotizacija)',
            description = 'Pogodi 5 pokretnih meta za nagradu od $110',
            icon = 'bullseye',
            onSelect = function() StartShootingRangeMinigame() end
        }
    else
        options[#options + 1] = {
            title = '🤖 Igraj protiv NPC majstora (Ulog $50 -> Dobitak $95)',
            icon = 'robot',
            onSelect = function() PlaySoloSkillMinigame(spot) end
        }
        options[#options + 1] = {
            title = '⚔️ Izazovi drugog igrača u blizini (1-na-1 u kešu)',
            icon = 'user-group',
            onSelect = function()
                local inp = lib.inputDialog('1-na-1 Izazov: ' .. spot.label, {
                    { type = 'number', label = 'ID protivnika', min = 1, required = true },
                    { type = 'number', label = 'Ulog u kešu ($)', min = 10, required = true }
                })
                if inp and inp[1] and inp[2] then
                    TriggerServerEvent('ub_minigames:server:challengePlayer', spot.type, spot.label, tonumber(inp[1]), tonumber(inp[2]))
                end
            end
        }
    end

    lib.registerContext({ id = 'ub_mg_' .. spot.type, title = spot.label, options = options })
    lib.showContext('ub_mg_' .. spot.type)
end

function PlaySoloSkillMinigame(spot)
    if not lib.callback.await('ub_minigames:server:paySoloEntry', false, 50) then return end
    local ped = PlayerPedId()
    if spot.type == 'arm' then
        lib.requestAnimDict('mini@arm_wrestling')
        TaskPlayAnim(ped, 'mini@arm_wrestling', 'nuetral_idle_a', 8.0, -8.0, 6000, 1, 0, false, false, false)
    end
    local winRounds = 0
    for round = 1, 3 do
        Wait(600)
        if lib.skillCheck({ (round == 3) and 'medium' or 'easy' }, { 'e' }) then winRounds = winRounds + 1 end
    end
    ClearPedTasks(ped)
    TriggerServerEvent('ub_minigames:server:finishSoloGame', spot.label, winRounds >= 2)
end

function StartShootingRangeMinigame()
    if not lib.callback.await('ub_minigames:server:paySoloEntry', false, 50) then return end
    local hits = 0
    for _ = 1, 5 do
        if lib.skillCheck({ 'easy', 'medium' }, { 'e' }) then hits = hits + 1 end
        Wait(300)
    end
    TriggerServerEvent('ub_minigames:server:finishRange', hits)
end

RegisterNetEvent('ub_minigames:client:receiveChallenge', function(challengerId, challengerName, gameType, gameLabel, bet)
    local res = lib.alertDialog({
        header = 'Izazov na mini-igru!',
        content = string.format('**%s** (ID: %d) te izaziva na **%s** za **$%d**!', challengerName, challengerId, gameLabel, bet),
        centered = true,
        cancel = true
    })
    if res == 'confirm' then TriggerServerEvent('ub_minigames:server:acceptChallenge', challengerId, gameType, gameLabel, bet) end
end)

RegisterNetEvent('ub_minigames:client:startPvpRound', function(matchId)
    local score = 0
    for _ = 1, 3 do
        if lib.skillCheck({ 'easy', 'medium' }, { 'e' }) then score = score + 1 end
        Wait(400)
    end
    TriggerServerEvent('ub_minigames:server:submitPvpScore', matchId, score)
end)