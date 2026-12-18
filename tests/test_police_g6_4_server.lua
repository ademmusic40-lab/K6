-- Execute actual dispatch callbacks with a deterministic SQL/native mock, not a real database.
local cb,threads,events,exportsMap,notices={},{},{},{},{}
local players={[1]={citizenid='cit-a'},[2]={citizenid='cop-a'},[3]={citizenid='cop-b'},[4]={citizenid='cit-b'}}
local duty={[2]=true,[3]=true};local ranks={[2]=4,[3]=2};local orgs={[2]=1,[3]=1}
local bucket,positions={}, {[1]={x=100,y=200,z=30},[2]={x=200,y=200,z=30},[3]={x=100,y=200,z=30},[4]={x=105,y=200,z=30}}
local tick,clock=0,1700000000
os.time=function()return clock end
function GetGameTimer()return tick end
function GetPlayerRoutingBucket(src)return bucket[src] or 0 end
function GetPlayerPed(src)return players[src] and src or 0 end
function GetEntityHealth()return 100 end
function GetEntityCoords(src)return positions[src]end
function GetPlayers()local a={};for s in pairs(players)do a[#a+1]=tostring(s)end;return a end
function CreateThread(f)threads[#threads+1]=f end
function Wait()coroutine.yield()end
function AddEventHandler(n,f)events[n]=f end
function TriggerClientEvent(n,src,d)assert(n=='ox_lib:notify');notices[#notices+1]=src end
local invoking
function GetInvokingResource()return invoking end
function UBPoliceIsJailed()return false end
exports=setmetatable({qbx_core={GetPlayer=function(_,s)return players[s] and {PlayerData=players[s]}end},
 ub_core={IsOrganizationOnDuty=function(_,s,_,f)
  return duty[s] and (f=='dispatch' or f=='warrant' and ranks[s]>=4),{id=orgs[s],kind='police',enabled=1}
 end}},{__call=function(_,n,f)exportsMap[n]=f end})
lib={callback={register=function(n,f)assert(not cb[n]);cb[n]=f end}}
json={decode=function()error('fixture uses decoded charinfo')end}
dofile('resources/ub_police/config.lua')
local calls,warrants,used={}, {},{}
local function has(q,x)return q:find(x,1,true)~=nil end
local function active(r)return r and (r.status=='open' or r.status=='assigned') and r.expires_at>clock end
local function copy(r)local a={};for k,v in pairs(r)do a[k]=v end;return a end
MySQL={query={await=function(q,p)
 if has(q,'SELECT id,severity,reason,expires_at') then
  if p[1]=='db-fail' then error('offline')end
  for _,w in ipairs(warrants)do if w.subject==p[1] and w.status=='active' and w.expires_at>clock then return {{id=w.id,severity=w.severity,reason=w.reason,expires_at=w.expires_at}}end end;return {}
 elseif has(q,'SELECT id,org_id,subject_name')then
  local a={};for _,w in ipairs(warrants)do if w.status=='active' and w.expires_at>clock then a[#a+1]=copy(w);a[#a].subject=nil end end;return a
 elseif has(q,'AS mine')then
  local a={};for _,r in ipairs(calls)do if active(r) then a[#a+1]={id=r.id,message=r.message,status=r.status,expires_at=r.expires_at,mine=r.assigned_cid==p[1] and r.assigned_org==p[2] and 1 or 0}end end;return a
 elseif has(q,'SELECT id,assigned_cid,assigned_org')then local a={};for _,r in ipairs(calls)do if r.status=='assigned' then a[#a+1]=copy(r)end end;return a
 else error(q)end
end},single={await=function(q,p)
 if has(q,'SELECT c.subject_cid,p.charinfo')then
  if p[1]==10 or p[1]==11 then assert(p[2]==1);return {subject_cid='cit-a',charinfo={firstname='Emir',lastname='Test'}}end
 elseif has(q,'SELECT id,message,status,expires_at')then
  for _,r in ipairs(calls)do if active(r) and r.caller==p[1] then return {id=r.id,message=r.message,status=r.status,expires_at=r.expires_at}end end
 elseif has(q,'SELECT id,x,y,z')then
  local r=calls[p[1]];if active(r) and r.status=='assigned' and r.assigned_cid==p[2] and r.assigned_org==p[3] then return {id=r.id,x=r.x,y=r.y,z=r.z}end
 else error(q)end
end},scalar={await=function(q,p)
 assert(has(q,'MAX(created_at)'));local max;for _,r in ipairs(calls)do if r.caller==p[1] then max=math.max(max or 0,r.created_at)end end;return max
end},update={await=function(q,p)
 p=p or {}
 if has(q,"SET status='expired'")then
  local rows=has(q,'ub_police_warrants') and warrants or calls
  for _,r in ipairs(rows)do if r.expires_at<=clock and (r.status=='active' or r.status=='open' or r.status=='assigned')then r.status='expired' end end;return 0
 elseif has(q,'INSERT IGNORE INTO ub_police_warrants')then
  assert(#p==12 and p[2]=='cop-a' and p[3]=='Emir Test' and p[10]=='cit-a')
  if used[p[8]]then return 0 end
  for _,r in ipairs(warrants)do if r.subject==p[10] and r.status=='active' then return 0 end end
  used[p[8]]=true;warrants[#warrants+1]={id=#warrants+1,org_id=p[1],subject_name=p[3],severity=p[4],reason=p[5],expires_at=p[7],subject=p[10],status='active'};return 1
 elseif has(q,'UPDATE ub_police_warrants SET status=\'cancelled\'')then
  local w=warrants[p[4]];if w and w.org_id==p[5] and w.status=='active' and w.expires_at>clock then w.status='cancelled';return 1 end;return 0
 elseif has(q,'INSERT IGNORE INTO ub_police_dispatch')then
  local crime=has(q,'(crime_ref,');local caller,ref
  if crime then ref=p[1]else caller=p[1]end
  for _,r in ipairs(calls)do if (caller and r.caller==caller and active(r)) or (ref and r.ref==ref) then return 0 end end
  calls[#calls+1]={id=#calls+1,caller=caller,ref=ref,message=p[2],x=p[3],y=p[4],z=p[5],created_at=p[6],expires_at=p[7],status='open'};return 1
 elseif has(q,"SET status='assigned'")then
  local r=calls[p[4]];if not active(r) or r.status~='open' then return 0 end
  for _,v in ipairs(calls)do if active(v) and v.status=='assigned' and v.assigned_cid==p[1] then return 0 end end
  r.status='assigned';r.assigned_cid=p[1];r.assigned_org=p[2];r.assigned_at=p[3];return 1
 elseif has(q,"SET status='open'")then
  if #p==1 then for _,r in ipairs(calls)do if active(r) and r.status=='assigned' then r.status='open';r.assigned_cid=nil;r.assigned_org=nil end end;return 0 end
  local r=calls[p[1]];if active(r) and r.status=='assigned' and r.assigned_cid==p[2] and r.assigned_org==p[3] then r.status='open';r.assigned_cid=nil;r.assigned_org=nil;return 1 end;return 0
 elseif has(q,"SET status='resolved'")then
  local r=calls[p[3]];if active(r) and r.status=='assigned' and r.assigned_cid==p[4] and r.assigned_org==p[5] then r.status='resolved';return 1 end;return 0
 elseif has(q,"SET status='cancelled'")then
  local r=calls[p[2]];if active(r) and r.status=='open' and r.caller==p[3] then r.status='cancelled';return 1 end;return 0
 else error(q)end
end}}
dofile('resources/ub_police/server/dispatch.lua')
local function c(src,n,d)tick=tick+1000;return cb['ub_police:server:'..n](src,d)end
assert(not c(1,'dispatchCall','Trebam pomoć').ok)
local sweep=coroutine.create(threads[1]);assert(coroutine.resume(sweep))
assert(#UBPoliceDispatchPermissions(2)==2 and #UBPoliceDispatchPermissions(3)==1 and #UBPoliceDispatchPermissions(1)==0)
assert(not c(1,'dispatchList').ok)
assert(not c(1,'dispatchCall','<fake>').ok)
bucket[1]=900;assert(not c(1,'dispatchCall','Pomoć policije').ok);bucket[1]=0
assert(c(1,'dispatchCall','Pomoć policije').ok)
assert(calls[1].x==100 and calls[1].y==200)
threads[2]();assert(#notices==2 and notices[1]~=1 and notices[2]~=1)
assert(not c(1,'dispatchCall','Još jedna dojava').ok)
assert(c(1,'dispatchOwn').row.id==1)
assert(not c(4,'dispatchCancel',1).ok)
local list=c(2,'dispatchList').rows;assert(#list==1 and not list[1].x and not list[1].caller)
local claim=c(2,'dispatchClaim',1);assert(claim.ok and claim.position.x==100)
assert(not c(3,'dispatchClaim',1).ok and not c(3,'dispatchGPS',1).ok and not c(1,'dispatchCancel',1).ok)
assert(not c(2,'dispatchResolve',{id=1,reason='Završena intervencija'}).ok)
assert(c(4,'dispatchCall','Druga dojava').ok)
assert(not c(2,'dispatchClaim',2).ok)
duty[2]=false;assert(coroutine.resume(sweep));assert(calls[1].status=='open')
assert(not c(2,'dispatchList').ok)
assert(c(3,'dispatchClaim',1).ok)
assert(c(3,'dispatchRelease',1).ok and calls[1].status=='open')
assert(c(3,'dispatchClaim',1).ok)
assert(c(3,'dispatchResolve',{id=1,reason='Situacija smirena'}).ok)
assert(not c(3,'dispatchResolve',{id=1,reason='Ponovljena radnja'}).ok)
assert(c(4,'dispatchCancel',2).ok)
duty[2]=true
assert(not c(3,'warrantIssue',{checkId=10,severity=3,reason='Potvrđena krađa'}).ok)
assert(not c(2,'warrantIssue',{checkId=9,severity=3,reason='Potvrđena krađa'}).ok)
assert(not c(2,'warrantIssue',{checkId=10,severity=99,reason='Potvrđena krađa'}).ok)
assert(c(2,'warrantIssue',{checkId=10,severity=3,reason='Potvrđena krađa'}).ok)
assert(not c(2,'warrantIssue',{checkId=11,severity=3,reason='Potvrđena krađa'}).ok)
assert(UBPoliceWantedSnapshot('cit-a').status=='wanted' and UBPoliceWantedSnapshot('cit-b').status=='clear' and UBPoliceWantedSnapshot('db-fail').status=='unavailable')
assert(not c(1,'warrantList').ok)
assert(c(3,'warrantList').rows[1].canCancel==false)
assert(not c(3,'warrantCancel',{id=1,reason='Povlačenje potjernice'}).ok)
assert(c(2,'warrantCancel',{id=1,reason='Povlačenje potjernice'}).ok)
assert(not c(2,'warrantIssue',{checkId=10,severity=1,reason='Potvrđena krađa'}).ok)
assert(c(2,'warrantIssue',{checkId=11,severity=1,reason='Potvrđena krađa'}).ok)
clock=clock+1801;assert(coroutine.resume(sweep));assert(UBPoliceWantedSnapshot('cit-a').status=='clear')
assert(not exportsMap.CreateCrimeDispatch(1,'theft','test'))
invoking='ub_jobs';UBPolice.dispatch.crimeResources.ub_jobs=nil;assert(not exportsMap.CreateCrimeDispatch(1,'theft','test'))
UBPolice.dispatch.crimeResources.ub_jobs=true
assert(exportsMap.CreateCrimeDispatch(1,'theft','test') and not exportsMap.CreateCrimeDispatch(1,'theft','test'))
-- The SQL trigger itself is verified structurally; no claim of actual DB execution.
local f=assert(io.open('resources/ub_police/sql/ub_police_G6_4.sql'));local sql=f:read('*a');f:close()
assert(has(sql,"NEW.arrest_state='completed' AND OLD.arrest_state<>'completed'") and has(sql,'subject_cid=NEW.subject_cid') and has(sql,'created_at<NEW.arrested_at') and has(sql,'expires_at>NEW.arrested_at'))
print('G6.4 server mock: rank/duty gates, verified ID, one warrant/check, cancellation/expiry, redacted dispatch, claim contention, release/off-duty, arrival, private GPS, disabled/replay-safe crime API')
