local QuestCooldowns = {}

local QuestDefinitions = {
    beat_npc = {
        label = 'Pretuci dužnika (3 ★ WL)', wanted = 3, payMin = 350, payMax = 500, targetPed = 'a_m_y_business_01',
        spots = { vec4(115.4, -1038.2, 29.3, 160.0), vec4(-1185.2, -885.4, 13.8, 300.0), vec4(1855.4, 3682.1, 34.2, 210.0) }
    },
    burn_car = {
        label = 'Zapali vozilo rivala (4 ★ WL)', wanted = 4, payMin = 480, payMax = 650, targetVeh = 'oracle2',
        spots = { vec4(-72.4, -1338.5, 29.3, 90.0), vec4(895.2, -1042.8, 32.8, 180.0), vec4(1695.4, 4785.2, 41.9, 90.0) }
    },
    steal_car = {
        label = 'Ukradi i dostavi luksuzno vozilo (4 ★ WL)', wanted = 4, payMin = 520, payMax = 700, targetVeh = 'comet2',
        spots = { vec4(-802.4, 175.2, 72.8, 110.0), vec4(-1528.5, 88.4, 56.5, 45.0), vec4(965.4, -125.2, 74.3, 220.0) }
    },
    assassinate = {
        label = 'Likvidacija zaštićene mete (5 ★ WL)', wanted = 5, payMin = 680, payMax = 880, targetPed = 'g_m_m_armboss_01',
        spots = { vec4(1392.4, 1140.5, 114.3, 90.0), vec4(-1865.2, 2058.4, 140.9, 180.0), vec4(2435.8, 4968.2, 42.3, 45.0) }
    }
}

local function CountOnlinePolice()
    local count = 0
    for _, idStr in ipairs(GetPlayers()) do
        if exports.ub_jobs:IsServerPolice(tonumber(idStr)) then count = count + 1 end
    end
    return count
end

lib.callback.register('ub_quests:server:requestQuest', function(src, questType)
    if exports.ub_jobs:IsServerPolice(src) then
        return false, 'Pripadnici MUP-a ne mogu raditi kriminalne questove!'
    end
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return false, 'Greška profila.' end
    local cid = p.PlayerData.citizenid

    local lvl = exports.ub_core:GetPlayerLevelByCid(cid) or 1
    if lvl < 15 then return false, string.format('Potreban ti je Level 15+ (tvoj Level: %d).', lvl) end
    if CountOnlinePolice() < 1 then return false, 'Trenutno nema nijednog online pripadnika MUP-a!' end
    if QuestCooldowns[cid] and (os.time() - QuestCooldowns[cid]) < 1800 then
        local mins = math.ceil((1800 - (os.time() - QuestCooldowns[cid])) / 60)
        return false, 'Moraš sačekati još ' .. mins .. ' min prije novog ugovora.'
    end

    local qCfg = QuestDefinitions[questType]
    if not qCfg then return false, 'Nepoznat zadatak.' end

    QuestCooldowns[cid] = os.time()
    return true, {
        type = questType, label = qCfg.label, wanted = qCfg.wanted,
        payout = math.random(qCfg.payMin, qCfg.payMax),
        spot = qCfg.spots[math.random(#qCfg.spots)],
        targetPed = qCfg.targetPed, targetVeh = qCfg.targetVeh
    }
end)

RegisterNetEvent('ub_quests:server:objectiveCompleted', function(wantedStars, questLabel)
    local src = source
    TriggerClientEvent('ub_core:client:addWanted', src, wantedStars, 'Kriminalni ugovor: ' .. questLabel)
    TriggerEvent('ub_factions:server:alertMup', 'TEŠKO KRIVIČNO DJELO', 'Prijavljen incident (' .. questLabel .. ')!')
end)

RegisterNetEvent('ub_quests:server:claimQuestReward', function(payout)
    local src = source
    if exports.ub_jobs:IsServerPolice(src) then return end
    local p = exports.qbx_core:GetPlayer(src)
    payout = math.min(900, math.max(100, math.floor(tonumber(payout) or 0)))
    if p and payout > 0 then
        p.Functions.AddMoney('cash', payout, 'ub-criminal-quest')
        TriggerClientEvent('ox_lib:notify', src, { title = 'Ugovor isplaćen!', description = 'Dobio si +$' .. payout .. ' u kešu!', type = 'success' })
    end
end)