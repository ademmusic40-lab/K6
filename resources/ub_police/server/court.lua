-- I: court cases remain anchored to the G6 police case, custody, duty, wallet and payday registries.
local C=UBPolice.court
local ready=false
local busy,rate,epochs,hearingTicks={},{},{},{}
local MAX=9007199254740991
local function int(v,l,h)return type(v)=='number' and v%1==0 and v>=l and v<=h end
local function id(v)return int(v,1,MAX)end
local function clean(v)
 if type(v)~='string' or #v>240 or v:find('[<>^%c]')then return nil end
 v=v:match('^%s*(.-)%s*$');return #v>=5 and v or nil
end
local function data(s)local p=exports.qbx_core:GetPlayer(s);return p and p.PlayerData end
local function cid(s)local p=data(s);return p and p.citizenid end
local function same(s,a,e)return a and cid(s)==a and (epochs[s] or 0)==e end
local function alive(s)
 local p=data(s);local m=p and p.metadata or {};local ped=GetPlayerPed(s)
 return p and ped~=0 and GetEntityHealth(ped)>0 and not m.isdead and not m.inlaststand
end
local function validSubject(s)return alive(s) and (GetPlayerRoutingBucket(s)==0 or GetPlayerRoutingBucket(s)==UBPolice.justice.jail.bucket)end
local function head(s)return IsPlayerAceAllowed(s,'ub.org.head')end
local function enabled()return ready and GetConvarInt('ub_court_enabled',0)==1 end
local function bad(m)return {ok=false,message=m or 'Radnja nije potvrđena.'}end
local function good(m,r)r=r or {};r.ok=true;r.message=m;return r end
local function say(s,m)TriggerClientEvent('ox_lib:notify',s,{title='UnitedBalkan | Pravosuđe',description=m})end
local function online(a)
 for _,v in ipairs(GetPlayers())do local s=tonumber(v);if cid(s)==a then return s end end
end
local function notify(a,m)local s=a and online(a);if s then say(s,m)end end
local staffWhere=[[EXISTS(SELECT 1 FROM ub_court_staff t JOIN ub_org_members m ON m.citizenid=t.citizenid AND m.org_id=t.org_id JOIN ub_organizations o ON o.id=t.org_id JOIN ub_org_duty_shifts s ON s.citizenid=m.citizenid AND s.org_id=o.id AND s.active_slot=1 WHERE t.citizenid=? AND t.role=? AND t.enabled=1 AND o.kind='justice' AND o.enabled=1 AND s.last_seen_at>=?)]]
local function staff(s,a,role)
 if cid(s)~=a or not alive(s) or GetPlayerRoutingBucket(s)~=0 or UBPoliceIsJailed(s) or UBPoliceCustodyRestrained(s)then return nil end
 local r=MySQL.single.await([[SELECT t.role,t.org_id FROM ub_court_staff t JOIN ub_org_members m ON m.citizenid=t.citizenid AND m.org_id=t.org_id JOIN ub_organizations o ON o.id=t.org_id WHERE t.citizenid=? AND t.enabled=1 AND o.kind='justice' AND o.enabled=1]],{a})
 if not r or role and r.role~=role then return nil end
 local ok,o=exports.ub_core:IsOrganizationOnDuty(s,tonumber(r.org_id),'duty')
 return ok==true and type(o)=='table' and o.kind=='justice' and cid(s)==a and r.role or nil
end
local function officer(s,a,r)
 if a~=r.officer_cid or not alive(s) or GetPlayerRoutingBucket(s)~=0 or UBPoliceIsJailed(s) or UBPoliceCustodyRestrained(s)then return false end
 local yes,o=exports.ub_core:IsOrganizationOnDuty(s,tonumber(r.org_id),'record')
 return yes==true and type(o)=='table' and o.kind=='police' and cid(s)==a
end
local cols=[[p.id,p.kind,p.offense_label,p.reason,p.fine_amount,p.fine_state,p.points_state,p.jail_total,p.jail_remaining,p.jail_active,p.court_state,p.created_at,p.officer_cid,p.org_id,p.subject_cid,r.status,r.revision,r.appeal_reason,r.judge_cid,r.lawyer_cid,r.lawyer_requested,r.hearing_at,r.attended_at,r.missed_online,r.decision,r.decision_reason,r.bond_state,r.bond_amount,r.bond_suspended,r.requested_by]]
local function row(n)
 if not id(n) then return nil end
 return MySQL.single.await('SELECT '..cols..' FROM ub_police_cases p LEFT JOIN ub_court_reviews r ON r.case_id=p.id WHERE p.id=?',{n})
end
local function roleFor(s,a,r)
 if a==r.subject_cid then return 'subject'end
 if a==r.judge_cid and staff(s,a,'judge')then return 'judge'end
 if (a==r.lawyer_cid or a==r.lawyer_requested) and staff(s,a,'lawyer')then return a==r.lawyer_cid and 'lawyer' or 'invited'end
 if r.status and officer(s,a,r)then return 'officer'end
 if staff(s,a,'judge') and r.status and not r.judge_cid and a~=r.officer_cid then return 'queue'end
end
local function public(r,role)
 return {id=tonumber(r.id),kind=r.kind,label=r.offense_label,policeReason=role~='queue' and role~='invited' and r.reason or nil,fine=tonumber(r.fine_amount),fineState=r.fine_state,points=r.points_state,jail=tonumber(r.jail_remaining),jailTotal=tonumber(r.jail_total),court=r.court_state,status=r.status,revision=tonumber(r.revision),appeal=role~='queue' and role~='invited' and r.appeal_reason or nil,role=role,hasLawyer=r.lawyer_cid~=nil,lawyerRequested=r.lawyer_requested~=nil,hearing=r.hearing_at~=nil,attended=r.attended_at~=nil,missed=tonumber(r.missed_online) or 0,decision=r.decision,decisionReason=r.decision_reason,bond=r.bond_state,bondAmount=tonumber(r.bond_amount) or 0,bondSuspended=tonumber(r.bond_suspended) or 0,createdAt=tonumber(r.created_at)}
end
local function register(k,f)
 lib.callback.register('ub_police:server:'..k,function(s,d)
  if not enabled()then return bad('Pravosuđe nije aktivno ili registar nije spreman.')end
  local a,e=cid(s),epochs[s] or 0;local now=GetGameTimer()
  rate[s]=rate[s] or {}
  if not a or busy[a] or rate[s][k] and now-rate[s][k]<C.cooldownMs then return bad('Sačekaj.')end
  busy[a]=true;rate[s][k]=now;local ok,r=pcall(f,s,a,e,d);busy[a]=nil
  if not ok then print('[UB I] '..tostring(r));return bad('Radnja nije potvrđena; osvježi registar.')end
  return same(s,a,e) and r or bad('Sesija promijenjena.')
 end)
end
local function append(q,params,actor,role)
 q=q..' AND '..staffWhere;params[#params+1]=actor;params[#params+1]=role;params[#params+1]=os.time()-120;return q,params
end
local function update(q,params,actor,role)
 if actor then q,params=append(q,params,actor,role)end
 return MySQL.update.await(q,params)==1
end
local function note(id,a,role,msg)
 return MySQL.insert.await('INSERT INTO ub_court_notes(case_id,author_cid,role,body,created_at) VALUES(?,?,?,?,?)',{id,a,role,msg,os.time()})
end
register('courtList',function(s,a,e)
 local r=staff(s,a)
 local mine=MySQL.query.await('SELECT '..cols..' FROM ub_police_cases p LEFT JOIN ub_court_reviews r ON r.case_id=p.id WHERE p.subject_cid=? ORDER BY (r.bond_state=\'refundable\') DESC,p.id DESC LIMIT 60',{a}) or {}
 local list={};for _,v in ipairs(mine)do list[#list+1]=public(v,'subject')end
 local tasks={}
 if r=='judge' then
  local q=MySQL.query.await('SELECT '..cols.." FROM ub_court_reviews r JOIN ub_police_cases p ON p.id=r.case_id WHERE r.status<>'final' AND (r.judge_cid IS NULL OR r.judge_cid=?) AND p.subject_cid<>? AND p.officer_cid<>? ORDER BY r.requested_at LIMIT 60",{a,a,a}) or {}
  if staff(s,a,'judge') then for _,v in ipairs(q)do tasks[#tasks+1]=public(v,v.judge_cid==a and 'judge' or 'queue')end end
 elseif r=='lawyer' then
  local q=MySQL.query.await('SELECT '..cols.." FROM ub_court_reviews r JOIN ub_police_cases p ON p.id=r.case_id WHERE r.status<>'final' AND (r.lawyer_cid=? OR r.lawyer_requested=?) ORDER BY r.requested_at LIMIT 60",{a,a}) or {}
  if staff(s,a,'lawyer')then for _,v in ipairs(q)do tasks[#tasks+1]=public(v,v.lawyer_cid==a and 'lawyer' or 'invited')end end
 end
 local probs=MySQL.query.await([[SELECT b.case_id,b.status,b.suspended_seconds,b.required_paydays,(SELECT COUNT(*) FROM ub_payday_runs y WHERE y.citizenid=b.subject_cid AND y.status='completed' AND y.hour_id>b.start_hour) AS received FROM ub_court_probation b WHERE b.subject_cid=? ORDER BY b.case_id DESC LIMIT 20]],{a}) or {}
 local breach={}
 if r=='judge' and staff(s,a,'judge')then breach=MySQL.query.await([[SELECT b.case_id,b.status,b.suspended_seconds,b.required_paydays,p.offense_label,(SELECT COUNT(*) FROM ub_payday_runs y WHERE y.citizenid=b.subject_cid AND y.status='completed' AND y.hour_id>b.start_hour) AS received FROM ub_court_probation b JOIN ub_police_cases p ON p.id=b.case_id WHERE b.status='review' AND b.subject_cid<>? AND p.officer_cid<>? ORDER BY b.case_id LIMIT 50]],{a,a})or {}end
 return good(nil,{mine=list,tasks=tasks,staff=r,admin=head(s),probation=probs,breach=breach})
end)
register('courtDetail',function(s,a,e,n)
 local r=row(n);if not r then return bad()end
 local role=roleFor(s,a,r);if not role then return bad('Nemaš pristup predmetu.')end
 local out=public(r,role)
 if r.status and role~='queue' and role~='invited' then
  local function name(a)
   if not a then return nil end
   local raw=MySQL.scalar.await('SELECT charinfo FROM players WHERE citizenid=?',{a})
   local ok,v=pcall(function()return type(raw)=='table' and raw or type(raw)=='string' and json.decode(raw) end)
   if ok and type(v)=='table' then return (tostring(v.firstname or '')..' '..tostring(v.lastname or '')):sub(1,100)end
   return 'Dodijeljena uloga'
  end
  out.judgeName=name(r.judge_cid);out.lawyerName=name(r.lawyer_cid)
  out.notes=MySQL.query.await('SELECT role,body,created_at FROM ub_court_notes WHERE case_id=? ORDER BY id DESC LIMIT 50',{n})or{}
  if role=='judge' then
   out.links=MySQL.query.await([[SELECT DISTINCT l.investigation_id,l.source_kind,l.summary,l.reason FROM ub_police_investigation_links l JOIN ub_police_investigations i ON i.id=l.investigation_id AND i.org_id=? WHERE (l.source_kind='sentence' AND l.source_id=?) OR (l.source_kind='custody' AND l.source_id=(SELECT custody_id FROM ub_police_cases WHERE id=?)) OR (l.source_kind='check' AND l.source_id=(SELECT check_id FROM ub_police_cases WHERE id=?)) ORDER BY l.investigation_id DESC LIMIT 30]],{r.org_id,n,n,n})or{}
  end
  local cur=row(n);if not cur or roleFor(s,a,cur)~=role then return bad()end
 end
 return good(nil,{case=out})
end)
register('courtOpen',function(s,a,e,d)
 if type(d)~='table' or not id(d.id) or not clean(d.reason) then return bad()end
 local r=row(d.id)
 if not r or r.court_state~='police' or (r.fine_state~='unpaid' and r.fine_state~='none') then return bad('Žalba je moguća prije plaćanja i samo jednom.')end
 if a==r.subject_cid then
  if not validSubject(s) or os.time()-tonumber(r.created_at)>C.appealDays*86400 then return bad('Rok žalbe je istekao ili nisi u dostupnom RP stanju.')end
 elseif not staff(s,a,'judge') or a==r.officer_cid then return bad()end
 if not same(s,a,e)then return bad()end
 MySQL.query.await('CALL ub_court_open(?,?,?,?)',{d.id,a,clean(d.reason),os.time()})
 notify(r.subject_cid,'Sudski predmet #'..d.id..' otvoren. /sud')
 return good('Predmet otvoren, plaćanje kazne pauzirano.')
end)
register('courtAction',function(s,a,e,d)
 if type(d)~='table' or not id(d.id) or not id(d.revision) or type(d.action)~='string' then return bad()end
 local r=row(d.id);if not r or not r.status or tonumber(r.revision)~=d.revision or r.status=='final' then return bad('Osvježi predmet.')end
 local role=roleFor(s,a,r);if not role or not same(s,a,e)then return bad()end
 local n=d.id;local rev=d.revision;local act=d.action;local ok=false
 if act=='claim' and role=='queue' then
  ok=update("UPDATE ub_court_reviews SET judge_cid=?,revision=revision+1 WHERE case_id=? AND revision=? AND status='open' AND judge_cid IS NULL AND subject_cid<>? AND (lawyer_cid IS NULL OR lawyer_cid<>?) AND (lawyer_requested IS NULL OR lawyer_requested<>?)",{a,n,rev,a,a,a},a,'judge')
 elseif act=='recuse' and role=='judge' and clean(d.note) then
  ok=update("UPDATE ub_court_reviews SET judge_cid=NULL,status='open',hearing_at=NULL,attended_at=NULL,missed_online=0,revision=revision+1 WHERE case_id=? AND revision=? AND judge_cid=? AND status<>'final' AND bond_state NOT IN('debiting','debited','refunding','review_debit','review_refund')",{n,rev,a},a,'judge')
  if ok then note(n,a,'judge','Izuzeće: '..clean(d.note):sub(1,225))end
 elseif act=='requestLawyer' and role=='subject' and validSubject(s) and int(d.target,1,65535) and not r.lawyer_cid then
  local b=cid(d.target);if not b or b==a or b==r.judge_cid or b==r.officer_cid or not staff(d.target,b,'lawyer') or not same(s,a,e)then return bad('Izaberi dostupnog advokata na dužnosti.')end
  ok=update("UPDATE ub_court_reviews SET lawyer_requested=?,revision=revision+1 WHERE case_id=? AND revision=? AND subject_cid=? AND status<>'final' AND lawyer_cid IS NULL",{b,n,rev,a})
  if ok then notify(b,'Poziv za odbranu u predmetu #'..n..'. /sud')end
 elseif act=='acceptLawyer' and role=='invited' then
  ok=update("UPDATE ub_court_reviews SET lawyer_cid=?,lawyer_requested=NULL,revision=revision+1 WHERE case_id=? AND revision=? AND lawyer_requested=? AND lawyer_cid IS NULL AND status<>'final'",{a,n,rev,a},a,'lawyer')
 elseif act=='declineLawyer' and role=='invited' then
  ok=update("UPDATE ub_court_reviews SET lawyer_requested=NULL,revision=revision+1 WHERE case_id=? AND revision=? AND lawyer_requested=? AND lawyer_cid IS NULL AND status<>'final'",{n,rev,a},a,'lawyer')
 elseif act=='removeLawyer' and (role=='subject' or role=='lawyer') then
  ok=update("UPDATE ub_court_reviews SET lawyer_cid=NULL,lawyer_requested=NULL,revision=revision+1 WHERE case_id=? AND revision=? AND status<>'final' AND (subject_cid=? OR lawyer_cid=?)",{n,rev,a,a})
 elseif act=='hearing' and role=='judge' then
  ok=update("UPDATE ub_court_reviews SET status='hearing',hearing_at=?,attended_at=NULL,missed_online=0,revision=revision+1 WHERE case_id=? AND revision=? AND judge_cid=? AND status='open'",{os.time(),n,rev,a},a,'judge')
  if ok then notify(r.subject_cid,'Ročište #'..n..' je otvoreno. /sud → Pristupi ročištu.');notify(r.lawyer_cid,'Ročište #'..n..' otvoreno.')end
 elseif act=='attend' and role=='subject' and validSubject(s) then
  local j=r.judge_cid and online(r.judge_cid);if not j or not staff(j,r.judge_cid,'judge')then return bad('Sudija mora biti na dužnosti.')end
  ok=update("UPDATE ub_court_reviews SET attended_at=?,revision=revision+1 WHERE case_id=? AND revision=? AND subject_cid=? AND status='hearing' AND attended_at IS NULL",{os.time(),n,rev,a})
  if ok then notify(r.judge_cid,'Optuženi je pristupio ročištu #'..n..'.')end
 elseif act=='offerBond' and role=='judge' and tonumber(r.jail_active)==1 and r.bond_state=='none' then
  local amount=math.min(C.bondMax,math.max(C.bondMin,math.floor(tonumber(r.fine_amount)*C.bondFactor)))
  ok=update("UPDATE ub_court_reviews SET bond_state='offered',bond_amount=?,revision=revision+1 WHERE case_id=? AND revision=? AND judge_cid=? AND status<>'final' AND bond_state='none' AND EXISTS(SELECT 1 FROM ub_police_cases WHERE id=? AND jail_active=1)",{amount,n,rev,a,n},a,'judge')
  if ok then notify(r.subject_cid,'Odobrena povratna kaucija $'..amount..' za predmet #'..n..'. /sud')end
 elseif act=='withdrawBond' and role=='judge' and r.bond_state=='offered' then
  ok=update("UPDATE ub_court_reviews SET bond_amount=0,bond_state='none',revision=revision+1 WHERE case_id=? AND revision=? AND judge_cid=? AND status<>'final' AND bond_state='offered'",{n,rev,a},a,'judge')
 elseif act=='withdraw' and role=='subject' and clean(d.note) and validSubject(s) then
  MySQL.query.await('CALL ub_court_withdraw(?,?,?,?,?)',{n,a,rev,clean(d.note),os.time()});local after=row(n);ok=after and after.status=='final' and after.decision=='withdrawn'
 elseif act=='note' and (role=='subject' or role=='judge' or role=='lawyer' or role=='officer') and clean(d.note) then
  -- Conditional INSERT enforces role again against current assignments; notes are append-only.
  local sql="INSERT INTO ub_court_notes(case_id,author_cid,role,body,created_at) SELECT r.case_id,?,?,?,? FROM ub_court_reviews r JOIN ub_police_cases p ON p.id=r.case_id WHERE r.case_id=? AND r.revision=? AND r.status<>'final' AND "
  local p={a,role,clean(d.note),os.time(),n,rev,a}
  sql=sql..({subject='r.subject_cid=?',judge='r.judge_cid=?',lawyer='r.lawyer_cid=?',officer='p.officer_cid=?'})[role]..' AND (SELECT COUNT(*) FROM ub_court_notes WHERE case_id=r.case_id)<200'
  if role=='judge' or role=='lawyer'then sql,p=append(sql,p,a,role)end
  if role=='officer' and not officer(s,a,r) then return bad()end
  ok=id(tonumber(MySQL.insert.await(sql,p)))
 elseif act=='decide' and role=='judge' and clean(d.note) and ({upheld=true,reduced=true,dismissed=true,conditional=true,defaulted=true})[d.decision] then
  if not staff(s,a,'judge') or not same(s,a,e) then return bad()end
  local pct=d.decision=='reduced' and d.percent or 0;if not int(pct,0,75) then return bad()end
  MySQL.query.await('CALL ub_court_decide(?,?,?,?,?,?,?)',{n,a,rev,d.decision,pct,clean(d.note),os.time()})
  local after=row(n);ok=after and after.status=='final' and after.decision==d.decision
  if ok then if UBPoliceRefreshCourtJail then UBPoliceRefreshCourtJail(r.subject_cid)end;notify(r.subject_cid,'Sud je odlučio u predmetu #'..n..'. Provjeri /sud.')end
 end
 return ok and good('Radnja evidentirana.') or bad('Radnja nije odobrena ili je predmet promijenjen.')
end)
register('courtBond',function(s,a,e,d)
 if type(d)~='table' or not id(d.id) or not validSubject(s) or (d.action~='deposit' and d.action~='refund') then return bad()end
 local r=row(d.id);if not r or r.subject_cid~=a then return bad()end
 if d.action=='deposit' and r.bond_state=='debited' then
  MySQL.query.await('CALL ub_court_bond_settle(?,?,?)',{d.id,a,os.time()});if UBPoliceRefreshCourtJail then UBPoliceRefreshCourtJail(a)end;return good('Ranije potvrđena kaucija obrađena.')
 end
 if d.action=='deposit' and r.bond_state~='offered' or d.action=='refund' and r.bond_state~='refundable' then return bad('Kaucija nije spremna za ovu radnju.')end
 if not same(s,a,e)then return bad()end
 local q=exports.ub_core:CourtBondWallet(s,a,d.id,d.action)
 if type(q)~='table' or q.ok~=true then return bad(type(q)=='table' and q.message or 'Bankovna radnja nije potvrđena; provjeri status.')end
 if d.action=='deposit'then MySQL.query.await('CALL ub_court_bond_settle(?,?,?)',{d.id,a,os.time()});if UBPoliceRefreshCourtJail then UBPoliceRefreshCourtJail(a)end end
 return good(d.action=='deposit' and 'Kaucija položena; provjeri status puštanja.' or 'Kaucija vraćena na bankovni račun.')
end)
register('courtProbation',function(s,a,e,d)
 if type(d)~='table' or not id(d.id) or not ({waive=true,revoke=true})[d.action] or not clean(d.note) or not staff(s,a,'judge') or not same(s,a,e)then return bad()end
 MySQL.query.await('CALL ub_court_probation_update(?,?,?,?,?)',{d.id,a,d.action,clean(d.note),os.time()})
 local r=MySQL.single.await('SELECT status,decision_actor,subject_cid FROM ub_court_probation WHERE case_id=?',{d.id})
 if not r or r.decision_actor~=a or r.status~=(d.action=='revoke' and 'revoked' or 'waived') then return bad()end
 if UBPoliceRefreshCourtJail then UBPoliceRefreshCourtJail(r.subject_cid)end
 notify(r.subject_cid,'Sud je odlučio o uslovnoj kazni #'..d.id..'. /sud');return good('Odluka evidentirana.')
end)
register('courtAdminList',function(s,a,e)
 if not head(s)then return bad('Samo glavni admin.')end
 local list=MySQL.query.await([[SELECT t.citizenid,t.role,t.enabled,t.org_id,o.label AS organization FROM ub_court_staff t JOIN ub_organizations o ON o.id=t.org_id ORDER BY t.enabled DESC,t.citizenid LIMIT 100]])or{}
 if not head(s)then return bad()end;return good(nil,{rows=list})
end)
register('courtAdmin',function(s,a,e,d)
 if not head(s) or type(d)~='table' then return bad('Samo glavni admin.')end
 if d.action=='appoint' and int(d.target,1,65535) and (d.role=='judge' or d.role=='lawyer')then
  local b=cid(d.target);if not b or not same(s,a,e) or not head(s)then return bad()end
  local n=MySQL.update.await([[INSERT INTO ub_court_staff(citizenid,org_id,role,enabled,appointed_by,updated_at)
 SELECT m.citizenid,m.org_id,?,1,?,? FROM ub_org_members m JOIN ub_organizations o ON o.id=m.org_id WHERE m.citizenid=? AND o.kind='justice' AND o.enabled=1
 ON DUPLICATE KEY UPDATE org_id=VALUES(org_id),role=VALUES(role),enabled=1,appointed_by=VALUES(appointed_by),updated_at=VALUES(updated_at)]],{d.role,a,os.time(),b})
  if not n or n==0 then return bad('Igrač mora pripadati aktivnoj organizaciji pravosuđa.')end
  notify(b,'Dodijeljena pravosudna uloga: '..d.role..'. /sud');return good('Uloga evidentirana.')
 elseif d.action=='disable' and type(d.cid)=='string' and #d.cid<=50 and same(s,a,e) and head(s)then
  return update('UPDATE ub_court_staff SET enabled=0,appointed_by=?,updated_at=? WHERE citizenid=? AND enabled=1',{a,os.time(),d.cid}) and good('Ovlaštenje opozvano.') or bad()
 elseif d.action=='requeue' and id(d.id) and clean(d.note) and same(s,a,e) and head(s) then
  local ok=update("UPDATE ub_court_reviews SET judge_cid=NULL,status='open',hearing_at=NULL,attended_at=NULL,missed_online=0,revision=revision+1 WHERE case_id=? AND status<>'final' AND bond_state NOT IN('debiting','debited','refunding','review_debit','review_refund')",{d.id})
  if ok then note(d.id,a,'admin','Ponovna dodjela: '..clean(d.note):sub(1,215))end;return ok and good('Predmet vraćen u red čekanja.') or bad()
 end
 return bad()
end)
-- Durable recovery: only confirmed debits can be settled automatically. Ambiguous wallet changes are reviewed manually.
CreateThread(function()
 while not ready do
  local ok,n=pcall(function()
   if tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN('ub_court_open','ub_court_withdraw','ub_court_bond_settle','ub_court_decide','ub_court_probation_update','ub_prison_work_finish')"))~=6 then return false end
   MySQL.update.await("UPDATE ub_court_reviews SET bond_state=CASE WHEN bond_state='debiting' THEN 'review_debit' ELSE 'review_refund' END,revision=revision+1 WHERE bond_state IN('debiting','refunding')")
   return true
  end);ready=ok and n==true;if not ready then Wait(5000)end
 end
 while true do
  Wait(5000)
  if enabled()then
   local ok,err=pcall(function()
    for _,r in ipairs(MySQL.query.await("SELECT case_id,subject_cid FROM ub_court_reviews WHERE bond_state='debited' LIMIT 50")or{})do pcall(MySQL.query.await,'CALL ub_court_bond_settle(?,?,?)',{r.case_id,r.subject_cid,os.time()})end
    for _,r in ipairs(MySQL.query.await("SELECT case_id FROM ub_court_probation WHERE active_slot=1 ORDER BY updated_at LIMIT 50")or{})do pcall(MySQL.query.await,'CALL ub_court_probation_update(?,?,?,?,?)',{r.case_id,'system','refresh','automatic',os.time()})end
    local current={}
    for _,r in ipairs(MySQL.query.await("SELECT case_id,subject_cid,judge_cid,revision,missed_online FROM ub_court_reviews WHERE status='hearing' AND bond_state='held' AND attended_at IS NULL AND missed_online<180 LIMIT 100")or{})do
     local s,j=online(r.subject_cid),online(r.judge_cid);local k=tonumber(r.case_id);local now=GetGameTimer()
     if s and j and validSubject(s) and staff(j,r.judge_cid,'judge') then
      local prev=hearingTicks[k];current[k]={at=now,s=s,j=j,se=epochs[s] or 0,je=epochs[j] or 0,rev=r.revision}
      if prev and prev.s==s and prev.j==j and prev.se==current[k].se and prev.je==current[k].je and prev.rev==r.revision and now-prev.at<=7000 then
       local delta=math.min(5,math.floor((now-prev.at)/1000))
       if delta>0 then MySQL.update.await("UPDATE ub_court_reviews SET missed_online=LEAST(180,missed_online+?) WHERE case_id=? AND revision=? AND status='hearing' AND bond_state='held' AND attended_at IS NULL",{delta,k,r.revision})end
      else say(s,'Ročište #'..k..' je otvoreno; pristupi kroz /sud. Ako ga propustiš tokom 180 s online čekanja, sud može zadržati kauciju.')end
     end
    end
    hearingTicks=current
   end);if not ok then hearingTicks={};print('[UB I] '..tostring(err))end
  else hearingTicks={}end
 end
end)
AddEventHandler('playerDropped',function()local s=source;epochs[s]=(epochs[s] or 0)+1;rate[s]=nil end)
-- Console only, after checking actual wallet/account journal. No automatic repeat of ambiguous financial change.
RegisterCommand('ubkaucijareview',function(s,args)
 if s~=0 then return end
 local n=tonumber(args[1]);local state=args[2];local why=clean(table.concat(args,' ',3));if not id(n) or not why or not ({offered=true,debited=true,refundable=true,refunded=true})[state]then print('ubkaucijareview [case] [offered|debited|refundable|refunded] [dokaz usklađivanja]');return end
 local from=(state=='offered' or state=='debited') and 'review_debit' or 'review_refund'
 local ok,r=pcall(update,'UPDATE ub_court_reviews SET bond_state=?,revision=revision+1 WHERE case_id=? AND bond_state=?',{state,n,from})
 if ok and r then note(n,'console','admin','Usklađivanje kaucije: '..why:sub(1,210));print('[UB I] Status usklađen, novac nije mijenjan.')else print('[UB I] Status nije usklađen.')end
end,false)
