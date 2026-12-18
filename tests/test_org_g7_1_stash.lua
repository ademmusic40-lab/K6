local cb,hooks,threads,events={},{},{},{}
local now,clock=1700000000,10000
os.time=function()return now end
local orgs={A={id=1,label='Gang',kind='gang',enabled=1,permissions=8,revision=1},B={id=2,label='Rival',kind='mafia',enabled=1,permissions=8,revision=1},C={id=3,label='MUP',kind='police',enabled=1,permissions=31,revision=1}}
local people={[1]={citizenid='A',metadata={}},[2]={citizenid='B',metadata={}},[3]={citizenid='C',metadata={}}}
local position={[1]={x=10,y=20,z=30},[2]={x=10,y=20,z=30},[3]={x=10,y=20,z=30}}
local reg,opened,removed={},{},{}
local jailed=false
function GetConvarInt()return 1 end
function GetResourceState()return 'started'end
function GetGameTimer()return clock end
function GetPlayerPed(s)return s end
function GetPlayerRoutingBucket()return 0 end
function GetEntityHealth()return 100 end
function GetVehiclePedIsIn()return 0 end
function GetEntityCoords(s)return position[s]end
function vector3(x,y,z)return {x=x,y=y,z=z}end
function GetCurrentResourceName()return 'ub_core'end
function CreateThread(f)threads[#threads+1]=f end
function AddEventHandler(n,f)events[n]=f end
function UBOrganizationForCid(a)return orgs[a],true end
exports={
 qbx_core={GetPlayer=function(_,s)return {PlayerData=people[s]}end},
 ub_core={IsOrganizationOnDuty=function()return true end,CanTakeIllegalJob=function(_,s)return s~=3 end},
 ub_police={IsPoliceJailed=function()return jailed end,IsPoliceDetainee=function()return false end},
 ox_inventory={
  registerHook=function(_,name,fn)hooks[name]=fn;return UB_TEST_STRING_HOOKS and ('ox:hook:'..name) or (name=='openInventory' and 1 or 2) end,
  RegisterStash=function(_,id,label,slots,weight,owner,groups,coords)assert(groups.ub_vault_direct_disabled==0 and owner==nil and slots==50 and coords.x==10);reg[id]=true end,
  forceOpenInventory=function(_,s,kind,id)assert(kind=='stash' and reg[id]);opened[s]=id;return id end,
  Items=function(_,name)if name=='WEAPON_PISTOL' then return {weapon=true} elseif name=='water' or name=='money' or name=='ub_document' or name=='radio' then return {}end end,
  RemoveInventory=function(_,id)removed[id]=true end,removeHooks=function()end
 }
}
lib={callback={register=function(n,f)cb[n]=f end}}
MySQL={single={await=function(q,p)assert(q:find('ub_org_asset_points'));return {x=10,y=20,z=30}end}}
dofile('resources/ub_core/shared/organizations.lua');dofile('resources/ub_core/shared/illegal_specializations.lua');dofile('resources/ub_core/server/organization_stash.lua')
local function open(s)clock=clock+1100;return cb['ub_core:server:orgStashOpen'](s)end
assert(not open(1).ok);threads[1]()
assert(not open(3).ok)
assert(open(1).ok and opened[1]=='ub_org_shared_1')
assert(hooks.openInventory({inventoryId='ub_org_shared_1'})==false)
local function move(name,metadata,src,target,fromType,toType,from,action,toSlot)
 return hooks.swapItems({source=src or 1,fromInventory=from or 1,toInventory=target or 'ub_org_shared_1',fromType=fromType or 'player',toType=toType or 'stash',action=action or 'move',fromSlot={name=name,metadata=metadata or {}},toSlot=toSlot,count=1})
end
assert(move('WEAPON_PISTOL',{serial='RP_TEST'}))
assert(move('water'))
assert(not move('money') and not move('ub_document') and not move('radio',{ubOrgLoan='1'}))
assert(not move('water',{},2,'ub_org_shared_1','player','stash',2))
assert(not move('water',{},1,'ub_org_shared_1','player','stash',2))
assert(not move('water',{},1,'ub_org_shared_2','stash','stash','ub_org_shared_1'))
assert(not move('water',{},1,1,'stash','player','ub_org_shared_1','swap',{name='money',metadata={}}))
position[1]={x=100,y=100,z=30};assert(not move('water'));position[1]={x=10,y=20,z=30}
orgs.A.permissions=0;assert(not move('water'));orgs.A.permissions=8
jailed=true;assert(not move('water'));jailed=false
now=now+121;assert(not move('water'))
assert(open(1).ok)
events.onResourceStop('ub_core');assert(removed.ub_org_shared_1 and not move('water'))
print('G7.1 stash mock: reserved group, authenticated force open, weapon metadata-preserving native move, wrong org/currency/doc/loan/swap/remote/rank/custody/expiry rejection, stop cleanup')
