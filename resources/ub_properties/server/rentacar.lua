lib.callback.register('ub_properties:server:getNearestRentBiz', function(_, coords)
    for _, r in ipairs(MySQL.query.await('SELECT * FROM ub_properties WHERE sub_type = "rentacar"') or {}) do
        if #(vec3(coords.x, coords.y, coords.z) - vec3(r.enter_x, r.enter_y, r.enter_z)) < 12.0 then return r end
    end
    return nil
end)

lib.callback.register('ub_properties:server:payRentVehicle',function(src)
 TriggerClientEvent('ox_lib:notify',src,{type='error',description='Rent-a-car privremeno zaključan do serverskog ugovora.'})
 return false
end)
