-- Actual G6.6 callbacks with deterministic SQL/ACL fixtures. The procedure model is not MariaDB.
local cb,threads,events={},{},{}
local clock,t=10000,1700000000
os.time=function()return t end
local people={
 [1]={citizenid='INV',charinfo={firstname='Emir',lastname='Istražitelj'}},
 [2]={citizenid='MAN',charinfo={firstname='Amir',lastname='Inspektor'}},
 [3]={citizenid='OTHER',charinfo={firstname='Drugi',lastname='MUP'}},
 [4]={citizenid='CIV',charinfo={firstname='Civil',lastname='Test'}},
 [5]={citizenid='INV2',charinfo={firstname='Sara',lastname='Istražitelj'}},
 [6]={citizenid='EONLY',charinfo={firstname='Dokaz',lastname='Službenik'}}
}
local perms={[1]={investigate=true,evidence=true},[2]={investigate=true,case_manage=true,evidence=true},[3]={investigate=true,case_manage=true,evidence=true},[4]={},[5]={investigate=true},[6]={evidence=true}}
local duty={[1]=true,[2]=true,[3]=true,[5]=true,[6]=true}
local orgs={[1]=1,[2]=1,[3]=2,[5]=1,[6]=1}
local bucket={}
function GetGameTimer()return clock end
function GetPlayerPed(src)return people[src] and src or 0 end
function GetEntityHealth()return 100 end
function GetPlayerRoutingBucket(s)return bucket[s] or 0 end
function GetEntityCoords()return {x=125,y=250,z=30}end
function CreateThread(f)threads[#threads+1]=f end
function AddEventHandler(n,f)events[n]=f end
function Wait()end
function UBPoliceIsJailed()return false end
function UBPoliceCustodyRestrained()return false end
exports={qbx_core={GetPlayer=function(_,s)return people[s] and {PlayerData=people[s]}end},
 ub_core={IsOrganizationOnDuty=function(_,s,org,feature)return duty[s] and perms[s][feature] and (not org or org==orgs[s]),{kind='police',enabled=1,id=orgs[s]}end}}
lib={callback={register=function(n,f)cb[n]=f end}}
json={decode=function()return {firstname='Test',lastname='Identity'}end}
local cases,notes,subjects,links,evidence,history={},{},{},{},{},{}
local function has(q,x)return q:find(x,1,true)~=nil end
local function copy(r)local x={};for k,v in pairs(r)do x[k]=v end;return x end
local function citizen(a)for s,p in pairs(people)do if p.citizenid==a then return s end end end
local function current(id,org,manage,actor)local r=cases[id];return r and r.org_id==org and (manage==1 or r.assigned_cid==actor) and r or nil end
local function event(r,action,actor,ref,kind,why)
 history[#history+1]={id=#history+1,investigation_id=r.id,revision=r.revision,action=action,actor=actor,reference_id=ref~=0 and ref or nil,category=kind,detail=why,author_json=people[citizen(actor)].charinfo}
end
local function fixtureWrite(p)
 assert(#p==15)
 local caseId,rev,org,actor,action,ref,kind,why,name,target,x,y,z,now,age=table.unpack(p)
 local r=cases[caseId];local s=citizen(actor)
 assert(r and r.org_id==org and r.revision==rev and duty[s] and orgs[s]==org)
 local m,i,e=perms[s].case_manage,perms[s].investigate,perms[s].evidence
 assert(m or i and r.assigned_cid==actor)
 if ({note=true,subject=true,withdraw_subject=true,link=true,evidence_attach=true,submit=true})[action] then assert(r.status=='open')end
 if action=='note' then
  assert(kind~='scene' or x==125 and y==250 and z==30);notes[#notes+1]={id=#notes+1,investigation_id=caseId,kind=kind,body=why,x=kind=='scene' and x or nil,y=kind=='scene' and y or nil,z=kind=='scene' and z or nil,author_json=people[s].charinfo}
 elseif action=='subject' then
  assert(ref==9 and org==1 and name=='Test Identity' and age==86400)
  for _,v in ipairs(subjects)do assert(not(v.investigation_id==caseId and v.role==kind and v.active_slot==1))end
  subjects[#subjects+1]={id=#subjects+1,investigation_id=caseId,subject_name=name,subject_cid='CIV',check_id=ref,role=kind,reason=why,active_slot=1}
 elseif action=='withdraw_subject' then
  local v=subjects[ref];assert(v and v.investigation_id==caseId and v.active_slot==1);v.active_slot=nil;v.withdraw_reason=why
 elseif action=='link' then
  assert(org==1 and kind=='warrant' and ref==100)
  for _,v in ipairs(links)do assert(not(v.investigation_id==caseId and v.source_kind==kind and v.source_id==ref))end
  links[#links+1]={id=#links+1,investigation_id=caseId,source_kind=kind,source_id=ref,summary='Test warrant',reason=why}
 elseif action=='evidence_attach' then
  assert(e and ref==10 or e and ref==11);assert(not evidence[ref])
  evidence[ref]={id=ref,investigation_id=caseId,evidence_id=ref,kind=ref==10 and 'item' or 'cash',item_name=ref==10 and 'weed_bag' or 'cash',quantity=1,status='secured',last_reason=why}
 elseif action=='evidence_state' then
  local v=evidence[ref];assert(e and v and v.investigation_id==caseId and r.status~='closed')
  assert(v.status=='secured' and kind=='archived' or v.status=='archived' and kind=='secured' and r.status=='open' or v.status=='archived' and kind=='disposal_recorded' and m and v.kind=='item')
  v.status=kind;v.last_reason=why
 elseif action=='assign' then
  local z=citizen(target);assert(m and duty[z] and orgs[z]==org and perms[z].investigate and r.status~='closed')
  r.assigned_cid=target;r.assigned_name=name
 elseif action=='submit' then
  local ok=false;for _,v in ipairs(notes)do if v.investigation_id==caseId then ok=true end end;assert(ok);r.status='review'
 elseif action=='close' then
  assert(m and r.status=='review');for _,v in pairs(evidence)do assert(v.investigation_id~=caseId or v.status~='secured')end;r.status='closed';r.outcome=kind;r.close_reason=why
 elseif action=='reopen' then
  assert(m and r.status~='open');r.status='open';r.outcome=nil;r.close_reason=nil
 else error(action)end
 r.revision=r.revision+1;r.updated_at=now;event(r,action,actor,ref,kind,why)
 return {}
end
MySQL={
 scalar={await=function(q,p)
  if has(q,'COUNT(*) FROM ub_police_investigations')then return 0 end
  if has(q,'MAX(created_at)')then for _,r in pairs(cases)do if r.created_by==p[1] then return r.created_at end end;return nil end
  if has(q,'SELECT id FROM ub_police_investigations')then local r=current(p[1],p[2],p[4],p[5]);return r and r.revision==p[3] and r.id or nil end
  if has(q,'COUNT(*) FROM ub_police_investigation_evidence')then local n=0;for _,v in pairs(evidence)do if v.investigation_id==p[1] and v.status=='secured' then n=n+1 end end;return n end
  error(q)
 end},
 single={await=function(q,p)
  if has(q,'FROM ub_police_investigations WHERE id=')then local r=current(p[1],p[2],p[3],p[4]);return r and copy(r) or nil
  elseif has(q,'SELECT p.charinfo FROM ub_police_checks')then if p[1]==9 and p[2]==1 then return {charinfo='fixture'}end
  elseif has(q,'FROM ub_police_investigation_events WHERE investigation_id=')then for _,v in ipairs(history)do if v.investigation_id==p[1] and v.revision==p[2] and v.actor==p[3] and v.action==p[4] then return {id=v.id}end end
  else error(q)end
 end},
 insert={await=function(q,p)
  assert(has(q,'INSERT INTO ub_police_investigations') and #p==11)
  local id=#cases+1;local r={id=id,org_id=p[9],title=p[1],description=p[2],offense_code=p[3],offense_label=p[4],priority=p[5],assigned_cid=p[10],created_by=p[10],assigned_name=p[6],created_at=p[7],updated_at=p[8],status='open',revision=1}
  cases[id]=r;event(r,'create',p[10],0,'',p[1]);return id
 end},
 query={await=function(q,p)
  if has(q,'CALL ub_inv_write')then return fixtureWrite(p)end
  local out={}
  if has(q,'FROM ub_police_investigations WHERE org_id=')then
   for _,r in pairs(cases)do if current(r.id,p[1],p[2],p[3]) then out[#out+1]=copy(r)end end
  elseif has(q,'SELECT i.id,i.title,i.status,s.role')then
   for _,v in ipairs(subjects)do local r=cases[v.investigation_id];if v.subject_cid==p[1] and v.active_slot==1 and current(r.id,p[2],p[3],p[4]) and r.status~='closed' then out[#out+1]={id=r.id,title=r.title,status=r.status,role=v.role}end end
  elseif has(q,'FROM ub_police_evidence e')then
   if p[1]==7 and p[2]==1 then for id=10,11 do if not evidence[id] then out[#out+1]={id=id,kind=id==10 and 'item' or 'cash',item_name=id==10 and 'weed_bag' or 'cash',quantity=1}end end end
  else
   local source=has(q,'FROM ub_police_investigation_notes') and notes or has(q,'FROM ub_police_investigation_subjects') and subjects or has(q,'FROM ub_police_investigation_links') and links or has(q,'FROM ub_police_investigation_evidence') and evidence or has(q,'FROM ub_police_investigation_events') and history
   assert(source,q);for _,v in pairs(source)do if v.investigation_id==p[1] then local r=copy(v);r.subject_cid=nil;r.actor=nil;out[#out+1]=r end end
  end
  return out
 end}
}
dofile('resources/ub_police/config.lua');dofile('resources/ub_police/server/investigations.lua')
local function c(src,n,d)clock=clock+1000;return cb['ub_police:server:'..n](src,d)end
assert(not c(1,'invList').ok);threads[1]()
assert(#UBPoliceInvestigationPermissions(1)==2 and #UBPoliceInvestigationPermissions(4)==0 and #UBPoliceInvestigationPermissions(6)==0)
local create={title='Test kriminalistički predmet',description='RP okolnosti slučaja',priority=2,code='theft'}
assert(not c(4,'invCreate',create).ok);assert(not c(6,'invCreate',create).ok)
local q=c(1,'invCreate',create);assert(q.ok and q.id==1)
assert(not c(1,'invCreate',create).ok)
assert(not c(3,'invDetail',1).ok and not c(5,'invDetail',1).ok)
local detail=c(2,'invDetail',1);assert(detail.ok and detail.case.canManage and not detail.case.assigned_cid)
assert(c(1,'invDetail',1).case.mine)
local function write(src,act,d,rev)
 d=d or {};d.id=1;d.revision=rev or cases[1].revision;d.action=act;d.note=d.note or 'RP razlog promjene';return c(src,'invWrite',d)
end
assert(not write(1,'note',{kind='scene'},99).ok)
assert(not write(5,'note',{kind='scene'}).ok)
bucket[1]=1;assert(not write(1,'note',{kind='scene'}).ok);bucket[1]=0
assert(write(1,'note',{kind='scene',x=900,y=900,z=900}).ok and notes[1].x==125)
assert(not write(1,'subject',{ref=8,kind='suspect'}).ok)
assert(write(1,'subject',{ref=9,kind='suspect'}).ok)
assert(#UBPoliceInvestigationSummary(1,'CIV',1)==1 and UBPoliceInvestigationSummary(3,'CIV',1)==nil)
assert(not write(1,'subject',{ref=9,kind='suspect'}).ok)
assert(write(1,'withdraw_subject',{ref=1}).ok and #UBPoliceInvestigationSummary(1,'CIV',1)==0)
assert(write(1,'subject',{ref=9,kind='witness'}).ok)
assert(write(1,'link',{kind='warrant',ref=100}).ok and not write(1,'link',{kind='warrant',ref=100}).ok)
assert(not c(3,'invEvidenceCandidates',{id=1,custody=7}).ok)
assert(#c(1,'invEvidenceCandidates',{id=1,custody=7}).rows==2)
assert(write(1,'evidence_attach',{ref=10}).ok and not write(1,'evidence_attach',{ref=10}).ok)
assert(write(1,'evidence_attach',{ref=11}).ok)
assert(not write(1,'evidence_state',{ref=10,kind='disposal_recorded'}).ok)
assert(write(1,'evidence_state',{ref=10,kind='archived'}).ok)
assert(write(1,'submit').ok and cases[1].status=='review')
assert(not write(1,'note',{kind='lead'}).ok and not write(1,'close',{kind='resolved'}).ok)
assert(not write(2,'close',{kind='resolved'}).ok) -- cash still secured
assert(write(2,'evidence_state',{ref=11,kind='archived'}).ok)
assert(not write(2,'evidence_state',{ref=11,kind='disposal_recorded'}).ok)
assert(write(2,'evidence_state',{ref=10,kind='disposal_recorded'}).ok)
assert(write(2,'close',{kind='referred'}).ok and cases[1].status=='closed')
assert(not write(1,'note',{kind='lead'}).ok and #UBPoliceInvestigationSummary(1,'CIV',1)==0)
assert(write(2,'reopen').ok)
assert(not write(2,'assign',{target=3}).ok)
assert(write(2,'assign',{target=5}).ok)
assert(not c(1,'invDetail',1).ok and c(5,'invDetail',1).ok)
assert(not write(5,'evidence_attach',{ref=10}).ok)
local h=c(2,'invSection',{id=1,section='history'});assert(h.ok and #h.rows==cases[1].revision and not h.rows[1].author_json and h.rows[1].authorName)
assert(not c(2,'invSection',{id=1,section='players'}).ok)
duty[5]=false;assert(not c(5,'invDetail',1).ok)
print('G6.6 server mock: scoped cases, rank/duty, stale revisions, server scene coordinates, verified roles/correction, source linking, evidence no replay/cash disposition, review/close/reopen, reassignment, redacted dossier/history')
