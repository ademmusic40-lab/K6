RegisterCommand('dm', function(src)
    SetPlayerRoutingBucket(src, 999)
    TriggerClientEvent('ub_dmzona:client:joinDm', src)
end, false)

RegisterCommand('dmizlaz', function(src)
    SetPlayerRoutingBucket(src, 0)
    TriggerClientEvent('ub_dmzona:client:leaveDm', src)
end, false)