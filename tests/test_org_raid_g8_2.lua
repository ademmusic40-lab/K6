-- Actual raid callback and stash hooks with mock SQL and provider; preserves serial metadata.
local cb,hooks,threads={},{},{}
local clock=100000;local serial=0
local people={[1]={citizenid='A',metadata={}},[2]={citizenid='B',metadata={}}}
local orgs={A={id=1,label='Gang',kind='gang',enabled=1,permissions=8,revision=1},B={id=2,label='Rival',kind='mafia',enabled=1,permissions=8,revision=1}}
local p={[1]={x=10,y=0,z=0},[2]={x=10,y=0,z=0}}
local stashes={ub_org_shared_1={},ub_org_shared_2={{name='WEAPON_PISTOL',slot=1,count=1,weight=1000,metadata={serial='RP-A'}},{name='WEAPON_PISTOL',slot=2,count=1,weight=1000,metadata={serial='RP-B'}},{name='water',slot=3,count=1,weight=100,metadata={}}}}
local loaded,persisted,objects={},{},{};local receipt;local codecN=0
local function copy(a)if type(a)~='table'then return a end;local b={};for k,v in pairs(a)do b[k]=copy(v)end;return b end
json={encode=function(a)codecN=codecN+1;local k='json-'..codecN;objects[k]=copy(a);return k end,decode=function(k)return k=='[]' and {} or copy(objects[k])end}
function GetConvarInt()return 1 end
function GetResourceState()return 'started'end
function GetGameTimer()return clock end
function GetPlayerPed(s)return s end
function GetPlayerRoutingBucket()return 0 end
function GetEntityHealth()return 100 end
function GetVehiclePedIsIn()return 0 end
function GetEntityCoords(s)return p[s]end
function GetPlayers()return {'1','2'}end
function vector3(x,y,z)return {x=x,y=y,z=z}end
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()coroutine.yield()end
function AddEventHandler()end
function TriggerClientEvent()end
function UBOrganizationForCid(a)return orgs[a],true end
exports={
 qbx_core={GetPlayer=function(_,s)return people[s] and {PlayerData=people[s]}end},
 ub_core={CanRunOrgSpecialMission=function(_,s,j,target)return s==1 and target==2 and j=='burglary' and {org=1} or nil end,IsOrganizationOnDuty=function()return true end,CanTakeIllegalJob=function()return true end},
 ub_police={IsPoliceJailed=function()return false end,IsPoliceDetainee=function()return false end,CreateCrimeDispatch=function()return true end},
 ox_inventory={
 registerHook=function(_,n,f)hooks[n]=f;return n=='openInventory' and 1 or 2 end,
 RegisterStash=function()end,
 GetInventory=function(_,n)loaded[n]=true;local weight=0;for _,v in ipairs(stashes[n])do weight=weight+v.weight end;return {type='stash',owner=false,slots=50,maxWeight=120000,weight=weight}end,
 GetInventoryItems=function(_,n)return stashes[n]end,
 Items=function(_,n)return n=='WEAPON_PISTOL' and {weapon=true} or {}end,
 RemoveInventory=function(_,n)loaded[n]=nil;local t={};for _,v in ipairs(stashes[n])do t[#t+1]={name=v.name,slot=v.slot,count=v.count,metadata=next(v.metadata) and v.metadata or nil}end;persisted[n]=json.encode(t)end,
 GetInventories=function()return loaded end
 }}
lib={callback={register=function(n,f)cb[n]=f end}}
MySQL={
 scalar={await=function(q,a)
  if q:find('information_schema.COLUMNS',1,true)then return 3 elseif q:find('information_schema',1,true)then return 1 elseif q:find('UUID')then serial=serial+1;return 'raid-'..serial elseif q:find('FROM ox_inventory',1,true)then return persisted[a[1]] end;return 0
 end},
 single={await=function(q,a)
  if q:find('ub_org_asset_points')then return {x=10,y=0,z=0} elseif q:find('FROM ub_organizations')then return a[1]==1 and orgs.A or orgs.B elseif q:find('FROM ub_org_raids')then return receipt end;error(q)
 end},
 query={}
}
-- Correct argument arity required by SQL procedure (9 parameters).
MySQL.query.await=function(q,a)
 assert(q=='CALL ub_org_raid_commit(?,?,?,?,?,?,?,?,?)' and #a==9 and a[9]==1)
 assert(a[3]==1 and a[4]==2 and a[5]==persisted.ub_org_shared_2 and a[6]==persisted.ub_org_shared_1)
 assert(not loaded.ub_org_shared_2 and not loaded.ub_org_shared_1)
 local src,dst=json.decode(a[7]),json.decode(a[8])
 assert(#src==2 and src[1].metadata.serial=='RP-B' and #dst==1 and dst[1].metadata.serial=='RP-A' and dst[1].count==1)
 receipt={weapons=1,cash=25};return {}
end
dofile('resources/ub_core/shared/organizations.lua');dofile('resources/ub_core/shared/illegal_specializations.lua');dofile('resources/ub_core/server/organization_stash.lua')
assert(coroutine.resume(threads[1]));assert(coroutine.resume(threads[2]))
local function c(n,s,d)clock=clock+900;return cb['ub_core:server:'..n](s,d)end
local function tick(n)for i=1,n do clock=clock+750;assert(coroutine.resume(threads[2]))end end
assert(not c('raidStart',2,1).ok)
assert(c('raidStart',1,2).ok);assert(not c('raidFinish',1).ok)
p[1].x=100;tick(1);assert(not c('raidFinish',1).ok);p[1].x=10
assert(c('raidStart',1,2).ok);tick(40);local r=c('raidFinish',1);assert(r.ok,r.message)
assert(not c('raidFinish',1).ok)
print('G8.2 raid actual callback: rival gate, timer, movement cancel, two persisted cache evictions, one of two weapons minimum with original serial, shared transaction and replay')
