-- Real prison work callback order and timer, mocked world and SQL receipt.
local callbacks,threads,events={},{},{}
local clock=0;local loc={x=1680.5,y=2560.5,z=45.5};local bucket=990001
local ents={};local ent=10;local receipt=nil;local credits=0;local jail=true
function GetGameTimer()return clock end
function GetConvarInt()return 1 end
function GetPlayerPed()return 1 end
function GetEntityHealth()return 100 end
function GetVehiclePedIsIn()return 0 end
function UBPoliceIsJailed()return jail end
function GetPlayerRoutingBucket()return bucket end
function GetEntityCoords(e)return e==1 and loc or ents[e].p end
function GetEntityRoutingBucket(e)return ents[e].bucket end
function GetEntityModel(e)return ents[e].model end
function joaat(k)return k end
function GetPlayers()return {'1'}end
function IsPlayerAceAllowed()return false end
function CreateObjectNoOffset(m,x,y,z)ent=ent+1;ents[ent]={model=m,p={x=x,y=y,z=z}};return ent end
function DoesEntityExist(e)return ents[e]~=nil end
function NetworkGetNetworkIdFromEntity(e)return e end
function SetEntityRoutingBucket(e,b)ents[e].bucket=b end
function SetEntityOrphanMode()end
function FreezeEntityPosition()end
function DeleteEntity(e)ents[e]=nil end
function TriggerClientEvent()end
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()coroutine.yield()end
function AddEventHandler(n,f)events[n]=f end
lib={callback={register=function(n,f)callbacks[n]=f end}}
exports={qbx_core={GetPlayer=function()return {PlayerData={citizenid='A',metadata={}}}end}}
dofile('resources/ub_police/config.lua')
local points={}
for i,p in ipairs(UBPolice.court.workPoints)do points[i]={slot=i,x=p.x,y=p.y,z=p.z}end
MySQL={
 scalar={await=function(q)return q:find('UUID') and 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa' or 1 end},
 single={await=function(q,a)if q:find('ub_prison_work_receipts')then return receipt end;if jail then return {id=15,jail_generation=0,jail_total=300,jail_remaining=200,prison_work_credit=credits}end end},
 query={await=function(q,a)if q:find('CALL')then assert(a[2]==15 and a[3]=='A' and a[4]=='clean');receipt={reduction=15};credits=credits+15;return {}end;return points end}
}
dofile('resources/ub_police/server/prison_work.lua')
assert(coroutine.resume(threads[1]))
local function advance(ms)for _=1,math.ceil(ms/500)do clock=clock+500;local ok,e=coroutine.resume(threads[1]);assert(ok,e)end end
local function api(k,d)clock=clock+600;return callbacks['ub_police:server:'..k](1,d)end
bucket=0;assert(not api('prisonStart','clean').ok);bucket=990001
local r=api('prisonStart','clean');assert(r.ok,r.message)
local t=r.task
assert(not api('prisonStepStart',{key=t.key,step=2}).ok)
for i=1,3 do
 loc=points[i];local d={key=t.key,step=t.step};r=api('prisonStepStart',d);assert(r.ok,r.message)
 assert(r.task.net and ents[r.task.net])
 if i==1 then assert(not api('prisonStepFinish',d).ok)end
 advance(8000);r=api('prisonStepFinish',d);assert(r.ok,r.message);t=r.task
end
assert(r.done and credits==15 and not api('prisonStepFinish',{key='aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',step=3}).ok)
loc=points[1];r=api('prisonStart','clean');assert(r.ok)
r=api('prisonStepStart',{key=r.task.key,step=1});assert(r.ok);DeleteEntity(r.task.net);advance(500)
assert(not api('prisonView').task and credits==15)
assert(not api('prisonMap').ok)
print('I prison work: bucket/active jail, three physical objects, elapsed duration, ordered stages, idempotent receipt, destroyed entity and head ACL passed')
