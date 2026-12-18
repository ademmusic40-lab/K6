-- Server-authoritative fictional alarm state attached ONLY to one bank mission.
local C,S,B=UBOrgConfig,UBIllegalSpecializations,UBBankHeists
local active,byOrg,rates,busy,epoch={},{},{},{},{}
local ready=false
local function enabled()return ready and GetConvarInt('ub_bank_heist_enabled',0)==1 end
local function player(s)local p=exports.qbx_core:GetPlayer(s);return p and p.PlayerData end
local function cid(s)local p=player(s);return p and p.citizenid end
local function same(s,a,e)return a and cid(s)==a and (epoch[s] or 0)==e end
local function bad(m)return {ok=false,message=m or 'Radnja nije potvrđena.'}end
local function ok(m,r)r=r or {};r.ok=true;r.message=m;return r end
local function pos(s)
 local p=player(s);local m=p and p.metadata or {};local ped=GetPlayerPed(s)
 if not p or not ped or ped==0 or m.isdead or m.inlaststand or GetEntityHealth(ped)<=0 or GetPlayerRoutingBucket(s)~=0 or GetVehiclePedIsIn(ped,false)~=0 then return nil end
 return GetEntityCoords(ped)
end
local function point(r,k)
 local x,y,z=tonumber(r[k..'_x']),tonumber(r[k..'_y']),tonumber(r[k..'_z'])
 return x and y and z and {x=x,y=y,z=z} or nil
end
local function dist(p,q)if not p or not q then return math.huge end;return math.sqrt((p.x-q.x)^2+(p.y-q.y)^2+(p.z-q.z)^2)end
local function near(s,r,k)return dist(pos(s),point(r,k))<=B.range end
local function site(id)return MySQL.single.await('SELECT * FROM ub_bank_heist_sites WHERE id=?',{id})end
local function validSite(c)
 local r=site(c.site.id);return r and tonumber(r.enabled)==1 and tonumber(r.revision)==tonumber(c.site.revision)
end
local function org(s,a,e)
 if not same(s,a,e) or not enabled() or not pos(s) or GetResourceState('ub_police')~='started' then return nil end
 if exports.ub_police:IsPoliceJailed(s)~=false or exports.ub_police:IsPoliceDetainee(s)~=false or exports.ub_core:CanTakeIllegalJob(s,false)~=true then return nil end
 local o,read=UBOrganizationForCid(a)
 if not read or not o or not S.criminalKinds[o.kind] or tonumber(o.enabled)~=1 or exports.ub_core:IsOrganizationOnDuty(s,tonumber(o.id),'duty')~=true or not same(s,a,e) then return nil end
 return tonumber(o.id)
end
local function hacker(s,a,e,id)
 local h=exports.ub_core:CanRunOrgSpecialMission(s,'bank')
 return h and tonumber(h.org)==id and same(s,a,e)
end
local function close(c)
 if active[c.site.id]==c then active[c.site.id]=nil end
 if byOrg[c.org]==c then byOrg[c.org]=nil end
end
local function status(c)return {site=c.site.id,label=c.site.label,bank_type=c.site.bank_type,stage=c.stage,coords=point(c.site,c.stage=='hack' and 'panel' or c.stage=='prepared' and 'entry' or 'vault')}end
local function guard(n,f,admin)
 lib.callback.register('ub_core:server:'..n,function(s,d)
  local a,e=cid(s),epoch[s] or 0;local t=GetGameTimer()
  if not ready or not a or not admin and not enabled() or busy[a] or rates[s] and t-rates[s]<800 then return bad('Sačekaj ili provjeri konfiguraciju.')end
  busy[a]=true;rates[s]=t;local yes,r=pcall(f,s,a,e,d);busy[a]=nil
  if not yes then
   for _,c in pairs(active)do if c.src==s and c.actor==a then close(c)end end
   print('[UB G8.3] '..tostring(r));return bad()
  end
  return same(s,a,e) and r or bad('Sesija promijenjena.')
 end)
end
local function available(r,id)
 return r and tonumber(r.enabled)==1 and not active[r.id] and not byOrg[id] and tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM ub_bank_heists WHERE (site_id=? OR org_id=?) AND created_at>UNIX_TIMESTAMP()-3600',{r.id,id}))==0
end
local function new(s,a,e,r,id,stage)
 local key=MySQL.scalar.await('SELECT UUID()')
 if type(key)~='string' or active[r.id] or byOrg[id] or org(s,a,e)~=id or active[r.id] or byOrg[id] then return nil end
 local c={site=r,org=id,key=key,src=s,actor=a,epoch=e,stage=stage}
 active[r.id]=c;byOrg[id]=c;return c
end
local function report(c,s)
 local yes,r=pcall(function()return exports.ub_police:CreateCrimeDispatch(s,'bank_robbery',c.key)end)
 if yes and r==true then c.reported=true;return true end
 return false
end
guard('bankHackStart',function(s,a,e,id)
 local o=org(s,a,e);if not o or not C.int(id,1,2147483647) or not hacker(s,a,e,o) then return bad('Potreban je Haker na dužnosti kriminalne organizacije.')end
 local r=site(id);if not available(r,o) or not near(s,r,'panel') then return bad('Dođi do aktivnog RP panela.')end
 local c=new(s,a,e,r,o,'hack');if not c then return bad()end
 if not near(s,r,'panel') or active[r.id]~=c or not hacker(s,a,e,o) then close(c);return bad()end
 c.finish=GetGameTimer()+B.hackSeconds*1000;c.last=GetGameTimer();c.deadline=c.finish+5000
 return ok('RP zadatak na panelu započet.',{duration=B.hackSeconds*1000,task=status(c)})
end)
guard('bankHackFinish',function(s,a,e)
 local o=org(s,a,e);local c=o and byOrg[o];local t=GetGameTimer()
 if not c or c.stage~='hack' or c.actor~=a or c.src~=s or c.epoch~=e or t<c.finish then return bad()end
 if t>c.deadline or t-c.last>2500 or not near(s,c.site,'panel') or not validSite(c) or not hacker(s,a,e,o) or active[c.site.id]~=c then close(c);return bad('RP zadatak nije potvrđen.')end
 c.hacker=a;c.stage='prepared';c.deadline=t+B.preparationSeconds*1000
 return ok('Alarm i videonadzor odgođeni samo za ovu pljačku. Prati GPS do ulaza.',{task=status(c)})
end)
guard('bankEnter',function(s,a,e,id)
 local o=org(s,a,e);if not o or not C.int(id,1,2147483647) then return bad()end
 local r=site(id);if not r or tonumber(r.enabled)~=1 or not near(s,r,'entry') then return bad('Dođi do mapiranog ulaza.')end
 local c=active[id]
 if c then
  if c.org~=o or c.stage~='prepared' or GetGameTimer()>=c.deadline or not validSite(c) or active[id]~=c or c.stage~='prepared' then return bad('Banka je zauzeta.')end
  c.stage='entering'
 else
  if not available(r,o) then return bad('Banka ili organizacija na čekanju.')end
  c=new(s,a,e,r,o,'entry');if not c then return bad()end
  if not near(s,r,'entry') or not report(c,s) then close(c);return bad('Dojava MUP-u nije potvrđena.')end
 end
 if org(s,a,e)~=o or not near(s,r,'entry') or active[id]~=c then close(c);return bad()end
 c.src=s;c.actor=a;c.epoch=e;c.stage='vault';c.deadline=GetGameTimer()+B.missionSeconds*1000
 return ok(c.hacker and 'Dojava odgođena do preuzimanja plijena.' or 'MUP je obaviješten.',{task=status(c)})
end)
guard('bankVaultStart',function(s,a,e)
 local o=org(s,a,e);local c=o and byOrg[o];local t=GetGameTimer()
 if not c or c.stage~='vault' or c.actor~=a or c.src~=s or c.epoch~=e or t>=c.deadline or not validSite(c) or not near(s,c.site,'vault') or active[c.site.id]~=c then return bad('Dođi do dodijeljenog trezora.')end
 c.stage='collect';c.finish=t+B.vaultSeconds*1000;c.last=t;c.deadline=c.finish+5000
 return ok('RP preuzimanje plijena započeto.',{duration=B.vaultSeconds*1000,task=status(c)})
end)
guard('bankVaultFinish',function(s,a,e)
 local o=org(s,a,e);local c=o and byOrg[o];local t=GetGameTimer()
 if not c or c.stage~='collect' or c.actor~=a or c.src~=s or c.epoch~=e or t<c.finish then return bad()end
 if t>=c.deadline or t-c.last>2500 or not validSite(c) or not near(s,c.site,'vault') or active[c.site.id]~=c then close(c);return bad('Radnja nije potvrđena.')end
 c.stage='settling'
 -- Normal robbery is already reported at entry. A completed in-game hack only defers this mission's dispatch.
 if not c.reported and not report(c,s) then close(c);return bad('Dojava MUP-u nije potvrđena. Nema isplate.')end
 if org(s,a,e)~=o or not near(s,c.site,'vault') then close(c);return bad()end
 local yes=pcall(MySQL.query.await,'CALL ub_bank_heist_settle(?,?,?,?,?,?)',{c.key,o,a,c.hacker or '',c.site.id,c.site.revision})
 local r=MySQL.single.await('SELECT amount FROM ub_bank_heists WHERE request_key=? AND org_id=?',{c.key,o})
 close(c)
 if not r then return bad(yes and 'Iznos nije odobren.' or 'Upis nije potvrđen; provjeri evidenciju.')end
 return ok(('$%d prebačeno u ilegalnu kasu organizacije.'):format(r.amount))
end)
guard('bankCancel',function(s,a,e)
 local o=org(s,a,e);local c=o and byOrg[o];if not c or c.actor~=a or c.stage=='settling' then return bad()end
 close(c);return ok('Pljačka prekinuta. Odgoda alarma je poništena.')
end)
guard('bankView',function(s,a,e)
 local o=org(s,a,e);if not o then return bad('Samo član kriminalne organizacije na dužnosti.')end
 local rows=MySQL.query.await('SELECT id,label,bank_type,entry_x,entry_y,entry_z,panel_x,panel_y,panel_z FROM ub_bank_heist_sites WHERE enabled=1 ORDER BY id LIMIT 20')
 local c=byOrg[o]
 return ok(nil,{sites=rows or {},task=c and status(c) or nil})
end)
local function validType(t)return type(t)=='string' and B.bankTypes[t]~=nil end
local function head(s,a,e)return same(s,a,e) and IsPlayerAceAllowed(s,'ub.org.head')end
guard('bankMapList',function(s,a,e)
 if not head(s,a,e) then return bad('Samo glavni admin.')end
 return ok(nil,{sites=MySQL.query.await('SELECT * FROM ub_bank_heist_sites ORDER BY id LIMIT 20') or {}})
end,true)
guard('bankMapWrite',function(s,a,e,d)
 if not head(s,a,e) or type(d)~='table' then return bad()end
 if d.action=='new' then
  local p=pos(s);if not p or not C.text(d.label,3,80) or not validType(d.bankType) or tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM ub_bank_heist_sites'))>=B.maxSites then return bad()end
  local id=MySQL.insert.await('INSERT INTO ub_bank_heist_sites(label,entry_x,entry_y,entry_z,bank_type) VALUES(?,?,?,?,?)',{d.label,p.x,p.y,p.z,d.bankType})
  return id and ok('Ulaz mapiran; lokacija još neaktivna.') or bad()
 end
 if not C.int(d.id,1,2147483647) or not C.int(d.revision,1,9007199254740991) or active[d.id] then return bad()end
 local r=site(d.id);if not r or tonumber(r.revision)~=d.revision then return bad()end
 local n
 if d.action=='panel' or d.action=='vault' then
  local p=pos(s);if tonumber(r.enabled)~=0 or not p or dist(p,point(r,'entry'))>200 then return bad('Mapiraj pješke u krugu 200m od ulaza, dok je lokacija neaktivna.')end
  local k=d.action;n=MySQL.update.await(('UPDATE ub_bank_heist_sites SET %s_x=?,%s_y=?,%s_z=?,revision=revision+1 WHERE id=? AND revision=? AND enabled=0'):format(k,k,k),{p.x,p.y,p.z,d.id,d.revision})
 elseif d.action=='type' and validType(d.bankType) then
  if tonumber(r.enabled)~=0 then return bad('Prvo deaktiviraj banku.')end
  n=MySQL.update.await('UPDATE ub_bank_heist_sites SET bank_type=?,revision=revision+1 WHERE id=? AND revision=? AND enabled=0',{d.bankType,d.id,d.revision})
 elseif d.action=='enabled' and C.int(d.enabled,0,1) then
  if d.enabled==1 and (not point(r,'panel') or not point(r,'vault') or dist(point(r,'entry'),point(r,'vault'))<5 or dist(point(r,'panel'),point(r,'vault'))<5)then return bad('Prvo provjeri i mapiraj različite lokacije panela, ulaza i trezora.')end
  n=MySQL.update.await('UPDATE ub_bank_heist_sites SET enabled=?,revision=revision+1 WHERE id=? AND revision=?',{d.enabled,d.id,d.revision})
 end
 return n==1 and ok('Lokacija ažurirana.') or bad()
end,true)
CreateThread(function()
 local yes,n=pcall(MySQL.scalar.await,"SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_bank_heist_settle' AND ROUTINE_TYPE='PROCEDURE'")
 ready=yes and tonumber(n)==1
 while true do Wait(750)
  for _,c in pairs(active)do
   if c.stage~='settling' then
    local t=GetGameTimer()
    if not enabled() or c.deadline and t>=c.deadline or not same(c.src,c.actor,c.epoch) then close(c)
    elseif c.stage=='hack' or c.stage=='collect' then
     if not near(c.src,c.site,c.stage=='hack' and 'panel' or 'vault') or t-c.last>2500 then close(c)else c.last=t end
    end
   end
  end
 end
end)
AddEventHandler('playerDropped',function()local s=source;epoch[s]=(epoch[s] or 0)+1;rates[s]=nil;for _,c in pairs(active)do if c.src==s and c.stage~='settling' then close(c)end end end)
