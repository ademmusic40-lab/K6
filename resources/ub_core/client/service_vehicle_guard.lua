-- G4.1: UX protection in addition to independent server-side custody checks.
local permits={}
local deniedAt=0
local function driverAllowed(v)
 local st=Entity(v).state
 if st.ubAdminVehicle then return tonumber(st.ubAdminDriver)==GetPlayerServerId(PlayerId()) end
 if not (st.ubServiceVehicle or st.ubFleetJob or st.ubOrgFleet or st.ubNpcMechanic) then return true end
 local net=NetworkGetNetworkIdFromEntity(v)
 if st.ubNpcMechanic then return false end
 local permit=permits[net]
 if permit and permit>GetGameTimer() then return true end
 return tonumber(st.ubServiceDriver)==GetPlayerServerId(PlayerId())
end
local function denied(v)
 local ped=PlayerPedId()
 if v~=0 and GetPedInVehicleSeat(v,-1)==ped then
  SetVehicleEngineOn(v,false,true,true)
  TaskLeaveVehicle(ped,v,0)
 end
 if GetGameTimer()-deniedAt>2500 then
  deniedAt=GetGameTimer()
  local admin=v~=0 and Entity(v).state.ubAdminVehicle
  lib.notify({title=admin and 'Admin vozilo' or 'Službeno vozilo',description=admin and 'Ovo je Admin vozilo. Nemaš dozvolu za upravljanje.' or 'Nemaš odobrenje za upravljanje ovim vozilom.',type='error'})
 end
end
RegisterNetEvent('ub_core:client:serviceVehiclePermit',function(net,allow)
 permits[net]=allow and GetGameTimer()+2500 or nil
end)
RegisterNetEvent('ub_core:client:serviceVehicleDenied',function(net)
 permits[net]=nil
 local v=NetToVeh(net)
 if v~=0 and GetPedInVehicleSeat(v,-1)==PlayerPedId() then denied(v) end
end)
RegisterNetEvent('ub_core:client:serviceTrailerDenied',function(net,trailer)
 local v=NetToVeh(net)
 if v~=0 and GetPedInVehicleSeat(v,-1)==PlayerPedId() then
  local attached,t=GetVehicleTrailerVehicle(v)
  if attached and NetworkGetNetworkIdFromEntity(t)==trailer then DetachVehicleFromTrailer(v) end
 end
end)
CreateThread(function()
 while true do
  local ped=PlayerPedId()
  local try=GetVehiclePedIsTryingToEnter(ped)
  local v=GetVehiclePedIsIn(ped,false)
  local wait=200
  if try~=0 and GetSeatPedIsTryingToEnter(ped)==-1 and not driverAllowed(try) then
   ClearPedTasks(ped);denied(try)
  end
  if v~=0 and GetPedInVehicleSeat(v,-1)==ped then
   if not driverAllowed(v) then
    wait=0
    DisableControlAction(0,71,true);DisableControlAction(0,72,true);DisableControlAction(0,59,true);DisableControlAction(0,60,true)
    SetVehicleEngineOn(v,false,true,true)
    if GetGameTimer()-deniedAt>500 then denied(v) end
   end
   local attached,t=GetVehicleTrailerVehicle(v)
   if attached and t~=0 then
    local st=Entity(t).state
    if st.ubServiceTrailer and tonumber(st.ubServiceTruck)~=NetworkGetNetworkIdFromEntity(v) then DetachVehicleFromTrailer(v) end
   end
  end
  for net,untilTime in pairs(permits) do if untilTime<=GetGameTimer() then permits[net]=nil end end
  Wait(wait)
 end
end)

-- Server grants a short, identity-bound driving lease; no client request grants access.
RegisterNetEvent('ub_core:client:fleetAdminEnter',function(net)
 if source~=65535 then return end
 local untilAt=GetGameTimer()+8000
 while not NetworkDoesEntityExistWithNetworkId(net) and GetGameTimer()<untilAt do Wait(50)end
 local v=NetToVeh(net);local ped=PlayerPedId()
 if v~=0 and DoesEntityExist(v) and GetPedInVehicleSeat(v,-1)==0 and GetVehiclePedIsIn(ped,false)==0 then
  TaskWarpPedIntoVehicle(ped,v,-1)
 end
end)
RegisterNetEvent('ub_core:client:fleetAdminRepair',function(net)
 if source~=65535 then return end
 local v=NetToVeh(net)
 if v~=0 and DoesEntityExist(v) and GetPedInVehicleSeat(v,-1)==PlayerPedId() then
  NetworkRequestControlOfEntity(v)
  if NetworkHasControlOfEntity(v) then SetVehicleFixed(v);SetVehicleDeformationFixed(v);SetVehicleUndriveable(v,false);SetVehicleDirtLevel(v,0.0) end
 end
end)
