-- Mock runtime/SQL/OneSync/inventory; exercises orchestration, not native behavior or SQL execution.
local cb,threads,ev={}, {}, {}
local time=360000;os.time=function()return time end
local people={[1]='OWNER',[2]='MEMBER',[3]='OTHER',[4]='LOW',[5]='MEMBER2'}
local membership={MEMBER={id=1,rank_no=5,permissions=12},LOW={id=1,rank_no=1,permissions=0},MEMBER2={id=1,rank_no=5,permissions=12},OTHER={id=2,rank_no=10,permissions=31}}
local orgs={[1]={id=1,label='Legal',kind='legal',enabled=1,revision=1,authority_cid='OWNER'},[2]={id=2,label='MUP',kind='police',enabled=1,revision=1}}
local parking={id=1,org_id=1,model='bison',slot_no=1,min_rank=2,x=10,y=20,z=30,w=90,enabled=1,kind='legal'}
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
dofile('resources/ub_core/shared/organization_assets.lua')
local appearance={components={},props={}}
for _,s in ipairs(UBOrgAssets.components)do appearance.components[#appearance.components+1]={slot=s,drawable=0,texture=0}end
for _,s in ipairs(UBOrgAssets.props)do appearance.props[#appearance.props+1]={slot=s,drawable=-1,texture=0}end
json={decode=function()return appearance end,encode=function()return '{}'end}
exports={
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
  registerHook=function(_,what,f)assert(what=='swapItems');swapHook=f;return UB_TEST_STRING_HOOKS and 'ox:hook:swap' or 1 end
 }}
setmetatable(exports,{__call=function()end})
local function pending(c,i,id)
 for _,r in pairs(loans)do if r.citizenid==c and r.item_name==i and r.org_id==id and r.status~='returned' then return r end end
end
local function activeCount()
 local n=0;for _,r in pairs(loans)do if r.status~='returned' then n=n+1 end end;return n
end
MySQL={
 single={await=function(q,p)
  if q:find('FROM ub_organizations WHERE id=',1,true) then return copy(orgs[p[1]]) end
  if q:find('SELECT s.*,v.min_rank',1,true) then return not denyParking and p[1]==1 and copy(parking) end
  if q:find('FROM ub_org_asset_points WHERE org_id=? AND kind=?',1,true) then for _,r in ipairs(points)do if r.org_id==p[1] and r.kind==p[2] then return r end end end
  if q:find('FROM ub_org_equipment_config WHERE',1,true) then return p[1]==1 and p[2]=='radio' and template or nil end
  if q:find('FROM ub_org_uniforms WHERE id=? AND org_id=?',1,true) then return p[1]==1 and p[2]==1 and uniform or nil end
  if q:find("status='pending'",1,true) then return pending(p[2],p[3],p[1]) end
  if q:find('FROM ub_org_equipment_loans WHERE id=',1,true) then local r=loans[tonumber(p[1])];return r and (not p[2] or r.citizenid==p[2]) and r or nil end
  error(q)
 end},
 scalar={await=function()return nil end},
 insert={await=function()return 1 end},
 query={await=function(q,p)
  if q:find('FROM ub_org_vehicle_slots s JOIN',1,true) then return not denyParking and {copy(parking)} or {} end
  if q:find('CALL ub_org_vehicle_rank_set',1,true) then assert(p[2]==1 and p[4]=='bison');parking.rank_mask=p[6]==1 and nil or p[5];orgs[1].revision=orgs[1].revision+1;return {} end
  if q:find('CALL ub_org_asset_map',1,true) then assert(p[1]=='OWNER' and p[2]==1 and p[4]=='vehicle' and p[5]=='bison' and p[6]==1);orgs[1].revision=orgs[1].revision+1;return {} end
  if q:find('CALL ub_org_loan_begin',1,true) then
   if activeCount()>=1 or pending(p[2],p[3],p[1]) then error('stock') end
   local id=#loans+1;loans[id]={id=id,org_id=p[1],citizenid=p[2],item_name=p[3],status='pending'};return {}
  end
  if q:find('CALL ub_org_loan_step',1,true) then local r=assert(loans[p[1]]);assert(r.citizenid==p[2] and r.status==p[3]);r.status=p[4];return {} end
  if q:find('FROM ub_org_equipment_loans l JOIN',1,true) then local a={};for _,l in pairs(loans)do if l.citizenid==p[1] and l.status~='returned' then a[#a+1]=l end end;return a end
  if q:find('FROM ub_org_equipment_loans WHERE citizenid=? AND status=',1,true) then local a={};for _,r in pairs(loans)do if r.citizenid==p[1] and r.status=='issued' then a[#a+1]=r end end;return a end
  if q:find('SELECT e.item_name',1,true) then return {{item_name='radio',quantity=1,used=activeCount(),min_rank=2}} end
  if q:find('FROM ub_org_asset_points',1,true) then return points end
  if q:find('FROM ub_org_uniforms',1,true) then return {uniform} end
  if q:find('FROM ub_org_vehicle_slots WHERE',1,true) then return {parking} end
  if q:find('FROM ub_org_ranks',1,true) then return {{rank_no=1,label='Član',permissions=0},{rank_no=2,label='Čin 2',permissions=4},{rank_no=5,label='Čin 5',permissions=12},{rank_no=10,label='Lider',permissions=31}} end
  if q:find('FROM ub_org_vehicles_config',1,true) then return {parking} end
  if q:find('FROM ub_org_equipment_config',1,true) then return {template} end
  if q:find('FROM ub_org_equipment_loans',1,true) then return loans end
  error(q)
 end}}
dofile('resources/ub_core/server/organization_assets.lua')
local function c(n,s,a)return cb['ub_core:server:'..n](s,a)end
local function run(i)local good,e=coroutine.resume(threads[i]);assert(good,e)end
run(3);assert(swapHook) -- hook only, no uncontrolled inventory transfer
run(1);run(1);assert(spawned==1)
local v=vehSerial
assert(c('orgAssetAdminView',1,1).ok and not c('orgAssetAdminView',3,1).ok)
assert(c('orgAssetAdminAction',1,{id=1,revision=1,action='map',kind='vehicle',model='bison',slot=1}).ok)
assert(not c('orgAssetAdminAction',1,{id=1,revision=2,action='map',kind='vehicle',model='police2',slot=1}).ok)
assert(not c('orgVehicleClaim',1,1).ok and not c('orgVehicleClaim',3,1).ok and not c('orgVehicleClaim',4,1).ok)
validDoc=false;assert(not c('orgVehicleClaim',2,1).ok);validDoc=true
assert(c('orgVehicleClaim',2,1).ok and giveKeys==1)
assert(not c('orgVehicleClaim',5,1).ok)
time=time+3600;run(1);assert(spawned==1 and deleted==0) -- reserved, even empty
seats[v]={[-1]=peds[3]};currentCar[peds[3]]=v;run(2);run(2);assert(eject==1)
assert(not c('orgVehicleReturn',2,1).ok)
seats[v]=nil;currentCar[peds[3]]=nil
assert(c('orgVehicleReturn',2,1).ok and removedKeys==1)
time=time+3600;run(1);assert(deleted==1 and spawned==2)
assert(not c('orgEquipmentIssue',1,'radio').ok and not c('orgEquipmentIssue',4,'radio').ok and not c('orgEquipmentIssue',2,'water').ok)
assert(c('orgEquipmentIssue',2,'radio').ok and loans[1].status=='issued' and activeCount()==1)
assert(not c('orgEquipmentIssue',5,'radio').ok and not c('orgEquipmentReturn',5,1).ok)
local tagged=items[2][1]
assert(not swapHook({source=2,fromSlot=tagged,fromType='player',toType='drop',fromInventory=2,toInventory=50}))
assert(not swapHook({source=2,fromSlot=tagged,fromType='player',toType='player',fromInventory=2,toInventory=5}))
assert(swapHook({source=2,fromSlot=tagged,fromType='player',toType='player',fromInventory=2,toInventory=2}))
coords[peds[2]].x=100;assert(not c('orgEquipmentReturn',2,1).ok);coords[peds[2]].x=10
assert(c('orgEquipmentReturn',2,1).ok and loans[1].status=='returned' and not items[2][1])
assert(c('orgEquipmentIssue',5,'radio').ok and loans[2].status=='issued')
membership.MEMBER2=nil
run(4);run(4);assert(loans[2].status=='returned' and not items[5][1]) -- revoked membership reconciles
assert(not c('orgUniformWear',1,1).ok and not c('orgUniformWear',4,1).ok)
local u=c('orgUniformWear',2,1);assert(u.ok and u.token)
assert(not c('orgUniformRemove',1,u.token).ok and c('orgUniformRemove',2,u.token).ok)
addFails=true;assert(not c('orgEquipmentIssue',2,'radio').ok and loans[3].status=='review')
assert(not c('orgEquipmentIssue',2,'radio').ok)
assert(c('orgAssetsView',1).ok and #c('orgAssetsView',1).vehicles==0)
assert(c('orgAssetsView',2).ok and #c('orgAssetsView',2).loans==1)
print('G4 server mock: mapped fleet, scoped authority vs membership, license, rank, reservations/payday, unauthorized driver, stock, protected transfers, physical loan return, revocation, review, uniforms')

-- Leader scope is separate from ownership and ordinary membership.
people[5]='LEADER';membership.LEADER={id=1,rank_no=10,permissions=31}
local r=c('orgVehicleAccessView',5,1);assert(r.ok)
assert(not c('orgVehicleAccessView',2,1).ok)
local d={id=1,revision=r.org.revision,model='bison',mask=16,reset=false}
assert(not c('orgVehicleAccessSet',2,d).ok)
assert(not c('orgVehicleAccessSet',5,{id=1,revision=d.revision,model='bison',mask=4,reset=false}).ok) -- rank3 absent
assert(c('orgVehicleAccessSet',5,d).ok and parking.rank_mask==16)
assert(not c('orgVehicleAccessSet',5,d).ok) -- stale revision
assert(not c('orgVehicleAccessSet',3,{id=2,revision=1,model='police',mask=1023,reset=false}).ok)
print('G4.1 ACL server mock: active leader, nonleader, nonexistent rank, revision and MUP lock')
