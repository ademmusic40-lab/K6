-- E6: solo roadside NPC dispatch, actual networked disabled car.
local calls,retired,lastRequest={}, {}, {}
exports('IsNpcServiceVehicle',function(v)
 if not DoesEntityExist(v) then return false end
 if IsCivilNpcVehicle and IsCivilNpcVehicle(v) then return true end
 for _,c in pairs(calls) do if c.car==v then return true end end
 return retired[v]==true
end)
local function protectCar(car)
 if not DoesEntityExist(car) then return end
 pcall(SetVehicleDoorsLocked,car,2)
 local ped=GetPedInVehicleSeat(car,-1)
 if ped and ped~=0 then
  pcall(SetVehicleEngineOn,car,false,true,true);pcall(TaskLeaveVehicle,ped,car,0)
  for _,id in ipairs(GetPlayers()) do local src=tonumber(id);if GetPlayerPed(src)==ped then TriggerClientEvent('ub_core:client:serviceVehicleDenied',src,NetworkGetNetworkIdFromEntity(car)) end end
 end
end
local points=JobsConfig.MechanicPoints
local function tell(src,msg,kind) TriggerClientEvent('ox_lib:notify',src,{title='Mehaničar',description=msg,type=kind or 'error'}) end
local function identity(src,c)
 local p=exports.qbx_core:GetPlayer(src)
 return p and p.PlayerData.citizenid==c.cid and CanPerformMechanicWork(src) and MechanicServiceVan(src)==c.van
end
local function cleanup(src,c,msg,kind)
 if calls[src]~=c then return end
 calls[src]=nil
 if DoesEntityExist(c.car) then
  if not FleetOccupied(c.car) then DeleteEntity(c.car) else retired[c.car]=true end
 end
 if GetPlayerPed(src)~=0 then
  TriggerClientEvent('ub_jobs:client:mechanicEnd',src)
  if msg then tell(src,msg,kind) end
 end
end
local function atCar(src,c)
 local ped=GetPlayerPed(src)
 if ped==0 or GetEntityHealth(ped)<=0 or GetPlayerRoutingBucket(src)~=0 or GetVehiclePedIsIn(ped,false)~=0 or not DoesEntityExist(c.car) or not DoesEntityExist(c.van) then return false end
 local pos=GetEntityCoords(c.car)
 return #(GetEntityCoords(ped)-pos)<=4.5 and #(GetEntityCoords(c.van)-pos)<=18 and #(pos-c.pos)<=4 and GetEntitySpeed(c.van)<0.5 and GetEntitySpeed(c.car)<0.5 and not FleetOccupied(c.car)
end
lib.callback.register('ub_jobs:server:mechanicCall',function(src)
 local now=GetGameTimer()
 if calls[src] or lastRequest[src] and now-lastRequest[src]<5000 then return end
 lastRequest[src]=now
 local van=MechanicServiceVan(src); local p=exports.qbx_core:GetPlayer(src); local ped=GetPlayerPed(src)
 if not p or not van or ped==0 or GetEntityHealth(ped)<=0 or GetPlayerRoutingBucket(src)~=0 or GetPedInVehicleSeat(van,-1)~=ped then return end
 local row=MySQL.single.await("SELECT earnings FROM ub_job_work WHERE citizenid=? AND job='mehanicar'",{p.PlayerData.citizenid})
 if not row or row.earnings>=JobsConfig.List.mehanicar.cap then return end
 if calls[src] or MechanicServiceVan(src)~=van or not exports.qbx_core:GetPlayer(src) or exports.qbx_core:GetPlayer(src).PlayerData.citizenid~=p.PlayerData.citizenid then return end
 local candidates={}
 for _,pt in ipairs(points) do
  local pos=vector3(pt.x,pt.y,pt.z); local free=true
  for _,e in ipairs(GetAllVehicles()) do if #(GetEntityCoords(e)-pos)<5 then free=false;break end end
  if free and #(GetEntityCoords(van)-pos)>100 then candidates[#candidates+1]=pt end
 end
 if #candidates==0 then return end
 local pt=candidates[math.random(#candidates)]
 local car=CreateVehicleServerSetter(GetHashKey('asea'),'automobile',pt.x,pt.y,pt.z,pt.w)
 if car==0 or not DoesEntityExist(car) then return end
 SetEntityOrphanMode(car,2)
 if type(SetVehicleDoorsLocked)=='function' then pcall(SetVehicleDoorsLocked,car,2) end
 Entity(car).state:set('ubNpcMechanic',true,true)
 Entity(car).state:set('ubServiceVehicle',true,true)
 Entity(car).state:set('ubServiceDriver',0,true)
 Entity(car).state:set('ubNpcMechanicOwner',src,true)
 calls[src]={cid=p.PlayerData.citizenid,car=car,van=van,pos=vector3(pt.x,pt.y,pt.z),expires=now+600000}
 return {net=NetworkGetNetworkIdFromEntity(car),pos=pt}
end)
lib.callback.register('ub_jobs:server:mechanicStart',function(src)
 local c=calls[src]
 if not c or c.finish or not identity(src,c) or calls[src]~=c or not atCar(src,c) then return false end
 c.finish=GetGameTimer()+20000; return true
end)
RegisterNetEvent('ub_jobs:server:mechanicCancel',function()
 local c=calls[source]; if c and not c.paying then cleanup(source,c,'Poziv otkazan.') end
end)
CreateThread(function()
 while true do
  Wait(500)
  for src,c in pairs(calls) do
   protectCar(c.car)
   if not c.paying then
    if GetGameTimer()>c.expires or not DoesEntityExist(c.car) or not identity(src,c) then cleanup(src,c,'Poziv istekao ili posao više nije aktivan.')
    elseif calls[src]==c and c.finish then
     if not atCar(src,c) then cleanup(src,c,'Popravka prekinuta.')
     elseif GetGameTimer()>=c.finish then
      c.paying=true
      local ok,paid=pcall(PayJobServer,src,'mehanicar',JobsConfig.List.mehanicar.taskPay,'npc')
      cleanup(src,c,ok and paid and 'Kvar otklonjen. Zarada evidentirana za payday.' or 'Nema potvrđene isplate; provjeri račun.',ok and paid and 'success' or 'error')
     end
    end
   end
  end
  for car in pairs(retired) do protectCar(car);if not DoesEntityExist(car) then retired[car]=nil elseif not FleetOccupied(car) then DeleteEntity(car); retired[car]=nil end end
 end
end)
AddEventHandler('playerDropped',function() local c=calls[source]; if c and not c.paying then cleanup(source,c) end;lastRequest[source]=nil end)
AddEventHandler('onResourceStop',function(r)
 if r==GetCurrentResourceName() then
  for _,c in pairs(calls) do if DoesEntityExist(c.car) and not FleetOccupied(c.car) then DeleteEntity(c.car) end end
  for car in pairs(retired) do if DoesEntityExist(car) and not FleetOccupied(car) then DeleteEntity(car) end end
 end
end)
function HasMechanicCall(src)return calls[src]~=nil end
