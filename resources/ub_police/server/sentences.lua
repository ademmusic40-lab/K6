-- G6.3 server-owned fines, case register and online prison clock.
local C=UBPolice.justice
local J=C.jail
local active,exits,samples,seen,epochs,rate,busy={},{},{},{},{},{},{}
local ready=false
local function int(v,l,h)return type(v)=='number' and v==v and v%1==0 and v>=l and v<=h end
local function result(ok,msg,d)local r=d or {};r.ok=ok;r.message=msg;return r end
local function bad(msg)return result(false,msg or 'Postupak nije potvrđen.')end
local function player(s)local q=s and exports.qbx_core:GetPlayer(s);return q and q.PlayerData end
local function cid(s)local p=player(s);return p and type(p.citizenid)=='string' and #p.citizenid>0 and #p.citizenid<=50 and p.citizenid or nil end
local function same(s,c,e)return c and cid(s)==c and (epochs[s] or 0)==e end
local function alive(s)
 local d=player(s);local m=d and d.metadata or {};local p=GetPlayerPed(s)
 if d and m.isdead~=true and m.inlaststand~=true and p~=0 and GetEntityHealth(p)>0 then return p end
end
local function distance(a,b)
 local p=GetEntityCoords(a);if not p or not b then return math.huge end
 return math.sqrt((p.x-b.x)^2+(p.y-b.y)^2+(p.z-b.z)^2)
end
local function reason(v)
 if type(v)~='string' or #v>120 or v:find('[<>^%c]') then return nil end
 v=v:match('^%s*(.-)%s*$');return #v>=5 and v or nil
end
local function tell(s,msg,kind)TriggerClientEvent('ox_lib:notify',s,{title='UnitedBalkan | MUP',description=msg,type=kind or 'inform'})end
function UBPoliceIsJailed(s)
 local c=cid(s);return c~=nil and (active[c]~=nil or exits[c]~=nil)
end
exports('IsPoliceJailed',UBPoliceIsJailed)
local function auth(src,feature,c,org)
 if not c or cid(src)~=c or UBPoliceIsJailed(src) or UBPoliceCustodyRestrained(src) then return nil end
 local ok,yes,o=pcall(function()return exports.ub_core:IsOrganizationOnDuty(src,org,feature)end)
 if ok and yes==true and type(o)=='table' and o.kind=='police' and tonumber(o.enabled)==1 and int(tonumber(o.id),1,2147483647) and int(tonumber(o.rank_no),1,10) and (not org or org==tonumber(o.id)) and cid(src)==c then return o end
end
function UBPoliceJusticePermissions(src)
 local c=cid(src);local a={}
 for _,k in ipairs({'fine','sentence','record'})do if auth(src,k,c) then a[#a+1]=k end end
 return a
end
local function nearby(s,t)
 local a,b=alive(s),alive(t)
 if not a or not b or GetPlayerRoutingBucket(s)~=0 or GetPlayerRoutingBucket(t)~=0 or GetVehiclePedIsIn(a,false)~=0 then return false end
 local v=GetVehiclePedIsIn(b,false)
 return (v==0 or GetEntitySpeed(v)<=0.5) and distance(a,GetEntityCoords(b))<=C.range
end
local function serial(src,fn)
 if not ready then return bad('Kazneni registar nije spreman.') end
 local now=GetGameTimer();if rate[src] and now-rate[src]<750 or busy[src] then return bad('Sačekaj.') end
 rate[src]=now;busy[src]=true;local ok,r=pcall(fn);busy[src]=nil
 if not ok then print('[UB G6.3] '..tostring(r));return bad('Registar ili transakcija nisu potvrđeni.')end
 return r
end
local categories={AM='cat_am',A='cat_a',B='cat_b',C='cat_c',CE='cat_ce',D='cat_d',F='cat_f'}
local function catalog(kind,code)
 if type(code)~='string' or #code>40 then return nil end
 local group=kind=='fine' and 'fines' or 'crimes'
 local x=C[group][code]
 if x and type(GetConvarInt)=='function' and GetConvarInt('ub_k4_enabled',0)==1 then
  local n=exports.ub_core:GetK4Active('fine.'..group..'.'..code)
  if not int(n,1,10000) then return nil end
  local out={};for k,v in pairs(x)do out[k]=v end;out.fine=n;x=out
 end
 if type(x)~='table' or type(x.label)~='string' or #x.label>100 or not int(x.fine,kind=='fine' and 1 or 0,100000) or kind=='criminal' and not int(x.seconds,1,7200) then return nil end
 return x
end
lib.callback.register('ub_police:server:k4Tariffs',function(src,kind)
 if kind~='fine' and kind~='criminal' then return bad('Neispravna vrsta kazne.')end
 if not auth(src,kind=='fine' and 'fine' or 'sentence',cid(src)) then return bad('Potrebna službena dozvola.')end
 local rows={}
 for code in pairs(kind=='fine' and C.fines or C.crimes)do
  local x=catalog(kind,code);if not x then return bad('Tarife nisu dostupne.')end
  rows[code]=x
 end
 return result(true,nil,{rows=rows})
end)
local function recent(src,a,b,org,verified)
 local q="SELECT id FROM ub_police_checks WHERE officer_cid=? AND subject_cid=? AND org_id=? AND status='completed' AND action IN('identify','documents') AND finished_at>=?"
 if verified then q=q.." AND result_summary LIKE 'identity_verified=true;%' " end
 return MySQL.single.await(q.." ORDER BY id DESC LIMIT 1",{a,b,org,os.time()-C.checkAge})
end
local function points(id,c,cat,code,apply)
 local ref='UBPOLICE:'..id
 if apply then pcall(function()exports.ub_autoskola:AddLicenseOffence(c,cat,code,ref)end) end
 local row=MySQL.single.await('SELECT citizenid,category,offence FROM ub_license_offences WHERE reference=?',{ref})
 local posted=row and row.citizenid==c and row.category==cat and row.offence==code
 MySQL.update.await("UPDATE ub_police_cases SET points_state=? WHERE id=? AND points_state IN('pending','review')",{posted and 'posted' or 'review',id})
 return posted==true
end
local function ticket(src,d)
 if type(d)~='table' or not int(d.target,1,65535) or d.target==src then return bad('Odaberi igrača.') end
 local a,b=cid(src),cid(d.target);local ae,be=epochs[src] or 0,epochs[d.target] or 0
 local o=auth(src,'fine',a);local x=catalog('fine',d.code);local why=reason(d.reason)
 if not o or not b or a==b or not x or not why or UBPoliceIsJailed(d.target) or not nearby(src,d.target) then return bad('Potrebna dužnost, blizina, prekršaj i RP razlog.') end
 local org=tonumber(o.id);local cat,pc,ps='','','none'
 local speed=d.code=='minor_speed' or d.code=='major_speed';local radar=0
 if speed then
  if not int(d.radarId,1,9007199254740991) then return bad('Za brzinu je potreban broj validnog radarskog mjerenja.')end
  radar=d.radarId
  local r=MySQL.single.await([[SELECT id FROM ub_police_traffic_log WHERE id=? AND org_id=? AND officer_cid=? AND driver_cid=? AND action='radar' AND summary=? AND created_at>=?]],{radar,org,a,b,d.code,os.time()-UBPolice.traffic.radarEvidenceAge})
  if not r then return bad('Mjerenje ne odgovara vozaču, prekršaju ili vremenu.')end
 end
 if x.points then
  cat=d.category;local col=categories[cat]
  if not col or tonumber(MySQL.scalar.await('SELECT `'..col..'` FROM ub_licenses WHERE citizenid=?',{b}))~=1 then return bad('Odaberi stvarno posjedovanu kategoriju dozvole. Za nevažeću dozvolu koristi odgovarajući prekršaj.')end
  pc=x.points;ps='pending'
 end
 local check=recent(src,a,b,org,speed)
 if not check then return bad('Prvo završi legitimisanje ili provjeru dokumenata (do 3 minute).') end
 local dup=MySQL.single.await("SELECT id FROM ub_police_cases WHERE subject_cid=? AND officer_cid=? AND offense_code=? AND kind='fine' AND created_at>=? LIMIT 1",{b,a,d.code,os.time()-C.issueCooldown})
 if dup then return bad('Isti prekršaj je upravo evidentiran.') end
 if not same(src,a,ae) or not same(d.target,b,be) or not auth(src,'fine',a,org) or not same(src,a,ae) or not same(d.target,b,be) or not nearby(src,d.target) then return bad('Uslovi promijenjeni.') end
 -- Join canonical membership/duty and exact completed check at insert, not client-provided amount.
 local id=MySQL.insert.await([[INSERT INTO ub_police_cases(org_id,officer_cid,subject_cid,officer_rank,kind,offense_code,offense_label,reason,check_id,created_at,fine_amount,fine_state,license_category,points_code,points_state,radar_id)
 SELECT q.org_id,q.officer_cid,q.subject_cid,m.rank_no,'fine',?,?,?,q.id,?,?,'unpaid',NULLIF(?,''),NULLIF(?,''),?,NULLIF(?,0)
 FROM ub_police_checks q JOIN ub_organizations o ON o.id=q.org_id JOIN ub_org_members m ON m.org_id=o.id AND m.citizenid=q.officer_cid
 JOIN ub_org_duty_shifts s ON s.org_id=o.id AND s.citizenid=m.citizenid AND s.active_slot=1
 LEFT JOIN ub_org_ops h ON h.org_id=o.id
 WHERE q.id=? AND q.officer_cid=? AND q.subject_cid=? AND q.org_id=? AND q.status='completed' AND q.action IN('identify','documents') AND q.finished_at>=?
 AND o.kind='police' AND o.enabled=1 AND (COALESCE(h.fine_mask,1022) & (1 << (m.rank_no-1)))<>0
 AND NOT EXISTS(SELECT 1 FROM ub_police_cases z WHERE z.check_id=q.id)
 AND ((?=0 AND ? NOT IN('minor_speed','major_speed')) OR EXISTS(SELECT 1 FROM ub_police_traffic_log t WHERE t.id=? AND t.org_id=q.org_id AND t.officer_cid=q.officer_cid AND t.driver_cid=q.subject_cid AND t.action='radar' AND t.summary=? AND t.created_at>=? AND q.result_summary LIKE 'identity_verified=true;%'))]],
 {d.code,x.label,why,os.time(),x.fine,cat,pc,ps,radar,tonumber(check.id),a,b,org,os.time()-C.checkAge,radar,d.code,radar,d.code,os.time()-UBPolice.traffic.radarEvidenceAge})
 if not int(tonumber(id),1,9007199254740991) then return bad('Kazna nije evidentirana; provjera je možda već korištena.')end
 id=tonumber(id)
 local pointState=ps
 if ps=='pending' then
  local ok,r=pcall(points,id,b,cat,pc,true);pointState=ok and r and 'posted' or 'review'
 end
 if same(d.target,b,be) then tell(d.target,('Kazna #%s: %s – $%d. /kazne za plaćanje. Razlog: %s'):format(id,x.label,x.fine,why),'warning')end
 return result(true,('Kazna #%s evidentirana: $%d%s'):format(id,x.fine,pointState=='review' and '; bodovi čekaju provjeru.' or '.'),{id=id,points=pointState})
end
local function intake(src,d)
 if not C.jailEnabled then return bad('Zatvorski prijem je isključen konfiguracijom.')end
 if type(d)~='table' or not int(d.target,1,65535) or d.target==src then return bad('Odaberi igrača.')end
 local x=catalog('criminal',d.code);local why=reason(d.reason)
 if not x or not why then return bad('Odaberi krivično djelo i RP razlog.')end
 return UBPoliceIntake(src,d.target,function(s,valid)
  local a,b=s.actor,s.subject
  local function atIntake()
   local p,q=alive(src),alive(d.target)
   return p and q and GetPlayerRoutingBucket(src)==0 and GetPlayerRoutingBucket(d.target)==0 and distance(p,J.intake)<=J.intakeRadius and distance(q,J.intake)<=J.intakeRadius
  end
  if active[b] or exits[b] or not atIntake() or not valid() or not atIntake() then return bad('Privedi uhapšenog pješice na zatvorski prijem.')end
  local id=MySQL.insert.await([[INSERT INTO ub_police_cases(org_id,officer_cid,subject_cid,officer_rank,kind,offense_code,offense_label,reason,custody_id,created_at,fine_amount,fine_state,jail_total,jail_remaining,jail_active)
 SELECT c.org_id,c.officer_cid,c.subject_cid,m.rank_no,'criminal',?,?,?,c.id,?,?,?, ?,?,1
 FROM ub_police_custody c JOIN ub_organizations o ON o.id=c.org_id JOIN ub_org_members m ON m.org_id=o.id AND m.citizenid=c.officer_cid
 JOIN ub_org_duty_shifts s ON s.org_id=o.id AND s.citizenid=m.citizenid AND s.active_slot=1 LEFT JOIN ub_org_ops h ON h.org_id=o.id
 WHERE c.id=? AND c.officer_cid=? AND c.subject_cid=? AND c.org_id=? AND c.active_slot=1 AND c.arrest_state='completed'
 AND o.kind='police' AND o.enabled=1 AND (COALESCE(h.sentence_mask,1022) & (1 << (m.rank_no-1)))<>0
 AND NOT EXISTS(SELECT 1 FROM ub_police_cases z WHERE z.custody_id=c.id OR (z.subject_cid=c.subject_cid AND (z.jail_active=1 OR (z.jail_total>0 AND z.jail_ended_at IS NOT NULL AND z.jail_exit_at IS NULL))))]],
 {d.code,x.label,why,os.time(),x.fine,x.fine>0 and 'unpaid' or 'none',x.seconds,x.seconds,s.id,a,b,s.orgId})
  if not int(tonumber(id),1,9007199254740991) then return bad('Prijem nije evidentiran ili već postoji kazna.')end
  id=tonumber(id);active[b]={id=id,subject_cid=b,jail_remaining=x.seconds};samples[d.target]=nil
  if cid(d.target)==b then tell(d.target,('Zatvorska kazna #%s: %d minuta, novčana kazna $%d.'):format(id,math.ceil(x.seconds/60),x.fine),'warning')end
  return result(true,('Prijem #%s evidentiran: %d s i $%d.'):format(id,x.seconds,x.fine),{id=id})
 end)
end
local function settle(id)
 MySQL.query.await('CALL ub_police_fine_settle(?,?)',{id,os.time()})
 local row=MySQL.single.await('SELECT fine_state FROM ub_police_cases WHERE id=?',{id})
 return row and row.fine_state=='paid'
end
lib.callback.register('ub_police:server:justiceIssue',function(src,d)
 return serial(src,function()
  if type(d)~='table' then return bad() end
  if d.kind=='fine' then return ticket(src,d) elseif d.kind=='criminal' then return intake(src,d) end
  return bad()
 end)
end)
lib.callback.register('ub_police:server:justiceMenu',function(src)
 return serial(src,function()
  local p=UBPoliceJusticePermissions(src);if #p==0 then return bad('Nemaš policijsko ovlaštenje.')end
  return result(true,nil,{permissions=p})
 end)
end)
local displayColumns="id,kind,offense_label,reason,fine_amount,fine_state,license_category,points_state,jail_total,jail_remaining,jail_end_reason,created_at,court_state"
lib.callback.register('ub_police:server:myCases',function(src)
 return serial(src,function()
  local a=cid(src);local e=epochs[src] or 0;if not a then return bad() end
  local rows=MySQL.query.await('SELECT '..displayColumns.." FROM ub_police_cases WHERE subject_cid=? ORDER BY (fine_state IN('unpaid','review','debiting','debited')) DESC,id DESC LIMIT 60",{a})
  if not rows or not same(src,a,e) then return bad() end
  return result(true,nil,{rows=rows})
 end)
end)
lib.callback.register('ub_police:server:policeRecord',function(src,target)
 return serial(src,function()
  if not int(target,1,65535) or target==src then return bad('Odaberi igrača.')end
  local a,b=cid(src),cid(target);local ae,be=epochs[src] or 0,epochs[target] or 0
  local o=auth(src,'record',a)
  if not o or not b or not nearby(src,target) or not recent(src,a,b,tonumber(o.id),true) then return bad('Prvo potvrdi identitet fizičkim dokumentom u blizini.')end
  local rows=MySQL.query.await('SELECT '..displayColumns..' FROM ub_police_cases WHERE subject_cid=? ORDER BY id DESC LIMIT 50',{b})
  local warrant=UBPoliceWantedSnapshot and UBPoliceWantedSnapshot(b) or nil
  local investigations=UBPoliceInvestigationSummary and UBPoliceInvestigationSummary(src,b,tonumber(o.id)) or nil
  if not rows or not same(src,a,ae) or not same(target,b,be) or not auth(src,'record',a,tonumber(o.id)) or not same(src,a,ae) or not same(target,b,be) or not nearby(src,target) then return bad('Ovlaštenje ili uslovi promijenjeni.')end
  return result(true,nil,{rows=rows,warrant=warrant,investigations=investigations})
 end)
end)
lib.callback.register('ub_police:server:payFine',function(src,id)
 return serial(src,function()
  if not int(id,1,9007199254740991) then return bad()end
  local a=cid(src);local e=epochs[src] or 0;if not a then return bad()end
  local row=MySQL.single.await('SELECT fine_amount,fine_state,court_state FROM ub_police_cases WHERE id=? AND subject_cid=?',{id,a})
  if not row or not same(src,a,e) then return bad('Kazna nije dostupna.')end
  if row.court_state=='pending' then return bad('Predmet je na sudskom pregledu; plaćanje je privremeno zaustavljeno.')end
  if row.fine_state=='paid' then return result(true,'Kazna je već plaćena.')end
  if row.fine_state=='unpaid' then
   local r=exports.ub_core:DebitPoliceFine(src,a,id)
   if type(r)~='table' or r.ok~=true then return bad(type(r)=='table' and r.message or 'Plaćanje nije potvrđeno; provjeri status.')end
  elseif row.fine_state~='debited' then return bad('Kazna nije spremna za plaćanje; provjeri status.')end
  if not settle(id) then return bad('Debit je potvrđen, knjiženje čeka; ne plaćaj ponovo.')end
  return result(true,('Kazna #%s plaćena: $%s.'):format(id,row.fine_amount))
 end)
end)
local function publish(s,c,row)
 if cid(s)~=c then return end
 TriggerClientEvent('ub_police:client:jailState',s,{id=tonumber(row.id),active=true,remaining=tonumber(row.jail_remaining) or 0,generation=tonumber(row.jail_generation) or 0})
 seen[s]={cid=c,id=tonumber(row.id),generation=tonumber(row.jail_generation) or 0}
end
local function clearHud(s,id,generation)
 TriggerClientEvent('ub_police:client:jailState',s,{id=id,active=false,generation=tonumber(generation) or 0})
end
local function move(s,p,bucket,loc)
 if GetPlayerRoutingBucket(s)~=bucket then SetPlayerRoutingBucket(s,bucket) end
 pcall(SetEntityCoords,p,loc.x,loc.y,loc.z,false,false,false,false)
end
-- Use observed consecutive intervals. Never subtract offline or wall-clock time.
local function serve(s,c,row,dbOk)
 local e=epochs[s] or 0;local id=tonumber(row.id);local p=alive(s);local remaining=tonumber(row.jail_remaining)
 if not int(remaining,1,7200) then samples[s]=nil;return end
 UBPoliceReleaseForJail(s,c);publish(s,c,row)
 if not p then samples[s]=nil;return end
 if GetPlayerRoutingBucket(s)~=J.bucket or distance(p,J.inside)>J.radius or GetVehiclePedIsIn(p,false)~=0 then
  samples[s]=nil;move(s,p,J.bucket,J.inside);return
 end
 local now=GetGameTimer();local prior=samples[s]
 samples[s]={cid=c,id=id,epoch=e,ped=p,at=now}
 if not dbOk or not prior or prior.cid~=c or prior.id~=id or prior.epoch~=e or prior.ped~=p then return end
 local delta=math.min(C.tickSeconds,math.floor((now-prior.at)/1000))
 if delta<1 or now-prior.at>(C.tickSeconds+2)*1000 then return end
 local n=math.max(0,remaining-delta);local changed
 if n==0 then changed=MySQL.update.await("UPDATE ub_police_cases SET jail_remaining=0,jail_active=NULL,jail_ended_at=GREATEST(created_at,?),jail_end_reason='served' WHERE id=? AND subject_cid=? AND jail_active=1 AND jail_remaining=?",{os.time(),id,c,remaining})
 else changed=MySQL.update.await("UPDATE ub_police_cases SET jail_remaining=? WHERE id=? AND subject_cid=? AND jail_active=1 AND jail_remaining=?",{n,id,c,remaining})end
 if changed~=1 then samples[s]=nil;return end
 if n==0 then active[c]=nil;exits[c]={id=id,subject_cid=c,jail_remaining=0,jail_generation=row.jail_generation};samples[s]=nil
 else row.jail_remaining=n;if same(s,c,e) then publish(s,c,row) end end
end
local function exitJail(s,c,row,dbOk)
 samples[s]=nil;local p=alive(s);if not p or not dbOk then return end
 -- If still in prison instance or enclosure, relocate. If reconnect spawned outside, confirm release without teleport.
 if GetPlayerRoutingBucket(s)~=0 or distance(p,J.inside)<=J.radius then move(s,p,0,J.exit);return end
 local id=tonumber(row.id)
 if MySQL.update.await("UPDATE ub_police_cases SET jail_exit_at=GREATEST(jail_ended_at,?) WHERE id=? AND subject_cid=? AND jail_active IS NULL AND jail_ended_at IS NOT NULL AND jail_exit_at IS NULL",{os.time(),id,c})==1 then
  exits[c]=nil;if cid(s)==c then clearHud(s,id,row.jail_generation);seen[s]=nil;tell(s,'Zatvorska kazna završena.','success')end
 end
end
local function scan()
 local rows=MySQL.query.await("SELECT id,subject_cid,jail_remaining,jail_active,jail_generation FROM ub_police_cases WHERE jail_active=1 OR (jail_total>0 AND jail_ended_at IS NOT NULL AND jail_exit_at IS NULL)")
 if type(rows)~='table' then return false end
 local a,b={},{}
 for _,r in ipairs(rows)do if tonumber(r.jail_active)==1 then a[r.subject_cid]=r else b[r.subject_cid]=r end end
 active,exits=a,b;return true
end
-- SQL court decisions can release or reactivate the same police case; re-scan immediately.
function UBPoliceRefreshCourtJail(c)
 local ok,r=pcall(MySQL.single.await,"SELECT id,subject_cid,jail_remaining,jail_active,jail_generation FROM ub_police_cases WHERE subject_cid=? AND (jail_active=1 OR (jail_total>0 AND jail_ended_at IS NOT NULL AND jail_exit_at IS NULL)) ORDER BY id DESC LIMIT 1",{c})
 if ok then
  active[c]=r and tonumber(r.jail_active)==1 and r or nil
  exits[c]=r and not active[c] and r or nil
  for _,v in ipairs(GetPlayers())do local s=tonumber(v);if cid(s)==c then samples[s]=nil end end
 end
end
CreateThread(function()
 while not ready do
  local ok,r=pcall(function()
   local n=MySQL.update.await("UPDATE ub_police_cases SET fine_state='review' WHERE fine_state='debiting'",{});assert(n~=nil and n~=false)
   assert(scan())
   if type(SetRoutingBucketEntityLockdownMode)=='function' then SetRoutingBucketEntityLockdownMode(J.bucket,'strict') end
   if type(SetRoutingBucketPopulationEnabled)=='function' then SetRoutingBucketPopulationEnabled(J.bucket,false) end
   return true
  end)
  ready=ok and r==true;if not ready then Wait(10000)end
 end
 while true do
  local ok,r=pcall(scan);local dbOk=ok and r==true
  for _,id in ipairs(GetPlayers())do
   local s=tonumber(id);local c=cid(s)
   if c then
    local good,err=pcall(function()
     if active[c] then serve(s,c,active[c],dbOk)
     elseif exits[c] then exitJail(s,c,exits[c],dbOk)
     else
      samples[s]=nil
      if seen[s] and dbOk then clearHud(s,seen[s].id,seen[s].generation);seen[s]=nil end
     end
    end)
    if not good then samples[s]=nil;print('[UB jail] '..tostring(err))end
   else samples[s]=nil;seen[s]=nil end
  end
  Wait(C.tickSeconds*1000)
 end
end)
CreateThread(function()
 while true do
  Wait(15000)
  if ready then
   pcall(function()
    for _,r in ipairs(MySQL.query.await("SELECT id FROM ub_police_cases WHERE fine_state='debited' ORDER BY id LIMIT 25") or {})do pcall(settle,tonumber(r.id))end
    for _,r in ipairs(MySQL.query.await("SELECT id,subject_cid,license_category,points_code FROM ub_police_cases WHERE points_state IN('pending','review') ORDER BY (points_state='pending') DESC,id DESC LIMIT 25") or {})do pcall(points,tonumber(r.id),r.subject_cid,r.license_category,r.points_code,false)end
   end)
  end
 end
end)
AddEventHandler('playerDropped',function()
 local s=source;epochs[s]=(epochs[s] or 0)+1;samples[s]=nil;seen[s]=nil;rate[s]=nil
end)
RegisterCommand('ubpustizatvor',function(src,args)
 if src~=0 and not IsPlayerAceAllowed(src,'ub.org.head') then return end
 local id=tonumber(args and args[1]);local why=reason(table.concat(args or {},' ',2));if not int(id,1,9007199254740991) or not why then return end
 local note=('admin %s: %s'):format(src,why):sub(1,120)
 local ok,n=pcall(MySQL.update.await,"UPDATE ub_police_cases SET jail_remaining=0,jail_active=NULL,jail_ended_at=GREATEST(created_at,?),jail_end_reason=? WHERE id=? AND jail_active=1",{os.time(),note,id})
 print(ok and n==1 and '[UB G6.3] Administrativno puštanje evidentirano.' or '[UB G6.3] Puštanje nije potvrđeno.')
end,false)
RegisterCommand('ubkaznareview',function(src,args)
 if src~=0 then return end
 local id=tonumber(args and args[1]);local status=args and args[2];local why=reason(table.concat(args or {},' ',3))
 if not int(id,1,9007199254740991) or (status~='unpaid' and status~='debited') or not why then print('ubkaznareview [ID] [unpaid/debited] [napomena stvarnog usklađivanja]');return end
 local ok,n=pcall(MySQL.update.await,"UPDATE ub_police_cases SET fine_state=?,fine_review_at=GREATEST(created_at,?),fine_review_note=? WHERE id=? AND fine_state='review'",{status,os.time(),why,id})
 print(ok and n==1 and '[UB G6.3] Review označen; novac nije neposredno mijenjan.' or '[UB G6.3] Review nije potvrđen.')
end,false)

CreateThread(function()
 while true do
  Wait(1000)
  for _,id in ipairs(GetPlayers())do
   local s=tonumber(id);local c=cid(s);local row=c and active[c]
   if row then
    local ok=pcall(function()
     local p=alive(s)
     if not p then samples[s]=nil
     elseif GetPlayerRoutingBucket(s)~=J.bucket or distance(p,J.inside)>J.radius or GetVehiclePedIsIn(p,false)~=0 then
      samples[s]=nil;move(s,p,J.bucket,J.inside)
     end
    end)
    if not ok then samples[s]=nil end
   end
  end
 end
end)

-- Console-only reconciliation of the actual posted D6 record. No points are added here.
RegisterCommand('ubpointsreview',function(src,args)
 if src~=0 then return end
 local id=tonumber(args and args[1]);if not int(id,1,9007199254740991) then return end
 local ok,r=pcall(function()
  local row=MySQL.single.await("SELECT subject_cid,license_category,points_code FROM ub_police_cases WHERE id=? AND points_state IN('pending','review')",{id})
  return row and points(id,row.subject_cid,row.license_category,row.points_code,false)
 end)
 print(ok and r and '[UB G6.3] D6 zapis potvrđen.' or '[UB G6.3] D6 zapis još nije potvrđen.')
end,false)
