-- E5.3: blocked legacy operations must be redesigned, not enabled by a public switch.
local function UBAllowLegacy(src)
 if src and src>0 then TriggerClientEvent('ox_lib:notify',src,{type='error',description='Funkcija je privremeno zaključana zbog sigurnosne integracije.'}) end
 return false
end
lib.callback.register('ub_properties:server:getShopCatalogByType', function(_, shopType)
    if shopType == 'juvelirnica' then return MySQL.query.await('SELECT * FROM ub_jewelry_catalog WHERE category IN ("sat","ogrlica","prstenje") ORDER BY price ASC') or {}
    elseif shopType == 'optika' then return MySQL.query.await('SELECT * FROM ub_jewelry_catalog WHERE category = "naocale" ORDER BY price ASC') or {}
    elseif shopType == 'butik' then return MySQL.query.await('SELECT * FROM ub_jewelry_catalog WHERE category IN ("bandana","sesir") ORDER BY price ASC') or {} end
    return {}
end)

RegisterNetEvent('ub_properties:server:addJewelryCatalogItem', function(cat, name, price, drawable, texture)
local allowed={sat=true,ogrlica=true,prstenje=true,naocale=true,bandana=true,sesir=true}
local function integer(n,a,b)return type(n)=='number' and n%1==0 and n>=a and n<=b end
if exports.ub_core:IsUBHeadAdmin(source) and allowed[cat] and type(name)=='string' and #name>=1 and #name<=100 and not name:find('[<>%c]') and integer(price,1,1000000) and integer(drawable,0,10000) and integer(texture,0,1000) then
MySQL.insert.await('INSERT INTO ub_jewelry_catalog (category, item_name, price, drawable_id, texture_id) VALUES (?, ?, ?, ?, ?)', { cat, name, price, drawable, texture })
end
end)
local function CanPlayerCarryCategory(cid, cat)
local row = MySQL.single.await('SELECT COUNT(*) as cnt FROM ub_player_accessories WHERE citizenid = ? AND location = "player" AND category = ?', { cid, cat })
return (row and row.cnt or 0) < (AccessoryLimits.PlayerCarryMax[cat] or 1)
end
local function CanThiefBagFitCategory(cid, cat)
local row = MySQL.single.await('SELECT COUNT(*) as cnt FROM ub_player_accessories WHERE citizenid = ? AND location = "thief_bag" AND category = ?', { cid, cat })
return (row and row.cnt or 0) < (AccessoryLimits.ThiefBagMax[cat] or 1)
end
RegisterNetEvent('ub_properties:server:buyJewelryItem', function(bizId, catalogId)
    if not UBAllowLegacy(source) then return end
local src = source
local p = exports.qbx_core:GetPlayer(src)
local item = MySQL.single.await('SELECT * FROM ub_jewelry_catalog WHERE id = ?', { catalogId })
if not p or not item then return end
local cid = p.PlayerData.citizenid
if not CanPlayerCarryCategory(cid, item.category) then
TriggerClientEvent('ub_properties:server:refreshMyAccessories', src)
return TriggerClientEvent('ox_lib:notify', src, { title = 'Limit kod sebe!', description = 'Ostavi višak u /pretinac auta ili kućni sef!', type = 'error' })
end
if (p.PlayerData.money.cash or 0) < item.price then return end
p.Functions.RemoveMoney('cash', item.price, 'ub-jewelry-buy')
if bizId then MySQL.update.await('UPDATE ub_properties SET safe_cash = safe_cash + ? WHERE id = ?', { item.price, bizId }) end
if (AccessoryLimits.PlayerCarryMax[item.category] or 1) == 1 then
MySQL.update.await('UPDATE ub_player_accessories SET equipped = 0 WHERE citizenid = ? AND location = "player" AND category = ?', { cid, item.category })
end
MySQL.insert.await('INSERT INTO ub_player_accessories (citizenid, location, category, item_name, price, drawable_id, texture_id, equipped) VALUES (?, "player", ?, ?, ?, ?, ?, 1)', { cid, item.category, item.item_name, item.price, item.drawable_id, item.texture_id })
TriggerClientEvent('ox_lib:notify', src, { title = 'Kupljeno!', description = 'Koristi /odjeca za upravljanje.', type = 'success' })
end)
lib.callback.register('ub_properties:server:getMyAccessories', function(src)
local p = exports.qbx_core:GetPlayer(src)
return p and (MySQL.query.await('SELECT * FROM ub_player_accessories WHERE citizenid = ? AND location = "player"', { p.PlayerData.citizenid }) or {}) or {}
end)
lib.callback.register('ub_properties:server:getStoredAccessories', function(src, loc, locId)
if loc == 'thief_bag' then
local allowed=exports.ub_core:CanTakeIllegalJob(src,false)
if not allowed then return {} end
local p = exports.qbx_core:GetPlayer(src)
return p and (MySQL.query.await('SELECT * FROM ub_player_accessories WHERE citizenid = ? AND location = "thief_bag"', { p.PlayerData.citizenid }) or {}) or {}
end
local p=exports.qbx_core:GetPlayer(src)
if not p or (loc~='house_safe' and loc~='glovebox') then return {} end
return MySQL.query.await('SELECT * FROM ub_player_accessories WHERE citizenid=? AND location=? AND location_id=?',{p.PlayerData.citizenid,loc,tostring(locId)}) or {}
end)
RegisterNetEvent('ub_properties:server:moveAccessoryToStorage', function(accId, targetLoc, targetLocId)
    if not UBAllowLegacy(source) then return end
local src = source
local p = exports.qbx_core:GetPlayer(src)
if not p then return end
local cid = p.PlayerData.citizenid
local acc = MySQL.single.await('SELECT * FROM ub_player_accessories WHERE id = ? AND citizenid = ?', { accId, cid })
if not acc then return end
if targetLoc == 'player' then
if not CanPlayerCarryCategory(cid, acc.category) then return end
MySQL.update.await('UPDATE ub_player_accessories SET location = "player", location_id = NULL, equipped = 0 WHERE id = ?', { accId })
else
MySQL.update.await('UPDATE ub_player_accessories SET location = ?, location_id = ?, equipped = 0 WHERE id = ?', { targetLoc, tostring(targetLocId), accId })
TriggerEvent('ub_properties:server:refreshMyAccessoriesForTarget', src)
end
end)
RegisterNetEvent('ub_properties:server:stealAccessoryIntoBag', function(accId)
    local allowed,reason=exports.ub_core:CanTakeIllegalJob(source,false)
    if not allowed then return TriggerClientEvent('ox_lib:notify',source,{type='error',description=reason or 'Ilegalni posao zabranjen.'}) end
    if not UBAllowLegacy(source) then return end
local src = source
if exports.ub_jobs:IsServerPolice(src) then return end
local p = exports.qbx_core:GetPlayer(src)
local acc = MySQL.single.await('SELECT * FROM ub_player_accessories WHERE id = ? AND location IN ("glovebox","house_safe")', { accId })
if not p or not acc or not CanThiefBagFitCategory(p.PlayerData.citizenid, acc.category) then return end
MySQL.update.await('UPDATE ub_player_accessories SET citizenid = ?, location = "thief_bag", location_id = NULL, equipped = 0 WHERE id = ?', { p.PlayerData.citizenid, accId })
TriggerClientEvent('ox_lib:notify', src, { title = 'Ukradeno u /torba!', description = acc.item_name, type = 'success' })
end)
RegisterNetEvent('ub_properties:server:toggleAccessoryEquip', function(accId, cat, equip)
local src = source
local p = exports.qbx_core:GetPlayer(src)
if not p then return end
local cid = p.PlayerData.citizenid
MySQL.update.await('UPDATE ub_player_accessories SET equipped = 0 WHERE citizenid = ? AND category = ?', { cid, cat })
if equip then MySQL.update.await('UPDATE ub_player_accessories SET equipped = 1 WHERE id = ? AND citizenid = ? AND location = \'player\'', { accId, cid }) end
end)
RegisterNetEvent('ub_properties:server:unequipAllAccessories', function()
local p = exports.qbx_core:GetPlayer(source)
if p then MySQL.update.await('UPDATE ub_player_accessories SET equipped = 0 WHERE citizenid = ?', { p.PlayerData.citizenid }) end
end)
AddEventHandler('ub_properties:server:refreshMyAccessoriesForTarget', function(targetSrc)
local p = exports.qbx_core:GetPlayer(targetSrc)
if p then TriggerClientEvent('ub_properties:client:applySavedAccessories', targetSrc, MySQL.query.await('SELECT * FROM ub_player_accessories WHERE citizenid = ? AND location = "player"', { p.PlayerData.citizenid }) or {}) end
end)
RegisterNetEvent('ub_properties:server:refreshMyAccessories', function() TriggerEvent('ub_properties:server:refreshMyAccessoriesForTarget', source) end)
AddEventHandler('QBCore:Server:OnPlayerLoaded', function() local s = source SetTimeout(3000, function() TriggerEvent('ub_properties:server:refreshMyAccessoriesForTarget', s) end) end)