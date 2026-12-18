local ubDialog = UBUI or lib
local Dealers, DealerVehs, previewVeh = {}, {}, nil
local draft = nil

RegisterNetEvent('ub_properties:client:syncDealers', function(d, v) Dealers = d or {} DealerVehs = v or {} end)
CreateThread(function() Wait(2500) TriggerServerEvent('ub_properties:server:requestDealers') end)

RegisterCommand('kreirajsalon', function(_, args)
    local dtype = args[1] or 'autosalon'
    local label = table.concat(args, ' ', 2)
    if label == '' then
        return lib.notify({ title = 'Korištenje', description = '/kreirajsalon [autosalon/motocikli/bicikli/camci/helikopteri/autopijaca] [Naziv]', type = 'inform' })
    end
    local c = GetEntityCoords(PlayerPedId())
    draft = { dealerType = dtype, label = label, menu = c }
    lib.notify({ title = 'Korak 1/3', description = 'Katalog postavljen! Stani gdje stoji izložbeno vozilo i kucaj /salonizlog', type = 'inform' })
end, false)

RegisterCommand('salonizlog', function()
    if not draft then return end
    local p = PlayerPedId()
    local c = GetEntityCoords(p)
    draft.preview = vec4(c.x, c.y, c.z, GetEntityHeading(p))
    lib.notify({ title = 'Korak 2/3', description = 'Izlog snimljen! Stani gdje se spawna kupljeno vozilo i kucaj /salonspawn', type = 'inform' })
end, false)

RegisterCommand('salonspawn', function()
    if not draft or not draft.preview then return end
    local p = PlayerPedId()
    local c = GetEntityCoords(p)
    draft.spawn = vec4(c.x, c.y, c.z, GetEntityHeading(p))
    TriggerServerEvent('ub_properties:server:createDealerFull', draft)
    draft = nil
    lib.notify({ title = 'Salon', description = 'Zahtjev poslan; sačekaj potvrdu servera.', type = 'inform' })
end, false)

local active, stock, generation = nil, {}, 0
local testing, starting = false, false
function UBPropertiesDealersBusy() return active~=nil or testing or starting end
local function clearPreview()
    generation = generation + 1
    if previewVeh and DoesEntityExist(previewVeh) then DeleteEntity(previewVeh) end
    previewVeh = nil
end
local function closeSalon()
    active, stock = nil, {}
    clearPreview()
    SetNuiFocus(false, false)
    SendNUIMessage({action='close'})
end
local function nearby(d)
    return #(GetEntityCoords(PlayerPedId()) - vec3(d.menu_x,d.menu_y,d.menu_z)) < 4.0
end
local function openSalon(d)
    if active or testing or starting or IsNuiFocused() then return end
    local rows = {}
    for _,v in ipairs(DealerVehs) do
        if tonumber(v.dealership_id)==tonumber(d.id) then rows[#rows+1]=v end
    end
    active, stock = d, rows
    SetNuiFocus(true,true)
    SendNUIMessage({action='open',label=d.label,vehicles=rows})
end
local function findVehicle(id)
    for _,v in ipairs(stock) do if tonumber(v.id)==tonumber(id) then return v end end
end
RegisterNUICallback('close',function(_,cb) if active then closeSalon() end; cb({ok=true}) end)
RegisterNUICallback('preview',function(data,cb)
    local d=active; local v=findVehicle(data.id)
    if not d or not v or not nearby(d) then cb({ok=false}); return end
    clearPreview(); local ticket=generation; local hash=GetHashKey(v.model)
    if not IsModelInCdimage(hash) or not IsModelAVehicle(hash) then cb({ok=false}); return end
    RequestModel(hash); local deadline=GetGameTimer()+5000
    while not HasModelLoaded(hash) and GetGameTimer()<deadline and ticket==generation do Wait(20) end
    if ticket~=generation or not HasModelLoaded(hash) then SetModelAsNoLongerNeeded(hash); cb({ok=false}); return end
    previewVeh=CreateVehicle(hash,d.preview_x,d.preview_y,d.preview_z,d.preview_w,false,false)
    SetModelAsNoLongerNeeded(hash)
    if previewVeh==0 then previewVeh=nil; cb({ok=false}); return end
    FreezeEntityPosition(previewVeh,true); SetEntityCollision(previewVeh,false,false); SetVehicleDoorsLocked(previewVeh,2)
    cb({ok=true})
end)
RegisterNUICallback('testDrive',function(data,cb)
 local d=active; local v=findVehicle(data.id)
 if starting or testing or not d or not v or not nearby(d) then cb({ok=false,message='Zahtjev nije dostupan.'}); return end
 starting=true
 local ok,allowed,result=pcall(lib.callback.await,'ub_properties:testDriveStart',false,tonumber(d.id),tonumber(v.id))
 starting=false
 if not ok or not allowed then cb({ok=false,message=ok and result or 'Server nije odgovorio.'}); return end
 closeSalon(); testing=true; cb({ok=true})
 CreateThread(function()
  local deadline=GetGameTimer()+10000
  while testing and not NetworkDoesEntityExistWithNetworkId(result) and GetGameTimer()<deadline do Wait(100) end
  if not testing then return end
  local vehicle=NetworkGetEntityFromNetworkId(result)
  if vehicle==0 then TriggerServerEvent('ub_properties:testDriveStop'); return end
  TaskWarpPedIntoVehicle(PlayerPedId(),vehicle,-1)
  SetVehicleEngineOn(vehicle,true,true,false)
  local ends=GetGameTimer()+120000
  while testing and GetGameTimer()<ends do
   SendNUIMessage({action='testTimer',seconds=math.max(0,math.ceil((ends-GetGameTimer())/1000))})
   Wait(250)
  end
  if testing then TriggerServerEvent('ub_properties:testDriveStop') end
 end)
end)
RegisterNetEvent('ub_properties:testDriveEnd',function(reason)
 testing=false; SendNUIMessage({action='testEnd'}); lib.notify({description=reason,type='inform'})
end)
RegisterCommand('zavrsiprobu',function() if testing then TriggerServerEvent('ub_properties:testDriveStop') end end,false)
RegisterNUICallback('buy',function(data,cb)
    local d=active; local v=findVehicle(data.id)
    if not d or not v or not nearby(d) then cb({ok=false}); return end
    closeSalon(); TriggerServerEvent('ub_properties:server:buyDealerVehicle',d.id,v.id); cb({ok=true})
end)
RegisterCommand('salondodaj',function()
    if not lib.callback.await('ub_properties:server:isPlayerAdmin',false) then return end
    for _,d in ipairs(Dealers) do if nearby(d) then
        local inp=ubDialog.inputDialog('Dodaj vozilo u salon',{{type='input',label='Spawn model',required=true},{type='input',label='Naziv',required=true}})
        if inp then TriggerServerEvent('ub_properties:server:addDealerVehicle',d.id,inp[1],inp[2]) end
        return
    end end
end,false)
CreateThread(function()
    local shown=false
    while true do
        local sleep=500; local closest=nil; local best=2.0
        local p=GetEntityCoords(PlayerPedId())
        for _,d in ipairs(Dealers) do
            local dist=#(p-vec3(d.menu_x,d.menu_y,d.menu_z))
            if dist<15 then
                sleep=0
                DrawMarker(27,d.menu_x,d.menu_y,d.menu_z-0.95,0,0,0,0,0,0,1.5,1.5,1.0,0,180,255,180,false,true,2,false,nil,nil,false)
                if dist<best then closest,best=d,dist end
            end
        end
        if active and (not nearby(active) or IsEntityDead(PlayerPedId())) then closeSalon() end
        if closest and not active and not testing and not starting then
            if not shown then lib.showTextUI('[E] UB Motors'); shown=true end
            if IsControlJustReleased(0,38) then openSalon(closest) end
        elseif shown then lib.hideTextUI(); shown=false end
        Wait(sleep)
    end
end)
AddEventHandler('onResourceStop',function(name) if name==GetCurrentResourceName() then if active then closeSalon() end end end)

