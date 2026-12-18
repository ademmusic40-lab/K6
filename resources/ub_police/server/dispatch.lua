-- G6.4: RP-only police warrants and dispatch. No client-supplied coordinates, identity or GTA wanted state.
local C=UBPolice.dispatch
local ready=false
local locks,last,epochs={},{},{}
local function bad(m)return {ok=false,message=m or 'Radnja nije potvrđena.'}end
local function good(m,r)r=r or {};r.ok=true;r.message=m;return r end
local function int(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
local function id(v)return int(v,1,9007199254740991)end
local function clean(v,min,max)
 if type(v)~='string' or #v>max or v:find('%c') or v:find('[<>^]') then return nil end
 v=v:match('^%s*(.-)%s*$');return #v>=min and v or nil
end
local function cid(src)
 local p=exports.qbx_core:GetPlayer(src);local v=p and p.PlayerData and p.PlayerData.citizenid
 return type(v)=='string' and #v>0 and #v<=50 and v or nil
end
local function same(src,a,e)return a~=nil and cid(src)==a and (epochs[src] or 0)==e end
local function auth(src,feature,a,e,org)
 if not same(src,a,e) or (UBPoliceIsJailed and UBPoliceIsJailed(src)) then return nil end
 local ok,b,o=pcall(function()return exports.ub_core:IsOrganizationOnDuty(src,nil,feature)end)
 if ok and b==true and type(o)=='table' and o.kind=='police' and tonumber(o.enabled)==1 and id(tonumber(o.id)) and (not org or org==tonumber(o.id)) and same(src,a,e) then return tonumber(o.id) end
end
local function coords(src)
 if GetPlayerRoutingBucket(src)~=0 then return nil end
 local p=GetPlayerPed(src);if p==0 or GetEntityHealth(p)<=0 then return nil end
 local v=GetEntityCoords(p)
 if v and math.abs(v.x)<10000 and math.abs(v.y)<10000 and math.abs(v.z)<3000 then return {x=v.x,y=v.y,z=v.z}end
end
local function near(src,r)
 local p=coords(src);local x,y,z=tonumber(r.x),tonumber(r.y),tonumber(r.z)
 return p and x and y and z and (p.x-x)^2+(p.y-y)^2+(p.z-z)^2<=C.resolveRange^2
end
local function tell(src,msg)
 TriggerClientEvent('ox_lib:notify',src,{title='UnitedBalkan | MUP',description=msg,type='inform'})
end
local function announce()
 for _,s in ipairs(GetPlayers())do
  local src=tonumber(s);local a=cid(src);local e=epochs[src] or 0
  if a and auth(src,'dispatch',a,e) then tell(src,'Nova policijska dojava. Otvori /dojave.')end
 end
end
local function run(src,fn,d)
 if not ready then return bad('Policijska evidencija se učitava ili migracija nije dostupna.')end
 local a=cid(src);local e=epochs[src] or 0;local now=GetGameTimer()
 if not a or locks[a] or (last[src] and now-last[src]<C.requestCooldownMs) then return bad('Sačekaj prije nove radnje.')end
 last[src]=now;locks[a]=true
 local ok,r=pcall(fn,src,a,e,d)
 locks[a]=nil
 if not ok then print('[UB G6.4] '..tostring(r));return bad('Evidencija nije potvrđena. Provjeri stanje prije ponavljanja.')end
 if not same(src,a,e) then return bad('Sesija promijenjena.')end
 return r
end
local function register(name,fn)lib.callback.register('ub_police:server:'..name,function(src,d)return run(src,fn,d)end)end
function UBPoliceDispatchPermissions(src)
 local a=cid(src);local e=epochs[src] or 0;local r={}
 if not ready or not a then return r end
 for _,f in ipairs({'dispatch','warrant'})do if auth(src,f,a,e) then r[#r+1]=f end end
 return r
end
local function expire()
 local t=os.time()
 MySQL.update.await([[UPDATE ub_police_warrants SET status='expired',active_slot=NULL,closed_at=GREATEST(created_at,?),close_reason='Istek roka' WHERE status='active' AND expires_at<=?]],{t,t})
 MySQL.update.await([[UPDATE ub_police_dispatch SET status='expired',active_slot=NULL,assignment_slot=NULL,closed_at=GREATEST(created_at,?),close_reason='Istek roka' WHERE status IN('open','assigned') AND expires_at<=?]],{t,t})
end
local function wanted(subject)
 local rows=MySQL.query.await([[SELECT id,severity,reason,expires_at FROM ub_police_warrants WHERE subject_cid=? AND status='active' AND expires_at>? LIMIT 1]],{subject,os.time()})
 if type(rows)~='table' then return {status='unavailable'}end
 local r=rows[1]
 return r and {status='wanted',id=r.id,severity=r.severity,reason=r.reason,expiresAt=r.expires_at} or {status='clear'}
end
-- Internal only. Callers must already have verified identity + authorization.
function UBPoliceWantedSnapshot(subject)
 if not ready then return {status='unavailable'}end
 local ok,r=pcall(wanted,subject)
 return ok and r or {status='unavailable'}
end
register('warrantIssue',function(src,a,e,d)
 if type(d)~='table' or not id(d.checkId) or not int(d.severity,1,5) then return bad('Odaberi broj potvrđene provjere i prioritet.')end
 local reason=clean(d.reason,5,120);local org=auth(src,'warrant',a,e)
 if not reason or not org then return bad('Nemaš ovlaštenje ili nedostaje RP razlog.')end
 local t=os.time()
 local r=MySQL.single.await([[SELECT c.subject_cid,p.charinfo FROM ub_police_checks c JOIN players p ON p.citizenid=c.subject_cid
 WHERE c.id=? AND c.org_id=? AND c.status='completed' AND c.action IN('identify','documents') AND c.result_summary LIKE 'identity_verified=true;%' AND c.finished_at>=? AND c.subject_cid<>?]],{d.checkId,org,t-C.checkAge,a})
 if not r then return bad('Nema valjane, potvrđene provjere identiteta iz tvoje organizacije (24 h).')end
 local info=type(r.charinfo)=='table' and r.charinfo or json.decode(r.charinfo or '{}')
 local name=type(info)=='table' and clean(tostring(info.firstname or '')..' '..tostring(info.lastname or ''),2,100)
 if not name then return bad('RP ime nije dostupno.')end
 expire()
 if not auth(src,'warrant',a,e,org) then return bad('Ovlaštenje promijenjeno.')end
 t=os.time()
 local n=MySQL.update.await([[INSERT IGNORE INTO ub_police_warrants(org_id,officer_cid,subject_cid,check_id,subject_name,severity,reason,created_at,expires_at)
 SELECT ?,?,c.subject_cid,c.id,?,?,?,?,? FROM ub_police_checks c
 WHERE c.id=? AND c.org_id=? AND c.subject_cid=? AND c.status='completed' AND c.action IN('identify','documents') AND c.result_summary LIKE 'identity_verified=true;%' AND c.finished_at>=? AND c.subject_cid<>?]],{org,a,name,d.severity,reason,t,t+C.warrantSeconds[d.severity],d.checkId,org,r.subject_cid,t-C.checkAge,a})
 return n==1 and good('Potjernica izdata. Nije presuda niti automatsko hapšenje.') or bad('Već postoji aktivna potjernica ili je ova provjera ranije iskorištena.')
end)
register('warrantList',function(src,a,e)
 if not (auth(src,'warrant',a,e) or auth(src,'dispatch',a,e)) then return bad('Nemaš ovlaštenje na dužnosti.')end
 local rows=MySQL.query.await([[SELECT id,org_id,subject_name,severity,reason,expires_at FROM ub_police_warrants WHERE status='active' AND expires_at>? ORDER BY severity DESC,id DESC LIMIT ?]],{os.time(),C.maxRows})
 local org=auth(src,'warrant',a,e);if not org and not auth(src,'dispatch',a,e) then return bad('Ovlaštenje promijenjeno.')end
 for _,r in ipairs(rows)do r.canCancel=org~=nil and org==tonumber(r.org_id);r.org_id=nil;r.remaining=math.max(0,(tonumber(r.expires_at) or 0)-os.time()) end
 return good(nil,{rows=rows})
end)
register('warrantCancel',function(src,a,e,d)
 if type(d)~='table' or not id(d.id) then return bad()end
 local reason=clean(d.reason,5,120);local org=auth(src,'warrant',a,e)
 if not reason or not org then return bad('Nemaš ovlaštenje ili razloga.')end
 local t=os.time()
 local n=MySQL.update.await([[UPDATE ub_police_warrants SET status='cancelled',active_slot=NULL,closed_at=GREATEST(created_at,?),closed_by=?,close_reason=? WHERE id=? AND org_id=? AND status='active' AND expires_at>?]],{t,a,reason,d.id,org,t})
 return n==1 and good('Potjernica povučena.') or bad('Potjernica više nije aktivna ili pripada drugoj organizaciji.')
end)
register('dispatchCall',function(src,a,e,d)
 local msg=clean(d,5,160)
 if not msg or (UBPoliceIsJailed and UBPoliceIsJailed(src)) or not coords(src) then return bad('Dojava zahtijeva RP poruku i lokaciju u glavnom svijetu.')end
 local t=os.time()
 local previous=MySQL.scalar.await('SELECT MAX(created_at) FROM ub_police_dispatch WHERE caller_cid=?',{a})
 if tonumber(previous) and t-tonumber(previous)<C.callCooldown then return bad('Sačekaj prije nove dojave.')end
 expire()
 local p=coords(src);if not p or not same(src,a,e) then return bad('Lokacija ili sesija promijenjena.')end
 local n=MySQL.update.await([[INSERT IGNORE INTO ub_police_dispatch(caller_cid,message,x,y,z,created_at,expires_at) VALUES(?,?,?,?,?,?,?)]],{a,msg,p.x,p.y,p.z,t,t+C.callSeconds})
 if n~=1 then return bad('Već imaš otvorenu dojavu.')end
 CreateThread(announce)
 return good('Dojava evidentirana; nije garancija dolaska patrole.')
end)
register('dispatchOwn',function(src,a,e)
 local r=MySQL.single.await([[SELECT id,message,status,expires_at FROM ub_police_dispatch WHERE caller_cid=? AND status IN('open','assigned') AND expires_at>? LIMIT 1]],{a,os.time()})
 return good(nil,{row=r})
end)
register('dispatchCancel',function(src,a,e,d)
 if not id(d) then return bad()end
 local t=os.time()
 local n=MySQL.update.await([[UPDATE ub_police_dispatch SET status='cancelled',active_slot=NULL,assignment_slot=NULL,closed_at=GREATEST(created_at,?),close_reason='Pozivalac otkazao' WHERE id=? AND caller_cid=? AND status='open' AND expires_at>?]],{t,d,a,t})
 return n==1 and good('Dojava otkazana.') or bad('Dojava nije tvoja, istekla je ili je patrola već preuzela.')
end)
register('dispatchList',function(src,a,e)
 local org=auth(src,'dispatch',a,e);if not org then return bad('Nemaš ovlaštenje na dužnosti.')end
 local rows=MySQL.query.await([[SELECT id,message,status,expires_at,(assigned_cid=? AND assigned_org=?) AS mine FROM ub_police_dispatch
 WHERE status IN('open','assigned') AND expires_at>? ORDER BY (assigned_cid=? AND assigned_org=?) DESC,created_at ASC LIMIT ?]],{a,org,os.time(),a,org,C.maxRows})
 if not auth(src,'dispatch',a,e,org) then return bad('Ovlaštenje promijenjeno.')end
 for _,r in ipairs(rows)do r.mine=tonumber(r.mine)==1 or r.mine==true;r.remaining=math.max(0,(tonumber(r.expires_at) or 0)-os.time()) end
 return good(nil,{rows=rows})
end)
local function assignment(src,a,e,d)
 local org=auth(src,'dispatch',a,e);if not org or not id(d) then return nil end
 local row=MySQL.single.await([[SELECT id,x,y,z FROM ub_police_dispatch WHERE id=? AND status='assigned' AND assigned_cid=? AND assigned_org=? AND expires_at>?]],{d,a,org,os.time()})
 if row and auth(src,'dispatch',a,e,org) then return row,org end
end
register('dispatchClaim',function(src,a,e,d)
 local org=auth(src,'dispatch',a,e);if not org or not id(d) or not coords(src) then return bad('Samo patrola na dužnosti u glavnom svijetu.')end
 expire()
 if not auth(src,'dispatch',a,e,org) then return bad('Ovlaštenje promijenjeno.')end
 local t=os.time()
 local n=MySQL.update.await([[UPDATE IGNORE ub_police_dispatch SET status='assigned',assigned_cid=?,assigned_org=?,assignment_slot=1,assigned_at=? WHERE id=? AND status='open' AND expires_at>?]],{a,org,t,d,t})
 if n~=1 then return bad('Dojava nije dostupna ili već imaš preuzetu dojavu.')end
 local row=assignment(src,a,e,d);if not row then return bad('Dojava preuzeta; ponovo provjeri stanje.')end
 return good('Dojava preuzeta.',{position={x=row.x,y=row.y,z=row.z}})
end)
register('dispatchGPS',function(src,a,e,d)
 local row=assignment(src,a,e,d)
 return row and good('GPS postavljen.',{position={x=row.x,y=row.y,z=row.z}}) or bad('Dojava nije dodijeljena tebi.')
end)
register('dispatchRelease',function(src,a,e,d)
 local r,org=assignment(src,a,e,d);if not r then return bad('Dojava nije dodijeljena tebi.')end
 local n=MySQL.update.await([[UPDATE ub_police_dispatch SET status='open',assigned_cid=NULL,assigned_org=NULL,assignment_slot=NULL,assigned_at=NULL WHERE id=? AND status='assigned' AND assigned_cid=? AND assigned_org=? AND expires_at>?]],{d,a,org,os.time()})
 return n==1 and good('Dojava vraćena slobodnoj patroli.') or bad()
end)
register('dispatchResolve',function(src,a,e,d)
 if type(d)~='table' then return bad()end
 local reason=clean(d.reason,5,120)
 local r,org=assignment(src,a,e,d.id)
 if not reason or not r or not near(src,r) then return bad('Potrebno je doći na lokaciju dojave i navesti ishod.')end
 local t=os.time()
 local n=MySQL.update.await([[UPDATE ub_police_dispatch SET status='resolved',active_slot=NULL,assignment_slot=NULL,closed_at=GREATEST(created_at,?),close_reason=? WHERE id=? AND status='assigned' AND assigned_cid=? AND assigned_org=? AND expires_at>?]],{t,reason,d.id,a,org,t})
 return n==1 and good('Dojava završena. Ishod evidentiran.') or bad()
end)
-- Trusted future RP modules only. Disabled by default. No public client callback.
exports('CreateCrimeDispatch',function(src,code,ref)
 local caller=GetInvokingResource()
 if not ready or not caller or not int(src,1,65535) or not C.crimeResources[caller] or type(code)~='string' or not C.crimeTypes[code] or not clean(ref,1,60) then return false end
 local key=caller..':'..ref;if #key>120 then return false end
 local p=coords(src);if not p or not cid(src) then return false end
 local t=os.time()
 local ok,n=pcall(MySQL.update.await,[[INSERT IGNORE INTO ub_police_dispatch(crime_ref,message,x,y,z,created_at,expires_at) VALUES(?,?,?,?,?,?,?)]],{key,C.crimeTypes[code],p.x,p.y,p.z,t,t+C.callSeconds})
 if ok and n==1 then CreateThread(announce);return true end
 return false
end)
local function releaseLost()
 local live={}
 for _,s in ipairs(GetPlayers())do local src=tonumber(s);local a=cid(src);if a then live[a]=src end end
 local rows=MySQL.query.await("SELECT id,assigned_cid,assigned_org,assigned_at FROM ub_police_dispatch WHERE status='assigned'")
 for _,r in ipairs(rows)do
  local src=live[r.assigned_cid];local org=tonumber(r.assigned_org)
  if not src or not auth(src,'dispatch',r.assigned_cid,epochs[src] or 0,org) then
   MySQL.update.await([[UPDATE ub_police_dispatch SET status='open',assigned_cid=NULL,assigned_org=NULL,assignment_slot=NULL,assigned_at=NULL WHERE id=? AND status='assigned' AND assigned_cid=? AND assigned_org=? AND assigned_at=? AND expires_at>?]],{r.id,r.assigned_cid,org,r.assigned_at,os.time()})
  end
 end
end
AddEventHandler('playerDropped',function()local src=source;epochs[src]=(epochs[src] or 0)+1;last[src]=nil end)
CreateThread(function()
 while true do
  local ok,err=pcall(function()
   expire()
   if not ready then
    MySQL.update.await([[UPDATE ub_police_dispatch SET status='open',assigned_cid=NULL,assigned_org=NULL,assignment_slot=NULL,assigned_at=NULL WHERE status='assigned' AND expires_at>?]],{os.time()})
    ready=true
   end
   releaseLost()
  end)
  if not ok then print('[UB G6.4 sweep] '..tostring(err))end
  Wait(C.sweepSeconds*1000)
 end
end)
