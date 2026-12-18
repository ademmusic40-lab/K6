local ubDialog = UBUI or lib
local SpawnedPlayerVehicles = {}

local SlotCommands = {
    { cmd = 'v',  title = 'Auto 1 (/v)' },  { cmd = 'v2', title = 'Auto 2 (/v2)' },
    { cmd = 'v3', title = 'Auto 3 (/v3)' },  { cmd = 'v4', title = 'Auto 4 (/v4)' },
    { cmd = 'v5', title = 'Auto 5 (/v5)' },  { cmd = 'v6', title = 'Auto 6 (/v6)' },
    { cmd = 'v7', title = 'Auto 7 (/v7)' },  { cmd = 'v8', title = 'Auto 8 (/v8)' },
    { cmd = 'v9', title = 'Auto 9 (/v9)' },  { cmd = 'v10', title = 'Auto 10 (/v10)' },
    { cmd = 'mo',  title = 'Motor 1 (/mo)' }, { cmd = 'mo2', title = 'Motor 2 (/mo2)' },
    { cmd = 'mo3', title = 'Motor 3 (/mo3)' }, { cmd = 'mo4', title = 'Motor 4 (/mo4)' },
    { cmd = 'mo5', title = 'Motor 5 (/mo5)' },
    { cmd = 'plovilo', title = 'Plovilo 1 (/plovilo)' },
    { cmd = 'plovilo2', title = 'Plovilo 2 (/plovilo2)' },
    { cmd = 'plovilo3', title = 'Plovilo 3 (/plovilo3)' },
    { cmd = 'letjelica', title = 'Letjelica 1 (/letjelica)' },
    { cmd = 'letjelica2', title = 'Letjelica 2 (/letjelica2)' },
    { cmd = 'letjelica3', title = 'Letjelica 3 (/letjelica3)' },
    { cmd = 'biciklo', title = 'Biciklo (/biciklo)' }
}

for _, s in ipairs(SlotCommands) do
    RegisterCommand(s.cmd, function()
        OpenVehicleSlotMenu(s.cmd, s.title)
    end, false)
end

RegisterCommand('parkiraj', function()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then
        return lib.notify({ title = 'Parking', description = 'Moraš biti u svom vozilu!', type = 'error' })
    end
    local plate = GetVehicleNumberPlateText(veh):gsub('%s+', '')
    local c = GetEntityCoords(veh)
    local h = GetEntityHeading(veh)
    TriggerServerEvent('ub_vehicles:server:parkVehicle', plate, vec4(c.x, c.y, c.z, h))
end, false)

function OpenVehicleSlotMenu(slotCmd, menuTitle)
    local vehData = lib.callback.await('ub_vehicles:server:getVehicleBySlot', false, slotCmd)
    if not vehData then
        return lib.notify({ title = menuTitle, description = 'Nemaš registrovano vozilo na ovom slotu!', type = 'error' })
    end

    local alarmText = (vehData.alarm_on == 1) and '🟢 UKLJUČEN (Klikni da isključiš)' or '🔴 ISKLJUČEN (Klikni da uključiš)'

    local options = {
        {title='Tuning i modifikacije',icon='wrench',description='U radionici koristi /tuning uz parkirano vozilo.',onSelect=function() ExecuteCommand('tuning') end},
        {title=vehData.ub_impound_id and 'Zaplijenjeno vozilo' or vehData.stored_garage_id and 'Vozilo u garaži' or 'Garaže i parking',icon='square-parking',onSelect=function() ExecuteCommand(vehData.ub_impound_id and 'depo' or 'garaza') end},
        {title='Kilometraža i servis',icon='wrench',description=('%.1f km | Posljednji servis: %.1f km'):format(tonumber(vehData.ub_mileage_km) or 0,tonumber(vehData.ub_service_km) or 0),onSelect=function()
            lib.notify({type='inform',description='Stanje uživo: /stanjevozila | Servis: /servis | Ponuda mehaničara: /servisponuda'})
        end},
        {title='Osigurana popravka',description='70% pokriće | Šalter dokumenata',onSelect=function()
            local q=lib.callback.await('ub_vehicles:server:claimQuote',false,vehData.plate)
            if not q then return lib.notify({type='error',description='Popravka nedostupna: provjeri policu, lokaciju, stanje vozila i limit.'}) end
            if ubDialog.alertDialog({header='Osigurana popravka',content=('Trošak $%d | Pokriće $%d | Učešće $%d'):format(q.cost,q.coverage,q.share),cancel=true})=='confirm' then TriggerServerEvent('ub_vehicles:server:repairClaim') end
        end},
        {title='Osiguranje vozila',description='Polisa na 30 dana | Šalter dokumenata',onSelect=function()
            local q=lib.callback.await('ub_vehicles:server:insuranceQuote',false,vehData.plate)
            if not q then return lib.notify({type='error',description='Dođi na šalter dokumenata.'}) end
            if q.expires>0 then return lib.notify({type='inform',description='Polisa aktivna do: '..(q.expiryLabel or tostring(q.expires))}) end
            if not q.registered then return lib.notify({type='error',description='Prvo registruj vozilo.'}) end
            if ubDialog.alertDialog({header='Osiguranje na 30 dana',content=('Cijena: $%d'):format(q.fee),cancel=true})=='confirm' then TriggerServerEvent('ub_vehicles:server:buyInsurance',vehData.plate) end
        end},
        {title='Zamijeni tablice ($150)',onSelect=function()
            if ubDialog.alertDialog({header='Zamjena tablica',content='Stari dokument prestaje važiti. Potvrdi $150.',cancel=true})=='confirm' then TriggerServerEvent('ub_vehicles:server:replacePlate',vehData.plate) end
        end},
        {title='Saobraćajna dozvola',onSelect=function()
            if ubDialog.alertDialog({header='Saobraćajna dozvola',content='Prvo izdavanje besplatno, zamjena $50. Potvrdi na šalteru.',cancel=true})=='confirm' then
                local ok,msg=lib.callback.await('ub_documents:issueVehicle',false,vehData.ub_vin)
                lib.notify({type=ok and 'success' or 'error',description=msg})
            end
        end},
        {title='Registracija vozila',description='VIN: '..(vehData.ub_vin or '?')..' | Šalter dokumenata',onSelect=function()
            local q=lib.callback.await('ub_vehicles:server:registrationQuote',false,vehData.plate)
            if not q then return lib.notify({type='error',description='Dođi na šalter dokumenata.'}) end
            if ubDialog.alertDialog({header='Registracija na 30 dana',content=('Cijena: $%d'):format(q.fee),cancel=true})=='confirm' then TriggerServerEvent('ub_vehicles:server:registerVehicle',vehData.plate) end
        end},
        {
            title = string.format('📍 Lociraj / Spawna vozilo [%s]', vehData.plate),
            description = 'Postavi GPS ili dovedi vozilo sa mjesta gdje je parkirano',
            icon = 'location-dot',
            onSelect = function() HandleLocateOrSpawn(vehData) end
        },
        {
            title = '🅿️ Parkiraj vozilo na trenutnoj lokaciji',
            description = 'Trajno pamti ovo mjesto za buduće spawnovanje',
            icon = 'square-parking',
            onSelect = function()
                local veh = SpawnedPlayerVehicles[vehData.plate]
                if not veh or not DoesEntityExist(veh) or #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(veh)) > 10.0 then
                    return lib.notify({ title = 'Parking', description = 'Vozilo mora biti spawnovano pored tebe!', type = 'error' })
                end
                local c = GetEntityCoords(veh)
                local h = GetEntityHeading(veh)
                TriggerServerEvent('ub_vehicles:server:parkVehicle', vehData.plate, vec4(c.x, c.y, c.z, h))
            end
        },
        {
            title = '🚨 Alarm: ' .. alarmText,
            icon = 'bell',
            onSelect = function() TriggerServerEvent('ub_vehicles:server:toggleAlarm', vehData.plate) end
        },
        {
            title = '🤝 Prodaj vozilo drugom igraču',
            icon = 'handshake',
            onSelect = function()
                local inp = ubDialog.inputDialog('Prodaja vozila (' .. vehData.plate .. ')', {
                    { type = 'number', label = 'ID kupca', min = 1, required = true },
                    { type = 'number', label = 'Prodajna cijena ($)', min = 1, required = true }
                })
                if inp and inp[1] and inp[2] then
                    TriggerServerEvent('ub_vehicles:server:offerSellToPlayer', vehData.plate, tonumber(inp[1]), tonumber(inp[2]))
                end
            end
        },
        {
            title = '🏛️ Zatraži ponudu državnog otkupa',
            icon = 'money-bill-transfer',
            onSelect = function()
                local quote = lib.callback.await('ub_vehicles:server:stateQuote', false, vehData.plate)
                if not quote then return lib.notify({type='error',description='Otkup nedostupan. Vozilo mora biti izvan garaže i mape.'}) end
                local confirm = ubDialog.alertDialog({
                    header = 'Potvrda prodaje državi',
                    content = string.format('Sigurno želiš prodati **%s [%s]** za **$%d**?', vehData.vehicle:upper(), vehData.plate, quote.price),
                    centered = true,
                    cancel = true
                })
                if confirm == 'confirm' then
                    TriggerServerEvent('ub_vehicles:server:sellToState', quote.token)
                end
            end
        }
    }

    ubDialog.registerContext({ id = 'ub_veh_slot_' .. slotCmd, title = string.format('%s — %s [%s]', menuTitle, vehData.vehicle:upper(), vehData.plate), options = options })
    ubDialog.showContext('ub_veh_slot_' .. slotCmd)
end

function HandleLocateOrSpawn(vehData)
    if vehData.ub_impound_id or tonumber(vehData.state)==2 then return ExecuteCommand('depo') end
    if vehData.stored_garage_id then return ExecuteCommand('garaza') end
    local existing = SpawnedPlayerVehicles[vehData.plate]
    if existing and DoesEntityExist(existing) then
        local c = GetEntityCoords(existing)
        SetNewWaypoint(c.x, c.y)
        return lib.notify({ title = 'GPS Lokator', description = 'Vozilo je već na mapi — označeno na GPS-u!', type = 'inform' })
    end

    if not vehData.park_x then
        return lib.notify({ title = 'Parking', description = 'Vozilo još nema sačuvano parking mjesto!', type = 'warning' })
    end

    local net=lib.callback.await('ub_vehicles:server:spawnOwned',false,vehData.slot_cmd)
    if not net then return lib.notify({description='Vozilo nedostupno ili transakcija u toku.',type='error'}) end
    local untilAt=GetGameTimer()+1000
    while not NetworkDoesEntityExistWithNetworkId(net) and GetGameTimer()<untilAt do Wait(50) end
    if NetworkDoesEntityExistWithNetworkId(net) then
        local v=NetToVeh(net)
        if v~=0 then SpawnedPlayerVehicles[vehData.plate]=v; local c=GetEntityCoords(v); SetNewWaypoint(c.x,c.y) end
    else SetNewWaypoint(vehData.park_x,vehData.park_y) end
    lib.notify({description='Vozilo označeno na GPS-u.',type='success'})
end

RegisterNetEvent('ub_vehicles:client:receiveBuyOffer', function(sellerId, sellerName, vehModel, plate, price, token, tax)
    local res = ubDialog.alertDialog({
        header = 'Ponuda za kupovinu vozila',
        content = string.format('**%s** (ID: %d) ti nudi **%s [%s]** za **$%d**.', sellerName, sellerId, vehModel:upper(), plate, price) .. ('\nPorez: $%d; ukupno: $%d'):format(tax or 0,price+(tax or 0)),
        centered = true,
        cancel = true
    })
    if res == 'confirm' then
        TriggerServerEvent('ub_vehicles:server:acceptBuyOffer', token)
    end
end)