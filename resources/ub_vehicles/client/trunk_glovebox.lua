local ubDialog = UBUI or lib
RegisterCommand('pretinac', function()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then
        return lib.notify({ title = 'Pretinac', description = 'Moraš sjediti u vozilu!', type = 'error' })
    end

    local plate = GetVehicleNumberPlateText(veh):gsub('%s+', '')
    local inCar = lib.callback.await('ub_properties:server:getStoredAccessories', false, 'glovebox', plate)
    local onMe = lib.callback.await('ub_properties:server:getMyAccessories', false)

    local options = {{title='Inventar pretinca',icon='box',onSelect=function()
        exports.ox_inventory:openInventory('glovebox',{netid=NetworkGetNetworkIdFromEntity(veh)})
    end}}
    for _, item in ipairs(onMe or {}) do
        options[#options + 1] = {
            title = '⬇️ Ostavi u pretinac: ' .. item.item_name,
            icon = 'arrow-down',
            onSelect = function()
                TriggerServerEvent('ub_properties:server:moveAccessoryToStorage', item.id, 'glovebox', plate)
            end
        }
    end
    for _, item in ipairs(inCar or {}) do
        options[#options + 1] = {
            title = '⬆️ Uzmi iz pretinca: ' .. item.item_name,
            icon = 'arrow-up',
            onSelect = function()
                TriggerServerEvent('ub_properties:server:moveAccessoryToStorage', item.id, 'player', nil)
            end
        }
    end

    ubDialog.registerContext({ id = 'ub_veh_glovebox_' .. plate, title = '🚗 Pretinac vozila [' .. plate .. ']', options = options })
    ubDialog.showContext('ub_veh_glovebox_' .. plate)
end, false)

RegisterCommand('gepek', function()
    local ped = PlayerPedId()
    local veh = lib.getClosestVehicle(GetEntityCoords(ped), 4.0, false)
    if not veh then return end
    local plate = GetVehicleNumberPlateText(veh):gsub('%s+', '')
    exports.ox_inventory:openInventory('trunk', { netid = NetworkGetNetworkIdFromEntity(veh) })
end, false)