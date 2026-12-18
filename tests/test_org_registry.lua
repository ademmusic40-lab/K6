-- Test game-side authorization and payload validation; SQL remains a separate live test.
local callbacks,ex,events={}, {}, {}
local people={[1]={citizenid='ADMIN',job={name='farmer'}},[2]={citizenid='BAND',job={name='farmer'}},[3]={citizenid='LEGAL',job={name='farmer'}},[4]={citizenid='NEW',job={name='farmer'}},[5]={citizenid='LEGACY',job={name='farmer'},jobs={police=1}}}
local orgs={[1]={id=1,label='Banda',kind='gang',enabled=1,revision=2},[2]={id=2,label='MUP',kind='police',enabled=0,revision=1}}
local memberships={BAND={id=1,label='Banda',kind='gang',enabled=1,permissions=1,rank_no=1,revision=2,member_limit=20,min_level=0},LEGAL={id=2,label='MUP',kind='police',enabled=0,permissions=0}}
local writes,vehicle,dbFail,ace=0,0,false,true
local last
local now=1000;os.time=function()return now end
function GetPlayers()return {'1','2','3','4','5'} end
exports=setmetatable({qbx_core={GetPlayer=function(_,src)return people[src] and {PlayerData=people[src]}end},ox_inventory={Items=function(_,item)return item=='radio' end}},{__call=function(_,name,f)ex[name]=f end})
lib={callback={register=function(name,f)callbacks[name]=f end}}
function IsPlayerAceAllowed(src,key)return src==1 and ace and key=='ub.org.admin'end
function CreateThread()end
function AddEventHandler(n,f)events[n]=f end
function TriggerClientEvent()end
function GetPlayerPed()return 8 end
function GetPlayerRoutingBucket()return 0 end
function GetVehiclePedIsIn()return vehicle end
function GetEntityHealth()return 100 end
function GetEntityCoords()return {x=42,y=43,z=44}end
function GetEntityHeading()return 90 end
MySQL={single={await=function(q,p)
 if dbFail then error('offline') end
 if q:find('ub_org_members m',1,true) then return memberships[p[1]] end
 if q:find('SELECT permissions FROM ub_org_ranks',1,true) then return {permissions=0} end
 return orgs[p[1]]
end},scalar={await=function(q)if q:find('COUNT',1,true) then return 2 end;return 1 end},query={await=function(q,p)
 if q:find('^CALL') then writes=writes+1;last={q,p};return {} end
 return {}
end}}
dofile('resources/ub_core/shared/organizations.lua')
dofile('resources/ub_core/shared/organization_assets.lua')
dofile('resources/ub_core/server/organizations.lua')
local function c(name,src,arg)return callbacks['ub_core:server:'..name](src,arg)end
local function a(src,op,d)
 d=d or {};d.action=op;d.id=d.id or 1;d.revision=d.revision or 2;return c('orgAdminAction',src,d)
end
assert(not c('orgAdminList',2).ok)
assert(not c('orgAdminView',2,1).ok)
assert(not a(2,'hq').ok and writes==0)
assert(c('orgAdminList',1).ok and c('orgAdminView',1,1).ok)
assert(not a(1,'hq',{revision=1}).ok and writes==0)
vehicle=42;assert(not a(1,'hq').ok and not a(1,'vehicle_map',{model='police'}).ok and writes==0);vehicle=0
assert(a(1,'vehicle_map',{model='police'}).ok and last[2][9]==42)
assert(a(1,'hq').ok and last[2][4]==42)
assert(not a(1,'rank',{rank=11,label='Lider',salary=0,flags=31}).ok)
assert(not a(1,'rank_remove',{rank=10}).ok)
assert(not a(1,'member_add',{targetMode='online',target='4',rank=10}).ok)
assert(a(1,'member_add',{targetMode='online',target='4',rank=1}).ok and last[2][4]=='NEW')
assert(not a(1,'equipment',{item='bad',rank=1,quantity=1}).ok)
assert(a(1,'equipment',{item='radio',rank=1,quantity=5}).ok)
assert(a(1,'create',{code='united_mc',label='United MC',kind='mc',limit=20,level=5,cap=0,enabled=0}).ok)
assert(not a(1,'create',{code='bad code',label='Bad',kind='mc',limit=20,level=5,cap=0,enabled=0}).ok)
assert(ex.CanTakeIllegalJob(2,false) and ex.CanTakeIllegalJob(2,true))
assert(not ex.CanTakeIllegalJob(3,false)) -- inactive legal org still blocks
assert(c('illegalJobEligibility',3).allowed==false and c('illegalJobEligibility',2).allowed==true)
assert(not ex.CanTakeIllegalJob(5,false)) -- legacy multi-job legal membership
assert(ex.CanTakeIllegalJob(4,false) and not ex.CanTakeIllegalJob(4,true))
dbFail=true;assert(not ex.CanTakeIllegalJob(2,false));assert(ex.GetOrganizationByCid('BAND')==nil);dbFail=false
ace=false;assert(not a(1,'hq').ok);ace=true
assert(c('orgInvite',2,4).ok);local old=writes
local q=c('orgMy',4).invite;assert(q.label=='Banda' and writes==old)
assert(not c('orgInviteAnswer',3,{token=q.token,accept=true}).ok)
assert(c('orgInviteAnswer',4,{token=q.token,accept=false}).ok and writes==old)
assert(not c('orgInviteAnswer',4,{token=q.token,accept=true}).ok)
now=now+3;assert(c('orgInvite',2,4).ok)
q=c('orgMy',4).invite
assert(c('orgInviteAnswer',4,{token=q.token,accept=true}).ok and writes==old+1 and last[2][6]=='invite' and last[2][7]==nil)
now=now+3;assert(c('orgInvite',2,4).ok);q=c('orgMy',4).invite;people[2].citizenid='CHANGED'
assert(not c('orgInviteAnswer',4,{token=q.token,accept=true}).ok)
print('G1 registry mock: ACE, revision, mapping, rank and asset guards, legal/gang eligibility, SQL outage, invitation consent and identity passed')
