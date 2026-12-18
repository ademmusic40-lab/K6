-- Mock runtime/SQL/OneSync/inventory; exercises orchestration, not native behavior or SQL execution.
local cb,threads,ev={}, {}, {}
local time=360000;local clock=100000;os.time=function()return time end
function GetGameTimer()return clock end
function GetEntitySpeed()return 0 end
local people={[1]='OWNER',[2]='MEMBER',[3]='OTHER',[4]='LOW',[5]='MEMBER2'}
local membership={MEMBER={id=1,rank_no=5,permissions=12},LOW={id=1,rank_no=1,permissions=0},MEMBER2={id=1,rank_no=5,permissions=12},OTHER={id=2,rank_no=10,permissions=31}}
local orgs={[1]={id=1,label='Gang',kind='gang',enabled=1,revision=1,illegal_balance=100},[2]={id=2,label='Rival',kind='mafia',enabled=1,revision=1,illegal_balance=2000},[3]={id=3,label='MUP',kind='police',enabled=1,revision=1,illegal_balance=0}}
local parking={id=1,org_id=1,model='bison',slot_no=1,min_rank=2,x=10,y=20,z=30,w=90,enabled=1,kind='gang'}
local rival={id=2,org_id=2,model='bison',slot_no=1,min_rank=2,x=200,y=20,z=30,w=90,enabled=1,kind='mafia'}
local police={id=3,org_id=3,model='bison',slot_no=1,min_rank=2,x=300,y=20,z=30,w=90,enabled=1,kind='police'}
local points={{org_id=1,kind='equipment',x=10,y=20,z=30,w=90},{org_id=1,kind='uniform',x=10,y=20,z=30,w=90}}
local uniform={id=1,org_id=1,label='Uniforma',min_rank=2,model='male',appearance='mock'}
local template={org_id=1,item_name='radio',min_rank=2,quantity=1}
local loans,items,entities,peds,coords,seats={}, {}, {}, {}, {}, {}
for i in pairs(people) do peds[i]=i+100;coords[i+100]={x=10,y=20,z=30};items[i]={} end
local vehSerial,spawned,deleted,giveKeys,removedKeys,eject=200,0,0,0,0,0
local currentCar,enabled,validLicense,validDoc,dbRead={},true,true,true,true
local addFails,removeFails,swapHook,denyParking=false,false,nil,false
local function copy(t)if not t then return end;local a={};for k,v in pairs(t) do a[k]=v end;return a end
function UBOrganizationForCid(c)
 if not dbRead then return nil,false end
 local m=membership[c];if not m then return nil,true end
 local o=copy(orgs[m.id]);o.rank_no=m.rank_no;o.permissions=m.permissions;return o,true
end
function UBOrganizationAuthorityRole(s,o,c)if o and c==people[s] and o.authority_cid==c then return 3 end end
function GetPlayers()local r={};for i in pairs(people) do r[#r+1]=tostring(i)end;return r end
function GetPlayerPed(s)return peds[s] or 0 end
function GetPlayerRoutingBucket()return 0 end
function GetEntityHealth()return 100 end
function GetVehiclePedIsIn(p)return currentCar[p] or 0 end
function GetEntityCoords(e)return coords[e] end
function GetEntityHeading()return 90 end
function GetEntityModel(e)return entities[e] and entities[e].model or 'mp_m_freemode_01' end
function GetEntityRoutingBucket()return 0 end
function GetPedInVehicleSeat(v,seat)return seats[v] and seats[v][seat] or 0 end
function GetAllVehicles()local t={};for v in pairs(entities)do t[#t+1]=v end;return t end
function DoesEntityExist(v)return entities[v]~=nil end
function CreateVehicleServerSetter(model,kind,x,y,z,w)
 assert(model=='bison' and kind=='automobile')
 vehSerial=vehSerial+1;entities[vehSerial]={model=model};coords[vehSerial]={x=x,y=y,z=z};spawned=spawned+1;return vehSerial
end
function SetEntityRoutingBucket()end
function SetEntityOrphanMode()end
function SetVehicleNumberPlateText(v,p)entities[v].plate=p end
function GetVehicleNumberPlateText(v)return entities[v].plate end
function Entity(v)return {state={set=function()end}}end
function SetVehicleDoorsLocked(v,s)entities[v].lock=s end
function DeleteEntity(v)entities[v]=nil;deleted=deleted+1 end
function TaskLeaveVehicle()eject=eject+1 end
function NetworkGetNetworkIdFromEntity(v)return v end
function GetConvarInt()return enabled and 1 or 0 end
function joaat(s)return s end
function GetCurrentResourceName()return 'ub_core' end
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()coroutine.yield()end
function AddEventHandler(n,f)ev[n]=f end
function TriggerClientEvent()end
lib={callback={register=function(n,f)cb[n]=f end}}
dofile('resources/ub_core/shared/organizations.lua')
dofile('resources/ub_core/shared/organization_assets.lua');dofile('resources/ub_core/shared/illegal_specializations.lua')
local appearance={components={},props={}}
for _,s in ipairs(UBOrgAssets.components)do appearance.components[#appearance.components+1]={slot=s,drawable=0,texture=0}end
for _,s in ipairs(UBOrgAssets.props)do appearance.props[#appearance.props+1]={slot=s,drawable=-1,texture=0}end
json={decode=function()return appearance end,encode=function()return '{}'end}
exports={
 ub_core={CanRunOrgSpecialMission=function(_,src,kind,target)
  return src==2 and target==2 and kind=='ransom' and {org=1} or nil end},
 ub_police={CreateCrimeDispatch=function(_,src,code,key)assert(src==2 and code=='vehicle_theft' and key:find('ransom:'));return true end},
 qbx_core={GetPlayer=function(_,s)return people[s] and {PlayerData={citizenid=people[s]}}end},
 ub_autoskola={HasLicense=function(_,cid,cat)return validLicense and cat=='B'end},
 ub_documents={HasPhysicalDocument=function()return validDoc end},
 qbx_vehiclekeys={GiveKeys=function()giveKeys=giveKeys+1;return true end,RemoveKeys=function()removedKeys=removedKeys+1;return true end},
 ox_inventory={
  Items=function(_,i)return i=='radio' or i=='binoculars'end,
  CanCarryItem=function()return true end,
  Search=function(_,s,how,i)local a={};for _,v in pairs(items[s])do if v.name==i then a[#a+1]=v end end;return a end,
  AddItem=function(_,s,i,n,m)if addFails then return false end;items[s][1]={slot=1,name=i,count=n,metadata=m};return true end,
  RemoveItem=function(_,s,i,n,m,slot)if removeFails then return false end;local v=items[s][slot];assert(v and v.name==i and v.metadata==m);items[s][slot]=nil;return true end,
  registerHook=function(_,what,f)assert(what=='swapItems');swapHook=f;return 1 end
 }}
setmetatable(exports,{__call=function()end})
local function pending(c,i,id)
 for _,r in pairs(loans)do if r.citizenid==c and r.item_name==i and r.org_id==id and r.status~='returned' then return r end end
end
local function activeCount()
 local n=0;for _,r in pairs(loans)do if r.status~='returned' then n=n+1 end end;return n
end

local journal,serial=nil,0
MySQL={
 scalar={await=function(q)if q:find('information_schema')then return 1 elseif q:find('UUID')then serial=serial+1;return 'ransom-'..serial end end},
 single={await=function(q,p)
  if q:find('FROM ub_organizations WHERE id=',1,true)then return copy(orgs[p[1]])end
  if q:find('FROM ub_org_ransoms',1,true)then return journal end
  if q:find('SELECT s.*,v.min_rank',1,true)then return copy(({parking,rival,police})[p[1]])end
  error(q)
 end},
 query={await=function(q,p)
  if q:find('FROM ub_org_vehicle_slots s JOIN',1,true)then return {copy(parking),copy(rival),copy(police)}end
  if q:find('CALL ub_org_ransom_prepare',1,true)then assert(p[2]=='MEMBER' and p[3]==1 and p[4]==2 and p[5]==2);journal={id=serial,status='reserved',active_slot=1,amount=p[6]};return {}end
  if q:find('CALL ub_org_ransom_answer',1,true)then assert(journal.status=='offered' and p[2]=='OTHER' and p[1]==journal.id);if p[3]==1 then orgs[1].illegal_balance=orgs[1].illegal_balance+journal.amount;orgs[2].illegal_balance=orgs[2].illegal_balance-journal.amount end;journal.status=p[3]==1 and 'paid' or 'declined';journal.active_slot=nil;return {}end
  error(q)
 end},
 update={await=function(q,p)
  if q:find("SET status='driving'",1,true)then assert(journal.status=='reserved');journal.status='driving'
  elseif q:find("SET status='offered'",1,true)then assert(journal.status=='driving');journal.status='offered'
  elseif q:find('SET status=?',1,true)then journal.status=p[1];journal.active_slot=nil
  elseif q:find("SET status='cancelled'",1,true)then return 0
  else error(q)end;return 1
 end},
 insert={await=function()return 1 end}
}
dofile('resources/ub_core/server/organization_assets.lua')
local function c(n,s,d)return cb['ub_core:server:'..n](s,d)end
local function run(i)local yes,e=coroutine.resume(threads[i]);assert(yes,e)end
run(1);run(1);assert(spawned==3);run(5)
local function get(id)for v,e in pairs(entities)do if e.plate==('UO%06d'):format(id)then return v end end end
local function tick(n)for i=1,n do clock=clock+750;run(5)end end
coords[peds[2]]={x=300,y=20,z=30};assert(not c('ransomStart',2).ok) -- legal protected
coords[peds[2]]={x=200,y=20,z=30};local v=get(2)
assert(not c('ransomStart',3).ok) -- no specialization
local r=c('ransomStart',2);assert(r.ok,r.message)
assert(not c('orgVehicleClaim',3,2).ok and not c('ransomTake',2).ok)
tick(27);r=c('ransomTake',2);assert(r.ok,r.message);assert(entities[v].lock==1)
seats[v]={[-1]=peds[2]};currentCar[peds[2]]=v
run(2);run(2);assert(eject==0)
assert(not c('ransomOffer',2).ok)
for i=1,19 do coords[v]={x=200-i*10,y=20,z=30};coords[peds[2]]=coords[v];tick(1)end
assert(c('ransomOffer',2).ok)
assert(not c('ransomSecure',2).ok)
seats[v]=nil;currentCar[peds[2]]=nil
assert(c('ransomSecure',2).ok)
assert(#c('ransomList',3).offers==1 and #c('ransomList',2).offers==0)
assert(not c('ransomAnswer',2,{id=journal.id,pay=true}).ok)
local id,price=journal.id,journal.amount
assert(c('ransomAnswer',3,{id=id,pay=true}).ok and journal.status=='paid' and not entities[v])
assert(orgs[1].illegal_balance==100+price and orgs[2].illegal_balance==2000-price)
assert(not c('ransomAnswer',3,{id=id,pay=true}).ok)
run(1);assert(get(2) and get(2)~=v)
-- Fresh attempts in mock journal (real SQL enforces one hour target cooldown).
coords[peds[2]]={x=200,y=20,z=30}
v=get(2);assert(c('ransomStart',2).ok)
coords[peds[2]]={x=210,y=20,z=30};tick(1);assert(journal.status=='cancelled' and not entities[v]);run(1)
coords[peds[2]]={x=200,y=20,z=30};v=get(2);assert(c('ransomStart',2).ok);tick(27);assert(c('ransomTake',2).ok)
seats[v]={[-1]=peds[2]};currentCar[peds[2]]=v
for i=1,19 do coords[v]={x=200-i*10,y=20,z=30};coords[peds[2]]=coords[v];tick(1)end
assert(c('ransomOffer',2).ok);seats[v]=nil;currentCar[peds[2]]=nil;assert(c('ransomSecure',2).ok)
assert(c('ransomAnswer',3,{id=journal.id,pay=false}).ok and journal.status=='declined')
assert(orgs[1].illegal_balance==100+price and orgs[2].illegal_balance==2000-price)
print('G8.1 actual fleet callbacks mock: legal protection, timed pickup, exclusive keys, tracked driving, secured empty vehicle, rival leader only, payment, respawn, movement cancellation and refusal')
