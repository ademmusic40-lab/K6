-- E5.3: blocked legacy operations must be redesigned, not enabled by a public switch.
local function UBAllowLegacy(src)
 if src and src>0 then TriggerClientEvent('ox_lib:notify',src,{type='error',description='Funkcija je privremeno zaključana zbog sigurnosne integracije.'}) end
 return false
end
RegisterCommand('vjencaj', function(src, args)
    if not UBAllowLegacy(src) then return end
    local tid = tonumber(args[1])
    if not tid or tid == src then return end
    local p1, p2 = exports.qbx_core:GetPlayer(src), exports.qbx_core:GetPlayer(tid)
    if not p1 or not p2 then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - vec3(-766.8, -23.4, 41.1)) > 20.0 then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Crkva', description = 'Moraš biti kod Crkve u Los Santosu!', type = 'error' })
    end
    local n1 = p1.PlayerData.charinfo.firstname .. '_' .. p1.PlayerData.charinfo.lastname
    local n2 = p2.PlayerData.charinfo.firstname .. '_' .. p2.PlayerData.charinfo.lastname
    MySQL.update.await('UPDATE ub_players_meta SET married_to = ? WHERE citizenid = ?', { n2, p1.PlayerData.citizenid })
    MySQL.update.await('UPDATE ub_players_meta SET married_to = ? WHERE citizenid = ?', { n1, p2.PlayerData.citizenid })
    TriggerClientEvent('chat:addMessage', -1, { args = { '^6[VJENČANJE]', string.format('%s i %s su upravo stupili u brak!', n1, n2) } })
end, false)

RegisterCommand('razvod', function(src)
    local p = exports.qbx_core:GetPlayer(src)
    if p then MySQL.update.await('UPDATE ub_players_meta SET married_to = NULL WHERE citizenid = ?', { p.PlayerData.citizenid }) end
end, false)

exports('useFoodOrDrink', function(event, item, inventory)
    if event == 'usingItem' then
        local src = inventory.id
        local p = exports.qbx_core:GetPlayer(src)
        if not p then return end
        if item.name == 'burger' then
            p.Functions.SetMetaData('hunger', math.min(100, (p.PlayerData.metadata.hunger or 50) + 35))
        elseif item.name == 'water' then
            p.Functions.SetMetaData('thirst', math.min(100, (p.PlayerData.metadata.thirst or 50) + 40))
        elseif item.name == 'firstaid' then
            TriggerClientEvent('ub_core:client:healFromFirstAid', src)
        end
    end
end)