local ubDialog = UBUI or lib
-- Exterior menu only: no local cloned vehicles, teleport or client-created owned cars.
local garages={}
local working=false
local lastRefresh=0
local blips={}
local function notify(msg,kind) lib.notify({title='UB Garaže',description=msg,type=kind or 'inform'}) end
local function refresh(force)
 if not force and GetGameTimer()-lastRefresh<10000 then return end
 local ok,rows=pcall(lib.callback.await,'ub_vehicles:server:garageList',false)
 if not ok or type(rows)~='table' then return end
 garages=rows;lastRefresh=GetGameTimer()
 for _,b in pairs(blips) do RemoveBlip(b) end;blips={}
 for _,g in ipairs(garages) do
  local b=AddBlipForCoord(g.enter_x,g.enter_y,g.enter_z)
  SetBlipSprite(b,g.ub_public_key==UBGarage.releaseKey and 68 or 357); SetBlipColour(b,g.garage_type=='public' and 3 or 2);SetBlipScale(b,0.65);SetBlipAsShortRange(b,true)
  BeginTextCommandSetBlipName('STRING');AddTextComponentString(g.label);EndTextCommandSetBlipName(b);blips[g.id]=b
 end
end
local function nearbyGarage()
 local p=GetEntityCoords(PlayerPedId());local best,dist
 for _,g in ipairs(garages) do
  local d=#(p-vector3(g.enter_x,g.enter_y,g.enter_z))
  if not dist or d<dist then best,dist=g,d end
 end
 return best,dist
end
local function nearbyVehicle(radius)
 local ped=PlayerPedId();local cur=GetVehiclePedIsIn(ped,false)
 if cur~=0 and Entity(cur).state.ubOwnedVin then return cur end
 local pos=GetEntityCoords(ped);local nearest,dist=nil,radius
 for _,v in ipairs(GetGamePool('CVehicle')) do
  if NetworkGetEntityIsNetworked(v) and Entity(v).state.ubOwnedVin then
   local d=#(GetEntityCoords(v)-pos);if d<dist then nearest,dist=v,d end
  end
 end
 return nearest
end
local function pay(q,kind)
 if not q then return notify('Ponuda trenutno nije dostupna. Provjeri lokaciju, uslove i stanje.','error') end
 local desc=kind=='buy' and ('Kupovina garaže: %s. Cijena $%d s bankovnog računa.'):format(q.label,q.amount) or ('Oslobađanje vozila %s: $%d s bankovnog računa.'):format(q.plate,q.amount)
 if ubDialog.alertDialog({header=kind=='buy' and 'Kupi garažu' or 'Preuzmi iz depoa',content=desc,cancel=true,centered=true})~='confirm' then return end
 if working then return end;working=true
 local ok,result=pcall(lib.callback.await,'ub_vehicles:server:garagePay',false,q.token)
 working=false
 if ok and result then
  notify(kind=='buy' and 'Garaža kupljena.' or 'Vozilo oslobođeno. Preuzmi ga u meniju garaže policijskog depoa.','success');refresh(true)
 else notify('Uplata nije potvrđena. Provjeri račun i kontaktiraj administraciju prije ponavljanja.','error') end
end
local function store(g)
 if working then return end
 if IsPedInAnyVehicle(PlayerPedId(),false) then return notify('Ugasi motor, izađi iz vozila i ponovi.','error') end
 local v=nearbyVehicle(UBGarage.radius)
 if not v or GetIsVehicleEngineRunning(v) then return notify('Priđi svom zaustavljenom vozilu i ugasi motor.','error') end
 working=true
 local ok,result=pcall(lib.callback.await,'ub_vehicles:server:garageStore',false,g.id,NetworkGetNetworkIdFromEntity(v))
 working=false
 if ok and result then notify('Vozilo je spremljeno u garažu.','success');refresh(true)
 else notify('Spremanje nije potvrđeno: provjeri vlasništvo, kapacitet, prazna sjedišta i lokaciju.','error') end
end
local function retrieve(g,v)
 if working then return end;working=true
 local ok,net=pcall(lib.callback.await,'ub_vehicles:server:garageRetrieve',false,g.id,v.id)
 working=false
 if not ok or not net then return notify('Preuzimanje nedostupno. Provjeri izlaz garaže i stanje vozila.','error') end
 notify('Vozilo preuzeto. Ključevi su dodijeljeni.','success');refresh(true)
 local deadline=GetGameTimer()+3000
 while not NetworkDoesEntityExistWithNetworkId(net) and GetGameTimer()<deadline do Wait(50) end
 if NetworkDoesEntityExistWithNetworkId(net) then local e=NetToVeh(net);if e~=0 then local c=GetEntityCoords(e);SetNewWaypoint(c.x,c.y) end end
end
local function openGarage(g,storageOnly)
 if working or not g then return end
 if IsPedInAnyVehicle(PlayerPedId(),false) then return notify('Ugasi motor i izađi iz vozila.','error') end
 if g.garage_type~='public' and not storageOnly then TriggerEvent('ub_properties:client:openEstate','garage',g.id);return end
 if tonumber(g.is_for_sale)==1 then
  local q=lib.callback.await('ub_vehicles:server:garageBuyQuote',false,g.id);return pay(q,'buy')
 end
 local data=lib.callback.await('ub_vehicles:server:garageContents',false,g.id)
 if not data then return notify('Nemaš pristup ovoj garaži.','error') end
 local rows={}
 if data.access and g.garage_type~='public' then rows[#rows+1]={title='Spremi svoje vozilo',icon='square-parking',description=('%d / %d mjesta'):format(data.used,data.capacity),disabled=data.used>=data.capacity,onSelect=function() store(g) end}
 else rows[#rows+1]={title='Preuzimanje ranije spremljenih vozila',description='Novo spremanje nije dozvoljeno.',disabled=true} end
 for _,v in ipairs(data.vehicles) do
  rows[#rows+1]={title=('%s [%s]'):format(v.vehicle:upper(),v.plate),description=('%.1f km | %.1f goriva%s'):format(tonumber(v.ub_mileage_km) or 0,tonumber(v.ub_fuel_litres) or 0,tonumber(v.ub_mechanical_fault)==1 and ' | kvar' or ''),icon='car',onSelect=function() retrieve(g,v) end}
 end
 if g.ub_public_key==UBGarage.releaseKey then rows[#rows+1]={title='Zaplijenjena vozila',icon='lock',onSelect=function() ExecuteCommand('depo') end} end
 ubDialog.registerContext({id='ub_garage_contents',title=data.label,options=rows});ubDialog.showContext('ub_garage_contents')
end
RegisterNetEvent('ub_vehicles:client:garageVehicles',function(id)
 refresh(true);for _,g in ipairs(garages) do if g.id==id then return openGarage(g,true) end end;notify('Nemaš pristup garaži.','error')
end)
RegisterCommand('garaza',function()
 refresh(true)
 local g,d=nearbyGarage()
 if g and d<=UBGarage.radius then return openGarage(g) end
 local rows={}
 for _,x in ipairs(garages) do
  local desc=tonumber(x.is_for_sale)==1 and ('$%d | Level %d+'):format(x.price,x.min_level) or ('Spremljeno: %d / %d'):format(x.stored,x.capacity)
  rows[#rows+1]={title=x.label,description=desc,icon='location-dot',onSelect=function() SetNewWaypoint(x.enter_x,x.enter_y);notify('Lokacija označena na GPS-u.') end}
 end
 if #rows==0 then return notify('Nema dostupnih garaža.','error') end
 ubDialog.registerContext({id='ub_garage_list',title='Garaže',options=rows});ubDialog.showContext('ub_garage_list')
end,false)
RegisterCommand('spremivozilo',function()
 refresh(false);local g,d=nearbyGarage();if g and d<=UBGarage.radius then store(g) else notify('Priđi ulazu u garažu.','error') end
end,false)
RegisterCommand('depo',function()
 local data=lib.callback.await('ub_vehicles:server:impoundList',false)
 if not data then return notify('Depo trenutno nije dostupan.','error') end
 local rows={{title='Lokacija policijskog depoa',icon='location-dot',onSelect=function() SetNewWaypoint(data.x,data.y) end}}
 if #data.vehicles==0 then rows[#rows+1]={title='Nema zaplijenjenih vozila',disabled=true} end
 for _,v in ipairs(data.vehicles) do
  rows[#rows+1]={title=('%s [%s] | $%d'):format(v.vehicle:upper(),v.plate,v.fee),description=v.reason,icon='lock',disabled=not data.near or v.status~='held',onSelect=function()
   local q=lib.callback.await('ub_vehicles:server:impoundQuote',false,v.id);pay(q,'release')
  end}
 end
 ubDialog.registerContext({id='ub_impound_list',title='Policijski depo',options=rows});ubDialog.showContext('ub_impound_list')
end,false)
RegisterCommand('zaplijeni',function()
 if working or IsPedInAnyVehicle(PlayerPedId(),false) then return end
 local v=nearbyVehicle(5);if not v then return notify('Nema privatnog vozila u blizini.','error') end
 local reason=ubDialog.inputDialog('Zapljena vozila',{{type='input',label='Obavezni razlog zapljene',required=true,min=5,max=120}})
 if not reason or not reason[1] then return end
 if ubDialog.alertDialog({header='Potvrdi zapljenu',content='Zaplijeniti '..GetVehicleNumberPlateText(v)..'? Vozilo mora biti prazno i zaustavljeno.',cancel=true})~='confirm' then return end
 working=true
 local ok,result=pcall(lib.callback.await,'ub_vehicles:server:impoundVehicle',false,NetworkGetNetworkIdFromEntity(v),reason[1])
 working=false
 notify(ok and result and 'Vozilo zaplijenjeno.' or 'Zapljena nije potvrđena. Potrebna policijska dužnost, prazno vozilo i valjano stanje.',ok and result and 'success' or 'error')
end,false)
CreateThread(function()
 Wait(3000);refresh(true)
 while true do
  Wait(30000);refresh(true)
 end
end)
CreateThread(function()
 while true do
  local sleep=800
  local g,d=nearbyGarage()
  if g and d<25 then
   sleep=0
   DrawMarker(27,g.enter_x,g.enter_y,g.enter_z-0.9,0,0,0,0,0,0,2.2,2.2,1.0,60,180,255,180,false,true,2,false,nil,nil,false)
   if d<3.0 then
    BeginTextCommandDisplayHelp('STRING');AddTextComponentSubstringPlayerName('~INPUT_CONTEXT~ '..g.label..' | /garaza');EndTextCommandDisplayHelp(0,false,true,-1)
    if not working and IsControlJustReleased(0,38) then CreateThread(function() openGarage(g) end);Wait(600) end
   end
  end
  Wait(sleep)
 end
end)
AddEventHandler('onResourceStop',function(r) if r==GetCurrentResourceName() then for _,b in pairs(blips) do RemoveBlip(b) end end end)
