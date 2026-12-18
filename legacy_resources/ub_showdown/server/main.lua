local showdownOpen = false
RegisterCommand('pokrenishowdown', function(src)
    if src ~= 0 and not IsPlayerAceAllowed(src, 'command') then return end
    showdownOpen = not showdownOpen
    TriggerClientEvent('chat:addMessage', -1, { args = { '^1[SHOWDOWN EVENT]', showdownOpen and 'Arena je OTVORENA! Kucaj /showdown za ulazak!' or 'Arena je ZATVORENA!' } })
end, false)

RegisterCommand('showdown', function(src)
    if not showdownOpen then return TriggerClientEvent('ox_lib:notify', src, { title = 'Showdown', description = 'Event trenutno nije aktivan!', type = 'error' }) end
    TriggerClientEvent('ub_showdown:client:enterArena', src)
end, false)