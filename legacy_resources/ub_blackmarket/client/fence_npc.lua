local FenceCoords = vec4(762.4, -1298.8, 26.3, 180.0)
local fencePed = nil

CreateThread(function()
    local model = GetHashKey('a_m_m_tramp_01')
    lib.requestModel(model)
    fencePed = CreatePed(4, model, FenceCoords.x, FenceCoords.y, FenceCoords.z - 1.0, FenceCoords.w, false, false)
    SetEntityInvincible(fencePed, true)
    FreezeEntityPosition(fencePed, true)
    SetBlockingOfNonTemporaryEvents(fencePed, true)
    TaskStartScenarioInPlace(fencePed, 'WORLD_HUMAN_SMOKING', 0, true)

    while true do
        local sleep = 1000
        local pCoords = GetEntityCoords(PlayerPedId())
        local dist = #(pCoords - vec3(FenceCoords.x, FenceCoords.y, FenceCoords.z))

        if dist < 12.0 then
            sleep = 0
            if dist < 2.2 then
                lib.showTextUI('[E] Razgovaraj sa čudnim otkupljivačem')
                if IsControlJustReleased(0, 38) then
                    if exports.ub_jobs:IsPlayerPolice() then
                        lib.notify({ title = 'Šaner', description = 'Bježi odavde pandurčino, ne znam ja ništa!', type = 'error' })
                    else
                        OpenFenceMenu()
                    end
                end
            else
                lib.hideTextUI()
            end
        end
        Wait(sleep)
    end
end)

function OpenFenceMenu()
    local bagItems = lib.callback.await('ub_properties:server:getStoredAccessories', false, 'thief_bag', nil)
    local options = {}

    for _, item in ipairs(bagItems or {}) do
        local minOffer = math.floor((item.price or 500) * 0.25)
        local maxOffer = math.floor((item.price or 500) * 0.40)

        options[#options + 1] = {
            title = string.format('💰 Prodaj ukradeno: %s', item.item_name),
            description = string.format('Procjena otkupljivača: $%d - $%d (25%% - 40%% tržišne cijene)', minOffer, maxOffer),
            icon = 'sack-dollar',
            onSelect = function()
                TriggerServerEvent('ub_blackmarket:server:sellStolenAccessory', item.id)
            end
        }
    end

    if #options == 0 then
        options[#options + 1] = {
            title = 'Nemaš ukradene robe u /torba',
            description = 'Opljačkaj kuću (/provala) ili obij privatno vozilo (/obijauto) i donesi robu ovdje.',
            icon = 'box-open',
            disabled = true
        }
    end

    lib.registerContext({ id = 'ub_fence_npc_menu', title = '🕵️ Čudni Otkupljivač (Crno Tržište)', options = options })
    lib.showContext('ub_fence_npc_menu')
end