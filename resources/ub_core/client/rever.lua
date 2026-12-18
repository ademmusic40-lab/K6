local ubDialog = UBUI or lib
-- ub_core / client / rever.lua  (/rever: 4 skrivena slota za oružje, zaštićeno od smrti)

local ReverWeapons = {
    'WEAPON_PISTOL', 'WEAPON_COMBATPISTOL', 'WEAPON_PISTOL50', 'WEAPON_SNSPISTOL', 'WEAPON_HEAVYPISTOL',
    'WEAPON_VINTAGEPISTOL', 'WEAPON_APPISTOL', 'WEAPON_MICROSMG', 'WEAPON_MINISMG', 'WEAPON_SAWNOFFSHOTGUN'
}

local function CurrentReverWeapon()
    local ped = PlayerPedId()
    local hash = GetSelectedPedWeapon(ped)
    for _, name in ipairs(ReverWeapons) do
        if joaat(name) == hash then
            return name, GetAmmoInPedWeapon(ped, hash)
        end
    end
end

local function OpenRever()
    local slots = lib.callback.await('ub_core:server:getReverSlots', false) or {}
    local options = {}
    for i = 1, 4 do
        local s = slots[i]
        if s then
            options[#options + 1] = {
                title = ('Slot %d — %s'):format(i, s.weapon_name:gsub('WEAPON_', '')),
                description = ('Municija: %d  |  Klikni da izvučeš oružje'):format(s.ammo or 0),
                icon = 'gun',
                onSelect = function() TriggerServerEvent('ub_core:server:withdrawWeaponFromRever', i) end
            }
        else
            options[#options + 1] = { title = ('Slot %d — prazan'):format(i), icon = 'minus', disabled = true }
        end
    end
    options[#options + 1] = {
        title = 'Sakrij oružje koje držiš u ruci',
        description = 'Samo pištolji i manje automatske puške',
        icon = 'eye-slash',
        onSelect = function()
            local name, ammo = CurrentReverWeapon()
            if not name then
                return lib.notify({ title = 'Rever', description = 'Moraš držati pištolj/SMG u ruci.', type = 'error' })
            end
            TriggerServerEvent('ub_core:server:storeWeaponInRever', name, ammo)
        end
    }
    ubDialog.registerContext({ id = 'ub_rever_menu', title = '🧥 Unutrašnji rever (/rever)', options = options })
    ubDialog.showContext('ub_rever_menu')
end

RegisterCommand('rever', OpenRever, false)

-- Server je već vratio oružje u inventar; ručno dajemo samo ako nema ox_inventory
RegisterNetEvent('ub_core:client:equipFromRever', function(weaponName, ammo)
    if GetResourceState('ox_inventory') ~= 'started' then
        GiveWeaponToPed(PlayerPedId(), joaat(weaponName), tonumber(ammo) or 60, false, true)
    end
end)

