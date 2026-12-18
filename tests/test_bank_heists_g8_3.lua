-- Actual callbacks with mocked world, DB, dispatch. No live SQL or GTA calls.
local cb,threads,events={},{},{}
local clock=100000;local serial=0;local alerts=0;local receipts={};local lastArgs
local people={[1]={citizenid='H',metadata={}},[2]={citizenid='G',metadata={}},[3]={citizenid='M',metadata={}}}
local orgs={H={id=1,kind='gang',enabled=1},G={id=1,kind='gang',enabled=1},M={id=2,kind='police',enabled=1}}
local position={[1]={x=0,y=0,z=0},[2]={x=0,y=0,z=0},[3]={x=0,y=0,z=0}}
local r={id=1,label='Fixture',bank_type='rural',entry_x=0,entry_y=0,entry_z=0,panel_x=10,panel_y=0,panel_z=0,vault_x=20,vault_y=0,vault_z=0,enabled=1,revision=1}
function IsPlayerAceAllowed(s,permission)return s==1 and permission=='ub.org.head' end
function GetConvarInt()return 1 end
function GetResourceState()return 'started'end
function GetGameTimer()return clock end
function GetPlayerPed(s)return s end
function GetPlayerRoutingBucket()return 0 end
function GetEntityHealth()return 100 end
function GetVehiclePedIsIn()return 0 end
function GetEntityCoords(s)return position[s]end
function AddEventHandler(n,f)events[n]=f end
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()coroutine.yield()end
function UBOrganizationForCid(a)return orgs[a],true end
exports={
 qbx_core={GetPlayer=function(_,s)return people[s] and {PlayerData=people[s]}end},
 ub_core={CanTakeIllegalJob=function()return true end,IsOrganizationOnDuty=function()return true end,CanRunOrgSpecialMission=function(_,s,j)return s==1 and j=='bank' and {org=1} or nil end},
 ub_police={IsPoliceJailed=function()return false end,IsPoliceDetainee=function()return false end,CreateCrimeDispatch=function(_,s,c,k)assert(c=='bank_robbery');alerts=alerts+1;return true end}
}
lib={callback={register=function(n,f)cb[n]=f end}}
MySQL={
 scalar={await=function(q)if q:find('information_schema')then return 1 elseif q:find('UUID')then serial=serial+1;return 'heist-'..serial else return 0 end end},
 single={await=function(q,p)if q:find('FROM ub_bank_heist_sites',1,true)then return r elseif q:find('FROM ub_bank_heists',1,true)then return receipts[p[1]] end;error(q)end},
 query={await=function(q,p)
  if q:find('SELECT id,label,bank_type',1,true) or q:find('SELECT * FROM ub_bank_heist_sites ORDER BY',1,true) then return {r} end
  assert(q=='CALL ub_bank_heist_settle(?,?,?,?,?,?)' and #p==6 and p[5]==r.id and p[6]==r.revision)
  lastArgs=p;receipts[p[1]]={amount=r.bank_type=='rural' and 5000 or 25000};return {}
 end},
 insert={await=function(q,p)assert(q:find('bank_type',1,true) and #p==5 and p[5]=='urban');return 2 end},
 update={await=function(q,p)
  if q:find('SET bank_type',1,true) then assert(p[2]==r.id and p[3]==r.revision and r.enabled==0);r.bank_type=p[1]
  elseif q:find('SET enabled',1,true) then assert(p[2]==r.id and p[3]==r.revision);r.enabled=p[1]
  else error(q)end
  r.revision=r.revision+1;return 1
 end}
}
dofile('resources/ub_core/shared/organizations.lua');dofile('resources/ub_core/shared/illegal_specializations.lua');dofile('resources/ub_core/shared/bank_heists.lua');dofile('resources/ub_core/server/bank_heists.lua')
local function c(n,s,d)clock=clock+900;return cb['ub_core:server:'..n](s,d)end
local function tick(n)for i=1,n do clock=clock+750;assert(coroutine.resume(threads[1]))end end
assert(coroutine.resume(threads[1]))
assert(not c('bankEnter',3,1).ok)
assert(c('bankView',2).sites[1].bank_type=='rural')
assert(not c('bankMapWrite',2,{action='new',label='Test',bankType='urban'}).ok)
assert(not c('bankMapWrite',1,{action='new',label='Test',bankType='invalid'}).ok)
assert(c('bankMapWrite',1,{action='new',label='Test',bankType='urban'}).ok)
assert(not c('bankMapWrite',1,{action='type',id=1,revision=1,bankType='urban'}).ok)
assert(c('bankEnter',2,1).ok and alerts==1)
position[2].x=20;assert(c('bankVaultStart',2).ok);assert(not c('bankVaultFinish',2).ok)
tick(60);local rural=c('bankVaultFinish',2);assert(rural.ok and rural.message:find('$5000',1,true) and alerts==1 and lastArgs[4]=='')
assert(not c('bankVaultFinish',2).ok)
assert(c('bankMapWrite',1,{action='enabled',id=1,revision=1,enabled=0}).ok)
assert(not c('bankMapWrite',1,{action='type',id=1,revision=1,bankType='urban'}).ok)
assert(not c('bankMapWrite',1,{action='type',id=1,revision=2,bankType='invalid'}).ok)
assert(c('bankMapWrite',1,{action='type',id=1,revision=2,bankType='urban'}).ok)
assert(c('bankMapWrite',1,{action='enabled',id=1,revision=3,enabled=1}).ok)
assert(c('bankMapList',1).sites[1].bank_type=='urban')
position[1].x=10;assert(c('bankHackStart',1,1).ok);assert(alerts==1)
tick(40);assert(c('bankHackFinish',1).ok and alerts==1)
position[1].x=0;assert(c('bankEnter',1,1).ok and alerts==1)
position[1].x=20;assert(c('bankVaultStart',1).ok and alerts==1);tick(60)
local urban=c('bankVaultFinish',1);assert(urban.ok and urban.message:find('$25000',1,true) and alerts==2 and lastArgs[4]=='H')
position[1].x=10;assert(c('bankHackStart',1,1).ok);position[1].x=100;tick(1)
assert(not c('bankHackFinish',1).ok)
position[1].x=0;assert(c('bankEnter',1,1).ok and alerts==3)
assert(c('bankCancel',1).ok)
print('G8.5.1 rural/urban mapping, admin checks, revision, server-only payout arguments; G8.3 bank actual callbacks: normal entry alert, successful hack defers only until vault, unauthorized role, elapsed progress, movement cancel, replay and no hack carryover')
