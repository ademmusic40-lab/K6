-- Exercise real core settlement and job payout functions against a fake database.
-- No Cfx/Qbox/MariaDB runtime: SQL behavior here is mocked intentionally.
local commands,threads,ex,events={},{},{},{}
local ready=true
local player={PlayerData={source=7,citizenid='alice',job={name='unemployed'},money={cash=0}}}
local job={job='farmer',earnings=100,bonus_earnings=0,paydays=2}
local m={level=0,respect=2,payday_minutes=35}
local journal,financePending,rentFails,financeFails,changedCharacter,race=false,false,false,false,false,false
local rentCalls,financeCalls,cash,claims=0,0,0,0
local orgAmount,orgFails,orgPending=0,false,false
function UBOrganizationPayday(src,cid,hour)if orgFails then return nil end;return orgAmount end
local invoking='ub_core'
function UBPaydayReady()return ready end
function RegisterNetEvent(n,f)events[n]=f end
function AddEventHandler()end
function RegisterCommand(n,f)commands[n]=f end
function CreateThread(f)threads[#threads+1]=f end
function GetResourceState()return 'started'end
function GetInvokingResource()return invoking end
function TriggerEvent()end
function TriggerClientEvent()end
function IsPlayerAceAllowed()return false end
function Wait()end
lib={callback={register=function()end}}
JobsConfig={PoliceJobNames={},LockedSpecialJobs={},FleetEnabled=false,List={farmer={salary=34,cap=450,quitPaydays=3}}}
Economy={PayDayRespectReward=1,RespectPerLevel=3}
UBEconomyPolicy={unemployment=25}
UBCoreConfig={StartLevel=0}
exports=setmetatable({qbx_core={GetPlayer=function()return player end,Save=function()end},
 ub_core={CreditClassifiedCash=function(_,src,n)cash=cash+n;return true end,RecordStateExpense=function()return true end,
 FinancePayday=function(_,src,hour,cid)assert(cid=='alice');financeCalls=financeCalls+1;return not financeFails end},
 ub_vehicles={ProcessEstateRent=function(_,src,hour,cid)assert(cid=='alice');rentCalls=rentCalls+1;return not rentFails end}},
 {__call=function(_,n,f)ex[n]=f end})
local function eq(q,t)return q:find(t,1,true)end
MySQL={
 scalar={await=function(q,a)
  if eq(q,'FROM ub_payday_runs') and eq(q,'COUNT(*)') then return journal and journal.status=='pending' and 1 or 0 end
  if eq(q,'FROM ub_org_finance') then return orgPending and 1 or 0 end
  if eq(q,'FROM ub_finance_operations') then return financePending and 1 or 0 end
  if eq(q,'SELECT status FROM ub_payday_runs') then return journal and journal.status end
  if eq(q,'FROM players') then return 'alice' end
  error('unexpected scalar '..q)
 end},
 single={await=function(q)
  if eq(q,'FROM ub_job_work') then return job and {job=job.job,earnings=job.earnings,bonus_earnings=job.bonus_earnings,paydays=job.paydays} end
  if eq(q,'SELECT job_key,base_pay,task_pay') then return journal end
  if eq(q,'FROM ub_players_meta') then return m end
  error('unexpected single '..q)
 end},
 query={await=function()return {} end},
 update={await=function(q,a)
  if eq(q,'INSERT IGNORE INTO ub_payday_runs') then
   if journal then return 0 end;claims=claims+1;journal={status='pending',stage='claimed'};return 1
  elseif eq(q,'SET stage=?') then
   journal.stage=a[1]
   if changedCharacter and a[1]=='job_started' then player.PlayerData.citizenid='bob' end
   return 1
  elseif eq(q,'UPDATE ub_job_work w JOIN') then
   if race then race=false;job.earnings=job.earnings+20;return 0 end
   if journal.job_key or job.earnings~=a[6] or job.bonus_earnings~=a[7] or job.paydays~=a[8] then return 0 end
   journal.job_key=a[1];journal.base_pay=a[2];journal.task_pay=a[3];job.earnings=0;job.bonus_earnings=0;job.paydays=job.paydays+1;return 2
  elseif eq(q,'SET org_pay=?') then journal.org_pay=a[1];return 1
  elseif eq(q,'SET job_key=?,base_pay=?,task_pay=0') then journal.job_key=a[1];journal.base_pay=a[2];journal.task_pay=0;return 1
  elseif eq(q,'UPDATE ub_players_meta m JOIN') then
   assert(journal.stage=='progress_started');m.level=a[1];m.respect=a[2];m.payday_minutes=0;journal.status='completed';journal.stage='completed';return 2
  end
  error('unexpected update '..q)
 end}
}
dofile('resources/ub_jobs/server/main.lua')
exports.ub_jobs={JobPayday=function(_,...)return ex.JobPayday(...)end}
dofile('resources/ub_core/server/main.lua')
local settle
for _,fn in ipairs(threads) do
 for i=1,30 do local name,value=debug.getupvalue(fn,i);if not name then break end;if name=='settle' then settle=value end end
end
assert(settle,'settlement not located')
local function reset()
 journal=nil;job={job='farmer',earnings=100,bonus_earnings=0,paydays=2};m={level=0,respect=2,payday_minutes=35};player.PlayerData.citizenid='alice'
 orgAmount=0;orgFails=false;orgPending=false;ready=true;financePending=false;rentFails=false;financeFails=false;changedCharacter=false;race=false;rentCalls=0;financeCalls=0;cash=0;claims=0
end
ready=false;settle(7,'alice',100,m);assert(not journal and cash==0)
ready=true;financePending=true;settle(7,'alice',100,m);assert(not journal and cash==0)
financePending=false;race=true;settle(7,'alice',100,m)
assert(journal.status=='completed' and journal.task_pay==120 and cash==154 and job.earnings==0 and job.paydays==3 and m.level==1 and m.payday_minutes==0 and financeCalls==1 and rentCalls==1)
settle(7,'alice',100,m);assert(cash==154 and claims==1)
reset();job.bonus_earnings=180;settle(7,'alice',100,m);assert(cash==314 and journal.task_pay==280 and job.bonus_earnings==0)
reset();rentFails=true;assert(not pcall(settle,7,'alice',100,m));assert(journal.stage=='rent_started' and journal.status=='pending' and cash==134 and m.payday_minutes==35 and financeCalls==0)
rentFails=false;settle(7,'alice',101,m);assert(cash==134 and claims==1)
reset();financeFails=true;assert(not pcall(settle,7,'alice',100,m));assert(journal.stage=='finance_started' and journal.status=='pending' and m.level==0)
reset();changedCharacter=true;assert(not pcall(settle,7,'alice',100,m));assert(cash==0 and job.earnings==100)
reset();job=nil;settle(7,'alice',100,m);assert(cash==25 and journal.status=='completed')
reset();orgPending=true;settle(7,'alice',100,m);assert(not journal and cash==0)
reset();orgFails=true;assert(not pcall(settle,7,'alice',100,m));assert(journal.stage=='org_started' and journal.status=='pending' and cash==134)
reset();job=nil;orgAmount=145;settle(7,'alice',100,m);assert(cash==0 and journal.org_pay==145 and journal.base_pay==0 and journal.status=='completed')
reset();orgAmount=145;settle(7,'alice',100,m);assert(cash==134 and journal.org_pay==145 and journal.status=='completed')
reset();invoking='evil';assert(not ex.JobPayday(7,100,'alice'));invoking='ub_core';assert(not ex.JobPayday(7,100,'bob'))
print('E9 payday precheck, job snapshot race, base + earnings, replay, rent/finance failure, identity, unemployment passed')
local scheduler=threads[#threads]
local tick=359999
os.time=function()return tick end
function GetPlayers()return {'7'}end
function Wait()coroutine.yield()end
function GetPlayerPed()return 0 end -- activity not relevant in this fixture
Economy.PayDayMinMinutes=30
exports.ub_jobs.RefreshFleet=function()return true end
local function step(co,t)tick=t;local ok,e=coroutine.resume(co);assert(ok,e)end
local function init()
 reset();tick=359999;local co=coroutine.create(scheduler);step(co,tick);return co
end
local co=init();ready=false;step(co,360000);assert(not journal and claims==0)
ready=true;step(co,360030);assert(journal.status=='completed' and claims==1 and cash==134)
step(co,360060);assert(claims==1 and cash==134)
co=init();ready=false;step(co,360000);ready=true;step(co,360301);assert(not journal and claims==0)
co=init();ready=false;step(co,360000);player.PlayerData.citizenid='bob';ready=true;step(co,360030);assert(not journal and claims==0)
co=init();ready=false;step(co,360000);ready=true;rentFails=true;step(co,360030);assert(journal.status=='pending' and claims==1 and cash==134)
rentFails=false;step(co,360060);assert(journal.status=='pending' and claims==1 and cash==134)
print('K5 payday scheduler: 5-minute readiness window, expiry, character change and no replay of a claimed failure')
