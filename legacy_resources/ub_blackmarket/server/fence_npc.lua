RegisterNetEvent('ub_blackmarket:server:sellStolenAccessory', function(accId)
    local src = source
    if exports.ub_jobs:IsServerPolice(src) then return end

    local p = exports.qbx_core:GetPlayer(src)
    if not p then return end
    local cid = p.PlayerData.citizenid

    local acc = MySQL.single.await('SELECT * FROM ub_player_accessories WHERE id = ? AND citizenid = ? AND location = "thief_bag"', { accId, cid })
    if not acc then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Otkupljivač', description = 'Taj predmet više nije u tvojoj torbi!', type = 'error' })
    end

    local pct = math.random(25, 40) / 100.0
    local payout = math.max(15, math.floor((acc.price or 500) * pct))

    MySQL.update.await('DELETE FROM ub_player_accessories WHERE id = ?', { accId })
    p.Functions.AddMoney('cash', payout, 'ub-fence-sell')

    TriggerClientEvent('ox_lib:notify', src, {
        title = 'Roba otkupljena!',
        description = string.format('Prodao si "%s" za $%d (%d%% tržišne cijene).', acc.item_name, payout, math.floor(pct * 100)),
        type = 'success'
    })
end)