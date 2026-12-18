local ubDialog = UBUI or lib
local ui,session,working=false,nil,false
local nozzle,rope,pump
local disabled={}
local pumpModels={'prop_gas_pump_1a','prop_gas_pump_1b','prop_gas_pump_1c','prop_gas_pump_1d','prop_gas_pump_old2','prop_gas_pump_old3','prop_vintage_pump'}
local function notify(msg,kind) lib.notify({title='UB Gorivo',description=msg,type=kind or 'error'}) end
local function cleanupVisual()
 if rope then DeleteRope(rope); rope=nil end
 if nozzle and DoesEntityExist(nozzle) then DeleteEntity(nozzle) end
 nozzle=nil; pump=nil
 ClearPedTasks(PlayerPedId())
 if RopeAreTexturesLoaded() then RopeUnloadTextures() end
end
local function hide()
 ui=false; SetNuiFocus(false,false); SendNUIMessage({action='hide'})
end
local function reset()
 if session then cleanupVisual() end
 session=nil; working=false; hide()
end
local function findVehicle()
 local pos=GetEntityCoords(PlayerPedId())
 local nearest,best=0,math.huge
 for _,v in ipairs(GetGamePool('CVehicle')) do
  if DoesEntityExist(v) and NetworkGetEntityIsNetworked(v) and type(Entity(v).state.ubFuelPercent)=='number' then
   local d=#(GetEntityCoords(v)-pos)
   if d<best and d<=9 then nearest,best=v,d end
  end
 end
 return nearest
end
local function open(mode,kind)
 if ui or session or working or IsNuiFocused() then return end
 local ped=PlayerPedId()
 if IsPedInAnyVehicle(ped,false) then return notify('Izađi iz vozila.') end
 local v=mode=='can' and 0 or findVehicle()
 if mode~='can' and (v==0 or GetIsVehicleEngineRunning(v)) then return notify('Priđi svom vozilu i ugasi motor.') end
 working=true
 local net=v~=0 and NetworkGetNetworkIdFromEntity(v) or 0
 local ok,q=pcall(lib.callback.await,'ub_vehicles:server:fuelQuote2',false,mode,net,kind)
 working=false
 if not ok or not q then return notify('Dopuna nije dostupna: provjeri vrstu goriva, lokaciju, zalihe i vlasništvo.') end
 ui={quote=q,v=v}
 SetNuiFocus(true,true); SendNUIMessage({action='open',quote=q})
end
RegisterCommand('gorivo',function() open('vehicle') end,false)
RegisterCommand('punjenje',function() open('vehicle') end,false)
RegisterCommand('kanister',function()
 if ui or session or working then return end
 local ok,c=pcall(lib.callback.await,'ub_vehicles:server:canInfo',false)
 if not ok or not c then return notify('Kanister trenutno nije dostupan.') end
 local rows={
  {title='Napunjenost kanistera',description=('%.1f / %d L – %s'):format(c.units,c.capacity,UBFuel.labels[c.kind] or 'Prazan'),disabled=true},
  {title='Natoči benzin u kanister',icon='gas-pump',disabled=c.units>0 and c.kind~='petrol',onSelect=function() open('can','petrol') end},
  {title='Natoči dizel u kanister',icon='gas-pump',disabled=c.units>0 and c.kind~='diesel',onSelect=function() open('can','diesel') end},
  {title='Prespi u vozilo',icon='fill-drip',disabled=c.units<0.1,onSelect=function() open('transfer') end}
 }
 ubDialog.registerContext({id='ub_fuel_can',title='UB Kanister',options=rows}); ubDialog.showContext('ub_fuel_can')
end,false)
local function closestPump(ped)
 local pos=GetEntityCoords(ped); local closest,dist=nil,9.0
 for _,name in ipairs(pumpModels) do
  local obj=GetClosestObjectOfType(pos.x,pos.y,pos.z,9.0,joaat(name),false,false,false)
  if obj~=0 and DoesEntityExist(obj) then
   local d=#(GetEntityCoords(obj)-pos)
   if d<dist then closest,dist=obj,d end
  end
 end
 return closest
end
local function createVisual(q)
 local ped=PlayerPedId(); local pos=GetEntityCoords(ped)
 local isCan=q.mode=='transfer' or q.mode=='can'
 local model=joaat(isCan and 'w_am_jerrycan' or 'prop_cs_fuel_nozle')
 RequestModel(model); local deadline=GetGameTimer()+2000
 while session==q and not HasModelLoaded(model) and GetGameTimer()<deadline do Wait(25) end
 if session~=q then SetModelAsNoLongerNeeded(model); return end
 if HasModelLoaded(model) then
  nozzle=CreateObject(model,pos.x,pos.y,pos.z,false,false,false)
  SetModelAsNoLongerNeeded(model)
  if nozzle~=0 and DoesEntityExist(nozzle) then
   SetEntityCollision(nozzle,false,false)
   AttachEntityToEntity(nozzle,ped,GetPedBoneIndex(ped,57005),0.13,0.03,-0.03,isCan and -15.0 or -80.0,0.0,0.0,true,true,false,true,1,true)
   if not isCan then
    pump=closestPump(ped)
    if pump then
     RopeLoadTextures(); deadline=GetGameTimer()+1000
     while session==q and not RopeAreTexturesLoaded() and GetGameTimer()<deadline do Wait(25) end
     if session==q and RopeAreTexturesLoaded() and DoesEntityExist(pump) and DoesEntityExist(nozzle) then
      local a=GetOffsetFromEntityInWorldCoords(pump,0.1,0.0,0.8)
      local b=GetEntityCoords(nozzle); local len=math.max(2.0,#(a-b)+0.6)
      local ok,r=pcall(AddRope,a.x,a.y,a.z,0.0,0.0,0.0,len,4,len,0.2,1.0,false,false,true,1.0,false,0)
      if ok and r and r~=0 then
       rope=r
       local attached=pcall(AttachEntitiesToRope,rope,pump,nozzle,a.x,a.y,a.z,b.x,b.y,b.z,len,false,false,nil,nil)
       if not attached then DeleteRope(rope); rope=nil end
      end
     end
    end
   end
  end
 end
 if session~=q then return end
 local dict='timetable@gardener@filling_can'
 RequestAnimDict(dict); deadline=GetGameTimer()+1800
 while session==q and not HasAnimDictLoaded(dict) and GetGameTimer()<deadline do Wait(25) end
 if session==q and HasAnimDictLoaded(dict) then TaskPlayAnim(ped,dict,'gar_ig_5_filling_can',3.0,2.0,-1,49,0,false,false,false) end
 RemoveAnimDict(dict)
end
RegisterNUICallback('start',function(data,cb)
 if not ui or session or working then cb({ok=false}); return end
 local request=ui; local n=tonumber(data and data.units)
 if not UBFuel.validUnits(n) or n>request.quote.max then cb({ok=false,message='Nevažeća količina.'}); return end
 if request.v~=0 and (not DoesEntityExist(request.v) or GetIsVehicleEngineRunning(request.v)) then cb({ok=false,message='Ugasi motor.'}); return end
 working=true
 local ok,result=pcall(lib.callback.await,'ub_vehicles:server:startFill2',false,request.quote.token,n)
 working=false
 if not ok or not result then cb({ok=false,message='Ponuda istekla ili nema dovoljno novca/zaliha. Otvori novi meni.'}); return end
 if ui~=request then TriggerServerEvent('ub_vehicles:server:cancelFill2',result.token); cb({ok=false}); return end
 session={token=result.token,v=request.v,mode=request.quote.mode,kind=result.kind,seconds=result.seconds,started=GetGameTimer()}
 local q=session
 cb({ok=true})
 SendNUIMessage({action='progress',data=result,unit=request.quote.unit,mode=request.quote.mode})
 CreateThread(function() createVisual(q) end)
end)
RegisterNUICallback('close',function(_,cb)
 if working then cb({ok=false}); return end
 if session then
  TriggerServerEvent('ub_vehicles:server:cancelFill2',session.token)
  SendNUIMessage({action='cancelling'})
 else hide() end
 cb({ok=true})
end)
RegisterNetEvent('ub_vehicles:client:fillResult2',function(id,ok,msg)
 if not session or id~=session.token then return end
 reset(); notify(msg,ok and 'success' or 'error')
end)
CreateThread(function()
 while true do
  if session then
   Wait(0)
   local q=session; local ped=PlayerPedId()
   DisableControlAction(0,24,true); DisableControlAction(0,25,true); DisableControlAction(0,23,true); DisableControlAction(0,75,true)
   DisablePlayerFiring(PlayerId(),true)
   -- If the rope native is unavailable, render a local curved hose/cable instead.
   if not rope and pump and nozzle and DoesEntityExist(pump) and DoesEntityExist(nozzle) then
    local a=GetOffsetFromEntityInWorldCoords(pump,0.1,0.0,0.8)
    local b=GetEntityCoords(nozzle); local prev=a
    for i=1,18 do
     local t=i/18
     local nextPoint=vector3(a.x+(b.x-a.x)*t,a.y+(b.y-a.y)*t,a.z+(b.z-a.z)*t-0.5*math.sin(math.pi*t))
     DrawLine(prev.x,prev.y,prev.z,nextPoint.x,nextPoint.y,nextPoint.z,28,35,38,255)
     prev=nextPoint
    end
   end
   if not q.cancelled and (IsEntityDead(ped) or IsPedInAnyVehicle(ped,false) or (q.v~=0 and (not DoesEntityExist(q.v) or GetIsVehicleEngineRunning(q.v) or #(GetEntityCoords(ped)-GetEntityCoords(q.v))>9))) then
    q.cancelled=true; TriggerServerEvent('ub_vehicles:server:cancelFill2',q.token); SendNUIMessage({action='cancelling'})
   end
   if GetGameTimer()-q.started>(q.seconds+35)*1000 then
    TriggerServerEvent('ub_vehicles:server:cancelFill2',q.token)
    reset(); notify('Nema odgovora servera; provjeri stanje i račun prije ponavljanja.')
   end
  else Wait(250) end
 end
end)
AddEventHandler('onResourceStop',function(r)
 if r==GetCurrentResourceName() then
  if session then TriggerServerEvent('ub_vehicles:server:cancelFill2',session.token) end
  reset()
  for v in pairs(disabled) do if DoesEntityExist(v) then SetVehicleUndriveable(v,false) end end
 end
end)
CreateThread(function()
 local shown=false; local lastFuel,lastKind
 while true do
  Wait(300)
  local ped=PlayerPedId(); local v=GetVehiclePedIsIn(ped,false)
  local fuel=v~=0 and Entity(v).state.ubFuelPercent
  local kind=v~=0 and Entity(v).state.ubFuelKind
  if type(fuel)=='number' then
   if GetPedInVehicleSeat(v,-1)==ped then
    SetVehicleFuelLevel(v,fuel+0.0)
    local m=Entity(v).state.ubMaintenance
    if fuel<=0 or (type(m)=='table' and m.road and m.fault) then SetVehicleEngineOn(v,false,true,true); SetVehicleUndriveable(v,true); disabled[v]=true
    elseif disabled[v] then SetVehicleUndriveable(v,false); disabled[v]=nil end
   end
   local rounded=math.floor(fuel+0.5)
   -- K3.2: ub_hud owns the integrated speed/engine/fuel display.
   -- Keep this fallback only if ub_hud is stopped; fill logic above is unchanged.
   if GetResourceState('ub_hud')=='started' then
    if shown then SendNUIMessage({action='hud',visible=false});shown=false end
   elseif not shown or lastFuel~=rounded or lastKind~=kind then
    SendNUIMessage({action='hud',visible=true,percent=rounded,kind=kind or 'petrol'}); shown=true; lastFuel=rounded; lastKind=kind
   end
  elseif shown then SendNUIMessage({action='hud',visible=false}); shown=false end
  for e in pairs(disabled) do
   if not DoesEntityExist(e) then disabled[e]=nil
   elseif Entity(e).state.ubFuelPercent and Entity(e).state.ubFuelPercent>0 and not (Entity(e).state.ubMaintenance and Entity(e).state.ubMaintenance.fault) and NetworkHasControlOfEntity(e) then SetVehicleUndriveable(e,false); disabled[e]=nil end
  end
 end
end)
CreateThread(function()
 for _,s in ipairs(UBFuel.stations) do
  local b=AddBlipForCoord(s.pos.x,s.pos.y,s.pos.z)
  SetBlipSprite(b,s.domain=='water' and 427 or s.domain=='air' and 90 or 361)
  SetBlipScale(b,0.65); SetBlipColour(b,2); SetBlipAsShortRange(b,true)
  BeginTextCommandSetBlipName('STRING'); AddTextComponentString(s.name); EndTextCommandSetBlipName(b)
 end
end)
