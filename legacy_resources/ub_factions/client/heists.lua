local HeistSpots = {
    { type = 'bank',    label = 'Glavna Banka',      coords = vec3(253.4, 228.4, 101.7) },
    { type = 'jewelry', label = 'Glavna Juvelirnica',coords = vec3(-622.2, -230.8, 38.1) }
}

CreateThread(function()
    while true do
        local sleep = 1000
        local c = GetEntityCoords(PlayerPedId())
        for _, h in ipairs(HeistSpots) do
            local dist = #(c - h.coords)
            if dist < 12.0 then
                sleep = 0
                DrawMarker(27, h.coords.x, h.coords.y, h.coords.z - 0.95, 0,0,0, 0,0,0, 1.5,1.5,1.0, 220,30,30,180, false,true,2,false,nil,nil,false)
                if dist < 1.8 then
                    lib.showTextUI('[E] Pljačkaj: ' .. h.label)
                    if IsControlJustReleased(0, 38) then
                        local ok, msg = lib.callback.await('ub_factions:server:startHeist', false, h.type)
                        if not ok then lib.notify({ title = 'Pljačka', description = msg, type = 'error' })
                        elseif lib.progressBar({ duration = 60000, label = 'Obijanje sefa...', canCancel = true }) then
                            TriggerServerEvent('ub_factions:server:finishHeist', h.type)
                        end
                    end
                else lib.hideTextUI() end
            end
        end
        Wait(sleep)
    end
end)