lib.callback.register('ub_properties:server:inspectOwnerNearby', function(src, coords, plate)
    local ped=GetPlayerPed(src); if ped==0 or GetPlayerRoutingBucket(src)~=0 then return nil end
    local cVec=GetEntityCoords(ped)
    if plate then local near=false; for _,v in ipairs(GetAllVehicles()) do if #(GetEntityCoords(v)-cVec)<5 and GetVehicleNumberPlateText(v):gsub('%s+','')==tostring(plate):gsub('%s+','') then near=true; break end end; if not near then plate=nil end end
    for _, p in ipairs(MySQL.query.await('SELECT * FROM ub_properties') or {}) do
        if #(cVec - vec3(p.enter_x, p.enter_y, p.enter_z)) < 5.0 then
            return string.format('Objekat: **%s**\nVlasnik: **%s**\nCijena: **$%d** (Lvl %d+)', p.label, p.owner or 'SLOBODNO', p.price, p.min_level)
        end
    end
    for _, g in ipairs(MySQL.query.await('SELECT * FROM ub_garages') or {}) do
        if #(cVec - vec3(g.enter_x, g.enter_y, g.enter_z)) < 5.0 then
            return string.format('Garaža: **%s**\nVlasnik: **%s**\nCijena: **$%d**', g.label, g.owner or 'SLOBODNO', g.price)
        end
    end
    if plate and plate ~= '' then
        local veh = MySQL.single.await('SELECT citizenid, vehicle, buy_price FROM player_vehicles WHERE plate = ?', { plate })
        if veh then return string.format('Vozilo: **%s** [%s]\nVlasnik: **%s**\nCijena: **$%d**', veh.vehicle:upper(), plate, veh.citizenid, veh.buy_price or 0) end
    end
    return nil
end)