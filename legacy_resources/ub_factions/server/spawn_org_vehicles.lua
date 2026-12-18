-- ub_factions/server/spawn_org_vehicles.lua
local SpawnedOrgVehicles = {}

local function SpawnAllOrgVehicles()
    local rows = MySQL.query.await('SELECT * FROM ub_factions_vehicles') or {}
    for _, v in ipairs(rows) do
        local style = GangStyles[v.gang_name] or GangStyles.none
        local veh = CreateVehicleServerSetter(GetHashKey(v.model), 'automobile', v.spawn_x, v.spawn_y, v.spawn_z, v.spawn_w)
        if veh and veh ~= 0 then
            SetVehicleNumberPlateText(veh, v.plate)
            SetVehicleColours(veh, style.vehPrimary, style.vehSecondary)
            Entity(veh).state:set('ubOrgOwner', v.gang_name, true)
            Entity(veh).state:set('ubOrgVehId', v.id, true)
            SpawnedOrgVehicles[v.id] = NetworkGetNetworkIdFromEntity(veh)
            TriggerClientEvent('ub_vehicles:client:applySavedDamage', -1, SpawnedOrgVehicles[v.id], v.engine_health, v.body_health)
        end
    end
end

CreateThread(function() Wait(3000) SpawnAllOrgVehicles() end)