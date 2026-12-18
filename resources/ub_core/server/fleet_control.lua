-- K5.2: a temporary administrator driving lease; not a job assignment or ownership change.
local leases={}
local racBusy=false
local last={}
local function identity(src)
 if type(src)~='number' or src<1 or not exports.ub_core:IsUBHeadAdmin(src) then return end
 local p=exports.qbx_core:GetPlayer(src);local d=p and p.PlayerData
 if not d or not d.citizenid or GetPlayerRoutingBucket(src)~=0 then return end
 local ped=GetPlayerPed(src);local m=d.metadata or {}
 if ped==0 or GetEntityHealth(ped)<=0 or m.isdead or m.inlaststand then return end
 if GetResourceState('ub_police')~='started' or exports.ub_police:IsPoliceJailed(src)~=false or exports.ub_police:IsPoliceDetainee(src)~=false then return end
 return d.citizenid,ped
end
function UBFleetAdminIdentity(src)return identity(src)end
exports('FleetAdminIdentity',identity)
local function same(v,l)
 return DoesEntityExist(v) and NetworkGetNetworkIdFromEntity(v)==l.net and GetEntityRoutingBucket(v)==0 and identity(l.src)==l.cid
end
function UBFleetAdminDriver(v)
 local l=leases[v]
 if l and same(v,l) and (GetPedInVehicleSeat(v,-1)==GetPlayerPed(l.src) or not l.entered and GetGameTimer()<l.expires) then return l.src end
 return 0
end
exports('FleetAdminDriver',UBFleetAdminDriver)
local function release(v,l)
 leases[v]=nil
 if DoesEntityExist(v) and NetworkGetNetworkIdFromEntity(v)==l.net then
  local p=exports.qbx_core:GetPlayer(l.src)
  if l.added and p and p.PlayerData.citizenid==l.cid then pcall(function() exports.qbx_vehiclekeys:RemoveKeys(l.src,v,true) end) end
  if l.service then pcall(SetVehicleDoorsLocked,v,2) elseif l.lock~=nil then pcall(SetVehicleDoorsLocked,v,l.lock) end
 end
end
local function empty(v)
 if not DoesEntityExist(v) then return false end
 for _,s in ipairs(GetPlayers())do if GetVehiclePedIsIn(GetPlayerPed(tonumber(s)),false)==v then return false end end
 for seat=-1,31 do local ok,p=pcall(GetPedInVehicleSeat,v,seat);if seat==-1 and not ok or ok and p and p~=0 then return false end end
 return true
end
function UBGrantFleetAdminDrive(src,v,service)
 local cid,ped=identity(src)
 if not cid or GetVehiclePedIsIn(ped,false)~=0 or not empty(v) or GetEntityRoutingBucket(v)~=0 or leases[v] or GetEntitySpeed(v)>0.5 then return false end
 for _,l in pairs(leases)do if l.src==src then return false end end
 local net=NetworkGetNetworkIdFromEntity(v)
 if not net or net==0 then return false end
 local ok,had=pcall(function()return exports.qbx_vehiclekeys:HasKeys(src,v)end)
 if not ok or type(had)~='boolean' then return false end
 local locked,lock=pcall(GetVehicleDoorLockStatus,v);if not locked then lock=nil end
 local g,given=pcall(function()return exports.qbx_vehiclekeys:GiveKeys(src,v,true)end)
 if not g or given==false then return false end
 local l={src=src,cid=cid,net=net,expires=GetGameTimer()+15000,added=not had,service=service,lock=lock}
 leases[v]=l
 if not same(v,l) or not empty(v) or GetVehiclePedIsIn(ped,false)~=0 or GetEntitySpeed(v)>0.5 then release(v,l);return false end
 SetVehicleDoorsLocked(v,1)
 -- Remote vehicles must enter streaming scope before the client's bounded warp.
 local at=GetEntityCoords(v);local own=GetEntityCoords(ped)
 if (at.x-own.x)^2+(at.y-own.y)^2+(at.z-own.z)^2>64 then
  SetEntityCoords(ped,at.x+2,at.y,at.z+0.5,false,false,false,false)
 end
 if service then TriggerClientEvent('ub_core:client:serviceVehiclePermit',src,net,true)end
 TriggerClientEvent('ub_core:client:fleetAdminEnter',src,net)
 print(('[UB Fleet] %s admin drive %s'):format(cid,net))
 return true
end
exports('GrantFleetAdminDrive',function(src,v,service)
 if GetInvokingResource()~='ub_jobs' and GetInvokingResource()~='ub_vehicles' then return false end
 return UBGrantFleetAdminDrive(src,v,service)
end)
CreateThread(function()
 while true do
  Wait(500)
  for v,l in pairs(leases)do
   if not same(v,l) then release(v,l)
   elseif GetPedInVehicleSeat(v,-1)==GetPlayerPed(l.src) then l.entered=true
   elseif l.entered or GetGameTimer()>=l.expires then release(v,l)end
  end
 end
end)
AddEventHandler('playerDropped',function() local src=source;last[src]=nil;for v,l in pairs(leases)do if l.src==src then release(v,l)end end end)
AddEventHandler('onResourceStop',function(n)if n==GetCurrentResourceName() then for v,l in pairs(leases)do release(v,l)end end end)
function UBFleetRepairPhysical(src,v)
 local cid,ped=identity(src)
 if not cid or not DoesEntityExist(v) or GetPedInVehicleSeat(v,-1)~=ped then return false end
 local net=NetworkGetNetworkIdFromEntity(v)
 if type(SetVehicleFixed)=='function' then pcall(SetVehicleFixed,v)end
 if type(SetVehicleEngineHealth)=='function' then pcall(SetVehicleEngineHealth,v,1000.0)end
 if type(SetVehicleBodyHealth)=='function' then pcall(SetVehicleBodyHealth,v,1000.0)end
 TriggerClientEvent('ub_core:client:fleetAdminRepair',src,net)
 for _=1,15 do
  Wait(100)
  if not DoesEntityExist(v) or NetworkGetNetworkIdFromEntity(v)~=net or identity(src)~=cid or GetPedInVehicleSeat(v,-1)~=ped then return false end
  local oe,e=pcall(GetVehicleEngineHealth,v);local ob,b=pcall(GetVehicleBodyHealth,v)
  if oe and ob and type(e)=='number' and type(b)=='number' and e>=999 and b>=999 then return true end
 end
 return false
end
exports('FleetRepairPhysical',function(src,v)
 local r=GetInvokingResource();if r~='ub_jobs' and r~='ub_vehicles' then return false end
 return UBFleetRepairPhysical(src,v)
end)
local function say(src,m,good)TriggerClientEvent('ox_lib:notify',src,{title='UnitedBalkan | Vozni park',description=m,type=good and 'success' or 'error'})end
local function throttle(src)
 local now=GetGameTimer();if last[src] and now-last[src]<1500 then return false end;last[src]=now;return true
end
local function current(src,action)
 local cid,ped=identity(src);if not cid or not throttle(src)then return end
 local v=GetVehiclePedIsIn(ped,false)
 if v==0 or not DoesEntityExist(v) or GetPedInVehicleSeat(v,-1)~=ped or GetEntityRoutingBucket(v)~=0 then return say(src,'Moraš biti na vozačkom mjestu.') end
 local ok,r=pcall(function()
  if UBAdminVehicleCurrent then local temp=UBAdminVehicleCurrent(src,v,action);if temp then return temp end end
  if GetResourceState('ub_jobs')=='started' and exports.ub_jobs:IsJobServiceVehicle(v) then return exports.ub_jobs:AdminFleetCurrent(src,v,action) end
  if UBOrgFleetCurrent then local found,res=UBOrgFleetCurrent(src,v,action);if found then return res end end
  if GetResourceState('ub_vehicles')=='started' then return exports.ub_vehicles:AdminOwnedCurrent(src,v,action) end
 end)
 if not ok then print('[UB Fleet command] '..tostring(r)) end
 say(src,ok and r and r.message or 'Vozilo ili radnja nisu dostupni.',ok and r and r.ok)
end
RegisterCommand('rtc',function(src)current(src,'reset')end,false)
RegisterCommand('vr',function(src)current(src,'repair')end,false)
local function rac(src)
 local cid=identity(src);if not cid or not throttle(src)then return end
 if racBusy then return say(src,'RAC je već u toku.')end
 racBusy=true
 CreateThread(function()
  local ok,err=pcall(function()
   print('[UB Fleet] RAC '..cid)
   local j=exports.ub_jobs:RefreshFleet(true)
   local o=UBOrgFleetReset and UBOrgFleetReset()
   local p=exports.ub_vehicles:AdminResetOwned(src,cid)
   say(src,('RAC: poslovi %s | organizacije %s | privatna: %d vraćeno, %d preskočeno.'):format(j and 'pokrenut' or 'čeka',o and 'pokrenut' or 'čeka',p and p.reset or 0,p and p.skipped or 0),p~=nil)
  end)
  racBusy=false
  if not ok then print('[UB Fleet RAC] '..tostring(err));say(src,'RAC prekinut; provjeri server log.')end
 end)
end
RegisterCommand('rac',rac,false)
