local function SyncDealers(target)
    local d = MySQL.query.await('SELECT * FROM ub_dealerships') or {}
    local v = MySQL.query.await('SELECT * FROM ub_dealership_vehicles') or {}
    local filtered = {}
    for _, row in ipairs(v) do local entry = exports.ub_vehicles:GetVehicleCatalogEntry(row.model); if entry then row.price=entry.price; row.tax=exports.ub_core:CalculateTax('vehicle',entry.price); row.class=entry.class; row.fuel=entry.fuel; row.license=entry.license; row.tankLitres=entry.tankLitres; row.consumptionPer100Km=entry.consumptionPer100Km; row.consumptionPerHour=entry.consumptionPerHour; filtered[#filtered+1]=row end end
    v=filtered
    TriggerClientEvent('ub_properties:client:syncDealers', target or -1, d, v)
end

RegisterNetEvent('ub_properties:server:requestDealers', function() SyncDealers(source) end)
lib.callback.register('ub_properties:server:isPlayerAdmin', function(src) return exports.ub_core:IsUBHeadAdmin(src) end)

local function dealerPoint(p,heading)
 local t=type(p);if t~='table' and t~='vector3' and t~='vector4' then return false end
 return type(p.x)=='number' and p.x>=-4500 and p.x<=4500 and type(p.y)=='number' and p.y>=-4500 and p.y<=8500 and type(p.z)=='number' and p.z>=-150 and p.z<=1000 and (not heading or type(p.w)=='number' and p.w>=0 and p.w<=360)
end
local dealerTypes={autosalon=true,motocikli=true,bicikli=true,camci=true,helikopteri=true,autopijaca=true}
RegisterNetEvent('ub_properties:server:createDealerFull', function(data)
    local src = source
    if not exports.ub_core:IsUBHeadAdmin(src) or type(data)~='table' or not dealerTypes[data.dealerType] or type(data.label)~='string' or #data.label<1 or #data.label>100 or data.label:find('[<>%c]') or not dealerPoint(data.menu,false) or not dealerPoint(data.preview,true) or not dealerPoint(data.spawn,true) or GetPlayerRoutingBucket(src)~=0 or GetPlayerPed(src)==0 then return end
    local c=GetEntityCoords(GetPlayerPed(src));if #(c-vector3(data.spawn.x,data.spawn.y,data.spawn.z))>10 then return end
    local result=MySQL.insert.await('INSERT INTO ub_dealerships (label, dealer_type, menu_x, menu_y, menu_z, preview_x, preview_y, preview_z, preview_w, spawn_x, spawn_y, spawn_z, spawn_w) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)', {
        data.label, data.dealerType, data.menu.x, data.menu.y, data.menu.z,
        data.preview.x, data.preview.y, data.preview.z, data.preview.w,
        data.spawn.x, data.spawn.y, data.spawn.z, data.spawn.w
    })
    if result and result>0 then SyncDealers();TriggerClientEvent('ox_lib:notify',src,{title='Salon',description='Salon kreiran.',type='success'})end
end)

RegisterNetEvent('ub_properties:server:addDealerVehicle', function(did, model, name, price)
    local src = source
    if not exports.ub_core:IsUBHeadAdmin(src) then return end
    if type(did)~='number' or did%1~=0 or did<1 or did>2147483647 or type(model)~='string' or #model>50 then return end
    local entry=exports.ub_vehicles:GetVehicleCatalogEntry(model)
    if not entry or type(name)~='string' or #name<1 or #name>80 or name:find('[<>%c]') or not MySQL.scalar.await('SELECT id FROM ub_dealerships WHERE id=?',{did})then return end
    price=entry.price; model=entry.model
    MySQL.insert.await('INSERT INTO ub_dealership_vehicles (dealership_id, model, display_name, price) VALUES (?,?,?,?)', { did, model, name, price })
    SyncDealers()
end)


RegisterNetEvent('ub_properties:server:buyDealerVehicle', function(did,vid) exports.ub_vehicles:BuyDealerVehicle(source,did,vid) end)
