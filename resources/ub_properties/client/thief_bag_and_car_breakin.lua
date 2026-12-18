local ubDialog = UBUI or lib
RegisterCommand('torba', function()
    local access=lib.callback.await('ub_core:server:illegalJobEligibility',false)
    if not access or not access.allowed then return lib.notify({type='error',description=access and access.reason or 'Registar organizacija nije dostupan.'}) end
    local bagItems = lib.callback.await('ub_properties:server:getStoredAccessories', false, 'thief_bag', nil)
    if not bagItems or #bagItems == 0 then return lib.notify({ title = 'Torba (/torba)', description = 'Lopovska torba je prazna.', type = 'inform' }) end
    local opts = {}
    for _, item in ipairs(bagItems) do
        opts[#opts + 1] = { title = item.item_name, onSelect = function() TriggerServerEvent('ub_properties:server:moveAccessoryToStorage', item.id, 'player', nil) end }
    end
    ubDialog.registerContext({ id = 'ub_thief_bag_menu', title = '🎒 Lopovska Torba (/torba)', options = opts })
    ubDialog.showContext('ub_thief_bag_menu')
end, false)
-- /obijauto is handled by the server-side G1 eligibility gate. No legacy skill check or looting.
