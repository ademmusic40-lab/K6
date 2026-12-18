local ActiveDrop = nil
local MupAlertedForDrop = false

local function StartSmugglingEvent(forcedIndex)
    if ActiveDrop then return false end
    local idx = forcedIndex or math.random(#SmugglingConfig.DropLocations)
    local loc = SmugglingConfig.DropLocations[idx]
    if not loc then return false end

    MupAlertedForDrop = false
    local crates = {}
    for i = 1, SmugglingConfig.TotalCrates do
        crates[i] = {
            id = i,
            state = 'ground',
            coords = vec3(loc.cratesCenter.x + math.random(-4, 4), loc.cratesCenter.y + math.random(-4, 4), loc.cratesCenter.z),
            holderSrc = nil,
            vanNetId = nil
        }
    end

    ActiveDrop = { location = loc, crates = crates, startedAt = os.time() }

    for _, idStr in ipairs(GetPlayers()) do
        local id = tonumber(idStr)
        local p = exports.qbx_core:GetPlayer(id)
        if p and p.PlayerData.gang and p.PlayerData.gang.name ~= 'none' then
            TriggerClientEvent('ub_factions:client:smugglingStarted', id, ActiveDrop)
            TriggerClientEvent('ox_lib:notify', id, {
                title = 'KRIJUMČARSKA POŠILJKA!',
                description = string.format('Brod sa oružjem i drogom je pristao na: %s! Požurite sa kombijem!', loc.name),
                type = 'warning',
                duration = 12000
            })
        end
    end

    SetTimeout(30 * 60 * 1000, function()
        if ActiveDrop then
            ActiveDrop = nil
            TriggerClientEvent('ub_factions:client:smugglingEnded', -1)
        end
    end)
    return true
end

RegisterCommand('pokreniposiljku', function(source, args)
    if source ~= 0 and not IsPlayerAceAllowed(source, 'command') then return end
    if StartSmugglingEvent(tonumber(args[1])) and source ~= 0 then
        TriggerClientEvent('ox_lib:notify', source, { title = 'Admin', description = 'Krijumčarska pošiljka pokrenuta!', type = 'success' })
    end
end, false)

CreateThread(function()
    while true do
        Wait(SmugglingConfig.AutoIntervalMinutes * 60 * 1000)
        StartSmugglingEvent()
    end
end)

RegisterNetEvent('ub_factions:server:pickupSmuggleCrate', function(crateId)
    local src = source
    if not ActiveDrop or not ActiveDrop.crates[crateId] then return end
    local crate = ActiveDrop.crates[crateId]
    if crate.state ~= 'ground' then return end
    local p = exports.qbx_core:GetPlayer(src)
    if not p or not p.PlayerData.gang or p.PlayerData.gang.name == 'none' then return end

    crate.state = 'carried'
    crate.holderSrc = src
    TriggerClientEvent('ub_factions:client:updateSmuggleCrates', -1, ActiveDrop.crates)
    TriggerClientEvent('ub_factions:client:attachCrateProp', src, crateId)
end)

RegisterNetEvent('ub_factions:server:dropSmuggleCrate', function(crateId, dropCoords)
    local src = source
    if not ActiveDrop or not ActiveDrop.crates[crateId] then return end
    local crate = ActiveDrop.crates[crateId]
    if crate.state == 'carried' and crate.holderSrc == src then
        crate.state = 'ground'
        crate.holderSrc = nil
        crate.coords = dropCoords
        TriggerClientEvent('ub_factions:client:updateSmuggleCrates', -1, ActiveDrop.crates)
    end
end)

RegisterNetEvent('ub_factions:server:loadCrateIntoVan', function(crateId, vanNetId)
    local src = source
    if not ActiveDrop or not ActiveDrop.crates[crateId] then return end
    local crate = ActiveDrop.crates[crateId]
    if crate.state ~= 'carried' or crate.holderSrc ~= src then return end

    crate.state = 'in_van'
    crate.holderSrc = nil
    crate.vanNetId = vanNetId
    TriggerClientEvent('ub_factions:client:updateSmuggleCrates', -1, ActiveDrop.crates)
    TriggerClientEvent('ox_lib:notify', src, { title = 'Utovareno', description = 'Kutija je u kombiju! Odvezi je u bazu (/istovariposiljku).', type = 'success' })
end)

RegisterNetEvent('ub_factions:server:stealCrateFromVan', function(vanNetId)
    local src = source
    if not ActiveDrop then return end
    local p = exports.qbx_core:GetPlayer(src)
    if not p or not p.PlayerData.gang or p.PlayerData.gang.name == 'none' then return end

    for _, crate in ipairs(ActiveDrop.crates) do
        if crate.state == 'in_van' and crate.vanNetId == vanNetId then
            crate.state = 'carried'
            crate.vanNetId = nil
            crate.holderSrc = src
            TriggerClientEvent('ub_factions:client:updateSmuggleCrates', -1, ActiveDrop.crates)
            TriggerClientEvent('ub_factions:client:attachCrateProp', src, crate.id)
            TriggerClientEvent('ox_lib:notify', src, { title = 'Oteto!', description = 'Izvukao si kutiju iz protivničkog kombija!', type = 'success' })
            return
        end
    end
end)

RegisterNetEvent('ub_factions:server:deliverVanCrates', function(vanNetId)
    local src = source
    if not ActiveDrop then return end
    local p = exports.qbx_core:GetPlayer(src)
    if not p or not p.PlayerData.gang or p.PlayerData.gang.name == 'none' then return end

    local gangName = p.PlayerData.gang.name
    local deliveredCount = 0
    for _, crate in ipairs(ActiveDrop.crates) do
        if crate.state == 'in_van' and crate.vanNetId == vanNetId then
            crate.state = 'delivered'
            crate.vanNetId = nil
            deliveredCount = deliveredCount + 1
        end
    end

    if deliveredCount == 0 then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Kombi', description = 'U ovom kombiju nema kutija!', type = 'error' })
    end

    local rew = SmugglingConfig.CrateRewards
    local totalCash = rew.budgetCash * deliveredCount
    local totalDrugs = rew.drugBags * deliveredCount

    exports.ub_factions:AddOrgBudget(gangName, totalCash)
    exports.ox_inventory:AddItem(src, 'weed_bag', totalDrugs)

    for _ = 1, deliveredCount do
        local randomWep = rew.weaponsPool[math.random(#rew.weaponsPool)]
        MySQL.query.await('INSERT INTO ub_factions_armory (gang_name, weapon_name, stock) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE stock = stock + VALUES(stock)', {
            gangName, randomWep, rew.weaponsAmount
        })
    end

    TriggerClientEvent('ub_factions:client:updateSmuggleCrates', -1, ActiveDrop.crates)
    TriggerClientEvent('ox_lib:notify', src, {
        title = 'Pošiljka isporučena!',
        description = string.format('Istovareno %d kutija: +$%d u budžet, +%d paketića i +%d oružja u sef!', deliveredCount, totalCash, totalDrugs, deliveredCount * rew.weaponsAmount),
        type = 'success'
    })

    local remaining = 0
    for _, c in ipairs(ActiveDrop.crates) do if c.state ~= 'delivered' then remaining = remaining + 1 end end
    if remaining == 0 then
        ActiveDrop = nil
        TriggerClientEvent('ub_factions:client:smugglingEnded', -1)
    end
end)

RegisterNetEvent('ub_factions:server:smugglingGunshot', function(coords)
    if not ActiveDrop or MupAlertedForDrop then return end
    MupAlertedForDrop = true
    TriggerEvent('ub_factions:server:alertMup', 'PUCNJAVA U LUCI (KRIJUMČARENJE)', 'Prijavljena razmjena vatre kod: ' .. ActiveDrop.location.name, coords)
end)

AddEventHandler('playerDropped', function()
    local src = source
    if not ActiveDrop then return end
    for _, crate in ipairs(ActiveDrop.crates) do
        if crate.state == 'carried' and crate.holderSrc == src then
            crate.state = 'ground'
            crate.holderSrc = nil
        end
    end
end)