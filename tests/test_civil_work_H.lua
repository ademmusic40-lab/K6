-- Server-owned H flow, mocked natives/DB. No assertion about actual FiveM entities or SQL transactions.
local cb,events,threads={}, {}, {}
local clock=0
local job='ribar'
local loc={x=0,y=0,z=0}
local vehicle=2
local playerVehicle=2
local earnings,receipt,settles=0,nil,0
local route={id=1,label='Test',revision=1,ax=10,ay=0,az=0,aw=0,bx=0,by=0,bz=0,bw=0,cx=20,cy=0,cz=0,cw=0}
local entities={[1]={hash=1},[2]={hash=2}}
local id=2
local function vec(x,y,z)return {x=x,y=y,z=z}end
function GetGameTimer()return clock end
function CreateThread(fn)threads[#threads+1]=coroutine.create(fn)end
function Wait()coroutine.yield()end
function GetConvarInt()return 1 end
function GetPlayerPed()return 1 end
function GetEntityHealth()return 100 end
function GetPlayerRoutingBucket()return 0 end
function GetEntityRoutingBucket()return 0 end
function GetEntityCoords(e)return e<=2 and loc or entities[e].pos end
function GetEntityModel(e)return entities[e].hash end
function GetVehiclePedIsIn()return playerVehicle end
function GetPedInVehicleSeat()return 1 end
function GetEntitySpeed()return 0 end
function DoesEntityExist(e)return entities[e]~=nil end
function NetworkGetNetworkIdFromEntity(e)return e end
function Entity()return {state={set=function()end}}end
function GetResourceState()return 'started'end
function IsPlayerAceAllowed()return false end
function IsServerPolice()return false end
function IsCurrentJobSession(_,j)return j==job end
function CheckJobLicense()return true end
function IsPlayersJobVehicle(_,v)return v==2 end
function CivilAssignedVehicle()return vehicle end
function TriggerClientEvent()end
function AddEventHandler(n,f)events[n]=f end
function joaat(k)return k end
function CreateObjectNoOffset(hash,x,y,z)id=id+1;entities[id]={hash=hash,pos=vec(x,y,z)};return id end
function SetEntityOrphanMode()end
function FreezeEntityPosition()end
function SetEntityHeading()end
function DeleteEntity(e)entities[e]=nil end
function FleetOccupied()return false end
ActiveCivilJobs={[7]=job}
lib={callback={register=function(n,f)cb[n]=f end}}
exports={qbx_core={GetPlayer=function()return {PlayerData={citizenid='alice',metadata={}}}end},ub_police={IsPoliceJailed=function()return false end,IsPoliceDetainee=function()return false end}}
dofile('resources/ub_jobs/shared/civil_work.lua')
JobsConfig={List={ribar={vehicle='dinghy',cap=1000,tipChance=0,label='Ribar'},cistac={cap=400,tipChance=0,label='Čistač'}}}
MySQL={
 scalar={await=function(q)if q:find('ROUTINES')then return 1 elseif q:find('UUID')then return 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa' end;error(q)end},
 single={await=function(q)if q:find('ub_job_work')then return {job=job,earnings=earnings} end;return receipt end},
 query={await=function(q,a)
  if q:find('CALL')then assert(a[2]=='alice' and a[3]==job and a[4]==1 and a[5]==1);settles=settles+1
   assert(a[6]==7 and a[7]==180);receipt={normal_pay=20,bonus_pay=180};return {}
  end
  return {route}
 end}
}
dofile('resources/ub_jobs/server/civil_work.lua')
assert(coroutine.resume(threads[1]))
local function advance(ms)
 for _=1,math.ceil(ms/750)do clock=clock+750;local ok,e=coroutine.resume(threads[1]);assert(ok,e)end
end
local function api(k,d)return cb['ub_jobs:server:'..k](7,d)end
local function start(t)return api('civilStepStart',{key=t.key,step=t.step})end
local function finish(t)return api('civilStepFinish',{key=t.key,step=t.step})end
local function perform(t)
 local r=start(t);assert(r.ok,r.message);advance(r.task.duration);r=finish(t);assert(r.ok,r.message);advance(750);return r
end
local function jump(x)loc=vec(x,0,0)end
local original=math.random
math.random=function(a,b)if b then return 180 end;return 1 end
local r=api('civilStart');assert(r.ok,r.message)
local t=r.task
assert(not api('civilStepStart',{key=t.key,step=3}).ok);advance(750)
local p=start(t);assert(p.ok,p.message);assert(not finish(t).ok);advance(6000);r=finish(t);assert(r.ok,r.message);advance(750)
t=r.task;jump(10)
for n=1,7 do r=perform(t);t=r.task;assert(t.fish==n)end
assert(t.step==3 and t.rare==180);assert(not api('civilFishReturn').ok)
jump(0);r=perform(t);assert(r.done and r.paid==20 and r.bonus==180 and settles==1)
assert(not finish(t).ok and not HasCivilWork(7));math.random=original
-- A physical target is required and destruction mid-task cancels without payout.
job='cistac';ActiveCivilJobs[7]=job;vehicle=nil;playerVehicle=0;jump(10);advance(750)
r=api('civilStart');assert(r.ok,r.message);t=r.task
p=start(t);assert(p.ok,p.message);assert(p.task.entity and entities[p.task.entity]);DeleteEntity(p.task.entity);advance(750)
assert(not HasCivilWork(7) and not finish(t).ok and settles==1)
assert(not api('civilMapList','cistac').ok)
local count=0
for k,d in pairs(UBCivilWork.jobs)do assert(#d.steps>=3 and #d.steps<=4,k);count=count+1 end
assert(count==19)
print('H civil server: 19 templates, ordered stages, early finish rejection, seven fish, rare reward + cap receipt, replay, missing entity and admin ACL passed')
