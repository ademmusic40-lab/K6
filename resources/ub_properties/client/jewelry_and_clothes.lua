local ubDialog = UBUI or lib
local CategorySlots = {
    sat      = { isProp = true,  slot = 6, label = 'Satovi' },
    ogrlica  = { isProp = false, slot = 7, label = 'Ogrlice / Lanci' },
    prstenje = { isProp = true,  slot = 7, label = 'Prstenje / Narukvice' },
    naocale  = { isProp = true,  slot = 1, label = 'Naočale' },
    bandana  = { isProp = false, slot = 1, label = 'Maske / Bandane' },
    sesir    = { isProp = true,  slot = 0, label = 'Šeširi / Kape' }
}

local function ApplyAccessoryVisual(cat, drawable, texture, equip)
    local ped = PlayerPedId()
    local cfg = CategorySlots[cat]
    if not cfg then return end
    if cfg.isProp then
        if equip then SetPedPropIndex(ped, cfg.slot, drawable, texture, true) else ClearPedProp(ped, cfg.slot) end
    else
        if equip then SetPedComponentVariation(ped, cfg.slot, drawable, texture, 2) else SetPedComponentVariation(ped, cfg.slot, 0, 0, 2) end
    end
end

RegisterNetEvent('ub_properties:client:applySavedAccessories', function(items)
    for cat, _ in pairs(CategorySlots) do ApplyAccessoryVisual(cat, 0, 0, false) end
    for _, it in ipairs(items or {}) do
        if it.equipped == 1 then ApplyAccessoryVisual(it.category, it.drawable_id, it.texture_id, true) end
    end
end)

RegisterNetEvent('ub_properties:client:openAccessoryShop', function(bizId, bizLabel, shopType)
    local catalog = lib.callback.await('ub_properties:server:getShopCatalogByType', false, shopType)
    local isAdmin = lib.callback.await('ub_properties:server:isPlayerAdmin', false)
    local options = {}

    for _, item in ipairs(catalog or {}) do
        options[#options + 1] = {
            title = string.format('%s — $%s', item.item_name, item.price),
            onSelect = function()
                ApplyAccessoryVisual(item.category, item.drawable_id, item.texture_id, true)
                local confirm = ubDialog.alertDialog({ header = bizLabel, content = string.format('Kupiti **%s** za **$%s**?', item.item_name, item.price), centered = true, cancel = true })
                if confirm == 'confirm' then TriggerServerEvent('ub_properties:server:buyJewelryItem', bizId, item.id)
                else TriggerServerEvent('ub_properties:server:refreshMyAccessories') end
            end
        }
    end

    if isAdmin then
        local cats = { { value='sat', label='Sat' }, { value='ogrlica', label='Ogrlica' }, { value='prstenje', label='Prstenje' }, { value='naocale', label='Naočale' }, { value='bandana', label='Bandana' }, { value='sesir', label='Šešir' } }
        options[#options + 1] = {
            title = '➕ [ADMIN] Dodaj artikl u radnju',
            onSelect = function()
                local inp = ubDialog.inputDialog('Dodaj u: ' .. bizLabel, {
                    { type = 'select', label = 'Kategorija', options = cats, required = true },
                    { type = 'input', label = 'Naziv artikla', required = true },
                    { type = 'number', label = 'Cijena ($)', min = 10, required = true },
                    { type = 'number', label = 'Drawable ID', min = 0, required = true },
                    { type = 'number', label = 'Texture ID', min = 0, default = 0, required = true }
                })
                if inp then TriggerServerEvent('ub_properties:server:addJewelryCatalogItem', inp[1], inp[2], tonumber(inp[3]), tonumber(inp[4]), tonumber(inp[5])) end
            end
        }
    end
    ubDialog.registerContext({ id = 'ub_acc_shop_' .. shopType, title = bizLabel, options = options })
    ubDialog.showContext('ub_acc_shop_' .. shopType)
end)

RegisterCommand('odjeca', function()
    local myItems = lib.callback.await('ub_properties:server:getMyAccessories', false)
    local options = {
        { title = '👕 Skini sve dodatke', onSelect = function() for cat, _ in pairs(CategorySlots) do ApplyAccessoryVisual(cat, 0, 0, false) end TriggerServerEvent('ub_properties:server:unequipAllAccessories') end }
    }
    for _, item in ipairs(myItems or {}) do
        local isEq = (item.equipped == 1)
        options[#options + 1] = {
            title = string.format('%s %s', isEq and '🟢 [OBUČENO]' or '⚪ [U TORBI]', item.item_name),
            onSelect = function() ApplyAccessoryVisual(item.category, item.drawable_id, item.texture_id, not isEq) TriggerServerEvent('ub_properties:server:toggleAccessoryEquip', item.id, item.category, not isEq) end
        }
    end
    ubDialog.registerContext({ id = 'ub_odjeca_menu', title = '👔 Garderober (/odjeca)', options = options })
    ubDialog.showContext('ub_odjeca_menu')
end, false)