-- Mock FiveM/SQL/Qbox/ox_inventory and canonical G5 duty. No live native or SQL execution.
local callbacks,events,threads,out,rows,hooks={}, {}, {}, {}, {}, {}
local now=10000;os.time=function()return 100000+now//1000 end
local people={[1]='OFFICER',[2]='SUBJECT',[3]='OTHER',[4]='OWNER',[5]='PARTNER',[6]='GANG'}
local positions,buckets,cars,speeds,hp={}, {}, {}, {}, {}
for src in pairs(people)do positions[src]={x=src==2 and 1 or 0,y=0,z=0};buckets[src]=0;cars[src]=0;hp[src]=100 end
local duties={[1]={id=1,kind='police',rank_no=2,rank_label='Patrola',enabled=1},[5]={id=1,kind='police',rank_no=3,rank_label='Saobraćaj',enabled=1},[6]={id=2,kind='gang',rank_no=10,enabled=1}}
local blocked,seq= {},0
local items={{slot=1,name='WEAPON_PISTOL',count=1,metadata={serial='DO_NOT_SEND'}},{slot=2,name='weed_bag',count=3,metadata={secret='DO_NOT_SEND'}},{slot=3,name='money',count=500},{slot=4,name='ub_document',count=1,metadata={owner='SUBJECT'}}}
local docs={identityVerified=false,documents={},missing={'Lična karta','Pasoš'},unverified=0}
local writes=true;local readHook=nil
function GetGameTimer()return now end
function GetPlayerPed(src)return people[src] and src or 0 end
function GetEntityHealth(p)return hp[p] or 0 end
function GetPlayerRoutingBucket(src)return buckets[src]end
function GetVehiclePedIsIn(p)return cars[p] or 0 end
function GetEntitySpeed(v)return speeds[v] or 0 end
function GetEntityCoords(p)return positions[p]end
function GetResourceState()return 'started'end
function GetCurrentResourceName()return 'ub_police'end
function TriggerClientEvent(n,s,p)out[#out+1]={n=n,s=s,p=p}end
function CreateThread(fn)threads[#threads+1]=coroutine.create(fn)end
function Wait()coroutine.yield()end
function AddEventHandler(n,f)events[n]=f end
lib={callback={register=function(n,f)callbacks[n]=f end}}
exports={
 qbx_core={GetPlayer=function(_,src)local c=people[src];return c and {PlayerData={citizenid=c,charinfo={firstname=c,lastname='RP'},money={cash=500,bank=999999}}}end},
 ub_core={IsOrganizationOnDuty=function(_,src,id,feature)local d=duties[src];return d~=nil and not blocked[feature],d end},
 ub_documents={GetPoliceDocumentSnapshot=function(_,src,c,action)assert(src==2 and c==people[2]);if readHook then readHook() end;return docs end},
 ox_inventory={GetInventoryItems=function(_,src)assert(src==2);if readHook then readHook() end;return items end,Items=function(_,key)return {label=key}end,
 registerHook=function(_,n,f)hooks[n]=f;return UB_TEST_STRING_HOOKS and ('ox:hook:'..n) or (n=='openInventory' and 1 or 2) end,removeHooks=function()end,RemoveItem=function()error('seizure forbidden')end,forceOpenInventory=function()error('direct inventory forbidden')end}
}
MySQL={
 insert={await=function(q,p)if not writes then return nil end;seq=seq+1;rows[seq]={id=seq,org=p[1],officer=p[2],subject=p[3],action=p[5],reason=p[6],status='pending'};return seq end},
 query={await=function(q,p)
  if q:find('FROM ub_player_rever',1,true) then return {{slot_id=1,weapon_name='WEAPON_PISTOL',ammo=20}} end
  if q:find('FROM ub_police_checks',1,true) then return {{id=1,action='identify',status='completed',reason='RP kontrola',started_label='danas'}} end
  error(q)
 end},
 update={await=function(q,p)
  if q:find("result_summary='restart'",1,true) or q:find("result_summary='expired_recovery'",1,true) then return 0 end
  if q:find("status='completed'",1,true) then
   if not writes then return nil end
   local r=rows[p[3]];if r and r.status=='pending' then r.status='completed';r.summary=p[2];return 1 end;return 0
  end
  if q:find("status='cancelled'",1,true) then
   local r=rows[p[3]];if r and r.status=='pending' then r.status='cancelled';return 1 end;return 0
  end
  error(q)
 end}
}
dofile('resources/ub_police/config.lua');dofile('resources/ub_police/server/main.lua')
local function c(n,s,d)return callbacks['ub_police:server:'..n](s,d)end
local function run(i)local ok,e=coroutine.resume(threads[i]);assert(ok,e)end
local function advance(ms)now=now+ms end
local function begin(src,action,target)return c('beginCheck',src,{target=target or 2,action=action,reason='RP kontrola'})end
local function event(n,s)for _,e in ipairs(out)do if e.n==n and e.s==s then return true end end;return false end
run(2);run(1)
assert(hooks.openInventory({inventoryType='player',inventoryId=2,source=1})==false)
assert(hooks.openInventory({inventoryType='otherplayer',inventoryId=2,source=1})==false)
assert(hooks.swapItems({source=1,fromType='otherplayer',fromInventory=2,toType='player',toInventory=1,action='move'})==false)
assert(hooks.swapItems({source=1,fromType='stash',fromInventory='storage',toType='otherplayer',toInventory=2,action='give'})==false)
assert(hooks.openInventory({inventoryType='player',inventoryId=1,source=1})~=false)
assert(hooks.swapItems({source=1,fromType='player',fromInventory=2,toType='player',toInventory=1,action='move'})==false)
assert(hooks.swapItems({source=1,fromType='player',fromInventory=1,toType='player',toInventory=2,action='give'})~=false)
function UBPoliceCustodyRestrained(src)return src==2 end
assert(hooks.openInventory({inventoryType='stash',inventoryId='a',source=2})==false)
assert(hooks.swapItems({source=1,fromType='player',fromInventory=1,toType='player',toInventory=2,action='give'})==false)
assert(hooks.swapItems({source=2,fromType='player',fromInventory=2,toType='stash',toInventory='a',action='move'})==false)
UBPoliceCustodyRestrained=nil

assert(not begin(4,'identify').ok and not begin(6,'search').ok and not begin(3,'documents').ok)
assert(not c('beginCheck',1,{target=2,action='search',reason='x'}).ok)
buckets[2]=1;assert(not begin(1,'identify').ok);buckets[2]=0;advance(2000)
assert(not begin(1,'identify',1).ok)
positions[2].x=15;assert(not begin(1,'identify').ok);positions[2].x=1;advance(2000)
local r=begin(1,'identify');assert(r.ok and r.duration==3000 and event('ox_lib:notify',2))
assert(not begin(5,'search').ok) -- concurrent target check
assert(not c('finishCheck',2,r.token).ok and not c('finishCheck',1,'forged').ok and not c('finishCheck',1,r.token).ok)
advance(3000);local result=c('finishCheck',1,r.token);assert(result.ok and not result.data.identityVerified and not result.data.name and rows[1].status=='completed')
assert(not c('finishCheck',1,r.token).ok)
advance(8000);cars[2]=50;speeds[50]=3;assert(not begin(1,'documents').ok);advance(2000);speeds[50]=0
r=begin(1,'documents');assert(r.ok);advance(5000);assert(c('finishCheck',1,r.token).ok)
advance(8000);assert(not begin(1,'search').ok);cars[2]=0;advance(2000)
r=begin(1,'search');assert(r.ok);advance(2000);positions[2].x=6;run(1)
assert(event('ub_police:client:cancelled',1) and not c('finishCheck',1,r.token).ok);positions[2].x=1;run(2);assert(rows[3].status=='cancelled')
advance(8000);r=begin(1,'search');assert(r.ok);advance(8000)
result=c('finishCheck',1,r.token);assert(result.ok and result.data.cash==500 and result.data.flagged==3 and #result.data.items==3 and #result.data.rever==1)
assert(not result.data.bank and not result.data.items[1].metadata and result.data.weapons==2 and rows[4].status=='completed')
advance(8000);r=begin(1,'search');assert(r.ok);blocked.search=true;advance(8000);assert(not c('finishCheck',1,r.token).ok);blocked.search=nil;run(2);assert(rows[5].status=='cancelled')
advance(8000);r=begin(1,'documents');assert(r.ok);advance(5000);readHook=function()people[2]='OTHER_CHAR'end
assert(not c('finishCheck',1,r.token).ok);readHook=nil;people[2]='SUBJECT';run(2);assert(rows[6].status=='cancelled')
advance(8000);r=begin(1,'identify');assert(r.ok);advance(3000);writes=false
assert(not c('finishCheck',1,r.token).ok);writes=true;run(2);assert(rows[7].status=='cancelled')
advance(8000);r=begin(1,'search');assert(r.ok);source=2;events.playerDropped();run(2);assert(rows[8].status=='cancelled')
assert(c('history',1).ok and not c('history',4).ok)
print('G6.1 police server mock: identity/duty/rank authority, distance/bucket/vehicle, RP reason, concurrent target, token/timer/replay, readonly inventory/rever/cash, provider hooks, role/character/SQL loss and history')
-- K5: failed registerHook ID must never cause duplicate hook accumulation.
events.onResourceStop('ox_inventory')
local registrations,cleanups=0,0
local realRegister=exports.ox_inventory.registerHook
local failing=true;local cleanupFails=false
exports.ox_inventory.registerHook=function(...)
 registrations=registrations+1
 if failing then return nil end
 return realRegister(...)
end
exports.ox_inventory.removeHooks=function()
 cleanups=cleanups+1
 if cleanupFails then error('provider cleanup unavailable')end
end
run(2);assert(registrations==1 and cleanups==1)
for i=1,20 do advance(1500);run(2)end
assert(registrations==1 and cleanups==1)
advance(30000);failing=false;run(2);assert(registrations==3 and cleanups==1)
events.onResourceStop('ox_inventory');failing=true;cleanupFails=true
run(2);assert(registrations==4 and cleanups==2)
advance(120000);run(2);assert(registrations==4 and cleanups==2)
events.onResourceStop('ox_inventory');cleanupFails=false;failing=false
run(2);assert(registrations==6)
print('K5 police hooks: nil ID, scoped cleanup, 60s cooldown and restart-only recovery if cleanup fails')
