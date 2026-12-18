-- J staff administration. Account license is server-derived and never returned to clients.
local C=UBAdmin
local ready=false
local duties,epochs,rates,locks,targetLocks,selection,frozen,spectating={},{},{},{},{},{},{},{}
local seq=0
local MAX=9007199254740991
local function int(v,l,h)return type(v)=='number' and v%1==0 and v>=l and v<=h end
local function id(v)return int(v,1,MAX)end
local function clean(v,min,max)
 if type(v)~='string' or #v>max or v:find('[<>^%c]') then return nil end
 v=v:match('^%s*(.-)%s*$');return #v>=min and v or nil
end
local function good(m,d)d=d or {};d.ok=true;d.message=m;return d end
local function bad(m)return {ok=false,message=m or 'Radnja nije potvrđena.'}end
local function say(s,m,kind)TriggerClientEvent('ox_lib:notify',s,{title='UnitedBalkan | Administracija',description=m,type=kind or 'inform'})end
local function enabled()return ready and GetConvarInt('ub_admin_enabled',0)==1 end
local function get(s)local p=exports.qbx_core:GetPlayer(s);return p and p.PlayerData end
function UBAdminLicense(s)
 for _,i in ipairs(GetPlayerIdentifiers(s) or {})do if i:match('^license:[a-fA-F0-9]+$') and #i>=16 and #i<=80 then return i:lower()end end
end
local function identity(s)
 if not int(s,1,65535) then return nil end
 local p=get(s);local l=UBAdminLicense(s)
 if not p or type(p.citizenid)~='string' or #p.citizenid>50 or not l then return nil end
 local c=p.charinfo or {};local n=clean(tostring(c.firstname or '')..' '..tostring(c.lastname or ''),1,100) or 'Igrač #'..s
 return {src=s,license=l,cid=p.citizenid,epoch=epochs[s] or 0,name=n}
end
local function same(a)
 local p=get(a.src);return p and p.citizenid==a.cid and UBAdminLicense(a.src)==a.license and (epochs[a.src] or 0)==a.epoch
end
local function head(s)return IsPlayerAceAllowed(s,'ub.org.head') or IsPlayerAceAllowed(s,'ub.admin.head')end
local function rank(a)
 if not same(a) then return 0 end
 if head(a.src) then return 5 end
 local v=tonumber(MySQL.scalar.await('SELECT rank_no FROM ub_admin_staff WHERE license=? AND enabled=1',{a.license}))
 return int(v,1,4) and v or 0
end
local function alive(a,foot)
 if not same(a) or GetPlayerRoutingBucket(a.src)~=0 then return nil end
 local p=get(a.src);local m=p.metadata or {};local ped=GetPlayerPed(a.src)
 if not ped or ped==0 or not DoesEntityExist(ped) or GetEntityHealth(ped)<=0 or m.isdead or m.inlaststand or foot and GetVehiclePedIsIn(ped,false)~=0 then return nil end
 if GetResourceState('ub_police')~='started' or exports.ub_police:IsPoliceJailed(a.src)~=false or exports.ub_police:IsPoliceDetainee(a.src)~=false or not same(a) then return nil end
 return ped
end
local function auth(a,min,needDuty)
 if not same(a) then return nil end
 local r=rank(a);if r<min then return nil end
 local d=duties[a.src]
 if needDuty and (not d or d.license~=a.license or d.cid~=a.cid or d.epoch~=a.epoch or d.rank~=r or not alive(a,false))then return nil end
 a.rank=r;a.duty=d and d.key;return a
end
-- External legacy configuration remains scoped to explicit ACEs. J staff ranks never grant broad commands.
exports('IsUBHeadAdmin',function(s)return s==0 or head(s)end)
function UBCommandStaffScope(src)
 if not enabled() then return 0,false end
 local a=identity(src);if not a then return 0,false end
 local r=rank(a);return r,r>0 and auth(a,1,true)~=nil
end
local function audit(a,k,t,reason,details,seconds,delta)
 local key=MySQL.scalar.await('SELECT UUID()')
 if type(key)~='string' or #key~=36 or not auth(a,1,true) then return nil end
 return tonumber(MySQL.insert.await([[INSERT INTO ub_admin_actions(request_key,actor_license,actor_cid,actor_rank,duty_key,actor_name,action,target_license,target_cid,target_name,reason,details,duration_seconds,delta_amount,created_at,updated_at)
 VALUES(?,?,?,?,?,?,?,NULLIF(?,''),NULLIF(?,''),NULLIF(?,''),?,NULLIF(?,''),?,?,?,?)]],{key,a.license,a.cid,a.rank,a.duty,a.name,k,t and t.license or '',t and t.cid or '',t and t.name or '',reason,details or '',seconds or 0,delta or 0,os.time(),os.time()}))
end
local function state(n,v,from)
 return MySQL.update.await('UPDATE ub_admin_actions SET status=?,updated_at=? WHERE id=? AND status=?',{v,os.time(),n,from or 'prepared'})==1
end
local function completed(n)return MySQL.scalar.await('SELECT status FROM ub_admin_actions WHERE id=?',{n})=='completed'end
local function validTarget(a,b,min)
 if not b or b.src==a.src or b.license==a.license or not same(b) or not auth(a,min,true) then return false end
 local br=rank(b)
 return same(a) and same(b) and br<a.rank
end
local function xyz(p)return {x=p.x,y=p.y,z=p.z}end
local function world(p)return type(p)=='table' and type(p.x)=='number' and type(p.y)=='number' and type(p.z)=='number' and p.x>=-4500 and p.x<=4500 and p.y>=-4500 and p.y<=8500 and p.z>=-150 and p.z<=1000 end
local function stopSpectate(s,reason)
 local d=spectating[s];if not d then return end
 spectating[s]=nil
 if same(d.actor) then
  local ped=GetPlayerPed(s)
  if ped==d.ped and DoesEntityExist(ped)then FreezeEntityPosition(ped,false);if alive(d.actor,false) and world(d.origin) then pcall(SetEntityCoords,ped,d.origin.x,d.origin.y,d.origin.z,false,false,false,false)end end
  TriggerClientEvent('ub_core:client:staffSpectate',s,{active=false,key=d.key})
  say(s,'Spectate završen: '..reason)
 end
 pcall(MySQL.update.await,'UPDATE ub_admin_actions SET details=?,updated_at=? WHERE id=? AND status=\'completed\'',{'Spectate završen: '..reason,os.time(),d.audit})
end
local function releaseFreeze(s,reason)
 local f=frozen[s];if not f then return end;frozen[s]=nil
 if same(f.target) and GetPlayerPed(s)==f.ped and DoesEntityExist(f.ped)then pcall(FreezeEntityPosition,f.ped,false);say(s,'Administrativno zamrzavanje završeno.')end
 pcall(MySQL.update.await,'UPDATE ub_admin_actions SET details=?,updated_at=? WHERE id=? AND status=\'completed\'',{'Freeze završen: '..reason,os.time(),f.audit})
end
local function endDuty(s,reason)
 local d=duties[s];if not d then return end;duties[s]=nil;selection[s]=nil
 stopSpectate(s,reason)
 for v,f in pairs(frozen)do if f.owner.src==s and f.owner.license==d.license then releaseFreeze(v,reason)end end
 local ok,n=pcall(MySQL.update.await,'UPDATE ub_admin_duty SET active_slot=NULL,ended_at=GREATEST(started_at,?),end_reason=? WHERE session_key=? AND active_slot=1',{os.time(),reason,d.key})
 if same(d)then TriggerClientEvent('ub_core:client:staffDuty',s,false)end
end
local function onDuty(a)
 if not auth(a,1,false) or not alive(a,true) or duties[a.src] then return bad('Dužnost nije dostupna.')end
 local key=MySQL.scalar.await('SELECT UUID()');if type(key)~='string' or #key~=36 or not same(a) then return bad()end
 if MySQL.update.await('INSERT INTO ub_admin_duty(session_key,license,citizenid,rank_no,started_at) VALUES(?,?,?,?,?)',{key,a.license,a.cid,a.rank,os.time()})~=1 then return bad()end
 if not same(a) or rank(a)~=a.rank or not alive(a,true) then
  MySQL.update.await("UPDATE ub_admin_duty SET active_slot=NULL,ended_at=GREATEST(started_at,?),end_reason='identity changed' WHERE session_key=?",{os.time(),key});return bad()
 end
 a.key=key;duties[a.src]=a;TriggerClientEvent('ub_core:client:staffDuty',a.src,{rank=C.ranks[a.rank]});return good('Na administratorskoj dužnosti.')
end
local function token(a,b)
 seq=seq+1;selection[a.src]=selection[a.src] or {};selection[a.src][b.src]={t=b,token=tostring(seq),expires=GetGameTimer()+120000}
 return tostring(seq)
end
local function selected(a,d,immediate)
 if type(d)~='table' or not int(d.target,1,65535)then return nil end
 if immediate then return identity(d.target)end
 local q=selection[a.src] and selection[a.src][d.target];if q and q.token==d.token and q.expires>=GetGameTimer() and same(q.t)then return q.t end
end
local function byLicense(l)
 for _,v in ipairs(GetPlayers())do local s=tonumber(v);if UBAdminLicense(s)==l then return identity(s)end end
end
local function action(a,d,immediate)
 if type(d)~='table' or type(d.action)~='string' or not C.actions[d.action] then return bad()end
 local k=d.action;local min=C.actions[k]
 if not auth(a,min,true) or spectating[a.src] then return bad('Nedovoljno ovlaštenje, dužnost ili aktivan spectate.')end
 local why=clean(d.reason,5,240);if not why then return bad('Obavezno obrazloženje (5–240 znakova).')end
 if k=='unban' or k=='voidWarn' then
  if not id(d.sanction)then return bad()end
  local r=MySQL.single.await("SELECT id,target_license,target_cid,target_name,issuer_rank,kind FROM ub_admin_sanctions WHERE id=? AND status='active'",{d.sanction})
  if not r or tonumber(r.issuer_rank)>a.rank or r.target_license==a.license or k=='unban' and r.kind~='ban' or k=='voidWarn' and r.kind~='warn' then return bad()end
  local live=byLicense(r.target_license);if live and rank(live)>=a.rank then return bad('Zaštićen rang.')end
  local t={license=r.target_license,cid=r.target_cid,name=r.target_name};local n=audit(a,k,t,why,'Sankcija #'..d.sanction)
  if not n then return bad()end
  MySQL.query.await('CALL ub_admin_revoke_sanction(?,?,?)',{n,d.sanction,os.time()})
  return completed(n) and good('Sankcija opozvana.')or bad()
 end
 if k=='waypoint' then
  if not world(d.point) or not alive(a,true) then return bad('Marker ili pozicija nisu sigurni.')end
  local loc=d.point;local n=audit(a,k,nil,why,('%.1f %.1f %.1f'):format(loc.x,loc.y,loc.z))
  if not n or not auth(a,min,true) or not alive(a,true) then if n then state(n,'failed')end;return bad()end
  if not state(n,'executing')then return bad()end
  if not same(a) or not alive(a,true)then state(n,'failed','executing');return bad()end
  SetEntityCoords(GetPlayerPed(a.src),loc.x,loc.y,loc.z,false,false,false,false)
  state(n,'completed','executing');return good('Teleport zatražen; provjeri lokaciju.')
 end
 local b=selected(a,d,immediate)
 if not validTarget(a,b,min) then return bad('Igrač nije dostupan, sesija se promijenila ili je rang zaštićen.')end
 local seconds=0;local delta=0
 if k=='ban' then
  if not int(d.days,0,C.maxBanDays[a.rank] or 0) or d.days==0 and a.rank~=5 then return bad('Nevažeće trajanje bana.')end;seconds=d.days*86400
 elseif k=='bankAdjust' then
  if not int(d.delta,-C.maxBankCorrection,C.maxBankCorrection) or d.delta==0 then return bad('Korekcija mora biti između -$5000 i +$5000.')end;delta=d.delta
 end
 if targetLocks[b.license]then return bad('Druga radnja nad igračem je u toku.')end
 targetLocks[b.license]=true
 local ok,answer=pcall(function()
  if k=='bankAdjust' and (tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM ub_admin_actions WHERE action='bankAdjust' AND target_cid=? AND status IN('prepared','executing','review')",{b.cid}))or 0)>0 then return bad('Neriješena prethodna korekcija; prvo provjeri audit.')end
  local n=audit(a,k,b,why,nil,seconds,delta)
  if not n then return bad()end
  if not validTarget(a,b,min) then state(n,'failed');return bad('Uslovi promijenjeni.')end
  if k=='warn' or k=='ban' then
   MySQL.query.await('CALL ub_admin_sanction(?,?)',{n,os.time()})
   if not completed(n)then return bad()end
   if same(b)then
    if k=='ban' then DropPlayer(b.src,('UnitedBalkan | Ban #%s. %s'):format(n,why))
    else
     local count=tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM ub_admin_sanctions WHERE target_license=? AND kind='warn' AND status='active' AND expires_at>?",{b.license,os.time()}))or 0
     if same(b) then say(b.src,('Administrativna opomena (%d/%d): %s'):format(count,C.warnKickCount,why),'warning');if count>=C.warnKickCount then DropPlayer(b.src,'Tri aktivne administrativne opomene: '..why)end end
    end
   end
   return good(k=='ban' and 'Ban evidentiran na računu.' or 'Opomena evidentirana.')
  elseif k=='bankAdjust' then
   if not UBAdminBankCorrection then state(n,'failed');return bad('Finansijski sloj nije spreman.')end
   local v=UBAdminBankCorrection(b.src,b.cid,b.license,n)
   return v==true and good('Bankovna korekcija potvrđena.')or bad('Korekcija nije potvrđena. Provjeri audit; ne ponavljaj naslijepo.')
  end
  if not state(n,'executing')then return bad()end
  if not validTarget(a,b,min)then state(n,'failed','executing');return bad()end
  if k=='kick'then DropPlayer(b.src,'UnitedBalkan | Kick: '..why)
  elseif k=='gotoPlayer' or k=='bring' then
   local ap,bp=alive(a,true),alive(b,true)
   if not ap or not bp or frozen[a.src] or frozen[b.src] or spectating[b.src] then state(n,'failed','executing');return bad('Oba igrača moraju biti pješice u glavnom svijetu bez privođenja.')end
   local dest=GetEntityCoords(k=='bring' and ap or bp);local ped=k=='bring' and bp or ap
   if not world(xyz(dest))then state(n,'failed','executing');return bad()end
   SetEntityCoords(ped,dest.x+1.5,dest.y,dest.z,false,false,false,false)
  elseif k=='freeze' then
   local bp=alive(b,true);if not bp or frozen[b.src] or spectating[b.src]then state(n,'failed','executing');return bad()end
   frozen[b.src]={target=b,owner=a,ped=bp,expires=GetGameTimer()+C.freezeSeconds*1000,audit=n}
   FreezeEntityPosition(bp,true);say(b.src,'Privremeno administratorsko zamrzavanje: '..why)
  elseif k=='unfreeze' then
   local f=frozen[b.src];if not f or f.owner.rank>a.rank then state(n,'failed','executing');return bad('Nema aktivnog J zamrzavanja koje možeš ukinuti.')end
   releaseFreeze(b.src,'ručno ukinuto')
  elseif k=='spectate' then
   local ap,bp=alive(a,true),alive(b,false)
   if not ap or not bp or frozen[a.src] or frozen[b.src] or spectating[b.src]then state(n,'failed','executing');return bad()end
   local origin,dest=xyz(GetEntityCoords(ap)),xyz(GetEntityCoords(bp));if not world(origin) or not world(dest)then state(n,'failed','executing');return bad()end
   local key='spectate:'..n
   spectating[a.src]={actor=a,target=b,ped=ap,origin=origin,key=key,expires=GetGameTimer()+C.spectateSeconds*1000,audit=n}
   FreezeEntityPosition(ap,true);SetEntityCoords(ap,dest.x+4,dest.y,dest.z,false,false,false,false)
   TriggerClientEvent('ub_core:client:staffSpectate',a.src,{active=true,key=key,target=b.src,seconds=C.spectateSeconds})
  else state(n,'failed','executing');return bad()end
  if not state(n,'completed','executing')then return bad('Ishod je poslan, ali audit čeka provjeru.')end
  return good('Administratorska radnja evidentirana.')
 end)
 targetLocks[b.license]=nil;if not ok then print('[UB J action] '..tostring(answer));return bad('Ishod nije potvrđen; provjeri audit.')end
 return answer
end
local function guard(k,fn)
 lib.callback.register('ub_core:server:'..k,function(s,d)
  local a=identity(s);if not enabled() or not a then return bad('Admin sistem nije pokrenut.')end
  rates[s]=rates[s] or {};local now=GetGameTimer()
  if locks[a.license] or rates[s][k] and now-rates[s][k]<C.requestCooldownMs then return bad('Sačekaj.')end
  locks[a.license]=true;rates[s][k]=now;local ok,r=pcall(fn,a,d);locks[a.license]=nil
  if not ok then print('[UB J] '..tostring(r));return bad('Radnja nije potvrđena; provjeri evidenciju.')end
  return same(a) and r or bad('Sesija promijenjena.')
 end)
end
guard('staffHome',function(a)local r=rank(a);if r==0 then return bad('Nemaš administratorsku ulogu.')end;return good(nil,{rank=r,label=C.ranks[r],duty=auth(a,1,true)~=nil,spectating=spectating[a.src]~=nil})end)
guard('staffDuty',function(a,d)
 if d==false then endDuty(a.src,'off duty');return good('Dužnost završena.')end
 if d~=true then return bad()end;return onDuty(a)
end)
guard('staffPlayers',function(a)
 if not auth(a,1,true)then return bad()end
 local rows={};for _,v in ipairs(GetPlayers())do local b=identity(tonumber(v));if b and b.license~=a.license then rows[#rows+1]={id=b.src,name=b.name,token=token(a,b)}end end
 table.sort(rows,function(x,y)return x.id<y.id end)
 return good(nil,{rows=rows})
end)
guard('staffInspect',function(a,d)
 if not auth(a,1,true)then return bad()end
 local b=selected(a,d,false);if not b then return bad('Igrač više nije dostupan. Osvježi listu.')end
 local r=rank(b);if r>=a.rank then return good(nil,{player={id=b.src,name=b.name,protected=true,rank=C.ranks[r]}})end
 local p=get(b.src)
 if not p then return bad()end
 local info={id=b.src,name=b.name,rank=C.ranks[r],token=token(a,b)}
 local m=MySQL.single.await('SELECT level,respect,warns FROM ub_players_meta WHERE citizenid=?',{b.cid})or{}
 info.level=m.level;info.respect=m.respect
 info.job=MySQL.single.await('SELECT job,paydays FROM ub_job_work WHERE citizenid=?',{b.cid})
 info.org=MySQL.single.await('SELECT o.label,m.rank_no FROM ub_org_members m JOIN ub_organizations o ON o.id=m.org_id WHERE m.citizenid=?',{b.cid})
 info.warns=tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM ub_admin_sanctions WHERE target_license=? AND kind='warn' AND status='active' AND expires_at>?",{b.license,os.time()}))or 0
 if a.rank>=3 then
  info.vehicles=MySQL.query.await('SELECT vehicle,plate FROM player_vehicles WHERE citizenid=? ORDER BY id DESC LIMIT 30',{b.cid})or{}
  info.properties=MySQL.query.await('SELECT id,label,slot_cmd FROM ub_properties WHERE owner=? ORDER BY id DESC LIMIT 30',{b.cid})or{}
  info.cases=MySQL.query.await('SELECT id,offense_label,court_state,fine_amount,fine_state,jail_remaining FROM ub_police_cases WHERE subject_cid=? ORDER BY id DESC LIMIT 30',{b.cid})or{}
 end
 if a.rank>=4 then
  local n=audit(a,'inspectFinance',b,'Pregled finansija','Čitanje banke i transakcija');if not n or not validTarget(a,b,4) or not state(n,'completed')then return bad()end
  info.money=MySQL.query.await('SELECT account,amount,reason,created_at FROM ub_core_money WHERE citizenid=? ORDER BY id DESC LIMIT 30',{b.cid})or{}
  local current=get(b.src);local money=current and current.money or {};info.bank=money.bank;info.cash=money.cash
 end
 if not validTarget(a,b,1)then return bad()end
 return good(nil,{player=info})
end)
guard('staffAction',function(a,d)return action(a,d,false)end)
guard('staffSpectateStop',function(a)if not spectating[a.src]then return bad()end;stopSpectate(a.src,'ručno zaustavljeno');return good('Spectate završen.')end)
guard('staffSanctions',function(a,d)
 if not auth(a,3,true)then return bad()end
 local kind=type(d)=='table' and d.kind or 'ban';if kind~='ban' and kind~='warn' then return bad()end
 local rows=MySQL.query.await("SELECT id,target_name,kind,reason,issuer_rank,created_at,expires_at,status FROM ub_admin_sanctions WHERE kind=? AND status='active' AND (expires_at IS NULL OR expires_at>?) ORDER BY id DESC LIMIT 100",{kind,os.time()})or{}
 for _,v in ipairs(rows)do v.expiresLabel=v.expires_at and os.date('!%Y-%m-%d %H:%M UTC',tonumber(v.expires_at))or 'Trajno'end
 if not auth(a,3,true)then return bad()end;return good(nil,{rows=rows})
end)
guard('staffAudit',function(a)
 if not auth(a,4,true)then return bad()end
 local rows=MySQL.query.await('SELECT id,actor_name,actor_rank,action,target_name,reason,details,status,delta_amount,created_at,review_note FROM ub_admin_actions ORDER BY (status=\'review\') DESC,id DESC LIMIT 100')or{}
 local shifts=MySQL.query.await('SELECT citizenid,rank_no,started_at,ended_at,end_reason FROM ub_admin_duty ORDER BY started_at DESC LIMIT 50')or{}
 -- Duty log uses RP character IDs only internally; display rank and times, never identifiers.
 for _,v in ipairs(shifts)do v.citizenid=nil end
 if not auth(a,4,true)then return bad()end;return good(nil,{rows=rows,shifts=shifts})
end)
guard('staffEconomy',function(a)
 if not auth(a,4,true)then return bad()end
 local budget=MySQL.single.await('SELECT balance,reserve_total FROM ub_state_budget WHERE id=1')
 local ledger=MySQL.query.await('SELECT category,amount,reserve_amount,created_at FROM ub_state_ledger ORDER BY created_at DESC LIMIT 40')or{}
 local pending={}
 for _,v in ipairs({{'Payday',"SELECT COUNT(*) FROM ub_payday_runs WHERE status='pending'"},{'Bankovne operacije',"SELECT COUNT(*) FROM ub_finance_operations WHERE status='pending'"},{'Kaucije',"SELECT COUNT(*) FROM ub_court_reviews WHERE bond_state IN('review_debit','review_refund','debiting','refunding','debited')"},{'Admin audit',"SELECT COUNT(*) FROM ub_admin_actions WHERE status IN('prepared','executing','review')"}})do pending[#pending+1]={label=v[1],count=tonumber(MySQL.scalar.await(v[2]))or 0}end
 if not auth(a,4,true)then return bad()end;return good(nil,{budget=budget,ledger=ledger,pending=pending})
end)
guard('staffRoster',function(a)
 if not auth(a,5,true)then return bad()end
 return good(nil,{rows=MySQL.query.await('SELECT id,rank_no,enabled,display_name,updated_at FROM ub_admin_staff ORDER BY enabled DESC,rank_no DESC,id LIMIT 100')or{}})
end)
guard('staffSet',function(a,d)
 if not auth(a,5,true) or type(d)~='table' or not int(d.rank,0,4) or not clean(d.reason,5,240)then return bad()end
 local b
 if d.rank==0 then
  if not id(d.staffId)then return bad()end
  local r=MySQL.single.await('SELECT license,display_name FROM ub_admin_staff WHERE id=? AND enabled=1',{d.staffId});if not r then return bad()end
  b=byLicense(r.license)or{license=r.license,cid='',name=r.display_name}
 else b=selected(a,d,false)end
 if not b or b.license==a.license or b.src and (not same(b) or head(b.src))then return bad('Glavni admin je zaštićen.')end
 local n=audit(a,'staffSet',b,clean(d.reason,5,240),'Novi rang: '..tostring(d.rank));if not n then return bad()end
 MySQL.query.await('CALL ub_admin_staff_set(?,?,?)',{n,d.rank,os.time()})
 if not completed(n)then return bad()end
 if b.src and same(b)then endDuty(b.src,'rank changed');say(b.src,'Administratorska uloga ažurirana: '..C.ranks[d.rank])end
 return good('Rang ažuriran.')
end)

-- Reports use durable revision checks and never expose account identifiers.
local function reportView(r)
 return {id=r.id,category=r.category,body=r.body,reporter=r.reporter_name,subject=r.subject_name,status=r.status,assigned=r.assigned_name,revision=tonumber(r.revision),created=r.created_at,updated=r.updated_at}
end
local function reportCreate(a,d)
 if type(d)~='table' or not C.categories[d.category] or not clean(d.body,5,500)then return bad('Odaberi kategoriju i napiši 5–500 znakova.')end
 local b
 if d.target~=nil then b=identity(d.target);if d.category~='rule' or not b or b.license==a.license then return bad('Nevažeća meta prijave.')end end
 local last=tonumber(MySQL.scalar.await('SELECT MAX(created_at) FROM ub_admin_reports WHERE reporter_license=?',{a.license}))or 0
 if os.time()-last<C.reportCooldown then return bad('Sačekaj prije nove prijave.')end
 if not same(a) or b and not same(b) then return bad()end
 local n=MySQL.insert.await([[INSERT INTO ub_admin_reports(reporter_license,reporter_cid,reporter_name,category,body,subject_license,subject_cid,subject_name,created_at,updated_at)
 VALUES(?,?,?,?,?,NULLIF(?,''),NULLIF(?,''),NULLIF(?,''),?,?)]],{a.license,a.cid,a.name,d.category,clean(d.body,5,500),b and b.license or '',b and b.cid or '',b and b.name or '',os.time(),os.time()})
 if not n or n<=0 then return bad('Već imaš otvorenu prijavu ili servis nije dostupan.')end
 for s,q in pairs(duties)do if same(q)then say(s,'Nova prijava #'..n..' • /reporti')end end
 return good('Prijava #'..n..' zaprimljena.',{id=n})
end
local function accessReport(a,r)
 if r.reporter_license==a.license then return 'player'end
 if not auth(a,1,true)then return nil end
 if r.status=='open' or r.assigned_license==a.license or a.rank>=4 then return 'staff'end
end
local function reportRow(n)return MySQL.single.await('SELECT * FROM ub_admin_reports WHERE id=?',{n})end
local function reportAction(a,d)
 if type(d)~='table' or not id(d.id)or not id(d.revision) or not ({claim=true,message=true,close=true,requeue=true})[d.action]then return bad()end
 local r=reportRow(d.id);local who=r and accessReport(a,r);if not who or r.status=='closed' or tonumber(r.revision)~=d.revision then return bad('Prijava se promijenila. Osvježi je.')end
 local k=d.action
 if who=='player' and k~='message' and k~='close' or who=='staff' and k=='claim' and r.status~='open' or who=='staff' and k~='claim' and r.status~='claimed' then return bad()end
 local body=k=='claim' and 'Prijava preuzeta.' or k=='requeue' and 'Prijava vraćena u red.' or clean(d.body,2,500)
 if not body or not same(a)then return bad()end
 MySQL.query.await('CALL ub_admin_report_action(?,?,?,?,?,?,?,?,?)',{r.id,d.revision,a.license,a.name,who=='staff' and a.rank or 0,who=='staff' and a.duty or '',k,body,os.time()})
 local nextRow=reportRow(r.id)
 if not nextRow or tonumber(nextRow.revision)~=d.revision+1 then return bad('Prijava ažurirana; osvježi pregled.')end
 for _,l in ipairs({r.reporter_license,r.assigned_license or nextRow.assigned_license or ''})do local b=byLicense(l);if b and b.license~=a.license then say(b.src,'Prijava #'..r.id..' je ažurirana. /report')end end
 return good('Prijava ažurirana.')
end
guard('reportCreate',reportCreate)
guard('reportList',function(a,d)
 local rows
 if d==true then
  if not auth(a,1,true)then return bad()end
  rows=MySQL.query.await("SELECT * FROM ub_admin_reports WHERE reporter_license<>? AND (status='open' OR (status='claimed' AND (assigned_license=? OR ?>=4))) ORDER BY created_at LIMIT 100",{a.license,a.license,a.rank})
 else rows=MySQL.query.await('SELECT * FROM ub_admin_reports WHERE reporter_license=? ORDER BY id DESC LIMIT 30',{a.license})end
 local result={};for _,r in ipairs(rows or {})do if accessReport(a,r)then result[#result+1]=reportView(r)end end
 return good(nil,{rows=result})
end)
guard('reportDetail',function(a,d)
 if not id(d)then return bad()end
 local r=reportRow(d);local who=r and accessReport(a,r);if not who then return bad()end
 local events=MySQL.query.await('SELECT actor_name,actor_role,action,body,created_at FROM ub_admin_report_events WHERE report_id=? ORDER BY revision DESC LIMIT 100',{d})or{}
 local fresh=reportRow(d);if not fresh or tonumber(fresh.revision)~=tonumber(r.revision) or not accessReport(a,fresh)then return bad('Prijava se promijenila.')end
 return good(nil,{report=reportView(r),events=events,role=who,rank=who=='staff' and a.rank or 0,assigned=r.assigned_license==a.license})
end)
guard('reportAction',reportAction)

local function command(s,k,fn)
 local a=identity(s);if not a or not enabled()then return end
 rates[s]=rates[s]or{};local now=GetGameTimer()
 if locks[a.license] or rates[s][k] and now-rates[s][k]<C.requestCooldownMs then return end
 locks[a.license]=true;rates[s][k]=now
 local ok,r=pcall(fn,a);locks[a.license]=nil
 if not ok then print('[UB J command] '..tostring(r));if same(a)then say(s,'Ishod nije potvrđen; provjeri evidenciju.','error')end
 elseif same(a)and r and r.message then say(s,r.message,r.ok and 'success' or 'error')end
end
for name,k in pairs({['goto']='gotoPlayer',idido='gotoPlayer',gethere='bring',portajdosebe='bring',freeze='freeze',unfreeze='unfreeze',warn='warn',kick='kick',ban='ban',spectate='spectate'})do
 RegisterCommand(name,function(s,args)command(s,'staffAction',function(a)
  local d={action=k,target=tonumber(args[1]),reason=table.concat(args,' ',k=='ban' and 3 or 2)}
  if k=='ban'then d.days=tonumber(args[2])end;return action(a,d,true)
 end)end,false)
end
RegisterCommand('unban',function(s,args)command(s,'staffAction',function(a)return action(a,{action='unban',sanction=tonumber(args[1]),reason=table.concat(args,' ',2)},true)end)end,false)
RegisterCommand('specoff',function(s)command(s,'staffSpectateStop',function(a)stopSpectate(a.src,'ručno zaustavljeno');return good('Spectate zaustavljen.')end)end,false)
for name,min in pairs({a=2,hc=1})do RegisterCommand(name,function(s,args)command(s,'staffChat',function(a)
 if not auth(a,min,true)then return bad()end;local msg=clean(table.concat(args,' '),1,240);if not msg then return bad()end
 local n=audit(a,'staffChat',nil,msg,name);if not n or not state(n,'executing')then return bad()end
 for v,q in pairs(duties)do if q.rank>=min and auth(q,min,true)then TriggerClientEvent('chat:addMessage',v,{args={'['..C.ranks[a.rank]..' | '..a.name..']',msg}})end end
 state(n,'completed','executing');return good()
 end)end,false)end
RegisterCommand('pitaj',function(s,args)command(s,'reportCreate',function(a)return reportCreate(a,{category='question',body=table.concat(args,' ')})end)end,false)
RegisterCommand('prijavi',function(s,args)command(s,'reportCreate',function(a)return reportCreate(a,{category='rule',target=tonumber(args[1]),body=table.concat(args,' ',2)})end)end,false)
RegisterCommand('odgovori',function(s,args)command(s,'reportAction',function(a)
 local n=tonumber(args[1]);if not id(n)or not auth(a,1,true)then return bad()end
 local r=reportRow(n);if not r or accessReport(a,r)~='staff'then return bad()end
 return reportAction(a,{id=n,revision=tonumber(r.revision),action='message',body=table.concat(args,' ',2)})
 end)end,false)
RegisterCommand('ubadminreview',function(s,args)
 if s~=0 or not enabled()then return end
 local n,v,note=tonumber(args[1]),args[2],clean(table.concat(args,' ',3),5,240)
 if not id(n)or (v~='completed'and v~='failed')or not note then print('ubadminreview [audit ID] completed/failed [dokaz provjere]');return end
 local changed=MySQL.update.await("UPDATE ub_admin_actions SET status=?,review_note=?,updated_at=? WHERE id=? AND status='review'",{v,note,os.time(),n});print('[UB J] review rows='..tostring(changed))
end,false)

AddEventHandler('playerConnecting',function(_,_,deferrals)
 if GetConvarInt('ub_admin_enabled',0)~=1 then return end
 local s=source;deferrals.defer();Wait(0)
 local license=UBAdminLicense(s)
 if not ready or not license then deferrals.done('UnitedBalkan: administrativna provjera nije dostupna. Pokušaj kasnije.');return end
 local ok,r=pcall(MySQL.single.await,"SELECT id,reason,expires_at FROM ub_admin_sanctions WHERE target_license=? AND kind='ban' AND status='active' AND (expires_at IS NULL OR expires_at>?)",{license,os.time()})
 if not ok then deferrals.done('UnitedBalkan: provjera računa nije dostupna.');return end
 if r then deferrals.done(('UnitedBalkan | Ban #%s | %s | %s'):format(r.id,r.reason,r.expires_at and os.date('!%Y-%m-%d %H:%M UTC',tonumber(r.expires_at))or 'Trajni ban'))else deferrals.done()end
end)
AddEventHandler('playerDropped',function()
 local s=source;epochs[s]=(epochs[s]or 0)+1;rates[s]=nil;selection[s]=nil
 endDuty(s,'disconnect');releaseFreeze(s,'disconnect')
 for v,q in pairs(spectating)do if q.target.src==s then stopSpectate(v,'target disconnect')end end
end)
AddEventHandler('onResourceStop',function(name)
 if name~=GetCurrentResourceName()then return end
 for s,q in pairs(spectating)do if same(q.actor) then FreezeEntityPosition(q.ped,false);if world(q.origin)and GetPlayerRoutingBucket(s)==0 then SetEntityCoords(q.ped,q.origin.x,q.origin.y,q.origin.z,false,false,false,false)end end end
 for s,q in pairs(frozen)do if same(q.target)then FreezeEntityPosition(q.ped,false)end end
end)
MySQL.ready(function()
 local ok,err=pcall(function()
  assert(tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN('ub_admin_staff','ub_admin_duty','ub_admin_actions','ub_admin_sanctions','ub_admin_reports','ub_admin_report_events')"))==6,'Missing J tables')
  assert(tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN('ub_admin_sanction','ub_admin_revoke_sanction','ub_admin_staff_set','ub_admin_report_action') AND ROUTINE_TYPE='PROCEDURE'"))==4,'Missing J procedures')
  MySQL.update.await("UPDATE ub_admin_duty SET active_slot=NULL,ended_at=GREATEST(started_at,?),end_reason='restart' WHERE active_slot=1",{os.time()})
  MySQL.update.await("UPDATE ub_admin_actions SET status='review',updated_at=?,review_note='Restart: provjeri ishod prije zatvaranja' WHERE status IN('prepared','executing')",{os.time()})
 end)
 ready=ok;if not ok then print('[UB J] disabled: '..tostring(err))end
end)
CreateThread(function()
 local tick=0
 while true do Wait(2000)
  if ready then
   local ok,err=pcall(function()
    for s,q in pairs(frozen)do if GetGameTimer()>=q.expires then releaseFreeze(s,'istek')end end
    for s,q in pairs(spectating)do if GetGameTimer()>=q.expires then stopSpectate(s,'istek')end end
    for s,d in pairs(duties)do if not enabled()or not auth(d,1,true)then endDuty(s,'duty invalid')end end
    for s,q in pairs(frozen)do if GetGameTimer()>=q.expires or not validTarget(q.owner,q.target,2)or not alive(q.target,true)or GetPlayerPed(s)~=q.ped then releaseFreeze(s,'istek ili promjena uslova')end end
    for s,q in pairs(spectating)do if GetGameTimer()>=q.expires or not validTarget(q.actor,q.target,2)or not alive(q.target,false)or GetPlayerPed(s)~=q.ped then stopSpectate(s,'istek ili promjena uslova')end end
    tick=tick+1
    if tick%5==0 then
     MySQL.update.await("UPDATE ub_admin_sanctions SET status='expired',active_ban=NULL,closed_at=?,closed_by='system',close_reason='Istek' WHERE status='active' AND expires_at IS NOT NULL AND expires_at<=?",{os.time(),os.time()})
     local rows=MySQL.query.await("SELECT id,revision,assigned_license FROM ub_admin_reports WHERE status='claimed' ORDER BY updated_at LIMIT 100")or{}
     for _,r in ipairs(rows)do local b=byLicense(r.assigned_license);if not b or not auth(b,1,true)then pcall(MySQL.query.await,'CALL ub_admin_report_action(?,?,?,?,?,?,?,?,?)',{r.id,r.revision,'system','Sistem',0,'','requeue','Administrator više nije na dužnosti.',os.time()})end end
     MySQL.update.await("UPDATE ub_admin_actions SET status='review',updated_at=?,review_note='Dugotrajna nepotvrđena radnja' WHERE status IN('prepared','executing') AND updated_at<?",{os.time(),os.time()-120})
    end
   end);if not ok then print('[UB J maintenance] '..tostring(err))end
  end
 end
end)

-- K diagnostic: read-only, no assignment or identifier disclosure. Run from txAdmin console.
RegisterCommand('ubheadcheck',function(src,args)
 if src~=0 then return end
 local target=tonumber(args[1]);if not int(target,1,65535) then print('ubheadcheck [online server ID]');return end
 local a=identity(target)
 if not a then print('[UB K] Character not loaded or no standard license identifier.');return end
 print(('[UB K] ID %d: ub.org.head=%s | ub.admin.head=%s | J ready=%s'):format(target,tostring(IsPlayerAceAllowed(target,'ub.org.head')),tostring(IsPlayerAceAllowed(target,'ub.admin.head')),tostring(ready)))
end,false)
