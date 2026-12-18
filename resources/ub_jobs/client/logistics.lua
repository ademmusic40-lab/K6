local active,opened,busy=nil,false,false
local function notify(msg,ok) lib.notify({title='Balkan Logistics',description=msg or 'Radnja nije potvrđena.',type=ok and 'success' or 'error'}) end
local function close()
 if opened then opened=false;SetNuiFocus(false,false);SendNUIMessage({action='freightClose'}) end
end
local function open()
 if busy or (IsNuiFocused() and not opened) then return end
 busy=true
 local data,err=lib.callback.await('ub_jobs:server:freightMenu',false)
 busy=false
 if not data then return notify(err,false) end
 active=data.active
 opened=true;SetNuiFocus(true,true);SendNUIMessage({action='freightOpen',data=data})
end
local function action(name,key)
 if busy then return end
 if name=='Pickup' or name=='Deliver' then
  local v=GetVehiclePedIsIn(PlayerPedId(),false)
  if v==0 or not IsVehicleAttachedToTrailer(v) then return notify('Prvo poveži prikolicu sa kamionom.',false) end
 end
 busy=true
 local ok,msg
 if name=='Claim' then ok,msg=lib.callback.await('ub_jobs:server:freightClaim',false,key)
 elseif name=='Pickup' then ok,msg=lib.callback.await('ub_jobs:server:freightPickup',false)
 elseif name=='Deliver' then ok,msg=lib.callback.await('ub_jobs:server:freightDeliver',false)
 elseif name=='Cancel' then ok,msg=lib.callback.await('ub_jobs:server:freightCancel',false) end
 busy=false;notify(msg,ok)
 if ok then close() end
end
RegisterCommand('tura',open,false)
RegisterCommand('preuzmiteret',function() action('Pickup') end,false)
RegisterCommand('isporuciteret',function() action('Deliver') end,false)
RegisterCommand('otkaziteret',function() action('Cancel') end,false)
RegisterNUICallback('freightClose',function(_,cb) close();cb({ok=true}) end)
RegisterNUICallback('freightAction',function(d,cb)
 cb({ok=true})
 if d.name=='Claim' and type(d.key)=='string' then action('Claim',d.key)
 elseif d.name=='Pickup' or d.name=='Deliver' or d.name=='Cancel' then action(d.name)
 elseif d.name=='Refresh' then open() end
end)
RegisterNetEvent('ub_jobs:client:freightState',function(data)
 active=data
 if data then
  SetNewWaypoint(data.point.x,data.point.y)
  TriggerEvent('ub_hud:client:setTask',{title=data.route,sub=data.phase=='pickup' and 'Spoji prikolicu • /preuzmiteret' or 'Istovar • /isporuciteret'})
 else
  TriggerEvent('ub_hud:client:setTask',nil)
 end
end)
AddEventHandler('ub_jobs:client:jobChanged',function() if active or opened then active=nil;close();TriggerEvent('ub_hud:client:setTask',nil) end end)
AddEventHandler('onResourceStop',function(name) if name==GetCurrentResourceName() then close() end end)
CreateThread(function()
 while true do
  local wait=1000
  if active then
   local c=active.point;local d=#(GetEntityCoords(PlayerPedId())-vector3(c.x,c.y,c.z))
   if d<85 then
    wait=0
    DrawMarker(1,c.x,c.y,c.z-1,0,0,0,0,0,0,10.,10.,1.2,98,227,181,130,false,false,2,false,nil,nil,false)
   end
  end
  Wait(wait)
 end
end)
