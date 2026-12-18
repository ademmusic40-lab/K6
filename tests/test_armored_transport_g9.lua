-- Exercise actual G9 server callbacks with mocked OneSync, provider, DB and time. SQL itself is a separate live fixture.
local callbacks,threads,events={},{},{}
local clock,serial,alerts,paid,loot=100000,0,0,0,0
local cargo='gold';local denyRob=false;local failRead=false;local dispatch=true;local license=true;local feature=true
local players={[1]={citizenid='D',metadata={}},[2]={citizenid='R',metadata={}},[3]={citizenid='P',metadata={}},[4]={citizenid='H',metadata={}},[5]={citizenid='C2',metadata={}},[6]={citizenid='C3',metadata={}},[7]={citizenid='C4',metadata={}}}
local orgs={R={id=7,kind='gang',enabled=1},P={id=8,kind='police',enabled=1},H={id=9,kind='mafia',enabled=1}}
local seated=true;local passengers={};local coords={[1]={x=0,y=0,z=0},[2]={x=0,y=0,z=0},[3]={x=0,y=0,z=0},[4]={x=400,y=0,z=0},[10]={x=0,y=0,z=0},[5]={x=0,y=0,z=0},[6]={x=0,y=0,z=0},[7]={x=0,y=0,z=0}}
local speed=0
local r={id=1,label='Fixture route',x=400,y=0,z=0,cash_chance=35,min_value=3000,max_value=6000,cooldown=300,enabled=1,revision=1}
local receipts={}
local function copy(t)local a={};for k,v in pairs(t)do a[k]=v end;return a end
function GetConvarInt()return feature and 1 or 0 end
function GetResourceState()return 'started'end
function GetGameTimer()return clock end
function GetPlayerPed(s)return s end
function GetPlayerRoutingBucket()return 0 end
function GetEntityRoutingBucket()return 0 end
function GetEntityHealth()return 100 end
function GetVehiclePedIsIn(p)return ((p==1 and seated) or passengers[p]) and 10 or 0 end
function GetPlayers()return {'1','2','3','4','5','6','7'}end
function GetPedInVehicleSeat(v)return v==10 and seated and 1 or 0 end
function GetEntitySpeed()return speed end
function GetEntityCoords(p)return coords[p]end
function DoesEntityExist(v)return v==10 end
function NetworkGetNetworkIdFromEntity(v)return v+100 end
function IsPlayerAceAllowed(s,k)return s==4 and k=='ub.org.head'end
function IsCurrentJobSession(s,j)return (s==1 or s==5 or s==6 or s==7) and j=='bankar_transport'end
function IsServerPolice(s)return s==3 end
function IsPlayersJobVehicle(s,v)return s==1 and v==10 end
function CheckJobLicense()return license end
function TriggerClientEvent()end
function AddEventHandler(n,f)events[n]=f end
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()coroutine.yield()end
exports={
 qbx_core={GetPlayer=function(_,s)return players[s] and {PlayerData=players[s]}end},
 ub_core={CanTakeIllegalJob=function(_,s)return s~=3 end,GetOrganizationByCid=function(_,id)return orgs[id],true end,GetPlayerLevelByCid=function()return 10 end,IsOrganizationOnDuty=function()return true end},
 ub_police={IsPoliceJailed=function()return false end,IsPoliceDetainee=function()return false end,CreateCrimeDispatch=function(_,s,k,ref)assert(k=='armored_robbery' and #ref==36);if dispatch then alerts=alerts+1;return true end;return false end}
}
JobsConfig={List={bankar_transport={base={x=0,y=0,z=0}}}}
lib={callback={register=function(n,f)callbacks[n]=f end}}
MySQL={
 scalar={await=function(q,p)if q:find('information_schema')then return 3 elseif q:find('UUID')then serial=serial+1;return ('00000000-0000-0000-0000-%012d'):format(serial) else return 0 end end},
 single={await=function(q,p)assert(q:find('ub_armored_shipments',1,true));if failRead then error('unavailable')end;return receipts[p[1]]end},
 query={await=function(q,p)
  if q:find('SELECT r.*',1,true)then return r.enabled==1 and {copy(r)} or {} end
  if q:find('SELECT * FROM ub_armored_routes',1,true)then return {copy(r)}end
  if q:find('SELECT citizenid,qualified,pay_amount',1,true)then return receipts[p[1]].members end
  local key=p[1]
  if q:find('CALL ub_armored_start',1,true) then assert(#p==6 and p[2]=='D' and p[3]==r.id and p[4]==r.revision and not receipts[key])
   local members={{citizenid='D',qualified=0,pay_amount=0}}
   for i=5,6 do if p[i]~='' then members[#members+1]={citizenid=p[i],qualified=0,pay_amount=0}end end
   receipts[key]={status='in_transit',cargo=cargo,value_amount=4500,driver_cid='D',driver_pay=0,crew_size=#members,pay_rate=({525,438,350})[#members],members=members}
  elseif q:find('CALL ub_armored_deliver',1,true)then assert(#p==4 and p[2]=='D' and receipts[key].status=='in_transit')
   local rr=receipts[key];rr.status='delivered';rr.driver_pay=rr.pay_rate
   for _,m in ipairs(rr.members)do if m.citizenid=='D' or m.citizenid==p[3] or m.citizenid==p[4] then m.qualified=1;m.pay_amount=rr.pay_rate;paid=paid+rr.pay_rate end end
  elseif q:find('CALL ub_armored_rob',1,true)then assert(#p==3 and p[2]==7 and p[3]=='R' and receipts[key].status=='in_transit' and receipts[key].cargo=='cash');if denyRob then error('funds')end;receipts[key].status='robbed';receipts[key].robber_org=7;receipts[key].robber_cid='R';loot=loot+4500
  else error(q)end
  return {}
 end},
 update={await=function(q,p)
  if q:find("SET s.status='cancelled'",1,true)then
   if p and receipts[p[1]] and receipts[p[1]].status=='in_transit' then receipts[p[1]].status='cancelled' end;return 1
  end
  if q:find('SET enabled=',1,true) then assert(p[2]==r.id and p[3]==r.revision and p[4]==r.id);r.enabled=p[1];r.revision=r.revision+1;return 1 end
  if q:find('SET label=',1,true) then assert(r.enabled==0 and p[6]==r.id and p[7]==r.revision and p[8]==r.id);r.label=p[1];r.cash_chance=p[2];r.min_value=p[3];r.max_value=p[4];r.cooldown=p[5];r.revision=r.revision+1;return 1 end
  error(q)
 end},
 insert={await=function(q,p)assert(#p==8 and p[5]==35 and p[6]==3000 and p[7]==6000);return 2 end}
}
dofile('resources/ub_jobs/shared/armored_config.lua');dofile('resources/ub_jobs/server/armored.lua')
local function call(k,s,d)clock=clock+650;return callbacks['ub_jobs:server:'..k](s,d)end
local function tick(n)for i=1,n do clock=clock+750;local ok,e=coroutine.resume(threads[1]);assert(ok,e)end end
assert(coroutine.resume(threads[1]))
local function move(x)local p={x=x,y=0,z=0};coords[1]=p;coords[10]=p;coords[2]=p;for id in pairs(passengers)do coords[id]=p end end
local function load(kind)
 cargo=kind;move(0);speed=0
 local s=call('armoredLoadStart',1);assert(s.ok and s.duration==15000)
 assert(not call('armoredLoadFinish',1).ok) -- cannot skip the timed load
 tick(20);local t=call('armoredLoadFinish',1);assert(t.ok and t.task.cargo==kind)
 assert(HasActiveArmored(1));return t.task.key
end
local function drive()
 speed=5
 for x=20,400,20 do move(x);tick(1)end
 speed=0
end
local function deliver()
 assert(call('armoredUnloadStart',1).ok);assert(not call('armoredUnloadFinish',1).ok)
 tick(20);assert(call('armoredUnloadFinish',1).ok);assert(not HasActiveArmored(1));assert(not call('armoredUnloadFinish',1).ok)
end
-- Head-only configuration; no invalid cash percentage or ordering.
local params={action='new',label='New route',cashChance=35,minValue=3000,maxValue=6000,cooldown=300}
assert(not call('armoredMapWrite',2,params).ok);assert(call('armoredMapWrite',4,params).ok)
params.cashChance=101;assert(not call('armoredMapWrite',4,params).ok);params.cashChance=35
assert(call('armoredMapWrite',4,{action='enabled',id=1,revision=1,enabled=0}).ok)
params.action='settings';params.id=1;params.revision=2
assert(call('armoredMapWrite',4,params).ok);assert(call('armoredMapWrite',4,{action='enabled',id=1,revision=3,enabled=1}).ok)
license=false;assert(not call('armoredLoadStart',1).ok);license=true
assert(not call('armoredLoadStart',2).ok)
local k=load('gold');drive();assert(not call('armoredRobStart',2).ok and alerts==0);deliver()
assert(receipts[k].status=='delivered' and paid==525 and loot==0)
k=load('jewelry');drive();assert(not call('armoredRobStart',2).ok);deliver();assert(paid==1050)
k=load('cash');drive();assert(not call('armoredRobStart',3).ok)
orgs.D=orgs.R;assert(not call('armoredRobStart',2).ok);orgs.D=nil
dispatch=false;assert(not call('armoredRobStart',2).ok);dispatch=true
assert(call('armoredRobStart',2).ok and alerts==1)
assert(not call('armoredCancel',1).ok);tick(1);assert(not call('armoredUnloadStart',1).ok);assert(not call('armoredRobFinish',2).ok)
tick(27);assert(call('armoredRobFinish',2).ok and loot==4500)
assert(receipts[k].status=='robbed' and receipts[k].driver_pay==0 and paid==1050 and not HasActiveArmored(1))
assert(not call('armoredRobFinish',2).ok)
-- A rejected settlement does not destroy an otherwise valid delivery.
k=load('cash');drive();denyRob=true
assert(call('armoredRobStart',2).ok);tick(27);assert(not call('armoredRobFinish',2).ok and receipts[k].status=='in_transit')
denyRob=false;deliver();assert(paid==1575 and loot==4500)
-- Moving away interrupts the robbery; remaining shipment can be delivered.
k=load('cash');drive();assert(call('armoredRobStart',2).ok);coords[2]={x=500,y=0,z=0};tick(1)
assert(not call('armoredRobFinish',2).ok);deliver();assert(paid==2100)
-- Interrupted loading never creates SQL shipment; a dropped character cancels an open shipment.
move(0);assert(call('armoredLoadStart',1).ok);move(60);tick(1);assert(not HasActiveArmored(1))
k=load('cash');source=1;events.playerDropped();assert(receipts[k].status=='cancelled' and not HasActiveArmored(1))
-- Uncertain read after committed payout is reconciled without replay.
k=load('gold');drive();assert(call('armoredUnloadStart',1).ok);tick(20);failRead=true
assert(not call('armoredUnloadFinish',1).ok and HasActiveArmored(1) and paid==2625 and receipts[k].status=='delivered')
failRead=false;tick(1);assert(not HasActiveArmored(1) and paid==2625)
-- Two and three employees opt in as real passengers; rate is fixed at loading.
local function joinCrew(ids)
 move(0)
 for _,id in ipairs(ids)do passengers[id]=true;coords[id]=coords[10];assert(call('armoredJoin',id).ok)end
 local v=call('armoredView',1);assert(v.crewSize==1+#ids)
end
joinCrew({5});k=load('gold');assert(receipts[k].crew_size==2 and receipts[k].pay_rate==438);drive();deliver()
assert(receipts[k].driver_pay==438 and receipts[k].members[2].pay_amount==438 and paid==3501)
passengers={}
joinCrew({5,6});passengers[7]=true;coords[7]=coords[10];assert(not call('armoredJoin',7).ok)
k=load('cash');assert(receipts[k].crew_size==3 and receipts[k].pay_rate==350)
drive();orgs.C2=orgs.R;assert(not call('armoredRobStart',2).ok);orgs.C2=nil
deliver();assert(receipts[k].members[2].pay_amount==350 and receipts[k].members[3].pay_amount==350 and paid==4551)
passengers={}
joinCrew({5});k=load('gold');drive();assert(call('armoredLeave',5).ok)
passengers[5]=nil;coords[5]={x=1000,y=0,z=0};tick(1);deliver()
assert(receipts[k].members[2].pay_amount==0 and receipts[k].driver_pay==438 and paid==4989)
-- Team robbery: no member is paid, driver loses route only after a confirmed robbery.
passengers={}
joinCrew({5,6});k=load('cash');drive();assert(call('armoredRobStart',2).ok);tick(27);assert(call('armoredRobFinish',2).ok)
assert(receipts[k].status=='robbed' and receipts[k].members[1].pay_amount==0 and receipts[k].members[2].pay_amount==0 and receipts[k].members[3].pay_amount==0 and paid==4989 and loot==9000)
assert(not HasActiveArmored(5) and not HasActiveArmored(6))
print('G9 actual callbacks: 1/2/3 person fixed tariffs, crew admission/limit/leave, own org denial; admin ACL, licence/vehicle, timed load/delivery, gold/jewelry protected, cash robbery, same org denied, dispatch, no double pay, failed robbery recovery, movement/drop, uncertain receipt')
