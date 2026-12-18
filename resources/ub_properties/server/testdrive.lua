-- E2.2: isolated, temporary road test drives; no ownership or keys granted.
local sessions, pending = {}, {}
local function cid(src)
 local p=exports.qbx_core:GetPlayer(src); return p and p.PlayerData.citizenid
end
local function finish(src,reason,disconnected)
 local s=sessions[src]; if not s then return end
 sessions[src]=nil
 if s.vehicle and DoesEntityExist(s.vehicle) then DeleteEntity(s.vehicle) end
 if not disconnected and GetPlayerRoutingBucket(src)==s.bucket then
  SetPlayerRoutingBucket(src,s.original)
  local ped=GetPlayerPed(src)
  if ped~=0 then SetEntityCoords(ped,s.x,s.y,s.z,false,false,false,false) end
  TriggerClientEvent('ub_properties:testDriveEnd',src,reason)
 end
end
local function start(src,did,vid)
 if sessions[src] or pending[src] then return false,'Probna vožnja je već u toku.' end
 if type(did)~='number' or type(vid)~='number' or did%1~=0 or vid%1~=0 then return false,'Neispravan zahtjev.' end
 pending[src]=true
 local ok,a,b=pcall(function()
  local owner=cid(src); local ped=GetPlayerPed(src)
  if not owner or ped==0 or GetPlayerRoutingBucket(src)~=0 or GetVehiclePedIsIn(ped,false)~=0 then return false,'Probna vožnja nije dostupna.' end
  local d=MySQL.single.await('SELECT d.*,v.model FROM ub_dealerships d JOIN ub_dealership_vehicles v ON v.dealership_id=d.id WHERE d.id=? AND v.id=?',{did,vid})
  if not d then return false,'Vozilo nije u ponudi.' end
  local e=exports.ub_vehicles:GetVehicleCatalogEntry(d.model)
  if not e or e.domain~='road' then return false,'Probna vožnja dostupna je samo za cestovna vozila.' end
  if not exports.ub_autoskola:HasLicense(owner,e.license) or not exports.ub_documents:HasPhysicalDocument(src,'driving') then return false,'Potrebna je važeća fizička vozačka dozvola.' end
  ped=GetPlayerPed(src)
  if not pending[src] or cid(src)~=owner or ped==0 or GetPlayerRoutingBucket(src)~=0 or GetVehiclePedIsIn(ped,false)~=0 or GetEntityHealth(ped)<=0 or #(GetEntityCoords(ped)-vector3(d.menu_x,d.menu_y,d.menu_z))>4 then return false,'Moraš biti u autosalonu.' end
  local bucket=700000+src
  for _,id in ipairs(GetPlayers()) do if GetPlayerRoutingBucket(tonumber(id))==bucket then return false,'Probna zona je zauzeta.' end end
  local kind=(e.class=='scooter' or e.class=='motorcycle') and 'bike' or 'automobile'
  local s={cid=owner,bucket=bucket,original=0,x=d.menu_x,y=d.menu_y,z=d.menu_z,license=e.license,deadline=os.time()+120,board=os.time()+15}
  sessions[src]=s
  SetRoutingBucketEntityLockdownMode(bucket,'strict'); SetRoutingBucketPopulationEnabled(bucket,false)
  s.vehicle=CreateVehicleServerSetter(joaat(e.model),kind,d.spawn_x,d.spawn_y,d.spawn_z,d.spawn_w)
  if not s.vehicle or s.vehicle==0 then finish(src,'Vozilo nije dostupno.'); return false,'Spawn nije uspio.' end
  SetEntityRoutingBucket(s.vehicle,bucket); SetVehicleNumberPlateText(s.vehicle,'TEST'..string.format('%04d',src%10000)); SetPlayerRoutingBucket(src,bucket)
  SetEntityCoords(ped,d.spawn_x,d.spawn_y,d.spawn_z,false,false,false,false)
  return true,NetworkGetNetworkIdFromEntity(s.vehicle)
 end)
 pending[src]=nil
 if not ok then finish(src,'Greška probne vožnje.'); print('[UB testdrive] '..tostring(a)); return false,'Greška probne vožnje.' end
 return a,b
end
lib.callback.register('ub_properties:testDriveStart',start)
RegisterNetEvent('ub_properties:testDriveStop',function() finish(source,'Probna vožnja završena.') end)
AddEventHandler('playerDropped',function() pending[source]=nil; finish(source,'',true) end)
CreateThread(function()
 while true do Wait(1000)
  for src,s in pairs(sessions) do
   local ok,valid=pcall(function()
    local ped=GetPlayerPed(src)
    if cid(src)~=s.cid or ped==0 or GetEntityHealth(ped)<=0 or GetPlayerRoutingBucket(src)~=s.bucket or not DoesEntityExist(s.vehicle) or os.time()>=s.deadline then return false end
    if os.time()>s.board and GetPedInVehicleSeat(s.vehicle,-1)~=ped then return false end
    if os.time()%5==0 then return exports.ub_autoskola:HasLicense(s.cid,s.license) and exports.ub_documents:HasPhysicalDocument(src,'driving') end
    return true
   end)
   if sessions[src]==s and (not ok or not valid) then finish(src,'Probna vožnja završena.') end
  end
 end
end)
AddEventHandler('onResourceStop',function(r) if r==GetCurrentResourceName() then for src in pairs(sessions) do finish(src,'Autosalon se restartuje.') end end end)
