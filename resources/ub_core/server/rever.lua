-- E5.3: blocked legacy operations must be redesigned, not enabled by a public switch.
local function UBAllowLegacy(src)
 if src and src>0 then TriggerClientEvent('ox_lib:notify',src,{type='error',description='Funkcija je privremeno zaključana zbog sigurnosne integracije.'}) end
 return false
end
local ValidReverWeapons = {
    ['WEAPON_PISTOL'] = true, ['WEAPON_COMBATPISTOL'] = true, ['WEAPON_PISTOL50'] = true,
    ['WEAPON_SNSPISTOL'] = true, ['WEAPON_HEAVYPISTOL'] = true, ['WEAPON_VINTAGEPISTOL'] = true,
    ['WEAPON_APPISTOL'] = true, ['WEAPON_MICROSMG'] = true, ['WEAPON_MINISMG'] = true,
    ['WEAPON_SAWNOFFSHOTGUN'] = true
}

lib.callback.register('ub_core:server:getReverSlots', function(src)
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return {} end

    local rows = MySQL.query.await('SELECT slot_id, weapon_name, ammo FROM ub_player_rever WHERE citizenid = ?', { p.PlayerData.citizenid }) or {}
    local slots = {}
    for _, r in ipairs(rows) do slots[r.slot_id] = r end
    return slots
end)

RegisterNetEvent('ub_core:server:storeWeaponInRever', function(weaponName, ammo)
    if not UBAllowLegacy(source) then return end
    local src = source
    if not ValidReverWeapons[weaponName] then return end
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return end
    local cid = p.PlayerData.citizenid

    local rows = MySQL.query.await('SELECT slot_id FROM ub_player_rever WHERE citizenid = ?', { cid }) or {}
    local used = {}
    for _, r in ipairs(rows) do used[r.slot_id] = true end

    local freeSlot = nil
    for i = 1, 4 do if not used[i] then freeSlot = i break end end

    if not freeSlot then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Rever pun', description = 'Sva 4 slota u reveru su popunjena!', type = 'error' })
    end

    local removed = exports.ox_inventory:RemoveItem(src, weaponName:lower(), 1)
    if not removed then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Rever', description = 'Nemaš to oružje u inventaru!', type = 'error' })
    end
    MySQL.insert.await('INSERT INTO ub_player_rever (citizenid, slot_id, weapon_name, ammo) VALUES (?, ?, ?, ?)', {
        cid, freeSlot, weaponName, math.max(0, tonumber(ammo) or 60)
    })
    TriggerClientEvent('ox_lib:notify', src, { title = 'Rever', description = 'Oružje sakriveno u Slot #' .. freeSlot .. ' (zaštićeno od smrti).', type = 'success' })
end)

RegisterNetEvent('ub_core:server:withdrawWeaponFromRever', function(slotId)
    if not UBAllowLegacy(source) then return end
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return end
    local cid = p.PlayerData.citizenid

    local row = MySQL.single.await('SELECT * FROM ub_player_rever WHERE citizenid = ? AND slot_id = ?', { cid, slotId })
    if not row then return end

    MySQL.update.await('DELETE FROM ub_player_rever WHERE citizenid = ? AND slot_id = ?', { cid, slotId })
    exports.ox_inventory:AddItem(src, row.weapon_name:lower(), 1)
    TriggerClientEvent('ub_core:client:equipFromRever', src, row.weapon_name, row.ammo)
    TriggerClientEvent('ox_lib:notify', src, { title = 'Rever', description = 'Izvukao si oružje u ruke! Ako sada pogineš, izgubićeš ga.', type = 'warning' })
end)

-- G6.1: /pretresirever is handled exclusively by ub_police (read-only).
-- The obsolete direct seizure event remains denied until the audited arrest/evidence system.
RegisterNetEvent('ub_core:server:confiscateReverSlot',function()
 UBAllowLegacy(source)
end)
