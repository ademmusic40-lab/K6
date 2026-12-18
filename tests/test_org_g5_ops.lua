-- Deterministic FiveM, SQL and pma-voice mocks; does not execute MariaDB/native voice.
local commands,callbacks,events,threads,exported,out={}, {}, {}, {}, {}, {}
local now=100000;os.time=function()return now end
local people={[1]='L',[2]='P',[3]='O',[4]='TRAFFIC',[5]='OWNER',[6]='EMS',[7]='CADET',[8]='FIRE'}
local memberships={L={org=1,rank=10},P={org=1,rank=2},O={org=2,rank=10},TRAFFIC={org=1,rank=3},CADET={org=1,rank=1}}
local orgs={[1]={id=1,label='MUP',kind='police',enabled=1,revision=1,authority_cid='OWNER'},[2]={id=2,label='Banda',kind='gang',enabled=1,revision=1}}
local ops,rows,notices,audit={}, {}, {}, {}
local jobs={EMS='hitna',FIRE='vatrogasac'};local licensed=true;local db=true
local voice=true;local checks,radio={}, {}
local seq=0
local function copy(t)if not t then return end;local r={};for k,v in pairs(t)do r[k]=v end;return r end
function UBOrganizationForCid(c)
 if not db then return nil,false end
 local m=memberships[c];if not m then return nil,true end
 local o=copy(orgs[m.org]);o.rank_no=m.rank;o.rank_label='Čin '..m.rank;return o,true
end
function UBOrganizationAuthorityRole(src,o,c)if people[src]~=c or not o then return end;if o.authority_cid==c then return 3 end end
function GetPlayers()local a={};for s in pairs(people)do a[#a+1]=tostring(s)end;return a end
function GetGameTimer()return now*1000 end
function GetResourceState(r)return r=='pma-voice' and (voice and 'started' or 'stopped') or 'started'end
function GetConvarInt(n,d)return d end
function GetPlayerPed(s)return people[s] and s+100 or 0 end
function GetPlayerRoutingBucket()return 0 end
function GetEntityHealth()return 100 end
function GetEntityCoords(p)return {x=p,y=10,z=30}end
function GetEntityHeading()return 90 end
function GetCurrentResourceName()return 'ub_core'end
function RegisterCommand(n,f)commands[n]=f end
function AddEventHandler(n,f)events[n]=f end
function TriggerClientEvent(n,d,p)out[#out+1]={n=n,d=d,p=p}end
function CreateThread(fn)threads[#threads+1]=coroutine.create(fn)end
function Wait()coroutine.yield()end
lib={callback={register=function(n,f)callbacks[n]=f end}}
local function providerSet(_,src,ch)
 if ch~=0 and checks[ch] and not checks[ch](src) then radio[src]=nil;return end
 radio[src]=ch~=0 and ch or nil
end
exports=setmetatable({
 qbx_core={GetPlayer=function(_,s)local c=people[s];return c and {PlayerData={citizenid=c,charinfo={firstname=c,lastname='Roleplay'}}}end},
 ub_jobs={IsEmergencyServiceWorker=function(_,s,j,c)return licensed and people[s]==c and jobs[c]==j end},
 ['pma-voice']={addChannelCheck=function(_,ch,cb)checks[ch]=cb end,setPlayerRadio=providerSet,getPlayersInRadioChannel=function(_,ch)local a={};for s,v in pairs(radio)do if v==ch then a[s]=false end end;return a end}
},{__call=function(_,n,f)exported[n]=f end})
dofile('resources/ub_core/shared/organizations.lua')
dofile('resources/ub_core/shared/organization_ops.lua')
assert(not UBOrgOps.allowed({kind='police',enabled=1,rank_no=1},nil,'identify'))
assert(UBOrgOps.allowed({kind='police',enabled=1,rank_no=2},nil,'identify'))
assert(UBOrgOps.allowed({kind='police',enabled=1,rank_no=1},{identify_mask=1},'identify'))
assert(not UBOrgOps.allowed({kind='gang',enabled=1,rank_no=10},nil,'documents'))
assert(not UBOrgOps.allowed({kind='gang',enabled=1,rank_no=10},nil,'arrest'))
assert(not UBOrgOps.allowed({kind='gang',enabled=1,rank_no=10},nil,'sentence'))
assert(UBOrgOps.allowed({kind='police',enabled=1,rank_no=2},nil,'fine'))
assert(not UBOrgOps.allowed({kind='police',enabled=1,rank_no=1},nil,'record'))
assert(not UBOrgOps.allowed({kind='police',enabled=1,rank_no=2},{sentence_mask=4},'sentence'))
assert(not UBOrgOps.allowed({kind='police',enabled=1,rank_no=1},nil,'detain'))
assert(UBOrgOps.allowed({kind='police',enabled=1,rank_no=2},nil,'transport'))
assert(not UBOrgOps.allowed({kind='police',enabled=1,rank_no=2},{arrest_mask=4},'arrest'))
assert(not UBOrgOps.allowed({kind='police',enabled=1,rank_no=2},{search_mask=4},'search'))
local function active(c)for _,r in pairs(rows)do if r.citizenid==c and r.active_slot==1 then return r end end end
MySQL={
 single={await=function(q,p)
  assert(db,'SQL offline')
  if q:find('FROM ub_org_ops',1,true) then return copy(ops[p[1]]) end
  if q:find('FROM ub_organizations WHERE id',1,true) then return copy(orgs[p[1]]) end
  if q:find('FROM ub_job_work',1,true) then return jobs[p[1]] and {job=jobs[p[1]]} end
  if q:find('FROM ub_org_duty_shifts',1,true) then return copy(active(p[1])) end
  error(q)
 end},
 query={await=function(q,p)
  assert(db,'SQL offline')
  if q:find('CALL ub_org_duty_begin',1,true) then
   assert(not active(p[1]));seq=seq+1;rows[seq]={id=seq,citizenid=p[1],org_id=p[2]~=0 and p[2] or nil,service_job=p[3]~='' and p[3] or nil,started_at=p[5],last_seen_at=p[5],active_slot=1};return {}
  end
  if q:find('CALL ub_org_notice_post',1,true) then notices[#notices+1]={org_id=p[2],author_name=p[4],body=p[5]};return {}end
  if q:find('CALL ub_org_ops_configure',1,true) then
   local o=orgs[p[2]];assert(o.revision==p[3]);local m=ops[p[2]] or {};ops[p[2]]=m
   m[p[5]=='color' and 'chat_color' or p[5]..'_mask']=p[6];o.revision=o.revision+1;return {}
  end
  if q:find('WHERE o.enabled=1 AND m.org_id=',1,true) then
   local a={};local m=memberships[p[1]]
   if not m then return a end
   for c,v in pairs(memberships)do if v.org==m.org and orgs[v.org].enabled==1 then
    local r=copy(orgs[v.org]);r.citizenid=c;r.rank_no=v.rank;r.rank_label='Čin '..v.rank;r.chat_color=ops[v.org] and ops[v.org].chat_color or 0;a[#a+1]=r
   end end;return a
  end
  if q:find('FROM ub_org_ranks',1,true) then return {{rank_no=1,label='Kadet'},{rank_no=2,label='Patrola'},{rank_no=3,label='Saobraćaj'},{rank_no=10,label='Lider'}} end
  if q:find('FROM ub_org_notices',1,true) then local a={};for _,n in ipairs(notices)do if n.org_id==p[1] then a[#a+1]=n end end;return a end
  if q:find('FROM ub_org_audit',1,true) then return audit end
  if q:find('FROM ub_org_duty_shifts',1,true) then local a={};for _,r in pairs(rows)do if r.org_id==p[1] then a[#a+1]=r end end;return a end
  error(q)
 end},
 update={await=function(q,p)
  assert(db,'SQL offline')
  if q:find("end_reason='restart'",1,true) then for _,r in pairs(rows)do if r.active_slot then r.ended_at=r.last_seen_at;r.active_slot=nil;r.end_reason='restart' end end;return 1 end
  if q:find('SET last_seen_at=',1,true) then local r=rows[p[2]];if r and r.active_slot==1 and r.last_seen_at==p[3] then r.last_seen_at=p[1];return 1 end;return 0 end
  if q:find('SET ended_at=',1,true) then local r=rows[p[2]];if r and r.active_slot==1 then r.ended_at=r.last_seen_at;r.active_slot=nil;r.end_reason=p[1];return 1 end;return 0 end
  error(q)
 end},
 insert={await=function(q,p)audit[#audit+1]={org_id=p[1],actor=p[2],action=p[3],detail=p[4]};return #audit end}
}
dofile('resources/ub_core/server/organization_ops.lua')
local function c(n,s,a)return callbacks['ub_core:server:orgOps'..n](s,a)end
local function run(i)local a,e=coroutine.resume(threads[i]);assert(a,e)end
local function tick()now=now+5;run(1)end
local function has(n,d,fn)for _,e in ipairs(out)do if e.n==n and e.d==d and (not fn or fn(e.p)) then return true end end;return false end
local function fresh()now=now+2;out={}end
rows[99]={id=99,citizenid='OLD',started_at=50,last_seen_at=70,active_slot=1}
run(1);assert(rows[99].ended_at==70 and not rows[99].active_slot)
commands.f(2,{'Zdravo','MUP'})
assert(has('chat:addMessage',1) and has('chat:addMessage',2) and has('chat:addMessage',4) and has('chat:addMessage',7))
assert(not has('chat:addMessage',3) and not has('chat:addMessage',5) and not has('chat:addMessage',6))
out={};commands.f(2,{'spam'});assert(#out==0)
fresh();commands.f(2,{'<b>spoof</b>'});assert(not has('chat:addMessage',1))
fresh();commands.f(5,{'owner'});assert(not has('chat:addMessage',1))
assert(c('Duty',1,'org').ok and c('Duty',2,'org').ok and c('Duty',7,'org').ok)
assert(exported.IsOrganizationOnDuty(2,1) and not exported.IsOrganizationOnDuty(5,1))
assert(not c('Duty',5,'org').ok)
assert(c('Duty',6,'service').ok and c('Duty',8,'service').ok)
assert(not c('Radio',5,'org').ok)
-- Someone guessed a reserved channel before registration: evict before first authorized call.
radio[3]=UBOrgOps.radioBase+1
assert(c('Radio',2,'org').ok and radio[3]==nil and radio[2]==UBOrgOps.radioBase+1)
assert(checks[UBOrgOps.radioBase+1](2) and not checks[UBOrgOps.radioBase+1](3))
assert(c('Radio',6,'shared').ok and c('Radio',8,'shared').ok and radio[6]==UBOrgOps.radioBase)
assert(c('Radio',1,'shared').ok)
assert(not checks[UBOrgOps.radioBase](3))
fresh()
local v=c('View',2);assert(v.ok and v.onDuty and v.canPanic and #v.online==4 and not v.canNotice)
assert(not c('Notice',2,'forged').ok)
assert(c('Notice',1,'Brifing u bazi').ok and #notices==1 and has('chat:addMessage',2))
assert(not has('chat:addMessage',3))
fresh();out={};tick()
assert(has('ub_core:client:orgOpsGPS',1,function(x)return x.enabled and #x.units==2 end))
assert(not has('ub_core:client:orgOpsGPS',3) and has('ub_core:client:orgOpsGPS',7,function(x)return not x.enabled end))
assert(c('Panic',2).ok and has('ub_core:client:orgOpsPanic',1) and not has('ub_core:client:orgOpsPanic',3) and not has('ub_core:client:orgOpsPanic',6))
assert(not c('Panic',7).ok)
fresh();assert(not c('Panic',2).ok)
local conf=c('ConfigView',5,1);assert(conf.ok) -- owner can configure, not use operations
assert(not c('ConfigSet',2,{id=1,revision=conf.org.revision,feature='radio',value=512}).ok)
assert(not c('ConfigSet',1,{id=1,revision=conf.org.revision,feature='radio',value=16}).ok)
fresh();assert(c('ConfigSet',1,{id=1,revision=conf.org.revision,feature='radio',value=512}).ok)
fresh();assert(not c('ConfigSet',5,{id=1,revision=conf.org.revision,feature='color',value=2}).ok)
tick();assert(not radio[2] and exported.IsOrganizationOnDuty(2,1))
-- Rank or membership loss terminates access. Employment and license loss revoke shared service radio.
memberships.P=nil;licensed=false;tick()
assert(not active('P') and not active('EMS') and not active('FIRE') and radio[6]==nil and radio[8]==nil)
assert(not exported.IsOrganizationOnDuty(2,1))
fresh();assert(c('Duty',1,'org').ok and not active('L') and radio[1]==nil)
local cadence=active('CADET').last_seen_at
db=false;tick();assert(not exported.IsOrganizationOnDuty(7,1))
db=true;tick();assert(not active('CADET') and rows[3].ended_at==cadence)
fresh();memberships.P={org=1,rank=2};assert(c('Duty',2,'org').ok)
people[2]='REUSED';source=2;events.playerDropped();assert(not active('P') and not exported.IsOrganizationOnDuty(2,1))
voice=false;fresh();assert(not c('Radio',5,'shared').ok)
print('G5 server mock: /f privacy and spam, durable duty, radio grants, public channel, service credentials, GPS/panic, ACL, notices, stale revision, disconnect and SQL outage')
