local ubDialog = UBUI or lib
local current,seen={},{}
local running
local function notify(msg,kind) lib.notify({title='UB Servis',description=msg,type=kind or 'error'}) end
local function vehicle()
 local ped=PlayerPedId(); local v=GetVehiclePedIsIn(ped,false)
 if v~=0 and Entity(v).state.ubMaintenance then return v end
 local nearest,dist=nil,8.0
 for _,e in ipairs(GetGamePool('CVehicle')) do
  if NetworkGetEntityIsNetworked(e) and Entity(e).state.ubMaintenance then
   local d=#(GetEntityCoords(e)-GetEntityCoords(ped))
   if d<dist then nearest,dist=e,d end
  end
 end
 return nearest
end
local function showStatus(m)
 local wear=math.max(0,m.km-m.last)
 local status=m.fault and 'Kvar – vozilo zahtijeva servis' or wear>=m.interval and 'Servis dospio' or wear>=m.interval*UBMaintenance.warnAt and 'Uskoro servis' or 'Ispravno'
 ubDialog.registerContext({id='ub_maintenance_status',title='Stanje vozila',options={
  {title=status,icon=m.fault and 'triangle-exclamation' or 'wrench',disabled=true},
  {title=('Kilometraža: %.1f km'):format(m.km),disabled=true},
  {title=('Od servisa: %.1f / %d km'):format(wear,m.interval),progress=math.min(100,wear/m.interval*100),disabled=true},
  {title=('Oštećene gume: %d | Stakla: %d'):format(UBMaintenance.count(m.tyres),UBMaintenance.count(m.windows)),disabled=true}
 }})
 ubDialog.showContext('ub_maintenance_status')
end
RegisterCommand('stanjevozila',function()
 local v=vehicle(); if not v then return notify('Priđi privatnom vozilu.') end
 showStatus(Entity(v).state.ubMaintenance)
end,false)
local function progress(id,seconds,worker)
 if running then return TriggerServerEvent('ub_vehicles:server:serviceCancel',id) end
 running=id
 CreateThread(function()
  local ok=lib.progressCircle({duration=seconds*1000,label=worker and 'Popravka vozila...' or 'Servis vozila...',position='bottom',canCancel=true,useWhileDead=false,disable={car=true,combat=true,move=true},anim=worker and {scenario='WORLD_HUMAN_VEHICLE_MECHANIC'} or nil})
  if running==id and not ok then TriggerServerEvent('ub_vehicles:server:serviceCancel',id) end
  -- Completion and payment come exclusively from server.
  Wait(15000)
  if running==id then running=nil; notify('Provjeri račun i stanje vozila prije ponavljanja servisa.') end
 end)
end
local function accept(q)
 if running then return end
 local description=('Cijena: $%d (bankovni račun). Trajanje: %d s.\n\nRedovni servis, gume i stakla. %s'):format(q.amount,q.duration,q.full and 'Uključena popravka motora i karoserije.' or 'Motor i karoserija nisu uključeni: serverska provjera nije dostupna.')
 if q.mechanic then description=description..('\nMehaničar ID: %d'):format(q.mechanic) end
 if ubDialog.alertDialog({header='Potvrdi servis',content=description,cancel=true,centered=true})~='confirm' then return end
 if lib.callback.await('ub_vehicles:server:serviceStart',false,q.token) then progress(q.token,q.duration,false) else notify('Ponuda istekla, nedovoljna sredstva ili vozilo nije spremno.') end
end
RegisterCommand('servis',function()
 if running or IsPedInAnyVehicle(PlayerPedId(),false) then return notify('Izađi iz vozila.') end
 local v=vehicle()
 if not v or GetIsVehicleEngineRunning(v) then return notify('Priđi svom vozilu, ugasi motor i parkiraj u servisnoj zoni.') end
 local q=lib.callback.await('ub_vehicles:server:serviceQuote',false,NetworkGetNetworkIdFromEntity(v))
 if q then accept(q) else notify('Servis nedostupan. Provjeri lokaciju, vlasništvo i aktivne transakcije.') end
end,false)
RegisterCommand('servisponuda',function(_,args)
 if running then return end
 local owner,fee=tonumber(args[1]),tonumber(args[2]); local v=vehicle()
 if not owner or not fee or not v then return notify('Upotreba: /servisponuda [ID vlasnika] [cijena] pored parkiranog vozila.') end
 if lib.callback.await('ub_vehicles:server:mechanicOffer',false,owner,NetworkGetNetworkIdFromEntity(v),fee) then notify('Ponuda poslana vlasniku.','success') else notify('Ponuda odbijena: provjeri posao, dozvolu, cijenu i blizinu vozila.') end
end,false)
RegisterNetEvent('ub_vehicles:client:serviceOffer',accept)
RegisterNetEvent('ub_vehicles:client:serviceProgress',progress)
RegisterNetEvent('ub_vehicles:client:serviceResult',function(id,ok,msg)
 if running==id then
  running=nil
  if lib.progressActive() then lib.cancelProgress() end
 end
 notify(msg,ok and 'success' or 'error')
end)
CreateThread(function()
 for _,w in ipairs(UBMaintenance.workshops) do
  local b=AddBlipForCoord(w.pos.x,w.pos.y,w.pos.z); SetBlipSprite(b,446); SetBlipScale(b,0.65); SetBlipColour(b,47); SetBlipAsShortRange(b,true)
  BeginTextCommandSetBlipName('STRING'); AddTextComponentString(w.name); EndTextCommandSetBlipName(b)
 end
 local lastNotice={}
 while true do
  Wait(2000)
  local ped=PlayerPedId()
  for _,v in ipairs(GetGamePool('CVehicle')) do
   local m=Entity(v).state.ubMaintenance
   if type(m)=='table' and UBMaintenance.validMask(m.tyres) and UBMaintenance.validMask(m.windows) and NetworkHasControlOfEntity(v) then
    local old=seen[v]; local vin=Entity(v).state.ubOwnedVin
    if old and old.vin~=vin then old=nil end
    local repaired=(not old or old.rev~=m.revision) and ((m.repairTyres or 0)~=0 or (m.repairWindows or 0)~=0)
    -- Never fix an entire vehicle: only the serviced tyre/glass parts.
    if repaired then
     for i,t in ipairs(UBMaintenance.tyreIndices) do if (m.repairTyres or 0) & (1<<(i-1))~=0 then SetVehicleTyreFixed(v,t) end end
     for i,w in ipairs(UBMaintenance.windowIndices) do if (m.repairWindows or 0) & (1<<(i-1))~=0 then FixVehicleWindow(v,w) end end
    end
    for i,t in ipairs(UBMaintenance.tyreIndices) do if m.tyres & (1<<(i-1))~=0 and not IsVehicleTyreBurst(v,t,false) then SetVehicleTyreBurst(v,t,true,1000.0) end end
    for i,w in ipairs(UBMaintenance.windowIndices) do if m.windows & (1<<(i-1))~=0 and IsVehicleWindowIntact(v,w) then SmashVehicleWindow(v,w) end end
    seen[v]={rev=m.revision,tyres=m.tyres,windows=m.windows,vin=vin}
    if vin and m.road and GetPedInVehicleSeat(v,-1)==ped then
     local tyres,windows=0,0
     for i,t in ipairs(UBMaintenance.tyreIndices) do if IsVehicleTyreBurst(v,t,false) then tyres=tyres | (1<<(i-1)) end end
     -- Only enclosed vehicles: avoid counting non-existent motorcycle windows.
     local class=GetVehicleClass(v)
     if class~=8 and class~=13 then
      for i,w in ipairs(UBMaintenance.windowIndices) do
       local bone=({'window_lf','window_rf','window_lr','window_rr','windscreen','windscreen_r','window_lm','window_rm'})[i]
       if GetEntityBoneIndexByName(v,bone)~=-1 and not IsVehicleWindowIntact(v,w) then windows=windows | (1<<(i-1)) end
      end
     end
     if not repaired and ((tyres | m.tyres)~=m.tyres or (windows | m.windows)~=m.windows) then TriggerServerEvent('ub_vehicles:server:damageParts',NetworkGetNetworkIdFromEntity(v),m.revision,tyres,windows) end
     local wear=m.km-m.last; local level=m.fault and 3 or wear>=m.interval and 2 or wear>=m.interval*UBMaintenance.warnAt and 1 or 0
     if level>0 and lastNotice[vin]~=level then notify(level==3 and 'Mehanički kvar. Vozilo je zaustavljeno.' or level==2 and 'Servis je dospio. Posjeti mehaničara.' or 'Približava se redovni servis.','inform') end
     lastNotice[vin]=level
    end
   end
  end
  for v in pairs(seen) do if not DoesEntityExist(v) then seen[v]=nil end end
 end
end)
AddEventHandler('onResourceStop',function(r) if r==GetCurrentResourceName() and running then TriggerServerEvent('ub_vehicles:server:serviceCancel',running) end end)
