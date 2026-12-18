local ubDialog = UBUI or lib
local rentedVeh, rentExpireTime = nil, 0
local RentCatalog = {
    { model = 'faggio2', label = 'Skuter Faggio', pricePer15Min = 25 },
    { model = 'blista',  label = 'Dinka Blista',  pricePer15Min = 45 },
    { model = 'sultan',  label = 'Karin Sultan',  pricePer15Min = 75 }
}

RegisterCommand('rent', function()
    local near = lib.callback.await('ub_properties:server:getNearestRentBiz', false, GetEntityCoords(PlayerPedId()))
    if not near then return lib.notify({ title = 'Rent-a-Car', description = 'Moraš biti kod Rent-a-Car poslovnice!', type = 'error' }) end
    if DoesEntityExist(rentedVeh) then return end

    local opts = {}
    for _, car in ipairs(RentCatalog) do
        opts[#opts + 1] = {
            title = string.format('%s — $%d / 15 min', car.label, car.pricePer15Min),
            onSelect = function()
                local dur = ubDialog.inputDialog('Trajanje najma', { { type = 'select', label = 'Trajanje', options = { { value=1, label='15 min' }, { value=2, label='30 min' }, { value=4, label='60 min' } }, required = true } })
                if not dur then return end
                local mult = tonumber(dur[1])
                if lib.callback.await('ub_properties:server:payRentVehicle', false, near.id, car.pricePer15Min * mult) then
                    lib.requestModel(GetHashKey(car.model))
                    local c = GetEntityCoords(PlayerPedId())
                    rentedVeh = CreateVehicle(GetHashKey(car.model), c.x + 2.5, c.y, c.z, GetEntityHeading(PlayerPedId()), true, false)
                    SetVehicleNumberPlateText(rentedVeh, 'RENT' .. math.random(100, 999))
                    TaskWarpPedIntoVehicle(PlayerPedId(), rentedVeh, -1)
                    rentExpireTime = GetGameTimer() + (15 * mult * 60000)
                end
            end
        }
    end
    ubDialog.registerContext({ id = 'ub_rent_menu', title = near.label, options = opts })
    ubDialog.showContext('ub_rent_menu')
end, false)

RegisterCommand('unrent', function()
    if DoesEntityExist(rentedVeh) then DeleteEntity(rentedVeh) rentedVeh = nil rentExpireTime = 0 end
end, false)

CreateThread(function()
    while true do
        Wait(5000)
        if rentedVeh and DoesEntityExist(rentedVeh) and GetGameTimer() > rentExpireTime then
            DeleteEntity(rentedVeh) rentedVeh = nil rentExpireTime = 0
        end
    end
end)