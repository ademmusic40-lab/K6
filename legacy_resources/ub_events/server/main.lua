local ActiveEventPoint = nil
local EventSpots = { vec3(165.4, -990.2, 30.1), vec3(-1350.4, -1250.2, 4.8), vec3(1985.2, 3780.4, 32.2), vec3(-285.4, 6250.8, 31.5) }

local function LaunchRandomEvent()
    ActiveEventPoint = EventSpots[math.random(#EventSpots)]
    TriggerClientEvent('ub_events:client:syncEvent', -1, ActiveEventPoint)
    TriggerClientEvent('chat:addMessage', -1, { args = { '^3[UB EVENT]', 'Skriveni kofer sa $350 je bačen na mapu! Kucaj /event za GPS!' } })
end

RegisterCommand('pokrenievent', function(src) if src == 0 or IsPlayerAceAllowed(src, 'command') then LaunchRandomEvent() end end, false)
CreateThread(function() while true do Wait(45 * 60000) LaunchRandomEvent() end end)

RegisterNetEvent('ub_events:server:claimCrate', function()
    local src = source
    if not ActiveEventPoint then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - ActiveEventPoint) > 6.0 then return end
    ActiveEventPoint = nil
    TriggerClientEvent('ub_events:client:syncEvent', -1, nil)
    local p = exports.qbx_core:GetPlayer(src)
    if p then p.Functions.AddMoney('cash', 350, 'ub-event-crate') end
    TriggerClientEvent('chat:addMessage', -1, { args = { '^2[UB EVENT]', GetPlayerName(src) .. ' je prvi pronašao kofer i osvojio $350!' } })
end)