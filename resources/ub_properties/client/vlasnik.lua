local ubDialog = UBUI or lib
RegisterCommand('vlasnik', function()
    local c = GetEntityCoords(PlayerPedId())
    local veh = lib.getClosestVehicle(c, 5.0, false)
    local plate = veh and GetVehicleNumberPlateText(veh):gsub('%s+', '') or nil
    local info = lib.callback.await('ub_properties:server:inspectOwnerNearby', false, c, plate)
    ubDialog.alertDialog({ header = '📋 Provjera Vlasništva (/vlasnik)', content = info or 'Nema registrovane imovine u blizini.', centered = true })
end, false)