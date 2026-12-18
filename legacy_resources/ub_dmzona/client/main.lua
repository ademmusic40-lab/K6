local inDm = false
local DmSpawns = { vec3(2340.4, 3055.2, 48.1), vec3(2385.2, 3085.4, 48.1), vec3(2360.8, 3125.4, 48.1), vec3(2410.4, 3045.8, 48.1) }

RegisterNetEvent('ub_dmzona:client:joinDm', function()
    inDm = true
    local ped = PlayerPedId()
    local sp = DmSpawns[math.random(#DmSpawns)]
    SetEntityCoords(ped, sp.x, sp.y, sp.z, false, false, false, false)
    GiveWeaponToPed(ped, GetHashKey('WEAPON_PISTOL50'), 250, false, true)
    GiveWeaponToPed(ped, GetHashKey('WEAPON_ASSAULTRIFLE'), 250, false, false)
    lib.notify({ title = 'DM Zona', description = 'Ušao si u DM zonu! Kucaj /dmizlaz za povratak u grad.', type = 'inform' })
end)

RegisterNetEvent('ub_dmzona:client:leaveDm', function()
    inDm = false
    local ped = PlayerPedId()
    RemoveAllPedWeapons(ped, true)
    SetEntityCoords(ped, 215.4, -810.2, 30.7, false, false, false, false)
end)

CreateThread(function()
    while true do
        Wait(1000)
        if inDm and IsEntityDead(PlayerPedId()) then
            Wait(2500)
            local sp = DmSpawns[math.random(#DmSpawns)]
            NetworkResurrectLocalPlayer(sp.x, sp.y, sp.z, 0.0, true, false)
            GiveWeaponToPed(PlayerPedId(), GetHashKey('WEAPON_PISTOL50'), 250, false, true)
            GiveWeaponToPed(PlayerPedId(), GetHashKey('WEAPON_ASSAULTRIFLE'), 250, false, false)
        end
    end
end)