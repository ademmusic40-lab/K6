local V={};V.__index=V
function vector3(x,y,z)return setmetatable({x=x,y=y,z=z},V)end
function V.__sub(a,b)return vector3(a.x-b.x,a.y-b.y,a.z-b.z)end
function V.__len(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
function GetConvarInt(_,d)return d end
dofile('shared_fuel.lua');dofile('shared_maintenance.lua');dofile('shared_garages.lua');dofile('shared_tuning.lua')
local cb,ex,threads={},{},{}
local admin=true
local row={id=1,ub_vin='vin',plate='UA000001',citizenid='OWNER',vehicle='asea',state=0,park_x=10,park_y=0,park_z=0,park_w=90,engine_health=650,body_health=540,ub_fuel_litres=12,ub_mileage_km=40,ub_service_km=20,ub_service_revision=0,ub_tyre_mask=1,ub_window_mask=2,ub_mechanical_fault=1}
local state={set=function(self,k,v)self[k]=v end}
local exists=false;local car=100;local pos=vector3(0,0,0);local pedpos=vector3(0,0,0)
local engine,body=650,540
local count,deleted,repairs=0,0,0
local occupancy=0;local caller='ub_core';local clock=10000
local function no()end
function GetGameTimer()return clock end
function GetPlayerPed(s)return s end
function GetPlayerRoutingBucket()return 0 end
function GetEntityRoutingBucket()return 0 end
function GetEntityCoords(e)return e==car and pos or pedpos end
function GetEntityHeading()return 90 end
function DoesEntityExist(e)return e==car and exists or e==1 or e==2 end
function GetVehiclePedIsIn(p)return p==occupancy and car or 0 end
function GetPedInVehicleSeat(v,s)return s==-1 and occupancy or 0 end
function GetEntitySpeed()return 0 end
function GetVehicleEngineHealth()return engine end
function GetVehicleBodyHealth()return body end
function SetVehicleEngineHealth(_,n)engine=n end
function SetVehicleBodyHealth(_,n)body=n end
function GetIsVehicleEngineRunning()return false end
function GetAllVehicles()return exists and {car} or {}end
function GetPlayers()return {'1','2'}end
function CreateVehicleServerSetter(_,_,x,y,z)exists=true;count=count+1;pos=vector3(x,y,z);return car end
function SetEntityCoords(_,x,y,z)pos=vector3(x,y,z)end
SetEntityHeading=no
function DeleteEntity()exists=false;deleted=deleted+1 end
function NetworkGetNetworkIdFromEntity()return 10 end
function GetVehicleNumberPlateText()return 'UA000001' end
function GetEntityModel()return 42 end
function GetHashKey()return 42 end
function Entity()return {state=state}end
SetVehicleNumberPlateText=no;SetEntityOrphanMode=no
RegisterNetEvent=no;AddEventHandler=no;RegisterCommand=no;TriggerClientEvent=no
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()coroutine.yield()end
function GetInvokingResource()return caller end
lib={callback={register=function(n,f)cb[n]=f end}}
exports=setmetatable({
 qbx_core={GetPlayer=function(_,s)return {PlayerData={citizenid=s==1 and 'ADMIN' or 'OWNER',license='l',metadata={}}}end},
 ub_core={FleetAdminIdentity=function(_,s)if admin and s==1 then return 'ADMIN',1 end end,FleetAdminDriver=function()return 0 end,
 FleetRepairPhysical=function()engine=1000;body=1000;repairs=repairs+1;return true end},
 ub_vehicles=setmetatable({},{__index=function(_,k)return function(_,...)return ex[k](...)end end})
},{__call=function(_,n,f)ex[n]=f end})
local function has(s,t)return s:find(t,1,true)~=nil end
local function snapshot()local x={};for k,v in pairs(row)do x[k]=v end;return x end
MySQL={
 scalar={await=function()return nil end},
 single={await=function(q,a)if has(q,'player_vehicles')then return snapshot()end end},
 query={await=function(q,a)if has(q,'SELECT id FROM player_vehicles')then return a[1]==0 and {{id=1}} or {}end;return {}end},
 update={await=function(q,a)
  if has(q,'LEAST(COALESCE(engine_health')then row.engine_health=math.min(row.engine_health,a[1]);row.body_health=math.min(row.body_health,a[2])
  elseif has(q,'SET engine_health=1000,body_health=1000,ub_mechanical_fault')then row.engine_health=1000;row.body_health=1000;row.ub_tyre_mask=0;row.ub_window_mask=0;row.ub_mechanical_fault=0 end
  return 1
 end}
}
dofile('server/catalog.lua');dofile('server/commerce.lua')
local function rac()
 local co=coroutine.create(function()return ex.AdminResetOwned(1,'ADMIN')end);local ok,r
 repeat ok,r=coroutine.resume(co);assert(ok,r)until coroutine.status(co)=='dead';return r
end
assert(not cb['ub_vehicles:server:fleetAdminList'](2,{search='' }).ok)
assert(not ex.AdminResetOwned(2,'ADMIN'))
assert(rac().reset==1 and count==1 and pos.x==10 and engine==650 and body==540)
pos=vector3(70,0,0);occupancy=2;assert(rac().skipped==1 and pos.x==70 and count==1)
occupancy=0;assert(rac().reset==1 and pos.x==10 and count==1 and deleted==0 and engine==650 and body==540 and repairs==0)
occupancy=1;pos=vector3(70,0,0)
assert(ex.AdminOwnedCurrent(1,car,'reset').ok and pos.x==10 and engine==650 and row.ub_tyre_mask==1)
assert(ex.AdminOwnedCurrent(1,car,'repair').ok and repairs==1 and row.engine_health==1000 and row.ub_tyre_mask==0)
admin=false;assert(not ex.AdminOwnedCurrent(1,car,'repair').ok)
print('K5.2 private RAC/RTC same entity damage preservation, occupied skip, missing spawn saved damage, explicit VR persistence, head ACL')
