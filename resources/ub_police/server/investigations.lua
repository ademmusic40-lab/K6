-- G6.6: RP investigation register. SQL case revision + active membership protect every write.
local C=UBPolice.investigations
local ready=false
local locks,rate,epochs={},{},{}
local function int(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
local function id(v)return int(v,1,9007199254740991)end
local function clean(v,min,max)
 if type(v)~='string' or #v>max or v:find('[<>^%c]') then return nil end
 v=v:match('^%s*(.-)%s*$');return #v>=min and v or nil
end
local function pdata(s)local p=exports.qbx_core:GetPlayer(s);return p and p.PlayerData end
local function cid(s)local p=pdata(s);return p and type(p.citizenid)=='string' and #p.citizenid<=50 and #p.citizenid>0 and p.citizenid or nil end
local function same(s,a,e)return a~=nil and cid(s)==a and (epochs[s] or 0)==e end
local function alive(s)
 local p=pdata(s);local m=p and p.metadata or {};local ped=GetPlayerPed(s)
 return p and m.isdead~=true and m.inlaststand~=true and ped~=0 and GetEntityHealth(ped)>0 and GetPlayerRoutingBucket(s)==0 and ped or nil
end
local function rpName(v)
 local ok,info=pcall(function()return type(v)=='table' and v or json.decode(v or '{}')end)
 if ok and type(info)=='table' then return clean(tostring(info.firstname or '')..' '..tostring(info.lastname or ''),2,100)end
end
local function auth(s,a,e,feature,org)
 if not same(s,a,e) or not alive(s) or UBPoliceIsJailed(s) or UBPoliceCustodyRestrained(s) then return nil end
 local ok,y,o=pcall(function()return exports.ub_core:IsOrganizationOnDuty(s,org,feature)end)
 if ok and y==true and type(o)=='table' and o.kind=='police' and tonumber(o.enabled)==1 and int(tonumber(o.id),1,2147483647) and (not org or org==tonumber(o.id)) and same(s,a,e) then return tonumber(o.id)end
end
local function access(s,a,e,expected)
 if not ready then return nil end
 local manage=auth(s,a,e,'case_manage',expected)
 local investigate=auth(s,a,e,'investigate',manage or expected)
 local org=manage or investigate
 if not org then return nil end
 return {org=org,manage=manage~=nil,investigate=investigate~=nil,evidence=auth(s,a,e,'evidence',org)~=nil}
end
function UBPoliceInvestigationPermissions(s)
 local a=cid(s);local x=access(s,a,epochs[s] or 0)
 if not x then return {}end
 local r={};if x.investigate then r[#r+1]='investigate' end;if x.manage then r[#r+1]='case_manage' end;if x.evidence then r[#r+1]='evidence' end;return r
end
local function bad(m)return {ok=false,message=m or 'Radnja nije potvrđena.'}end
local function good(m,r)r=r or {};r.ok=true;r.message=m;return r end
local function register(n,fn)
 lib.callback.register('ub_police:server:'..n,function(src,d)
  if not ready then return bad('Kriminalistički registar još nije spreman.')end
  local a=cid(src);local e=epochs[src] or 0;local now=GetGameTimer()
  if not a or locks[a] or rate[src] and now-rate[src]<C.requestCooldownMs then return bad('Sačekaj prije nove radnje.')end
  locks[a]=true;rate[src]=now
  local ok,r=pcall(fn,src,a,e,d);locks[a]=nil
  if not ok then print('[UB G6.6] '..tostring(r));return bad('Radnja nije potvrđena; osvježi predmet prije ponavljanja.')end
  return same(src,a,e) and r or bad('Sesija promijenjena.')
 end)
end
local cols='id,org_id,title,description,offense_code,offense_label,priority,status,assigned_cid,assigned_name,created_at,updated_at,revision,outcome,close_reason'
local function caseRead(src,a,e,caseId,expected)
 if not id(caseId) then return nil end
 local x=access(src,a,e,expected);if not x then return nil end
 local r=MySQL.single.await('SELECT '..cols..' FROM ub_police_investigations WHERE id=? AND org_id=? AND (?=1 OR assigned_cid=?)',{caseId,x.org,x.manage and 1 or 0,a})
 if not r then return nil end
 x=access(src,a,e,x.org)
 if not x or not x.manage and r.assigned_cid~=a then return nil end
 local confirmed=MySQL.scalar.await('SELECT id FROM ub_police_investigations WHERE id=? AND org_id=? AND revision=? AND (?=1 OR assigned_cid=?)',{caseId,x.org,r.revision,x.manage and 1 or 0,a})
 if not id(tonumber(confirmed)) or not same(src,a,e) then return nil end
 return r,x
end
local function publicCase(r,a,x)
 return {id=r.id,title=r.title,description=r.description,offenseCode=r.offense_code,offenseLabel=r.offense_label,
 priority=r.priority,status=r.status,assignedName=r.assigned_name,mine=r.assigned_cid==a,revision=r.revision,
 outcome=r.outcome,closeReason=r.close_reason,updatedAt=r.updated_at,
 canWrite=x.manage or x.investigate and r.assigned_cid==a,canManage=x.manage,canEvidence=x.evidence}
end
register('invList',function(src,a,e,d)
 d=type(d)=='table' and d or {};local state=d.status or 'all';local before=d.before or 0
 if not ({all=true,open=true,review=true,closed=true})[state] or not int(before,0,9007199254740991) then return bad()end
 local x=access(src,a,e);if not x then return bad('Nemaš kriminalističko ovlaštenje na dužnosti.')end
 local rows=MySQL.query.await('SELECT '..cols..[[ FROM ub_police_investigations WHERE org_id=? AND (?=1 OR assigned_cid=?) AND (?='all' OR status=?) AND (?=0 OR id<?) ORDER BY id DESC LIMIT ?]],{x.org,x.manage and 1 or 0,a,state,state,before,before,C.listLimit})
 if type(rows)~='table' then return bad('Registar nedostupan.')end
 local y=access(src,a,e,x.org);if not y or x.manage and not y.manage then return bad('Ovlaštenje promijenjeno.')end
 local out={};for _,r in ipairs(rows)do if y.manage or r.assigned_cid==a then out[#out+1]=publicCase(r,a,y)end end
 return good(nil,{rows=out,canCreate=y.investigate or y.manage,next=#rows==C.listLimit and tonumber(rows[#rows].id) or nil})
end)
register('invCreate',function(src,a,e,d)
 if type(d)~='table' or not int(d.priority,1,3) then return bad('Odaberi prioritet.')end
 local title,desc=clean(d.title,5,90),clean(d.description,5,240)
 local offense=type(d.code)=='string' and UBPolice.justice.crimes[d.code] or nil
 local x=access(src,a,e);local p=pdata(src);local name=p and rpName(p.charinfo)
 if not title or not desc or not offense or not x or not name then return bad('Potrebni su RP naslov, kategorija, opis i ovlaštenje.')end
 local t=os.time()
 local previous=MySQL.scalar.await('SELECT MAX(created_at) FROM ub_police_investigations WHERE created_by=?',{a})
 if tonumber(previous) and t-tonumber(previous)<C.createCooldown then return bad('Sačekaj prije otvaranja novog predmeta.')end
 if (tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM ub_police_investigations WHERE org_id=? AND status IN('open','review')",{x.org})) or 30)>=30 then return bad('Organizacija ima previše aktivnih predmeta.')end
 if not access(src,a,e,x.org) then return bad('Ovlaštenje promijenjeno.')end
 t=os.time()
 local n=MySQL.insert.await([[INSERT INTO ub_police_investigations(org_id,title,description,offense_code,offense_label,priority,created_by,assigned_cid,assigned_name,created_at,updated_at)
 SELECT o.id,?,?,?,?,?,m.citizenid,m.citizenid,?,?,?
 FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no
 JOIN ub_organizations o ON o.id=m.org_id JOIN ub_org_duty_shifts s ON s.org_id=o.id AND s.citizenid=m.citizenid AND s.active_slot=1
 LEFT JOIN ub_org_ops h ON h.org_id=o.id WHERE o.id=? AND m.citizenid=? AND o.kind='police' AND o.enabled=1 AND s.last_seen_at>=?
 AND (((COALESCE(h.investigate_mask,1020) | COALESCE(h.case_manage_mask,1016)) & (1 << (m.rank_no-1)))<>0)]],{title,desc,d.code,offense.label,d.priority,name,t,t,x.org,a,t-25})
 if not id(tonumber(n)) then return bad('Otvaranje nije potvrđeno.')end
 return good(('Predmet #%s otvoren. Ovo nije presuda.'):format(n),{id=n})
end)
register('invDetail',function(src,a,e,d)
 local r,x=caseRead(src,a,e,d);if not r then return bad('Predmet nije dostupan tvojoj organizaciji/rangu.')end
 return good(nil,{case=publicCase(r,a,x)})
end)
-- Only fixed SELECT projections. No arbitrary client table, SQL or citizenid input.
local sections={
 notes=[[SELECT n.id,n.kind,n.body,n.x,n.y,n.z,n.created_at,p.charinfo AS author_json FROM ub_police_investigation_notes n LEFT JOIN players p ON p.citizenid=n.author_cid WHERE n.investigation_id=? AND (?=0 OR n.id<?) ORDER BY n.id DESC LIMIT ?]],
 subjects=[[SELECT n.id,n.subject_name,n.check_id,n.role,n.reason,n.active_slot,n.withdraw_reason,n.created_at FROM ub_police_investigation_subjects n WHERE n.investigation_id=? AND (?=0 OR n.id<?) ORDER BY n.id DESC LIMIT ?]],
 links=[[SELECT n.id,n.source_kind,n.source_id,n.summary,n.reason,n.created_at FROM ub_police_investigation_links n WHERE n.investigation_id=? AND (?=0 OR n.id<?) ORDER BY n.id DESC LIMIT ?]],
 evidence=[[SELECT n.id,n.evidence_id,n.kind,n.item_name,n.quantity,n.status,n.last_reason,n.updated_at,p.charinfo AS author_json FROM ub_police_investigation_evidence n LEFT JOIN players p ON p.citizenid=n.last_by WHERE n.investigation_id=? AND (?=0 OR n.id<?) ORDER BY n.id DESC LIMIT ?]],
 history=[[SELECT n.id,n.revision,n.action,n.reference_id,n.category,n.detail,n.created_at,p.charinfo AS author_json FROM ub_police_investigation_events n LEFT JOIN players p ON p.citizenid=n.actor_cid WHERE n.investigation_id=? AND (?=0 OR n.id<?) ORDER BY n.id DESC LIMIT ?]]
}
register('invSection',function(src,a,e,d)
 if type(d)~='table' or type(d.section)~='string' or not sections[d.section] or not int(d.before or 0,0,9007199254740991) then return bad()end
 local r,x=caseRead(src,a,e,d.id);if not r then return bad('Predmet nije dostupan.')end
 local before=d.before or 0
 local rows=MySQL.query.await(sections[d.section],{r.id,before,before,C.detailLimit})
 if type(rows)~='table' then return bad()end
 local latest,y=caseRead(src,a,e,d.id,x.org);if not latest or latest.revision~=r.revision then return bad('Predmet je promijenjen, osvježi prikaz.')end
 for _,v in ipairs(rows)do if v.author_json~=nil then v.authorName=rpName(v.author_json) or 'Službenik';v.author_json=nil end end
 return good(nil,{rows=rows,case=publicCase(latest,a,y),next=#rows==C.detailLimit and tonumber(rows[#rows].id) or nil})
end)
register('invEvidenceCandidates',function(src,a,e,d)
 if type(d)~='table' or not id(d.custody) then return bad('Unesi broj hapšenja.')end
 local r,x=caseRead(src,a,e,d.id)
 if not r or r.status~='open' or not x.evidence then return bad('Nemaš ovlaštenje za dokazni registar.')end
 local rows=MySQL.query.await([[SELECT e.id,e.kind,e.item_name,e.quantity FROM ub_police_evidence e
 JOIN ub_police_custody c ON c.id=e.custody_id LEFT JOIN ub_police_investigation_evidence v ON v.evidence_id=e.id
 WHERE c.id=? AND c.org_id=? AND c.arrest_state='completed' AND e.status='completed' AND v.id IS NULL ORDER BY e.id LIMIT ?]],{d.custody,x.org,C.evidenceLimit})
 local latest,y=caseRead(src,a,e,d.id,x.org)
 if type(rows)~='table' or not latest or latest.revision~=r.revision or not y.evidence then return bad('Evidencija promijenjena.')end
 return good(nil,{rows=rows,case=publicCase(latest,a,y)})
end)
local actions={note=true,subject=true,withdraw_subject=true,link=true,evidence_attach=true,evidence_state=true,assign=true,submit=true,close=true,reopen=true}
register('invWrite',function(src,a,e,d)
 if type(d)~='table' or not id(d.id) or not id(d.revision) or type(d.action)~='string' or not actions[d.action] then return bad()end
 local why=clean(d.note,5,240);local ref=d.ref or 0;local kind=type(d.kind)=='string' and d.kind or ''
 if not why or not int(ref,0,9007199254740991) or #kind>24 or kind:find('[<>^%c]') then return bad('Potreban je RP razlog i ispravan zapis.')end
 local r,x=caseRead(src,a,e,d.id)
 if not r or tonumber(r.revision)~=d.revision then return bad('Predmet je promijenjen, osvježi prikaz.')end
 local action=d.action;local name,target='', '';local px,py,pz=0,0,0
 if ({assign=true,submit=true,reopen=true,close=true,note=true})[action] then ref=0 end
 if ({assign=true,submit=true,reopen=true,withdraw_subject=true,evidence_attach=true})[action] then kind='' end
 if ({note=true,subject=true,withdraw_subject=true,link=true,evidence_attach=true,submit=true})[action] and r.status~='open' then return bad('Predmet nije otvoren.')end
 if action=='note' then
  if not C.noteKinds[kind] then return bad('Odaberi vrstu bilješke.')end
  if kind=='scene' then local p=alive(src);if not p then return bad()end;local v=GetEntityCoords(p);if not v or math.abs(v.x)>=10000 or math.abs(v.y)>=10000 or math.abs(v.z)>=3000 then return bad('Lokacija nije potvrđena.')end;px,py,pz=v.x,v.y,v.z end
 elseif action=='subject' then
  if not id(ref) or not C.roles[kind] then return bad('Potreban broj provjere i uloga.')end
  local row=MySQL.single.await([[SELECT p.charinfo FROM ub_police_checks c JOIN players p ON p.citizenid=c.subject_cid
   WHERE c.id=? AND c.org_id=? AND c.status='completed' AND c.action IN('identify','documents') AND c.result_summary LIKE 'identity_verified=true;%' AND c.finished_at>=?]],{ref,x.org,os.time()-C.verifiedCheckAge})
  name=row and rpName(row.charinfo);if not name then return bad('Potreban je potvrđen fizički identitet iz tvoje org (do 24 h).')end
 elseif action=='link' then if not id(ref) or not C.linkKinds[kind] then return bad('Odaberi valjan izvor.')end
 elseif action=='withdraw_subject' then if not id(ref) then return bad()end
 elseif action=='evidence_attach' or action=='evidence_state' then
  if not x.evidence or not id(ref) then return bad('Nemaš ovlaštenje za dokaze.')end
  if action=='evidence_state' and (not ({secured=true,archived=true,disposal_recorded=true})[kind] or kind=='disposal_recorded' and not x.manage) then return bad('Zabranjena promjena dokaza.')end
 elseif action=='assign' then
  if not x.manage or not int(d.target,1,65535) then return bad('Potrebno ovlaštenje upravljanja i ID istražitelja.')end
  local p=pdata(d.target);target=p and p.citizenid;name=p and rpName(p.charinfo)
  if not name or not auth(d.target,target,epochs[d.target] or 0,'investigate',x.org) then return bad('Istražitelj mora biti na dužnosti u istoj MUP organizaciji.')end
 elseif action=='close' then if r.status~='review' then return bad('Predmet prvo predaj na pregled.')end;if not x.manage or not C.outcomes[kind] then return bad('Ovlaštenje za zaključivanje i ishod su obavezni.')end
 elseif action=='reopen' then if r.status=='open' then return bad('Predmet je već otvoren.')end;if not x.manage then return bad('Nemaš ovlaštenje za ponovno otvaranje.')end
 end
 local y=access(src,a,e,x.org)
 if not y or not (y.manage or y.investigate and r.assigned_cid==a) or (action=='evidence_attach' or action=='evidence_state') and not y.evidence or (action=='assign' or action=='close' or action=='reopen' or action=='evidence_state' and kind=='disposal_recorded') and not y.manage then return bad('Ovlaštenje promijenjeno.')end
 if action=='close' then
  local count=MySQL.scalar.await("SELECT COUNT(*) FROM ub_police_investigation_evidence WHERE investigation_id=? AND status='secured'",{d.id})
  if tonumber(count)~=0 then return bad('Prvo arhiviraj aktivne dokaze iz predmeta.')end
  if not auth(src,a,e,'case_manage',x.org) then return bad('Ovlaštenje promijenjeno.')end
 end
 if action=='assign' and not auth(d.target,target,epochs[d.target] or 0,'investigate',x.org) then return bad('Istražitelj više nije dostupan.')end
 -- Sample the current server location again immediately before persisting the scene note.
 if action=='note' and kind=='scene' then local p=alive(src);if not p then return bad()end;local v=GetEntityCoords(p);if not v or math.abs(v.x)>=10000 or math.abs(v.y)>=10000 or math.abs(v.z)>=3000 then return bad()end;px,py,pz=v.x,v.y,v.z end
 MySQL.query.await('CALL ub_inv_write(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)',{d.id,d.revision,x.org,a,action,ref,kind,why,name,target,px,py,pz,os.time(),C.verifiedCheckAge})
 local ev=MySQL.single.await('SELECT id FROM ub_police_investigation_events WHERE investigation_id=? AND revision=? AND actor_cid=? AND action=?',{d.id,d.revision+1,a,action})
 if not ev then return bad('Ishod nije potvrđen; osvježi predmet.')end
 return good('Promjena evidentirana.',{id=d.id,revision=d.revision+1})
end)
-- Called only by G6.3 after the existing confirmed-identity/record gate.
-- The same organization and investigation assignment/manager access are still required.
function UBPoliceInvestigationSummary(src,subject,org)
 local a=cid(src);local e=epochs[src] or 0
 local ok,r=pcall(function()
  local x=access(src,a,e,org);if not x then return nil end
  local rows=MySQL.query.await([[SELECT i.id,i.title,i.status,s.role FROM ub_police_investigation_subjects s JOIN ub_police_investigations i ON i.id=s.investigation_id
   WHERE s.subject_cid=? AND s.active_slot=1 AND i.org_id=? AND i.status IN('open','review') AND (?=1 OR i.assigned_cid=?) ORDER BY i.id DESC LIMIT 20]],{subject,x.org,x.manage and 1 or 0,a})
  local y=access(src,a,e,org)
  if not y or x.manage and not y.manage or type(rows)~='table' then return nil end
  return rows
 end)
 return ok and r or nil
end
AddEventHandler('playerDropped',function()local src=source;epochs[src]=(epochs[src] or 0)+1;rate[src]=nil end)
CreateThread(function()
 while not ready do
  local ok,v=pcall(MySQL.scalar.await,'SELECT COUNT(*) FROM ub_police_investigations')
  ready=ok and v~=nil
  if not ready then Wait(5000)end
 end
end)
