-- Mock FiveM + SQL. Run from pack root: lua5.4 tests/test_jobs_flow.lua.
-- No world, no DB, no ox runtime: state-machine test only.
local V={}; V.__index=V
function vector3(x,y,z)return setmetatable({x=x,y=y,z=z},V)end
function V.__sub(a,b)return vector3(a.x-b.x,a.y-b.y,a.z-b.z)end
function V.__len(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
local now=0;local position=vector3(0,0,0)
local callbacks,events,ex,threads={},{},{},{}
local p={PlayerData={source=7,citizenid='c1',job={name='unemployed'},money={cash=0}}}
local row={job='farmer',earnings=0,paydays=0}
JobsConfig={PoliceJobNames={},FleetEnabled=false,LockedSpecialJobs={},List={farmer={label='Farmer',salary=34,cap=450,quitPaydays=3,taskPay=45,tipChance=0,base=vector3(0,0,0),minLevel=0,task={points={vector3(100,0,0)},duration=5000,radius=4,needsVehicle=false}}}}
lib={callback={register=function(n,f)callbacks[n]=f end}}
exports=setmetatable({qbx_core={GetPlayer=function()return p end},ub_core={GetPlayerLevelByCid=function()return 0 end,RecordEmployment=function()return true end,CreditClassifiedCash=function()return true end}},{__call=function(_,n,f)ex[n]=f end})
function RegisterNetEvent(n,f)events[n]=f end
function AddEventHandler()end
function RegisterCommand()end
function TriggerEvent()end
function TriggerClientEvent()end
function CreateThread(fn)threads[#threads+1]=coroutine.create(fn)end
function Wait()coroutine.yield()end
function GetGameTimer()return now end
function GetPlayerPed()return 1 end
function GetEntityHealth()return 100 end
function GetPlayerRoutingBucket()return 0 end
function GetEntityCoords()return position end
MySQL={single={await=function(s,a)if a[1]=='c1' then return row end end},update={await=function(s,a) if s:find('earnings=earnings',1,true) then row.earnings=row.earnings+a[1];row.freight_units=(row.freight_units or 0)+a[2];return 1 end;return 1 end}}
dofile('resources/ub_jobs/server/main.lua');dofile('resources/ub_jobs/server/license_gate.lua')
source=7;events['ub_jobs:server:restoreEmployment']()
assert(IsCurrentJobSession(7,'farmer'))
local q=assert(callbacks['ub_jobs:server:requestTask'](7,'farmer'))
assert(not callbacks['ub_jobs:server:beginTask'](7)) -- wrong location
position=q.coords
assert(callbacks['ub_jobs:server:beginTask'](7))
assert(not callbacks['ub_jobs:server:completeTask2'](7)) -- too fast
now=5100
assert(callbacks['ub_jobs:server:completeTask2'](7))
assert(row.earnings==45 and row.freight_units==1)
assert(not callbacks['ub_jobs:server:completeTask2'](7)) -- replay
p.PlayerData.citizenid='c2'
assert(not callbacks['ub_jobs:server:requestTask'](7,'farmer'))
source=7;events['ub_jobs:server:restoreEmployment']()
assert(not IsCurrentJobSession(7,'farmer'))
print('E5.3 mocked job arrival/timer/replay/character tests passed')
-- K5 disabled job: no new tasks; resignation remains possible after service.
p.PlayerData.citizenid='c1';now=now+2000;source=7;events['ub_jobs:server:restoreEmployment']()
assert(IsCurrentJobSession(7,'farmer'))
JobsConfig.List.farmer.k4Disabled=true
assert(not IsCurrentJobSession(7,'farmer') and not callbacks['ub_jobs:server:requestTask'](7,'farmer'))
local realUpdate=MySQL.update.await
MySQL.update.await=function(q,a)
 if q:find('DELETE FROM ub_job_work',1,true) then
  assert(a[1]=='c1' and a[2]==3 and a[3]=='farmer')
  if row.paydays<a[2] or row.earnings~=0 then return 0 end
  row=nil;return 1
 end
 return realUpdate(q,a)
end
events['ub_jobs:server:quitCivilJob']();assert(row)
row.paydays=3;row.earnings=0;events['ub_jobs:server:quitCivilJob']();assert(not row)
JobsConfig.List.farmer.k4Disabled=false;assert(not IsCurrentJobSession(7,'farmer'))
print('K5 disabled civil employment: tasks denied, tenure and paid balance enforced, resignation possible')
