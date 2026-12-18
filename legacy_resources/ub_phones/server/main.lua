RegisterNetEvent('ub_phones:server:sendSms', function(targetId, msg)
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    local target = exports.qbx_core:GetPlayer(tonumber(targetId))
    if not p or not target or not msg or msg == '' then return end

    local cid = p.PlayerData.citizenid
    local meta = MySQL.single.await('SELECT phone_credit FROM ub_players_meta WHERE citizenid = ?', { cid })
    if not meta or (meta.phone_credit or 0) < 2 then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Mobitel', description = 'Nemaš kredita! Dopuni na /trafika.', type = 'error' })
    end

    MySQL.update.await('UPDATE ub_players_meta SET phone_credit = phone_credit - 2 WHERE citizenid = ?', { cid })
    local senderName = p.PlayerData.charinfo.firstname .. '_' .. p.PlayerData.charinfo.lastname
    TriggerClientEvent('ox_lib:notify', tonumber(targetId), {
        title = '📩 SMS od ' .. senderName .. ' (ID ' .. src .. ')',
        description = msg,
        type = 'inform',
        duration = 10000
    })
    TriggerClientEvent('ox_lib:notify', src, { title = 'SMS poslat', description = 'Skinuto 2 kredita.', type = 'success' })
end)

RegisterNetEvent('ub_phones:server:callService', function(serviceType, coords)
    local src = source
    local p = exports.qbx_core:GetPlayer(src)
    local callerName = p and (p.PlayerData.charinfo.firstname .. '_' .. p.PlayerData.charinfo.lastname) or 'Građanin'

    if serviceType == 'mup' then
        TriggerEvent('ub_factions:server:alertMup', 'POZIV GRAĐANINA (122)', callerName .. ' traži patrolu na lokaciji!', coords)
    else
        for _, idStr in ipairs(GetPlayers()) do
            local id = tonumber(idStr)
            TriggerClientEvent('chat:addMessage', id, { args = { '^5[POZIV SLUŽBE - ' .. serviceType:upper() .. ']', callerName .. ' (ID ' .. src .. ') traži uslugu na lokaciji!' } })
        end
    end
    TriggerClientEvent('ox_lib:notify', src, { title = 'Poziv upućen', description = 'Služba (' .. serviceType:upper() .. ') je obaviještena o tvojoj lokaciji!', type = 'success' })
end)