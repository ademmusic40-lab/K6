-- Actual G6.3 callbacks/clock with deterministic mocked SQL, natives, custody and wallet.
local callbacks,threads,events,commands,out,ex={}, {}, {}, {}, {}, {}
local ids={[1]='COP',[2]='B',[3]='CIVIL'}
local pos={[1]={x=0,y=0,z=0},[2]={x=1,y=0,z=0},[3]={x=1,y=0,z=0}}
local bucket={[1]=0,[2]=0,[3]=0};local online={1,2,3}
local clock=10000;os.time=function()return 100000+clock//1000 end
local cases={};local pointRows={};local pointsCalls,debits,credits=0,0,0
local checked,verified,duplicateCheck=true,true,false;local custody=false;local blocked={}
local bank=1000;local budget=500000
function GetGameTimer()return clock end
function GetPlayers()return online end
function GetPlayerPed(s)return ids[s] and s or 0 end
function GetEntityHealth()return 100 end
function GetEntityCoords(s)return pos[s]end
function GetPlayerRoutingBucket(s)return bucket[s]end
function GetVehiclePedIsIn()return 0 end
function GetEntitySpeed()return 0 end
function SetPlayerRoutingBucket(s,b)bucket[s]=b end
function SetEntityCoords(p,x,y,z)pos[p]={x=x,y=y,z=z}end
function SetRoutingBucketEntityLockdownMode()end
function SetRoutingBucketPopulationEnabled()end
function TriggerClientEvent(n,s,d)out[#out+1]={n=n,s=s,d=d}end
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()if not select(2,coroutine.running()) then coroutine.yield() end end
function AddEventHandler(n,f)events[n]=f end
function RegisterCommand(n,f)commands[n]=f end
function IsPlayerAceAllowed()return false end
function UBPoliceCustodyRestrained()return false end
function UBPoliceReleaseForJail()end
function UBPoliceIntake(s,t,fn)
 if not custody or s~=1 or t~=2 then return {ok=false,message='not arrested'}end
 return fn({id=123,actor='COP',subject='B',orgId=1},function()return not blocked.sentence end)
end
lib={callback={register=function(n,f)callbacks[n]=f end}}
exports=setmetatable({qbx_core={GetPlayer=function(_,s)return ids[s] and {PlayerData={citizenid=ids[s]}}end},
 ub_core={IsOrganizationOnDuty=function(_,s,featureOrg,feature)
  if s==1 and not blocked[feature] and (not featureOrg or featureOrg==1) then return true,{id=1,kind='police',enabled=1,rank_no=2}end;return false
 end,
 DebitPoliceFine=function(_,s,c,id)
  local r=cases[id];assert(r and r.subject_cid==c and r.fine_state=='unpaid')
  if bank<r.fine_amount then return {ok=false,message='no funds'}end
  bank=bank-r.fine_amount;debits=debits+1;r.fine_state='debited';return {ok=true,amount=r.fine_amount}
 end},
 ub_autoskola={AddLicenseOffence=function(_,c,cat,code,ref)pointsCalls=pointsCalls+1;assert(not pointRows[ref]);pointRows[ref]={citizenid=c,category=cat,offence=code};return true end}
},{__call=function(_,n,f)ex[n]=f end})
MySQL={
 scalar={await=function(q,p)assert(q:find('cat_b',1,true));return p[1]=='B' and 1 or 0 end},
 single={await=function(q,p)
  if q:find('FROM ub_police_checks',1,true) then
   if checked and (not q:find('identity_verified=true',1,true) or verified) then return {id=11}end
  elseif q:find('FROM ub_police_traffic_log',1,true) then if p[1]==555 and p[3]=='COP' and p[4]=='B' and p[5]=='minor_speed' then return {id=555}end
  elseif q:find('FROM ub_license_offences',1,true) then return pointRows[p[1]]
  elseif q:find('offense_code=?',1,true) then return nil
  elseif q:find('FROM ub_police_cases',1,true) then local r=cases[p[1]];if r and (not p[2] or p[2]==r.subject_cid)then return r end
  else error(q)end
 end},
 insert={await=function(q,p)
  local id=#cases+1
  if q:find('FROM ub_police_checks',1,true)then
   if duplicateCheck then return 0 end;duplicateCheck=true
   if p[1]=='minor_speed' then assert(p[5]==100 and p[6]=='B' and p[7]=='minor_speed' and p[9]==555 and p[11]=='COP' and p[12]=='B') else assert(p[5]==120 and p[6]=='B' and p[7]=='red_light' and p[9]==0 and p[11]=='COP' and p[12]=='B')end
   cases[id]={id=id,subject_cid='B',kind='fine',fine_amount=p[5],fine_state='unpaid',points_state=p[8],license_category=p[6],points_code=p[7],jail_remaining=0,offense_label=p[2],reason=p[3]}
  elseif q:find('FROM ub_police_custody',1,true)then
   assert(p[5]==250 and p[7]==10 and p[9]==123 and p[11]=='B')
   cases[id]={id=id,subject_cid='B',kind='criminal',fine_amount=p[5],fine_state=p[6],jail_total=p[7],jail_remaining=p[8],jail_active=1,offense_label=p[2],reason=p[3]}
  else error(q) end
  return id
 end},
 query={await=function(q,p)
  if q:find('CALL ub_police_fine_settle',1,true)then
   local r=cases[p[1]];if r.fine_state=='debited' then budget=budget+r.fine_amount;credits=credits+1;r.fine_state='paid' end;return {}
  end
  local a={}
  if q:find('jail_active=1 OR',1,true)then
   for _,r in ipairs(cases)do if r.jail_active==1 or r.jail_ended_at and not r.jail_exit_at then a[#a+1]={id=r.id,subject_cid=r.subject_cid,jail_remaining=r.jail_remaining,jail_active=r.jail_active}end end
  elseif q:find('WHERE subject_cid=?',1,true)then for _,r in ipairs(cases)do if r.subject_cid==p[1] then a[#a+1]=r end end
  elseif q:find("fine_state='debited'",1,true) or q:find("points_state IN",1,true)then return {}
  else error(q)end
  return a
 end},
 update={await=function(q,p)
  if q:find("WHERE fine_state='debiting'",1,true)then return 0 end
  if q:find('SET points_state=',1,true)then cases[p[2]].points_state=p[1];return 1 end
  if q:find("jail_end_reason='served'",1,true)then local r=cases[p[2]];if r.jail_remaining~=p[4] then return 0 end;r.jail_remaining=0;r.jail_active=nil;r.jail_ended_at=p[1];return 1 end
  if q:find('SET jail_remaining=?',1,true)then local r=cases[p[2]];if r.jail_remaining~=p[4] then return 0 end;r.jail_remaining=p[1];return 1 end
  if q:find('SET jail_exit_at=',1,true)then cases[p[2]].jail_exit_at=p[1];return 1 end
  error(q)
 end}
}
dofile('resources/ub_police/config.lua')
UBPolice.justice.crimes.theft.seconds=10 -- tiny clock fixture, not shipped config
dofile('resources/ub_police/server/sentences.lua')
local function run(i)local ok,e=coroutine.resume(threads[i]);assert(ok,e)end
local function c(n,s,d)clock=clock+1000;return callbacks['ub_police:server:'..n](s,d)end
local function tick()clock=clock+5000;run(1)end
run(1)
local fine={kind='fine',target=2,code='red_light',reason='RP red light',category='B',fine=1}
assert(not c('justiceIssue',3,fine).ok)
checked=false;assert(not c('justiceIssue',1,fine).ok);checked=true
blocked.fine=true;assert(not c('justiceIssue',1,fine).ok);blocked.fine=nil
bucket[2]=7;assert(not c('justiceIssue',1,fine).ok);bucket[2]=0
assert(c('justiceIssue',1,fine).ok and cases[1].fine_amount==120 and cases[1].points_state=='posted' and pointsCalls==1)
assert(not c('justiceIssue',1,fine).ok and pointsCalls==1)
verified=false;assert(not c('policeRecord',1,2).ok);verified=true
assert(c('policeRecord',1,2).ok and not c('policeRecord',3,2).ok)
assert(not c('payFine',3,1).ok and debits==0)
assert(c('payFine',2,1).ok and bank==880 and budget==500120 and credits==1 and debits==1)
assert(c('payFine',2,1).ok and credits==1 and debits==1)
assert(c('myCases',2).ok)
local jail={kind='criminal',target=2,code='theft',reason='RP theft',seconds=1}
assert(not c('justiceIssue',1,jail).ok)
custody=true;assert(not c('justiceIssue',1,jail).ok)
local j=UBPolice.justice.jail
pos[1]={x=j.intake.x,y=j.intake.y,z=j.intake.z};pos[2]={x=j.intake.x+1,y=j.intake.y,z=j.intake.z}
blocked.sentence=true;assert(not c('justiceIssue',1,jail).ok);blocked.sentence=nil
assert(c('justiceIssue',1,jail).ok and cases[2].jail_remaining==10 and ex.IsPoliceJailed(2))
tick();assert(bucket[2]==j.bucket and cases[2].jail_remaining==10)
tick();assert(cases[2].jail_remaining==10)
tick();assert(cases[2].jail_remaining==5)
source=2;events.playerDropped();online={1,3};clock=clock+600000;run(1)
assert(cases[2].jail_remaining==5)
online={1,2,3};tick();assert(cases[2].jail_remaining==5)
-- escaping resets time sample and sends back inside
pos[2]={x=0,y=0,z=0};tick();assert(cases[2].jail_remaining==5 and pos[2].x==j.inside.x)
tick();assert(cases[2].jail_remaining==5)
tick();assert(cases[2].jail_remaining==0 and not cases[2].jail_active)
tick();assert(bucket[2]==0);tick();assert(cases[2].jail_exit_at and not ex.IsPoliceJailed(2))
assert(cases[2].fine_state=='unpaid') -- jail never erases fine
-- G6.5 speed evidence is required and bound to officer, driver, offence and verified identity.
pos[1]={x=0,y=0,z=0};pos[2]={x=1,y=0,z=0};duplicateCheck=false
local speeding={kind='fine',target=2,code='minor_speed',reason='RP radar',category='B'}
assert(not c('justiceIssue',1,speeding).ok)
speeding.radarId=999;assert(not c('justiceIssue',1,speeding).ok)
speeding.radarId=555;verified=false;assert(not c('justiceIssue',1,speeding).ok);verified=true
assert(c('justiceIssue',1,speeding).ok and cases[3].fine_amount==100 and cases[3].points_state=='posted')
assert(not c('justiceIssue',1,speeding).ok)
print('G6.5 fine requires matching radar evidence and confirmed identity')
print('G6.3 server: duty/ID/role/check, exact tariff and D6 points, verified record, owner bank payment once, intake, online time, escape, disconnect and release')
