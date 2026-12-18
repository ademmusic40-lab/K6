-- Exercise actual G7 callback logic against deterministic SQL fixtures, not live MariaDB.
local cb,events,threads,exported={},{},{},{}
local clock,now,serial=100000,1700000000,0
os.time=function()return now end
local people={
 [1]={citizenid='A',metadata={}},[2]={citizenid='B',metadata={}},[3]={citizenid='C',metadata={}},[4]={citizenid='D',metadata={}},[5]={citizenid='HEAD',metadata={}}
}
local orgs={
 A={id=1,kind='gang',label='Gang A',enabled=1,rank_no=4,permissions=16,hq_x=100,hq_y=100,hq_z=10,revision=1,balance=100,illegal_balance=9000},
 B={id=2,kind='mafia',label='Mafia B',enabled=1,rank_no=4,permissions=16,hq_x=100,hq_y=100,hq_z=10,revision=1,balance=100,illegal_balance=9000},
 C={id=3,kind='police',label='MUP',enabled=1,rank_no=10,permissions=31,revision=1},
 D={id=1,kind='gang',label='Gang A',enabled=1,rank_no=1,permissions=0,revision=1}
}
local pos={[1]={x=100,y=100,z=10},[2]={x=250,y=250,z=10},[3]={x=100,y=100,z=10},[4]={x=100,y=100,z=10},[5]={x=100,y=100,z=10}}
local duty={[1]=true,[2]=true,[3]=true,[4]=true}
local jail,car,bucket={},{},{}
local level={A=8,B=10,C=20,D=10}
local zones,history,washes={}, {},{}
local used=0
local notices={}
local flag=1
function GetConvarInt()return flag end
function GetGameTimer()return clock end
function GetPlayerPed(s)return people[s] and s or 0 end
function GetEntityHealth(s)return people[s] and 200 or 0 end
function GetPlayerRoutingBucket(s)return bucket[s] or 0 end
function GetVehiclePedIsIn(s)return car[s] or 0 end
function GetEntityCoords(s)return pos[s] end
function GetPlayers()local t={};for s in pairs(people)do t[#t+1]=tostring(s)end;return t end
function GetResourceState()return 'started'end
function IsPlayerAceAllowed(s,ace)return s==5 and ace=='ub.org.head'end
function CreateThread(f)threads[#threads+1]=f end
function Wait(ms)coroutine.yield(ms)end
function AddEventHandler(n,f)events[n]=f end
function TriggerClientEvent(n,s,d)notices[#notices+1]={s=s,d=d}end
local function copy(r)if not r then return nil end;local o={};for k,v in pairs(r)do o[k]=v end;return o end
function UBOrganizationForCid(a)return copy(orgs[a]),true end
exports=setmetatable({
 qbx_core={GetPlayer=function(_,s)return people[s] and {PlayerData=people[s]}end},
 ub_core={IsOrganizationOnDuty=function(_,s,o,f)return duty[s]==true and orgs[people[s].citizenid].id==o end,CanTakeIllegalJob=function(_,s)return orgs[people[s].citizenid].kind~='police'end},
 ub_police={IsPoliceJailed=function(_,s)return jail[s]==true end,IsPoliceDetainee=function()return false end}
},{__call=function(_,n,f)exported[n]=f end})
lib={callback={register=function(n,f)cb[n]=f end}}
local function has(q,v)return q:find(v,1,true)~=nil end
local function zoneRow(id)
 local z=copy(zones[id]);if z and z.owner_org then
  for _,r in pairs(orgs)do if r.id==z.owner_org then z.owner_label=r.label;z.owner_enabled=r.enabled;z.owner_kind=r.kind;break end end
 end;return z
end
local function event(z,action,actor)history[#history+1]={id=#history+1,zone_id=z.id,revision=z.revision,action=action,actor=actor,new_org=z.owner_org}end
MySQL={
 scalar={await=function(q,p)
  if has(q,'ub_crime_zone_mutex')then return 1
  elseif has(q,'SELECT level')then return level[p[1]]
  elseif has(q,'SUM(amount)')then return used
  elseif has(q,'SELECT UUID()')then serial=serial+1;return 'token-'..serial
  elseif has(q,'ub_crime_zone_history')then for _,h in ipairs(history)do if h.zone_id==p[1] and h.revision==p[2] and h.new_org==p[3] and h.actor==p[4] and h.action=='capture'then return h.id end end
  else error(q)end
 end},
 single={await=function(q,p)
  if has(q,'ub_crime_zones z')then return zoneRow(p[1])
  elseif has(q,'ub_crime_wash WHERE request_key')then return copy(washes[p[1]])
  else error(q)end
 end},
 query={await=function(q,p)
  if has(q,'CALL ub_crime_zone_admin')then
   assert(#p==11 and p[1]=='HEAD');local a,id,rev,act,label,x,y,z,rad,on,why=table.unpack(p)
   if act=='create'then
    id=#zones+1;zones[id]={id=id,revision=1,label=label,x=x,y=y,z=z,radius=rad,enabled=0,captured_at=0};event(zones[id],act,a)
   else
    local r=zones[id];assert(r.revision==rev)
    if act=='configure'then r.label=label;r.enabled=on
    elseif act=='neutralize'then r.owner_org=nil;r.captured_at=0
    elseif act=='map'then assert(r.enabled==0 and not r.owner_org);r.x=x;r.y=y;r.z=z;r.radius=rad end
    r.revision=r.revision+1;event(r,act,a)
   end;return {}
  elseif has(q,'CALL ub_crime_zone_capture')then
   local id,revision,org,actor,cooldown,rank=table.unpack(p);local z=zones[id]
   assert(z.revision==revision and z.enabled==1 and z.owner_org~=org and orgs[actor].id==org and orgs[actor].rank_no>=rank and z.captured_at+cooldown<=now)
   z.owner_org=org;z.captured_at=now;z.revision=z.revision+1;event(z,'capture',actor);return {}
  elseif has(q,'CALL ub_crime_wash_funds')then
   local token,org,revision,a,n,limit=table.unpack(p);local r=orgs[a]
   assert(not washes[token] and r.id==org and r.revision==revision and r.kind=='gang' and level[a]>=8 and (r.permissions&16)~=0 and used+n<=limit and r.illegal_balance>=n)
   local fee=math.ceil(n*.3);washes[token]={id=serial,amount=n,fee=fee,net=n-fee};r.balance=r.balance+n-fee;r.illegal_balance=r.illegal_balance-n;r.revision=r.revision+1;used=used+n;return {}
  elseif has(q,'ub_crime_zones z')then local rows={};for _,z in ipairs(zones)do if not has(q,'WHERE z.enabled=1') or z.enabled==1 then rows[#rows+1]=zoneRow(z.id)end end;return rows
  elseif has(q,'ub_org_members WHERE org_id')then local rows={};for a,o in pairs(orgs)do if o.id==p[1] then rows[#rows+1]={citizenid=a}end end;return rows
  elseif has(q,'ub_crime_wash WHERE org_id')then local rows={};for _,r in pairs(washes)do rows[#rows+1]=copy(r)end;return rows
  else error(q)end
 end}
}
dofile('resources/ub_core/shared/organizations.lua');dofile('resources/ub_core/shared/organization_crime.lua')
dofile('resources/ub_core/server/organization_crime.lua')
local function c(s,n,d)clock=clock+1000;now=now+1;return cb['ub_core:server:'..n](s,d)end
assert(not c(1,'crimeView').ok);threads[2]()
local loop=coroutine.create(threads[1]);assert(coroutine.resume(loop))
local function tick(n)
 for i=1,n do clock=clock+2500;now=now+3;local ok,e=coroutine.resume(loop);assert(ok,e)end
end
local function adm(action,d) d=d or {};d.action=action;d.reason='Testing admin action';if action~='create'then d.id=1;d.revision=zones[1].revision end;return c(5,'crimeAdminWrite',d)end
assert(not c(1,'crimeAdminView').ok and not c(3,'crimeView').ok)
assert(adm('create',{label='Test zona',radius=40}).ok and zones[1].enabled==0)
assert(adm('configure',{label='Test zona',enabled=1}).ok)
local function start(s)return c(s,'crimeStart',{id=1,revision=zones[1].revision})end
assert(not start(4).ok)
car[1]=1;assert(not start(1).ok);car[1]=0
jail[1]=true;assert(not start(1).ok);jail[1]=false
assert(start(1).ok)
assert(not adm('configure',{label='No',enabled=0}).ok)
pos[1]={x=900,y=900,z=10};tick(1);assert(not zones[1].owner_org)
pos[1]={x=100,y=100,z=10};now=now+60;local started=start(1);assert(started.ok and started.seconds==500);tick(199);assert(not zones[1].owner_org);tick(1)
assert(zones[1].owner_org==1 and zones[1].revision==3)
assert(exported.GetCriminalTerritoryAt(1).isOwn)
assert(not start(1).ok)
pos[1]={x=250,y=250,z=10};pos[4]={x=250,y=250,z=10};pos[2]={x=100,y=100,z=10}
assert(not start(2).ok) -- protection
now=now+601
duty[1]=false;duty[4]=false;assert(not start(2).ok)
duty[1]=true;assert(start(2).ok)
assert(notices[#notices].s==1)
pos[1]={x=100,y=100,z=10};tick(1);assert(zones[1].owner_org==1)
pos[1]={x=250,y=250,z=10};now=now+60;assert(start(2).ok);tick(200);assert(zones[1].owner_org==2)
assert(adm('neutralize').ok and not zones[1].owner_org)
assert(adm('configure',{label='Moved',enabled=0}).ok)
assert(adm('map',{radius=50}).ok)
-- Funds are classified organization balances only, not personal cash.
pos[1]={x=100,y=100,z=10}
assert(not c(2,'crimeWashView').ok)
level.A=7;assert(not c(1,'crimeWashView').ok);level.A=8
local w=c(1,'crimeWashView');assert(w.ok and w.illegal==9000 and w.fee==30)
local q=c(1,'crimeWashQuote',{revision=w.revision,amount=101});assert(q.ok and q.net==70 and q.fee==31)
pos[1]={x=300,y=300,z=10};assert(not c(1,'crimeWashConfirm',q.token).ok)
pos[1]={x=100,y=100,z=10};q=c(1,'crimeWashQuote',{revision=w.revision,amount=101});assert(q.ok)
assert(c(1,'crimeWashConfirm',q.token).ok and orgs.A.balance==170 and orgs.A.illegal_balance==8899)
assert(not c(1,'crimeWashConfirm',q.token).ok)
assert(not c(1,'crimeWashQuote',{revision=orgs.A.revision,amount=5000}).ok)
q=c(1,'crimeWashQuote',{revision=orgs.A.revision,amount=100});assert(q.ok)
orgs.A.revision=orgs.A.revision+1;assert(not c(1,'crimeWashConfirm',q.token).ok)
flag=0;assert(not c(1,'crimeView').ok and not exported.GetCriminalTerritoryAt(1))
print('G7 server mock: head territory map/activation, rank, vehicle, custody, movement, cooldown, offline protection, defender warning and cancellation, capture ownership, neutralization, scoped export, classified RP fee, level/HQ, limit, revision, replay and disable')
