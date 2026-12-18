-- Actual custody implementation with mocked FiveM, database and providers.
local callbacks,events,threads,out,records,evidence,commands={}, {}, {}, {}, {}, {}, {}
local clock=10000;os.time=function()return 10000+clock//1000 end
local ids={[1]='COP',[2]='TARGET',[3]='OTHER',[4]='PARTNER',[5]='OWNER',[6]='GANG'}
local pos,buckets,hp,cars,speed={}, {}, {}, {}, {}
for i in pairs(ids)do pos[i]={x=i==2 and 1 or 0,y=0,z=0};buckets[i]=0;hp[i]=100;cars[i]=0 end
pos[80]={x=1,y=0,z=0};speed[80]=0
local seats,blocked={},{};local cashCalls=0;local cashFail=false;local sqlFail=false;local changed=false;local providerReady=true;local checkBusy=false;local borrowed=true
local inventory={[1]={slot=1,name='weed_bag',count=4,metadata={serial='alpha'}},[2]={slot=2,name='WEAPON_PISTOL',count=1},[3]={slot=3,name='ub_document',count=1},[4]={slot=4,name='money',count=22},[5]={slot=5,name='sandwich',count=1}}
local invoker='ub_core';local ex={};local duty={[1]={id=1,kind='police',enabled=1,rank_no=2},[4]={id=1,kind='police',enabled=1,rank_no=3},[6]={id=2,kind='gang',enabled=1,rank_no=10}}
function GetInvokingResource()return invoker end
function GetGameTimer()return clock end
function GetPlayerPed(s)return ids[s] and s or 0 end
function GetEntityHealth(s)return hp[s] or 0 end
function GetEntityCoords(s)return pos[s] end
function GetPlayerRoutingBucket(s)return buckets[s]end
function GetEntityRoutingBucket()return 0 end
function GetEntitySpeed(v)return speed[v] or 0 end
function GetVehiclePedIsIn(p)return cars[p] or 0 end
function NetworkGetEntityFromNetworkId(n)return n==100 and 80 or 0 end
function DoesEntityExist(v)return v==80 end
function GetEntityType()return 2 end
function GetPedInVehicleSeat(v,seat)return seats[seat] or 0 end
function TaskWarpPedIntoVehicle(p,v,seat)assert(seat==1 or seat==2);cars[p]=v;seats[seat]=p end
function GetCurrentResourceName()return 'ub_police'end
function TriggerClientEvent(n,s,d)
 out[#out+1]={n=n,s=s,d=d}
 if n=='ub_police:client:exitCustodyVehicle' then cars[s]=0;for k,v in pairs(seats)do if v==s then seats[k]=nil end end end
end
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()if not select(2,coroutine.running()) then coroutine.yield() end end
function AddEventHandler(n,f)events[n]=f end
function RegisterCommand(n,f)commands[n]=f end
function IsPlayerAceAllowed(s,a)return s==5 and a=='ub.org.head' end
function UBPoliceCheckBusy()return checkBusy end
function UBPoliceInventoryReady()return providerReady end
local meta,seq={},0
json={encode=function(v)seq=seq+1;meta[tostring(seq)]=v;return tostring(seq)end,decode=function(s)return meta[s]end}
lib={callback={register=function(n,f)callbacks[n]=f end}}
exports=setmetatable({
 qbx_core={GetPlayer=function(_,s)return ids[s] and {PlayerData={citizenid=ids[s]}}end},
 ub_core={IsOrganizationOnDuty=function(_,s,org,k)return duty[s]~=nil and not blocked[k] and (not org or org==duty[s].id),duty[s]end,
 IsPoliceTransportVehicle=function(_,s,c,o,v)return borrowed and s==1 and c=='COP' and o==1 and v==80 end,
 SeizePoliceCash=function(_,s,c,id)
  assert(s==2 and ex.IsActiveArrest(id,s,c));cashCalls=cashCalls+1
  if cashFail then return false end;return {ok=true,amount=150,unknown=50}
 end},
 ox_inventory={GetInventoryItems=function(_,s)assert(s==2);return inventory end,
 GetSlot=function(_,s,k)assert(s==2);return inventory[k]end,
 RemoveItem=function(_,s,n,c,m,k,ignore,strict)
  assert(s==2 and strict==true and inventory[k].name==n and inventory[k].count==c and n=='weed_bag');inventory[k]=nil;return true
 end}
},{__call=function(_,n,f)ex[n]=f end})
MySQL={
 insert={await=function(q,p)
  if sqlFail then return nil end
  if q:find('INTO ub_police_custody',1,true) then local id=#records+1;records[id]={officer=p[2],subject=p[3],state='none',active=true};return id end
  if q:find('INTO ub_police_evidence',1,true) then
   local id=#evidence+1;evidence[id]={custody=p[1],key=p[2],status='pending',name=p[3],count=p[4]}
   if changed then inventory[p[6]].count=99 end;return id
  end;error(q)
 end},
 update={await=function(q,p)
  if q:find("WHERE status='pending'",1,true) or q:find("release_reason='restart'",1,true) or q:find("release_reason='expired_recovery'",1,true) then return 0 end
  if q:find('SET reviewed_at=',1,true) then local r=records[p[3]];if r and not r.active and r.state=='review' and not r.reviewed then r.reviewed=true;return 1 end;return 0
  elseif q:find("SET arrest_state='pending'",1,true) then local r=records[p[3]];if not r or not r.active or r.state~='none' then return 0 end;r.state='pending';return 1
  elseif q:find("SET arrest_state='completed'",1,true) then records[p[1]].state='completed';return 1
  elseif q:find("SET arrest_state='review'",1,true) then records[p[1]].state='review';return 1
  elseif q:find("SET active_slot=NULL",1,true) then records[p[3]].active=false;return 1
  elseif q:find("custody_id=? AND status='pending'",1,true) then for _,r in pairs(evidence)do if r.custody==p[2] and r.status=='pending' then r.status='review'end end;return 1
  elseif q:find("SET status=?",1,true) then evidence[p[3]].status=p[1];return 1 end;error(q)
 end},
 single={await=function(q,p)
  assert(q:find('SELECT id FROM ub_police_custody',1,true))
  for id,r in ipairs(records)do if r.subject==p[1] and id~=p[2] and not r.reviewed and (r.state=='pending' or r.state=='review') then return {id=id} end end
 end},
 query={await=function()return {{id=1,reason='RP razlog',arrest_state='completed',cash=150,items=4}}end}
}
dofile('resources/ub_police/config.lua');dofile('resources/ub_police/server/custody.lua')
local function run(i)local ok,e=coroutine.resume(threads[i]);assert(ok,e)end
local function act(src,action,target,extra)
 clock=clock+1000;local d=extra or {};d.action=action;d.target=target or 2;d.reason=d.reason or 'RP razlog privođenja';return callbacks['ub_police:server:custodyAction'](src,d)
end
run(1);run(2)
assert(not act(5,'cuff').ok and not act(6,'cuff').ok and not act(1,'cuff',1).ok)
assert(not act(1,'cuff',2,{reason='x'}).ok)
blocked.detain=true;assert(not act(1,'cuff').ok);blocked.detain=nil
pos[2].x=20;assert(not act(1,'cuff').ok);pos[2].x=1
buckets[2]=1;assert(not act(1,'cuff').ok);buckets[2]=0
checkBusy=true;assert(not act(1,'cuff').ok);checkBusy=false
sqlFail=true;assert(not act(1,'cuff').ok and not ex.IsPoliceDetainee(2));sqlFail=false
assert(act(1,'cuff').ok and ex.IsPoliceDetainee(2))
assert(not act(4,'release').ok and not act(4,'arrest').ok and not act(1,'cuff',3).ok)
assert(act(1,'escort').ok);assert(not act(1,'arrest').ok);assert(act(1,'escort').ok)
blocked.transport=true;assert(not act(1,'seat',2,{vehicle=100}).ok);blocked.transport=nil
borrowed=false;assert(not act(1,'seat',2,{vehicle=100}).ok);borrowed=true
speed[80]=2;assert(not act(1,'seat',2,{vehicle=100}).ok);speed[80]=0
seats[1]=31;seats[2]=32;assert(not act(1,'seat',2,{vehicle=100}).ok);seats[1]=nil;seats[2]=nil
assert(act(1,'seat',2,{vehicle=100}).ok and cars[2]==80)
assert(not act(1,'arrest').ok);assert(act(1,'unseat').ok and cars[2]==0)
blocked.arrest=true;assert(not act(1,'arrest').ok and cashCalls==0);blocked.arrest=nil
local r=act(1,'arrest');assert(r.ok and r.cash==150 and r.items==4 and r.unknown==50 and records[1].state=='completed' and evidence[1].status=='completed')
assert(not inventory[1] and inventory[2] and inventory[3] and inventory[4] and inventory[5])
assert(not act(1,'arrest').ok and cashCalls==1)
blocked.sentence=true;assert(not UBPoliceIntake(1,2,function()error('unauthorized intake')end).ok);blocked.sentence=nil
assert(not UBPoliceIntake(4,2,function()error('wrong officer')end).ok)
assert(not UBPoliceIntake(1,2,function(s,valid)assert(s.id==1 and valid());return {ok=false}end).ok and ex.IsPoliceDetainee(2))
assert(UBPoliceIntake(1,2,function(s,valid)assert(s.id==1 and valid());return {ok=true}end).ok and not ex.IsPoliceDetainee(2));run(1);assert(not records[1].active)
assert(act(1,'cuff').ok);cashFail=true;assert(not act(1,'arrest').ok and records[2].state=='review');assert(not act(1,'arrest').ok and cashCalls==2);cashFail=false
assert(act(1,'release').ok);run(1)
assert(act(1,'cuff').ok and not act(1,'arrest').ok and cashCalls==2);assert(act(1,'release').ok);run(1)
commands.ubpolicereview(5,{'2','test','reconciled'});assert(not records[2].reviewed)
commands.ubpolicereview(0,{'2','test','reconciled'});assert(records[2].reviewed)
inventory[1]={slot=1,name='weed_bag',count=2,metadata={}}
assert(act(1,'cuff').ok);changed=true;assert(not act(1,'arrest').ok and evidence[2].status=='rejected' and inventory[1].count==99 and records[4].state=='review');changed=false
blocked.detain=true;run(1);assert(not ex.IsPoliceDetainee(2));blocked.detain=nil;run(1)
assert(act(1,'cuff').ok);source=2;events.playerDropped();assert(not ex.IsPoliceDetainee(2));run(1)
assert(act(1,'cuff').ok);hp[2]=0;run(2);assert(not ex.IsPoliceDetainee(2));hp[2]=100;run(1)
assert(act(1,'cuff').ok);providerReady=false;run(1);assert(not ex.IsPoliceDetainee(2));providerReady=true;run(1)
assert(act(1,'cuff').ok);clock=clock+601000;run(2);assert(not ex.IsPoliceDetainee(2));run(1)
assert(act(1,'cuff').ok);commands.uboslobodi(4,{'2','test','razlog'});assert(ex.IsPoliceDetainee(2));commands.uboslobodi(5,{'2','test','razlog'});assert(not ex.IsPoliceDetainee(2));run(1)
assert(not ex.IsActiveArrest(1,2,'TARGET'))
print('G6.2 custody mock: role/duty, range/bucket, one detainee, escort, canonical stationary rear-seat vehicle, precise seizure, replay, review, release/recovery')
