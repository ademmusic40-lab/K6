-- E5.3: blocked legacy operations must be redesigned, not enabled by a public switch.
local function UBAllowLegacy(src)
 if src and src>0 then TriggerClientEvent('ox_lib:notify',src,{type='error',description='Funkcija je privremeno zaključana zbog sigurnosne integracije.'}) end
 return false
end
local AdCooldowns = {}
local GoldPricePerGram = 150
local DiamondPricePerCarat = 450

-- Zlato (/kupizlato, /prodajzlato)
RegisterCommand('kupizlato', function(src, args)
    if not UBAllowLegacy(src) then return end
    local grams = math.floor(tonumber(args[1]) or 0)
    local p = exports.qbx_core:GetPlayer(src)
    if not p or grams < 1 then return end
    local cost = grams * GoldPricePerGram
    if (p.PlayerData.money.cash or 0) < cost then return TriggerClientEvent('ox_lib:notify', src, { title = 'Zlato', description = 'Potrebno je $' .. cost, type = 'error' }) end
    p.Functions.RemoveMoney('cash', cost, 'ub-gold')
    MySQL.update.await('UPDATE ub_players_meta SET gold_grams = gold_grams + ? WHERE citizenid = ?', { grams, p.PlayerData.citizenid })
    TriggerClientEvent('ox_lib:notify', src, { title = 'Zlatara', description = 'Kupio si ' .. grams .. 'g zlata!', type = 'success' })
end, false)

RegisterCommand('prodajzlato', function(src, args)
    if not UBAllowLegacy(src) then return end
    local grams = math.floor(tonumber(args[1]) or 0)
    local p = exports.qbx_core:GetPlayer(src)
    if not p or grams < 1 then return end
    local cid = p.PlayerData.citizenid
    local row = MySQL.single.await('SELECT gold_grams FROM ub_players_meta WHERE citizenid = ?', { cid })
    if not row or row.gold_grams < grams then return end
    local payout = math.floor(grams * (GoldPricePerGram * 0.9))
    MySQL.update.await('UPDATE ub_players_meta SET gold_grams = gold_grams - ? WHERE citizenid = ?', { grams, cid })
    p.Functions.AddMoney('cash', payout, 'ub-sell-gold')
    TriggerClientEvent('ox_lib:notify', src, { title = 'Zlatara', description = 'Prodao si ' .. grams .. 'g zlata za +$' .. payout, type = 'success' })
end, false)

-- Dijamanti (/kupidijamante, /prodajdijamante)
RegisterCommand('kupidijamante', function(src, args)
    if not UBAllowLegacy(src) then return end
    local carats = math.floor(tonumber(args[1]) or 0)
    local p = exports.qbx_core:GetPlayer(src)
    if not p or carats < 1 then return end
    local cost = carats * DiamondPricePerCarat
    if (p.PlayerData.money.cash or 0) < cost then return TriggerClientEvent('ox_lib:notify', src, { title = 'Dijamanti', description = 'Potrebno je $' .. cost, type = 'error' }) end
    p.Functions.RemoveMoney('cash', cost, 'ub-diamonds')
    MySQL.update.await('UPDATE ub_players_meta SET diamonds = diamonds + ? WHERE citizenid = ?', { carats, p.PlayerData.citizenid })
    TriggerClientEvent('ox_lib:notify', src, { title = 'Juvelirnica', description = 'Kupio si ' .. carats .. ' karata dijamanata!', type = 'success' })
end, false)

RegisterCommand('prodajdijamante', function(src, args)
    if not UBAllowLegacy(src) then return end
    local carats = math.floor(tonumber(args[1]) or 0)
    local p = exports.qbx_core:GetPlayer(src)
    if not p or carats < 1 then return end
    local cid = p.PlayerData.citizenid
    local row = MySQL.single.await('SELECT diamonds FROM ub_players_meta WHERE citizenid = ?', { cid })
    if not row or row.diamonds < carats then return end
    local payout = math.floor(carats * (DiamondPricePerCarat * 0.9))
    MySQL.update.await('UPDATE ub_players_meta SET diamonds = diamonds - ? WHERE citizenid = ?', { carats, cid })
    p.Functions.AddMoney('cash', payout, 'ub-sell-diamonds')
    TriggerClientEvent('ox_lib:notify', src, { title = 'Juvelirnica', description = 'Prodao si ' .. carats .. ' karata dijamanata za +$' .. payout, type = 'success' })
end, false)

-- Oglasi (/oglas)
RegisterCommand('oglas', function(src, args)
    local text = table.concat(args, ' ')
    if #text<1 or #text>180 or text:find('[<>^%c]') or not text:match('%S') then return end
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return end
    local cid = p.PlayerData.citizenid
    if (exports.ub_core:GetPlayerLevelByCid(cid) or 1) < 2 then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Oglasi', description = 'Potreban je Level 2+!', type = 'error' })
    end
    if AdCooldowns[cid] and (os.time() - AdCooldowns[cid]) < 60 then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Oglasi', description = 'Sačekaj 60s između oglasa!', type = 'error' })
    end
    if (p.PlayerData.money.cash or 0) < 25 then return end

    if not exports.ub_core:ChangeMoney(src,'cash',-25,'ub-ad',cid) then return end
    AdCooldowns[cid] = os.time()
    local fullName = p.PlayerData.charinfo.firstname .. '_' .. p.PlayerData.charinfo.lastname
    TriggerClientEvent('chat:addMessage', -1, { args = { '^2[OGLAS]', string.format('%s | Kontakt: %s (%s)', text, fullName, p.PlayerData.charinfo.phone or 'Nema') } })
end, false)

-- Trafika (/trafika) i Imenik (/broj)
RegisterNetEvent('ub_core:server:buyKioskItem', function(itemType)
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return end
    local cid = p.PlayerData.citizenid
    if itemType=='kanister' then return TriggerClientEvent('ox_lib:notify',src,{type='inform',description='Kanister se vodi preko /kanister.'}) end
    local prices = { kredit = 30, imenik = 50 }
    local cost = prices[itemType]
    if not cost or (p.PlayerData.money.cash or 0) < cost then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Trafika', description = 'Nemaš dovoljno keša!', type = 'error' })
    end

    if not exports.ub_core:ChangeMoney(src,'cash',-cost,'ub-kiosk',cid) then return end
    if itemType == 'kredit' then
        MySQL.update.await('UPDATE ub_players_meta SET phone_credit = phone_credit + 50 WHERE citizenid = ?', { cid })
        TriggerClientEvent('ox_lib:notify', src, { title = 'Trafika', description = '+50 kredita za mobitel!', type = 'success' })
    elseif itemType == 'imenik' then
        MySQL.update.await('UPDATE ub_players_meta SET has_phonebook = 1 WHERE citizenid = ?', { cid })
        TriggerClientEvent('ox_lib:notify', src, { title = 'Trafika', description = 'Kupio si Imenik! Kucaj /broj [ID].', type = 'success' })
    elseif itemType == 'kanister' then
        exports.ox_inventory:AddItem(src, 'WEAPON_PETROLCAN', 1)
    elseif itemType == 'uze' then
        exports.ox_inventory:AddItem(src, 'rope', 1)
    end
end)

RegisterCommand('broj', function(src, args)
    local targetId = tonumber(args[1])
    local p = exports.qbx_core:GetPlayer(src)
    local target = exports.qbx_core:GetPlayer(targetId)
    if not p or not target then return end
    local meta = MySQL.single.await('SELECT has_phonebook FROM ub_players_meta WHERE citizenid = ?', { p.PlayerData.citizenid })
    if not meta or meta.has_phonebook ~= 1 then return end
    TriggerClientEvent('ox_lib:notify', src, { title = 'Imenik', description = 'Broj ID ' .. targetId .. ': ' .. (target.PlayerData.charinfo.phone or 'Nepoznat'), type = 'inform' })
end, false)

-- /uhapsi handled only by ub_police G6.2.

-- Kockanje 1-na-1 (/kockaj)
RegisterCommand('kockaj', function(src, args)
    if not UBAllowLegacy(src) then return end
    local targetId = tonumber(args[1])
    local bet = math.floor(tonumber(args[2]) or 0)
    if not targetId or targetId == src or bet < 10 then return end
    local p1, p2 = exports.qbx_core:GetPlayer(src), exports.qbx_core:GetPlayer(targetId)
    if not p1 or not p2 then return end
    local lvl = exports.ub_core:GetPlayerLevelByCid(p1.PlayerData.citizenid) or 1
    local maxBet = Economy.CasinoMaxBetByLevel[math.min(5, lvl)] or 200
    if bet > maxBet or (p1.PlayerData.money.cash or 0) < bet or (p2.PlayerData.money.cash or 0) < bet then return end

    local r1, r2 = math.random(1, 6), math.random(1, 6)
    if r1 == r2 then return TriggerClientEvent('ox_lib:notify', src, { title = 'Kockice', description = 'Neriješeno (' .. r1 .. ':' .. r2 .. ')', type = 'inform' }) end
    local wSrc = (r1 > r2) and src or targetId
    local lSrc = (r1 > r2) and targetId or src
exports.qbx_core:GetPlayer(lSrc).Functions.RemoveMoney('cash', bet, 'ub-dice')
exports.qbx_core:GetPlayer(wSrc).Functions.AddMoney('cash', bet, 'ub-dice')
TriggerClientEvent('ox_lib:notify', wSrc, { title = 'Pobjeda!', description = string.format('Rezultat %d:%d (+$%d)', r1, r2, bet), type = 'success' })
TriggerClientEvent('ox_lib:notify', lSrc, { title = 'Poraz', description = string.format('Rezultat %d:%d (-$%d)', r1, r2, bet), type = 'error' })
end, false)
-- Spawn izbor (/izaberispawn)
RegisterNetEvent('ub_core:server:setSpawnType', function(sType)
local src = source
local p = exports.qbx_core:GetPlayer(src)
if not p or type(sType) ~= 'string' or not UBCoreConfig.AllowedSpawnTypes[sType] then return end
local cid=p.PlayerData.citizenid
local changed=MySQL.update.await('UPDATE ub_players_meta SET spawn_type = ? WHERE citizenid = ?', { sType,cid })
local current=exports.qbx_core:GetPlayer(src)
if changed==nil or not current or current.PlayerData.citizenid~=cid then return end
TriggerClientEvent('ox_lib:notify', src, { title = 'Spawn sačuvan', description = 'Preferencija sačuvana; stvarni ulazak u igru vodi Qbox spawn.', type = 'success' })
end)