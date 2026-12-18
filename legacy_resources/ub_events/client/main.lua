local evCoords = nil
RegisterNetEvent('ub_events:client:syncEvent', function(c) evCoords = c end)
RegisterCommand('event', function()
    if not evCoords then return lib.notify({ title = 'Event', description = 'Trenutno nema aktivnog eventa.', type = 'inform' }) end
    SetNewWaypoint(evCoords.x, evCoords.y)
end, false)

CreateThread(function()
    while true do
        local sleep = 1000
        if evCoords then
            local dist = #(GetEntityCoords(PlayerPedId()) - evCoords)
            if dist < 25.0 then
                sleep = 0
                DrawMarker(20, evCoords.x, evCoords.y, evCoords.z, 0,0,0, 0,0,0, 1.0,1.0,1.0, 255,215,0,200, false,true,2,false,nil,nil,false)
                if dist < 2.2 then
                    lib.showTextUI('[E] Pokupi nagradni kofer ($350)')
                    if IsControlJustReleased(0, 38) then lib.hideTextUI() TriggerServerEvent('ub_events:server:claimCrate') end
                end
            end
        end
        Wait(sleep)
    end
end)