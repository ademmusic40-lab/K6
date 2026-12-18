-- K5.3 temporary administrator-only vehicles. No persistence, ownership, task or job rewards.
local entries,byOwner,busy,lastWarn,lastSpawn={},{},{},{},{}
local kinds={automobile=true,bike=true,boat=true,heli=true,plane=true,submarine=true,trailer=true,train=true}
local function notify(src,msg,ok)
 TriggerClientEvent('ox_lib:notify',src,{title='UnitedBalkan | Admin vozilo',description=msg,type=ok and 'success' or 'error'})
end
local function ownerStillValid(e)
 local p=exports.qbx_core:GetPlayer(e.src)
 return p and p.PlayerData.citizenid==e.cid and exports.ub_core:IsUBHeadAdmin(e.src) and GetPlayerRoutingBucket(e.src)==0
end
local function exists(v,e)
 return DoesEntityExist(v) and NetworkGetNetworkIdFromEntity(v)==e.net and GetEntityModel(v)==e.hash
end
function UBIsAdminSpawnedVehicle(v)
 local e=entries[v];return e~=nil and exists(v,e)
end
exports('IsAdminSpawnedVehicle',UBIsAdminSpawnedVehicle)
local function empty(v)
 for _,s in ipairs(GetPlayers())do if GetVehiclePedIsIn(GetPlayerPed(tonumber(s)),false)==v then return false end end
 for seat=-1,31 do local ok,p=pcall(GetPedInVehicleSeat,v,seat);if (seat==-1 and not ok) or ok and p and p~=0 then return false end end
 return true
end
local function mark(v,e)
 local st=Entity(v).state
 for k,value in pairs({ubAdminVehicle=true,ubAdminDriver=e.retiring and 0 or e.src,ubServiceVehicle=true,ubServiceDriver=e.retiring and 0 or e.src})do
  if st[k]~=value then st:set(k,value,true)end
 end
end
local function forget(v,e)
 if entries[v]==e then entries[v]=nil end
 if byOwner[e.src]==v then byOwner[e.src]=nil end
end
local function remove(v,e,force)
 if not exists(v,e)then forget(v,e);return true end
 if not force and not empty(v)then return false end
 local p=exports.qbx_core:GetPlayer(e.src)
 if p and p.PlayerData.citizenid==e.cid then pcall(function()exports.qbx_vehiclekeys:RemoveKeys(e.src,v,true)end)end
 DeleteEntity(v)
 if exists(v,e)then return false end
 forget(v,e);return true
end
local function reject(v,e,driver)
 pcall(SetVehicleEngineOn,v,false,true,true)
 pcall(TaskLeaveVehicle,driver,v,0)
 for _,s in ipairs(GetPlayers())do
  s=tonumber(s)
  if GetPlayerPed(s)==driver then
   local now=GetGameTimer()
   if not lastWarn[s] or now-lastWarn[s]>=2500 then lastWarn[s]=now;TriggerClientEvent('ub_core:client:adminVehicleDenied',s,e.net)end
   break
  end
 end
end
local function spawn(src,args)
 local cid,ped=UBFleetAdminIdentity(src)
 if not cid then return end
 local model=type(args[1])=='string' and args[1]:lower()
 local requested=args[2] and args[2]:lower()
 if not model or #model>64 or not model:match('^[%w_%-]+$') or requested and not kinds[requested] then return notify(src,'Upotreba: /aveh model [tip], npr. /aveh adder')end
 if GetVehiclePedIsIn(ped,false)~=0 then return notify(src,'Prvo izađi iz vozila.') end
 local old=byOwner[src]
 if old and entries[old] and not remove(old,entries[old],false) then return notify(src,'Prvo isprazni prethodno Admin vozilo.')end
 local good,kind=pcall(lib.callback.await,'ub_core:client:adminVehicleModel',src,model,requested)
 if not good or not kinds[kind] or requested and requested~=kind then return notify(src,'Model ili tip vozila nije dostupan.')end
 local c,p=UBFleetAdminIdentity(src);if c~=cid or p~=ped or GetVehiclePedIsIn(ped,false)~=0 then return end
 local at=GetEntityCoords(ped);local heading=GetEntityHeading(ped);local angle=math.rad(heading)
 local hash=joaat(model)
 local v=CreateVehicleServerSetter(hash,kind,at.x-math.sin(angle)*6,at.y+math.cos(angle)*6,at.z+0.5,heading)
 if not v or v==0 then return notify(src,'Spawn nije uspio. Provjeri model i tip vozila.')end
 local expires=GetGameTimer()+5000
 while (not DoesEntityExist(v) or NetworkGetNetworkIdFromEntity(v)==0) and GetGameTimer()<expires do Wait(50)end
 if not DoesEntityExist(v) or NetworkGetNetworkIdFromEntity(v)==0 or GetEntityModel(v)~=hash or UBFleetAdminIdentity(src)~=cid then
  if DoesEntityExist(v) then DeleteEntity(v)end;return notify(src,'Spawn nije potvrđen.')
 end
 local e={src=src,cid=cid,net=NetworkGetNetworkIdFromEntity(v),hash=hash}
 entries[v]=e;byOwner[src]=v
 SetEntityRoutingBucket(v,0);SetEntityOrphanMode(v,2)
 -- Unique temporary display plate; server entity+network identity is authoritative.
 SetVehicleNumberPlateText(v,('ADM%05d'):format(e.net%100000))
 mark(v,e)
 local k,granted=pcall(function()return exports.qbx_vehiclekeys:GiveKeys(src,v,true)end)
 if not k or granted==false then e.retiring=true;mark(v,e);remove(v,e,false);return notify(src,'Nije moguće dodijeliti ključeve.')end
 SetVehicleDoorsLocked(v,1)
 if UBFleetAdminIdentity(src)~=cid then e.retiring=true;mark(v,e);return end
 if kind~='trailer' and kind~='train' then TriggerClientEvent('ub_core:client:fleetAdminEnter',src,e.net)end
 print(('[UB Admin vehicle] %s model=%s net=%d'):format(cid,model,e.net))
 notify(src,'Spawn: '..model..' | Samo ti možeš voziti.',true)
end
RegisterCommand('aveh',function(src,args)
 if not UBFleetAdminIdentity(src) then return end
 local now=GetGameTimer();if busy[src] or lastSpawn[src] and now-lastSpawn[src]<3000 then return end
 lastSpawn[src]=now;local ticket={};busy[src]=ticket
 local ok,err=pcall(spawn,src,args)
 if busy[src]==ticket then busy[src]=nil end
 if not ok then print('[UB Admin vehicle] '..tostring(err));notify(src,'Spawn nije potvrđen; provjeri server log.')end
end,false)
RegisterCommand('adveh',function(src)
 local cid=UBFleetAdminIdentity(src);if not cid or busy[src] then return end
 local v=byOwner[src];local e=v and entries[v]
 if not e or e.cid~=cid then return notify(src,'Nemaš aktivno Admin vozilo.')end
 if not remove(v,e,false)then return notify(src,'Prvo svi moraju izaći iz vozila.')end
 notify(src,'Admin vozilo uklonjeno.',true)
end,false)
function UBAdminVehicleCurrent(src,v,action)
 local e=entries[v];if not e or not exists(v,e)then return nil end
 if e.src~=src or e.retiring or UBFleetAdminIdentity(src)~=e.cid then return {ok=false,message='Ovo nije tvoje Admin vozilo.'}end
 if action~='repair' then return {ok=false,message='Privremeno Admin vozilo nema stalni parking. Koristi /adveh nakon izlaska.'}end
 local ok=UBFleetRepairPhysical(src,v);return {ok=ok,message=ok and 'Admin vozilo popravljeno.' or 'Popravka nije potvrđena.'}
end
CreateThread(function()
 while true do
  Wait(250)
  for v,e in pairs(entries)do
   if not exists(v,e)then forget(v,e)
   else
    if not e.retiring and not ownerStillValid(e) then e.retiring=true end
    mark(v,e)
    local driver=GetPedInVehicleSeat(v,-1)
    if driver~=0 and (e.retiring or driver~=GetPlayerPed(e.src))then reject(v,e,driver)end
    if e.retiring then remove(v,e,false)end
   end
  end
 end
end)
AddEventHandler('playerDropped',function()
 local src=source;lastWarn[src]=nil;lastSpawn[src]=nil
 local v=byOwner[src];local e=v and entries[v];if e then e.retiring=true end
end)
AddEventHandler('onResourceStop',function(n)
 if n==GetCurrentResourceName()then for v,e in pairs(entries)do remove(v,e,true)end end
end)
