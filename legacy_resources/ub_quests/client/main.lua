local QuestGivers = {
    { name = 'Stari Vuk (Dokovi)',          model = 's_m_y_dealer_01',    coords = vec4(152.4, -3112.5, 5.9, 90.0) },
    { name = 'Sjenka (Napušteni motel)',    model = 'g_m_y_lost_01',      coords = vec4(1542.8, 3592.4, 35.4, 210.0) },
    { name = 'Kasapin (Industrijska zona)', model = 'ig_chengsr',         coords = vec4(985.2, -2185.4, 30.5, 85.0) },
    { name = 'Gavran (Šuma Paleto)',       model = 'a_m_m_hillbilly_01', coords = vec4(-585.4, 5302.8, 70.2, 340.0) },
    { name = 'Fantazija (Alamo obala)',     model = 'g_m_m_mexboss_01',   coords = vec4(1308.5, 4362.1, 41.5, 165.0) }
}

local activeQuest = nil

local function CleanupQuestEntities()
    if activeQuest then
        if DoesEntityExist(activeQuest.targetEnt) then DeleteEntity(activeQuest.targetEnt) end
        if DoesEntityExist(activeQuest.guardEnt) then DeleteEntity(activeQuest.guardEnt) end
    end
end

CreateThread(function()
    for _, giver in ipairs(QuestGivers) do
        local hash = GetHashKey(giver.model)
        lib.requestModel(hash)
        local ped = CreatePed(4, hash, giver.coords.x, giver.coords.y, giver.coords.z - 1.0, giver.coords.w, false, false)
        SetEntityInvincible(ped, true)
        FreezeEntityPosition(ped, true)
        SetBlockingOfNonTemporaryEvents(ped, true)
    end

    while true do
        local sleep = 1000
        local pCoords = GetEntityCoords(PlayerPedId())

        for _, giver in ipairs(QuestGivers) do
            local dist = #(pCoords - vec3(giver.coords.x, giver.coords.y, giver.coords.z))
            if dist < 10.0 then
                sleep = 0
                if dist < 2.2 then
                    if activeQuest and activeQuest.stage == 'return' then
                        lib.showTextUI('[E] Predaj izvještaj i preuzmi keš ($' .. activeQuest.data.payout .. ')')
                        if IsControlJustReleased(0, 38) then
                            lib.hideTextUI()
                            local pay = activeQuest.data.payout
                            CleanupQuestEntities()
                            activeQuest = nil
                            TriggerServerEvent('ub_quests:server:claimQuestReward', pay)
                        end
                    elseif not activeQuest then
                        lib.showTextUI('[E] Razgovaraj sa: ' .. giver.name .. ' [Lvl 15+]')
                        if IsControlJustReleased(0, 38) then
                            OpenQuestGiverMenu(giver)
                        end
                    else
                        lib.showTextUI('Prvo završi započeti zadatak sa GPS-a!')
                    end
                else
                    lib.hideTextUI()
                end
            end
        end
        Wait(sleep)
    end
end)

function OpenQuestGiverMenu(giver)
    lib.registerContext({
        id = 'ub_quest_giver_menu',
        title = '🕵️ ' .. giver.name .. ' (Ugovori Lvl 15+)',
        options = {
            {
                title = '👊 Pretuci dužnika (Težina: Srednja | +3 ★ WL)',
                description = 'Pronađi metu i pretuci je — nagrada u kešu po povratku',
                icon = 'hand-fist',
                onSelect = function() StartSelectedQuest('beat_npc', giver.coords) end
            },
            {
                title = '🔥 Zapali vozilo rivala (Težina: Visoka | +4 ★ WL)',
                description = 'Zapali označeno vozilo na lokaciji i vrati se po novac',
                icon = 'fire',
                onSelect = function() StartSelectedQuest('burn_car', giver.coords) end
            },
            {
                title = '🚗 Ukradi luksuzno vozilo (Težina: Visoka | +4 ★ WL)',
                description = 'Ukradi sportski auto sa lokacije i dovezi ga naručiocu',
                icon = 'car-burst',
                onSelect = function() StartSelectedQuest('steal_car', giver.coords) end
            },
            {
                title = '🎯 Likvidacija zaštićene mete (Težina: Ekstremna | +5 ★ WL)',
                description = 'Eliminiši metu pod pratnjom i preživi potjeru',
                icon = 'skull',
                onSelect = function() StartSelectedQuest('assassinate', giver.coords) end
            }
        }
    })
    lib.showContext('ub_quest_giver_menu')
end

function StartSelectedQuest(qType, giverCoords)
    local ok, res = lib.callback.await('ub_quests:server:requestQuest', false, qType)
    if not ok then
        return lib.notify({ title = 'Zadatak odbijen', description = res, type = 'error', duration = 6000 })
    end

    local spot = res.spot
    local targetEnt, guardEnt = nil, nil

    if qType == 'beat_npc' or qType == 'assassinate' then
        local hash = GetHashKey(res.targetPed)
        lib.requestModel(hash)
        targetEnt = CreatePed(4, hash, spot.x, spot.y, spot.z, spot.w, true, true)
        if qType == 'assassinate' then
            GiveWeaponToPed(targetEnt, GetHashKey('WEAPON_PISTOL'), 100, false, true)
            TaskCombatPed(targetEnt, PlayerPedId(), 0, 16)
            guardEnt = CreatePed(4, hash, spot.x + 2.0, spot.y + 2.0, spot.z, spot.w, true, true)
            GiveWeaponToPed(guardEnt, GetHashKey('WEAPON_MICROSMG'), 120, false, true)
            TaskCombatPed(guardEnt, PlayerPedId(), 0, 16)
        end
    elseif qType == 'burn_car' or qType == 'steal_car' then
        local vHash = GetHashKey(res.targetVeh)
        lib.requestModel(vHash)
        targetEnt = CreateVehicle(vHash, spot.x, spot.y, spot.z, spot.w, true, true)
        SetVehicleDoorsLocked(targetEnt, 1)
    end

    activeQuest = {
        data = res,
        giverCoords = giverCoords,
        stage = 'execute',
        targetEnt = targetEnt,
        guardEnt = guardEnt
    }

    SetNewWaypoint(spot.x, spot.y)
    lib.notify({
        title = 'Zadatak prihvaćen!',
        description = string.format('%s — Lokacija je na GPS-u! Nagrada: $%d u kešu.', res.label, res.payout),
        type = 'warning',
        duration = 8000
    })

    CreateThread(function()
        while activeQuest and activeQuest.stage == 'execute' do
            Wait(500)
            local ped = PlayerPedId()
            local ent = activeQuest.targetEnt

            if DoesEntityExist(ent) then
                local done = false
                if qType == 'beat_npc' or qType == 'assassinate' then
                    if IsEntityDead(ent) then done = true end
                elseif qType == 'burn_car' then
                    if IsEntityOnFire(ent) or GetVehicleEngineHealth(ent) <= 0 or IsEntityDead(ent) then done = true end
                elseif qType == 'steal_car' then
                    if IsPedInVehicle(ped, ent, false) and #(GetEntityCoords(ent) - vec3(giverCoords.x, giverCoords.y, giverCoords.z)) < 15.0 then
                        done = true
                    end
                end

                if done then
                    activeQuest.stage = 'return'
                    TriggerServerEvent('ub_quests:server:objectiveCompleted', res.wanted, res.label)
                    SetNewWaypoint(giverCoords.x, giverCoords.y)
                    lib.notify({
                        title = 'Zadatak obavljen! (' .. res.wanted .. ' ★ WL)',
                        description = 'Dobio si potjernicu! Vrati se do naručioca po svoj novac ($' .. res.payout .. ')!',
                        type = 'success',
                        duration = 9000
                    })
                end
            end
        end
    end)
end