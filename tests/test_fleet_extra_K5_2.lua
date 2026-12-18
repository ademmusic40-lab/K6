-- K exercises real server callbacks + runtime fleet lifecycle with a simulated SQL journal.
local V={};V.__index=V
function vector3(x,y,z)return setmetatable({x=x,y=y,z=z},V)end
function V.__sub(a,b)return vector3(a.x-b.x,a.y-b.y,a.z-b.z)end
function V.__len(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
local people={[1]='A',[2]='B',[3]='HEAD'}
local employed={A='taxi',B='taxi'}
local callbacks,events,ex,threads,veh,positions,seats,commands={},{},{},{},{},{},{},{}
local seq,issued,revoked,clock=100,0,0,1000
local seatcar,layout,history={},{},{}
local failRead=false
local head=true
local blocked=false
local license=true
positions[3]=vector3(100,100,0);positions[1]=vector3(0,0,0);positions[2]=vector3(0,0,0)
JobsConfig={PersistentFleet=true,PoliceJobNames={},FleetEnabled=true,LockedSpecialJobs={},FleetSlots={taxi={{x=0,y=0,z=0,w=0},{x=30,y=0,z=0,w=0}}},List={taxi={label='Taxi',vehicle='taxi',vehSpawn=true,base=vector3(0,0,0),fleetCount=2,quitPaydays=0}}}
lib={callback={register=function(n,f)callbacks[n]=f end}}
exports=setmetatable({qbx_core={GetPlayer=function(_,id)return people[id] and {PlayerData={citizenid=people[id],job={name='unemployed'},metadata={}}}end},ub_core={RecordEmployment=function()return true end,IsUBHeadAdmin=function(_,s)return head and s==3 end},ub_police={IsPoliceJailed=function()return false end,IsPoliceDetainee=function()return false end},qbx_vehiclekeys={GiveKeys=function()issued=issued+1;return true end,RemoveKeys=function()revoked=revoked+1;return true end}},{__call=function(_,n,f)ex[n]=f end})
function CheckJobLicense()return license end
function RegisterNetEvent(n,f)events[n]=f end
function AddEventHandler(n,f)events[n]=f end
function RegisterCommand(n,f)commands[n]=f end
function TriggerEvent()end
function TriggerClientEvent()end
function CreateThread(fn)threads[#threads+1]=coroutine.create(fn)end
function Wait()coroutine.yield()end
function GetPlayerPed(src)return people[src] and src or 0 end
function GetPlayers()return {'1','2','3'} end
function GetResourceState()return 'started'end
function GetEntityHealth()return 100 end
function GetPlayerRoutingBucket()return 0 end
function GetEntityRoutingBucket()return 0 end
function GetEntityCoords(e)return positions[e] or vector3(0,0,0)end
function GetEntityHeading()return 90 end
function GetGameTimer()clock=clock+1100;return clock end
function GetVehiclePedIsIn(ped)return seatcar[ped] or 0 end
function GetPedInVehicleSeat(v,seat)return seats[v] and seats[v][seat] or 0 end
function DoesEntityExist(e)return veh[e]~=nil end
function NetworkGetNetworkIdFromEntity(e)return e end
function joaat(m)return m end
function GetEntityModel(e)return veh[e] and veh[e].model end
function GetAllVehicles()local a={};for v in pairs(veh)do a[#a+1]=v end;return a end
function CreateVehicleServerSetter(model,kind,x,y,z)
 seq=seq+1;veh[seq]={model=model,state={}};positions[seq]=vector3(x,y,z);return seq
end
function SetVehicleNumberPlateText(v,p)veh[v].plate=p end
function GetVehicleNumberPlateText(v)return veh[v].plate end
function SetEntityOrphanMode()end
function SetEntityRoutingBucket()end
function SetVehicleDoorsLocked(v,n)veh[v].lock=n end
function Entity(e)return {state={set=function(_,k,v)veh[e].state[k]=v end}}end
function DeleteEntity(v)veh[v]=nil end
function TaskLeaveVehicle()end
function SetVehicleEngineOn()end
MySQL={
 single={await=function(q,p)return employed[p[1]] and {job=employed[p[1]]}end},
 update={await=function()return 1 end},
 scalar={await=function()return blocked and 1 or 0 end},
 query={await=function(q,p)
  if q:find('SELECT job,slot_no',1,true) then if failRead then return nil end;local a={};for _,v in pairs(layout)do a[#a+1]=v end;return a end
  if q:find('CALL ub_job_fleet_map',1,true) then
   local job,no,rev,mode,x,y,z,w,actor,reason=table.unpack(p);local old=layout[no]
   assert(job=='taxi' and actor=='HEAD' and reason=='Test mapping')
   assert((old and old.revision or 0)==rev)
   layout[no]={job=job,slot_no=no,revision=rev+1,mode=mode,x=x,y=y,z=z,w=w}
   history[#history+1]=layout[no];return {}
  end
  error(q)
 end}
}
dofile('resources/ub_jobs/server/main.lua')
local function run(i)local ok,e=coroutine.resume(threads[i]);assert(ok,e)end
local function restore(s)source=s;events['ub_jobs:server:restoreEmployment']()end
local function call(k,s,d)return callbacks['ub_jobs:server:'..k](s,d)end
local function map(s,slot,rev,mode)return call('jobFleetAdminSet',s,{job='taxi',slot=slot,revision=rev,mode=mode,reason='Test mapping',x=9999,y=9999,z=9999})end
local function findPlate(plate)for v,d in pairs(veh)do if d.plate==plate then return v end end end
run(2);local v=findPlate('UBJ00001');assert(v and findPlate('UBJ00002'))
restore(1);restore(2)
assert(not call('jobFleetAdminView',1).ok and not map(1,1,0,'mapped').ok)
assert(not map(3,20,0,'mapped').ok)
positions[3]=vector3(30,0,0);assert(not map(3,1,0,'mapped').ok) -- another civil slot
positions[3]=vector3(100,100,0);blocked=true;assert(not map(3,1,0,'mapped').ok);blocked=false
assert(not call('spawnJobVehicle',2,2)) -- remote slot
assert(call('spawnJobVehicle',1,1)==v)
assert(map(3,1,0,'mapped').ok and #history==1 and layout[1].x==100 and layout[1].w==90) -- server coordinates, not forged payload
assert(veh[v] and veh[v].state.ubServiceDriver==1 and findPlate('UBJ00001')==v)
local r=call('jobFleetView',1);assert(r.rows[1].own and r.rows[1].pos.x==0 and r.rows[1].status=='pending')
assert(not call('spawnJobVehicle',2,1))
assert(not map(3,1,0,'mapped').ok) -- stale revision
seats[v]={[0]=2};seatcar[2]=v
commands.vrativozilo(1);assert(IsPlayersJobVehicle(1,v))
assert(ex.RefreshFleet() and veh[v]) -- occupied/borrowed, payday doesn't remove
seats[v]=nil;seatcar[2]=nil
commands.vrativozilo(1);assert(not IsPlayersJobVehicle(1,v))
assert(ex.RefreshFleet(false) and not veh[v]);local new=findPlate('UBJ00001');assert(new and positions[new].x==100)
assert(not call('spawnJobVehicle',2,1));positions[2]=vector3(100,100,0);license=false;assert(not call('spawnJobVehicle',2,1));license=true
assert(call('spawnJobVehicle',2,1)==new)
assert(map(3,1,1,'disabled').ok and veh[new])
commands.vrativozilo(2);assert(ex.RefreshFleet(false) and not findPlate('UBJ00001'))
assert(map(3,1,2,'draft').ok and positions[findPlate('UBJ00001')].x==0)
failRead=true;assert(not ex.RefreshFleet(false));assert(not call('jobFleetView',1).ok and not call('spawnJobVehicle',1,1))
failRead=false;assert(ex.RefreshFleet(false) and call('jobFleetView',1).ok)
head=false;assert(not map(3,1,3,'mapped').ok)
print('K fleet mock: admin ACL, canonical slots, overlap, server coords, revisions, new-location claim locality, retained occupied/reserved vehicle, payday, remap after return, disable/draft and DB fail-closed passed')

head=true;positions[3]=vector3(120,100,0)
local add=call('jobFleetAdminSet',3,{job='taxi',slot=3,revision=0,mode='mapped',reason='Test mapping',add=true})
assert(add.ok and layout[3] and layout[3].x==120)
local extra=findPlate('UX001003');assert(extra and positions[extra].x==120)
assert(ex.RefreshFleet(false) and findPlate('UX001003')==extra)
positions[1]=vector3(120,100,0);assert(call('spawnJobVehicle',1,3)==extra)
ActiveTask[1]={job='taxi'}
assert(ex.RefreshFleet(true) and findPlate('UX001003')==extra)
ActiveTask[1]=nil
assert(ex.RefreshFleet(true) and findPlate('UX001003')~=extra)
assert(not IsPlayersJobVehicle(1,extra))
positions[3]=vector3(120,100,0)
assert(map(3,3,1,'disabled').ok and not findPlate('UX001003'))
print('K5.2 extra mapped slot, stable plate, active task preservation, idle reservation reset and permanent disable')
