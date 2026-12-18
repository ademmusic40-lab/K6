-- G5: use canonical character and organization membership; never trust client rank, channel, GPS or time.
local C,O=UBOrgConfig,UBOrgOps
local shifts,closing,busy,rates,grants,channels,epoch={}, {}, {}, {}, {}, {}, {}
local ready=false
local panicUntil={}
local function fail(msg)return {ok=false,message=msg or 'Radnja nije potvrđena. Pokušaj ponovo.'}end
local function ok(msg)return {ok=true,message=msg or 'Sačuvano.'}end
local function pdata(src)local p=exports.qbx_core:GetPlayer(src);return p and p.PlayerData end
local function cid(src)local p=pdata(src);return p and C.text(p.citizenid,1,50) and p.citizenid or nil end
local function name(src)
 local p=pdata(src);local c=p and p.charinfo
 local n=type(c)=='table' and tostring(c.firstname or '')..' '..tostring(c.lastname or '') or ''
 return O.cleanText(n,100) or 'Član'
end
local function cleanLabel(s,fallback)return O.cleanText(s,100) or fallback end
local function notify(src,msg,kind)
 TriggerClientEvent('ox_lib:notify',src,{title='UnitedBalkan | Služba',description=msg,type=kind or 'inform'})
end
local function safe(fn,...)
 local good,r=pcall(fn,...);if not good then print('[UB G5] '..tostring(r));return fail('Registar službe nije dostupan.') end
 return r
end
local function serial(src,fn,...)
 if src<=0 or busy[src] then return fail('Sačekaj prethodnu radnju.') end
 local ticket={};busy[src]=ticket
 local r=safe(fn,...)
 if busy[src]==ticket then busy[src]=nil end
 return r
end
local function rate(src,key,ms)
 if src<=0 then return false end
 local n=GetGameTimer();local t=rates[src] or {};rates[src]=t
 if t[key] and n-t[key]<ms then return false end
 t[key]=n;return true
end
local function settings(id)
 local r=MySQL.single.await('SELECT * FROM ub_org_ops WHERE org_id=?',{id})
 if r then return r end
 local defaults={chat_color=O.defaults.color}
 for _,f in ipairs(O.features)do defaults[f..'_mask']=O.defaults[f] end
 return defaults
end
local function member(src,actor)
 if cid(src)~=actor then return nil,false end
 local org,read=UBOrganizationForCid(actor)
 if not read or cid(src)~=actor then return nil,false end
 return org and tonumber(org.enabled)==1 and org or nil,true
end
local function permitted(o,h,f)return O.allowed(o,h,f) end
local function present()
 local p={}
 for _,s in ipairs(GetPlayers())do
  local src=tonumber(s);local c=src and cid(src)
  if c then p[c]=src end
 end
 return p
end
-- Single live SQL membership snapshot for recipient selection; no public broadcast or qbx job labels.
local function group(actor)
 local rows=MySQL.query.await([[SELECT m.citizenid,m.rank_no,r.label AS rank_label,o.id,o.label,o.kind,o.enabled,o.revision,
 COALESCE(s.chat_color,0) AS chat_color FROM ub_org_members m
 JOIN ub_organizations o ON o.id=m.org_id JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no
 LEFT JOIN ub_org_ops s ON s.org_id=m.org_id
 WHERE o.enabled=1 AND m.org_id=(SELECT org_id FROM ub_org_members WHERE citizenid=?)]],{actor})
 if rows==nil then error('group not read') end
 local own
 for _,r in ipairs(rows)do if r.citizenid==actor then own=r;break end end
 return own,rows
end
local function sendGroup(src,actor,own,rows,body,isNotice)
 if not own or cid(src)~=actor then return false end
 local p=present()
 local color=O.colors[(tonumber(own.chat_color) or 0)+1] or O.colors[1]
 local prefix=('[%s] [%s] %s%s'):format(cleanLabel(own.label,'Organizacija'),cleanLabel(own.rank_label,'Član'),name(src),isNotice and ' | OBAVIJEST' or '')
 for _,r in ipairs(rows)do local dest=p[r.citizenid];if dest and cid(dest)==r.citizenid then
  TriggerClientEvent('chat:addMessage',dest,{color=color.rgb,multiline=false,args={prefix,body}})
  if isNotice then notify(dest,body) end
 end end
 return true
end
RegisterCommand('f',function(src,args)
 if not rate(src,'chat',O.chatCooldownMs) then return end
 local text=O.cleanText(table.concat(args or {},' '),O.maxChat)
 if not text then return notify(src,'/f [poruka, najviše '..O.maxChat..' znakova; bez formatiranja]','error') end
 local actor=cid(src);if not actor then return end
 local r=safe(function()
  local own,rows=group(actor)
  return sendGroup(src,actor,own,rows,text,false) and ok() or fail('Nemaš aktivnu organizaciju.')
 end)
 if not r.ok and cid(src)==actor then notify(src,r.message,'error') end
end,false)

-- pma-voice optional, server-authorized channel grants, validated on each join and every heartbeat.
local function voiceReady()
 return GetConvarInt('ub_org_voice_enabled',1)==1 and GetResourceState('pma-voice')=='started' and GetConvarInt('voice_enableRadios',1)==1
end
local function channelAllowed(src,ch)
 local g=grants[src];local s=shifts[src]
 return voiceReady() and g~=nil and s~=nil and s==g.shift and cid(src)==g.cid and g.channel==ch and os.time()<=g.expires
end
local function leaveRadio(src)
 local g=grants[src];grants[src]=nil
 if g and GetResourceState('pma-voice')=='started' then
  -- Query provider membership rather than trusting writable player state.
  pcall(function()
   local players=exports['pma-voice']:getPlayersInRadioChannel(g.channel)
   if type(players)=='table' and (players[src]~=nil or players[tostring(src)]~=nil) then exports['pma-voice']:setPlayerRadio(src,0) end
  end)
 end
end
local function ensureChannel(ch)
 if channels[ch] then return true end
 if not voiceReady() then return false end
 local good,err=pcall(function()
  exports['pma-voice']:addChannelCheck(ch,function(s)return channelAllowed(tonumber(s),ch)==true end)
  local occupants=exports['pma-voice']:getPlayersInRadioChannel(ch)
  if occupants~=nil and type(occupants)~='table' then error('invalid radio list') end
  for s in pairs(occupants or {}) do exports['pma-voice']:setPlayerRadio(tonumber(s),0) end
 end)
 if not good then print('[UB G5 radio] '..tostring(err));return false end
 channels[ch]=true;return true
end
local function canonicalService(src,actor,job)
 if not O.services[job] or cid(src)~=actor or GetResourceState('ub_jobs')~='started' then return false end
 local r=MySQL.single.await('SELECT job FROM ub_job_work WHERE citizenid=?',{actor})
 if not r or r.job~=job then return false end
 local good,v=pcall(function()return exports.ub_jobs:IsEmergencyServiceWorker(src,job,actor) end)
 return good and v==true and cid(src)==actor
end
local function serviceJob(src,actor)
 local r=MySQL.single.await('SELECT job FROM ub_job_work WHERE citizenid=?',{actor})
 if r and O.services[r.job] and canonicalService(src,actor,r.job) then return r.job end
end
local function shiftPolicy(src,s)
 if not s or cid(src)~=s.cid then return nil end
 if s.orgId then
  local o,read=member(src,s.cid);if not read or not o or tonumber(o.id)~=s.orgId then return nil end
  local h=settings(s.orgId)
  if not permitted(o,h,'duty') or cid(src)~=s.cid then return nil end
  return {org=o,settings=h,radio=permitted(o,h,'radio'),shared=permitted(o,h,'shared'),gps=permitted(o,h,'gps'),panic=permitted(o,h,'panic')}
 end
 if canonicalService(src,s.cid,s.job) then return {shared=true,label=O.services[s.job]} end
end
local function closeRow(id,reason)
 local changed=MySQL.update.await([[UPDATE ub_org_duty_shifts SET ended_at=last_seen_at,active_slot=NULL,end_reason=? WHERE id=? AND active_slot=1]],{reason,id})
 return changed~=nil and changed~=false
end
local function clearClient(src)
 TriggerClientEvent('ub_core:client:orgOpsGPS',src,{enabled=false,units={}})
 TriggerClientEvent('ub_core:client:orgOpsReset',src)
end
local function stopShift(src,s,reason)
 if shifts[src]~=s then return end
 shifts[src]=nil
 leaveRadio(src)
 if cid(src)==s.cid then clearClient(src) end
 closing[s.id]={reason=reason,cid=s.cid}
 local good,done=pcall(closeRow,s.id,reason)
 if good and done then closing[s.id]=nil end
end
local function recordHeartbeat(s,now)
 if now<s.lastSeen or now-s.lastSeen>O.maxHeartbeatGap then return false end
 if now==s.lastSeen then return true end
 local n=MySQL.update.await('UPDATE ub_org_duty_shifts SET last_seen_at=? WHERE id=? AND active_slot=1 AND last_seen_at=?',{now,s.id,s.lastSeen})
 if n~=1 then return false end
 s.lastSeen=now;return true
end
local function startShift(src,mode)
 if not ready then return fail('Evidencija dužnosti još nije spremna.') end
 local actor=cid(src);local gen=epoch[src] or 0
 if not actor or shifts[src] then return fail('Već si na dužnosti ili nemaš karakter.') end
 local o,h,job
 if mode=='org' then
  local read;o,read=member(src,actor)
  if not read or not o then return fail('Nema aktivne organizacije.') end
  h=settings(tonumber(o.id));if not permitted(o,h,'duty') then return fail('Tvoj čin nema pravo dužnosti.') end
 elseif mode=='service' then
  job=serviceJob(src,actor);if not job then return fail('Nisi aktivni zaposleni hitne ili vatrogasaca s važećom dozvolom.') end
 else return fail('Nepoznata vrsta dužnosti.') end
 if cid(src)~=actor or gen~=(epoch[src] or 0) then return fail() end
 -- A previous ambiguous DB start may have committed before disconnect/error; close only orphan, never a live session.
 for _,s in pairs(shifts)do if s.cid==actor then return fail('Dužnost već postoji.') end end
 local stale=MySQL.single.await('SELECT id FROM ub_org_duty_shifts WHERE citizenid=? AND active_slot=1',{actor})
 if stale and not closeRow(tonumber(stale.id),'recovery') then return fail('Prethodna dužnost čeka zatvaranje.') end
 if cid(src)~=actor or gen~=(epoch[src] or 0) then return fail() end
 local now=os.time()
 local result=MySQL.query.await('CALL ub_org_duty_begin(?,?,?,?,?)',{actor,o and tonumber(o.id) or 0,job or '',o and tonumber(o.revision) or 0,now})
 if result==nil or result==false then return fail('Dužnost nije potvrđena.') end
 local row=MySQL.single.await('SELECT * FROM ub_org_duty_shifts WHERE citizenid=? AND active_slot=1',{actor})
 if not row or tonumber(row.started_at)~=now or (o and tonumber(row.org_id)~=tonumber(o.id)) or (job and row.service_job~=job) then return fail('Dužnost čeka usklađivanje.') end
 local s={id=tonumber(row.id),cid=actor,orgId=o and tonumber(o.id),job=job,started=now,lastSeen=now}
 if cid(src)~=actor or gen~=(epoch[src] or 0) then closing[s.id]={reason='disconnect',cid=actor};return fail() end
 shifts[src]=s
 return ok('Na dužnosti si.')
end
local function toggleDuty(src,mode)
 local s=shifts[src]
 if s then
  local good,policy=pcall(shiftPolicy,src,s)
  if good and policy and shifts[src]==s then pcall(recordHeartbeat,s,os.time()) end
  stopShift(src,s,'signed_off');return ok('Dužnost završena.')
 end
 return startShift(src,mode)
end
lib.callback.register('ub_core:server:orgOpsDuty',function(src,mode)
 if not rate(src,'duty',1000) then return fail('Sačekaj.') end
 return serial(src,toggleDuty,src,mode)
end)
-- Future police modules must call this and independently validate the concrete action and rank.
exports('IsOrganizationOnDuty',function(src,orgId,feature)
 local s=shifts[src];if not s or not s.orgId or os.time()-s.lastSeen>O.maxHeartbeatGap or orgId and s.orgId~=orgId then return false end
 local good,p=pcall(shiftPolicy,src,s)
 if not good or not p or shifts[src]~=s then return false end
 if feature and not (O.feature(feature) and permitted(p.org,p.settings,feature)==true) then return false end
 return true,p.org
end)
function UBCommandOrgFeatures(src,orgId)
 local s=shifts[src];if not s or s.orgId~=orgId or os.time()-s.lastSeen>O.maxHeartbeatGap then return {} end
 local p=shiftPolicy(src,s);if not p or shifts[src]~=s then return {} end
 local f={};for _,k in ipairs(O.features)do f[k]=permitted(p.org,p.settings,k)==true end
 return f
end
local function joinRadio(src,kind)
 local s=shifts[src]
 if kind=='leave' then leaveRadio(src);return ok('Službeni radio isključen.') end
 if not voiceReady() then return fail('Glasovni radio nije dostupan: potreban je pma-voice.') end
 local p=shiftPolicy(src,s)
 if not p or shifts[src]~=s then return fail('Moraš biti na odgovarajućoj dužnosti.') end
 local ch
 if kind=='org' and p.radio and s.orgId and s.orgId<=2147483647-O.radioBase then ch=O.radioBase+s.orgId
 elseif kind=='shared' and p.shared then ch=O.radioBase end
 if not ch then return fail('Nemaš pravo na taj kanal.') end
 if not ensureChannel(ch) or cid(src)~=s.cid or shifts[src]~=s then return fail('Radio nije potvrđen.') end
 leaveRadio(src)
 grants[src]={cid=s.cid,shift=s,channel=ch,kind=kind,expires=os.time()+O.radioLeaseSeconds}
 local success,res=pcall(function()
  exports['pma-voice']:setPlayerRadio(src,ch)
  local members=exports['pma-voice']:getPlayersInRadioChannel(ch)
  return type(members)=='table' and (members[src]~=nil or members[tostring(src)]~=nil)
 end)
 if not success or not res then leaveRadio(src);return fail('Povezivanje s radiom nije potvrđeno.') end
 return ok(kind=='org' and 'Interni radio povezan.' or 'Zajednički radio službi povezan.')
end
lib.callback.register('ub_core:server:orgOpsRadio',function(src,kind)
 if not rate(src,'radio',1200) then return fail('Sačekaj.') end
 return serial(src,joinRadio,src,kind)
end)
local function position(src)
 local ped=GetPlayerPed(src)
 if ped==0 or GetPlayerRoutingBucket(src)~=0 or GetEntityHealth(ped)<=0 then return end
 local p=GetEntityCoords(ped)
 if p and math.abs(p.x)<10000 and math.abs(p.y)<10000 and math.abs(p.z)<3000 then
  return {x=p.x,y=p.y,z=p.z,heading=GetEntityHeading(ped)}
 end
end
local function panic(src)
 local s=shifts[src];local p=shiftPolicy(src,s);local pos=position(src)
 if not p or not p.panic or not pos or shifts[src]~=s then return fail('Panic je dostupan MUP-u na dužnosti u glavnom svijetu.') end
 if (panicUntil[s.cid] or 0)>os.time() then return fail('Panic je na čekanju.') end
 panicUntil[s.cid]=os.time()+O.panicCooldown
 local label=name(src)
 local recipients={}
 for dest,other in pairs(shifts)do
  if other.orgId==s.orgId then local q=shiftPolicy(dest,other)
   if q and q.gps and shifts[dest]==other and position(dest) then recipients[#recipients+1]={src=dest,shift=other} end
  end
 end
 local latest=shiftPolicy(src,s);pos=position(src)
 if shifts[src]~=s or cid(src)~=s.cid or not latest or not latest.panic or not pos then return fail() end
 -- Persist the alert without trusting a supplied target or coordinate.
 MySQL.insert.await('INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(?,?,?,?)',{s.orgId,s.cid,'ops_panic',('%.1f,%.1f,%.1f'):format(pos.x,pos.y,pos.z)})
 for _,r in ipairs(recipients)do if shifts[r.src]==r.shift and cid(r.src)==r.shift.cid then
  TriggerClientEvent('ub_core:client:orgOpsPanic',r.src,{id=src,name=label,x=pos.x,y=pos.y,z=pos.z})
 end end
 return ok('Panic signal poslan jedinicama na dužnosti.')
end
lib.callback.register('ub_core:server:orgOpsPanic',function(src)
 if not rate(src,'panicRequest',1500) then return fail('Sačekaj.') end
 return serial(src,panic,src)
end)
lib.callback.register('ub_core:server:orgOpsNotice',function(src,body)
 if not rate(src,'notice',O.noticeCooldown*1000) then return fail('Sačekaj prije naredne objave.') end
 return serial(src,function()
  local actor=cid(src);body=O.cleanText(body,O.maxNotice);if not actor or not body then return fail('Neispravna obavijest.') end
  local o,read=member(src,actor)
  if not read or not o or not permitted(o,settings(tonumber(o.id)),'notice') or cid(src)~=actor then return fail('Nemaš pravo objave.') end
  local result=MySQL.query.await('CALL ub_org_notice_post(?,?,?,?,?)',{actor,tonumber(o.id),tonumber(o.revision),name(src),body})
  if result==nil or result==false then return fail() end
  local own,rows=group(actor)
  if own and tonumber(own.id)==tonumber(o.id) then sendGroup(src,actor,own,rows,body,true) end
  return ok('Obavijest sačuvana.')
 end)
end)
local function configScope(src,actor,id)
 local o=MySQL.single.await('SELECT * FROM ub_organizations WHERE id=?',{id})
 if not o or cid(src)~=actor then return end
 local role=UBOrganizationAuthorityRole(src,o,actor)
 if role then return o,role end
 local m,read=member(src,actor)
 if read and m and tonumber(m.id)==id and tonumber(m.rank_no)==10 and tonumber(m.revision)==tonumber(o.revision) then return o,4 end
end
lib.callback.register('ub_core:server:orgOpsConfigView',function(src,id)
 if not rate(src,'configView',500) then return fail('Sačekaj.') end
 return safe(function()
  local actor=cid(src);if not actor or not C.int(id,1,2147483647) then return fail() end
  local o,role=configScope(src,actor,id);if not o then return fail('Nemaš nadležnost.') end
  local h=settings(id)
  local ranks=MySQL.query.await('SELECT rank_no,label FROM ub_org_ranks WHERE org_id=? ORDER BY rank_no',{id})
  local latest,r=configScope(src,actor,id)
  if not ranks or not latest or r~=role or tonumber(latest.revision)~=tonumber(o.revision) then return fail('Stanje se promijenilo.') end
  return {ok=true,org={id=id,label=o.label,kind=o.kind,revision=tonumber(o.revision)},settings=h,ranks=ranks}
 end)
end)
lib.callback.register('ub_core:server:orgOpsConfigSet',function(src,d)
 if not rate(src,'configSet',700) then return fail('Sačekaj.') end
 return serial(src,function()
  local actor=cid(src)
  if not actor or type(d)~='table' or not C.int(d.id,1,2147483647) or not C.int(d.revision,1,9007199254740991) or (d.feature~='color' and not O.feature(d.feature)) or not C.int(d.value,0,d.feature=='color' and #O.colors-1 or 1023) then return fail('Neispravna postavka.') end
  local o,role=configScope(src,actor,d.id)
  if not o or tonumber(o.revision)~=d.revision or (O.policeOnly(d.feature) and o.kind~='police') or (d.feature=='shared' and not C.public[o.kind]) then return fail('Nemaš nadležnost ili je prikaz zastario.') end
  if d.feature~='color' then
   local ranks=MySQL.query.await('SELECT rank_no,label FROM ub_org_ranks WHERE org_id=? ORDER BY rank_no',{d.id})
   if ranks==nil then return fail() end
   local valid=0;for _,rank in ipairs(ranks)do local n=tonumber(rank.rank_no);if C.int(n,1,10) then valid=valid | (1 << (n-1)) end end
   if (d.value & valid)~=d.value then return fail('Nepostojeći čin.') end
  end
  local latest,r=configScope(src,actor,d.id)
  if not latest or tonumber(latest.revision)~=d.revision or role~=r then return fail('Nadležnost promijenjena.') end
  local result=MySQL.query.await('CALL ub_org_ops_configure(?,?,?,?,?,?)',{actor,d.id,d.revision,role,d.feature,d.value})
  return result~=nil and result~=false and ok('Postavka sačuvana.') or fail()
 end)
end)
lib.callback.register('ub_core:server:orgOpsView',function(src)
 if not rate(src,'view',500) then return fail('Sačekaj.') end
 return safe(function()
  local actor=cid(src);if not actor then return fail() end
  local org,read=member(src,actor);if not read then return fail('Registar nedostupan.') end
  local service=serviceJob(src,actor)
  local s=shifts[src];local policy=s and shiftPolicy(src,s)
  if s and not policy then stopShift(src,s,'eligibility_lost');s=nil end
  local r={ok=true,service=service,voice=voiceReady(),onDuty=s~=nil,mode=s and (s.orgId and 'org' or 'service') or nil,seconds=s and math.max(0,s.lastSeen-s.started) or 0,radio=grants[src] and grants[src].kind or nil,canRadio=policy and policy.radio==true,canShared=policy and policy.shared==true,canPanic=policy and policy.panic==true,online={},notices={},history={},shifts={}}
  if org then
   local id=tonumber(org.id);local h=settings(id)
   r.org={id=id,label=org.label,kind=org.kind,rank=tonumber(org.rank_no)}
   r.canDuty=permitted(org,h,'duty');r.canNotice=permitted(org,h,'notice');r.canHistory=permitted(org,h,'history')
   local own,rows=group(actor)
   if not own or tonumber(own.id)~=id then return fail('Članstvo promijenjeno.') end
   local online=present()
   for _,m in ipairs(rows)do local dest=online[m.citizenid];if dest and cid(dest)==m.citizenid then
    local st=shifts[dest];local active=st and st.cid==m.citizenid and st.orgId==id
    r.online[#r.online+1]={name=name(dest),rank=m.rank_label,onDuty=active==true,seconds=active and math.max(0,st.lastSeen-st.started) or 0}
   end end
   r.notices=MySQL.query.await('SELECT author_name,body,created_at FROM ub_org_notices WHERE org_id=? ORDER BY id DESC LIMIT 20',{id})
   if r.canHistory then
    r.history=MySQL.query.await("SELECT actor,action,detail,created_at FROM ub_org_audit WHERE org_id=? AND action IN ('ops_panic','ops_notice','ops_config','duty_start') ORDER BY id DESC LIMIT 40",{id})
    r.shifts=MySQL.query.await([[SELECT citizenid,started_at,last_seen_at,ended_at,end_reason,DATE_FORMAT(FROM_UNIXTIME(started_at),'%Y-%m-%d %H:%i') AS started_label FROM ub_org_duty_shifts WHERE org_id=? ORDER BY id DESC LIMIT 40]],{id})
   end
   local latest,valid=member(src,actor)
   if not valid or not latest or tonumber(latest.id)~=id or tonumber(latest.revision)~=tonumber(org.revision) then return fail('Članstvo ili čin promijenjen.') end
  end
  if cid(src)~=actor then return fail() end
  return r
 end)
end)

-- Keep shift time bounded by successful server heartbeats. A crash never credits downtime.
local function tick()
 local now=os.time();local gps={}
 -- Retry revocation if a provider call previously failed; never trust a client state bag.
 if GetResourceState('pma-voice')=='started' then
  for ch in pairs(channels)do pcall(function()
   local list=exports['pma-voice']:getPlayersInRadioChannel(ch)
   for src in pairs(type(list)=='table' and list or {})do local n=tonumber(src);if n and not channelAllowed(n,ch) then exports['pma-voice']:setPlayerRadio(n,0) end end
  end) end
 end
 for c,untilTime in pairs(panicUntil)do if untilTime<=now then panicUntil[c]=nil end end
 for src,s in pairs(shifts)do
  if not busy[src] then
   local good,p=pcall(function()
    local policy=shiftPolicy(src,s)
    if not policy or shifts[src]~=s or not recordHeartbeat(s,now) then return nil end
    return policy
   end)
   if not good or not p then stopShift(src,s,'eligibility_lost')
   elseif shifts[src]==s then
    local g=grants[src]
    if g then
     if not voiceReady() or g.kind=='org' and not p.radio or g.kind=='shared' and not p.shared then leaveRadio(src)
     else
      local success,inRadio=pcall(function()
       local list=exports['pma-voice']:getPlayersInRadioChannel(g.channel)
       return type(list)=='table' and (list[src]~=nil or list[tostring(src)]~=nil)
      end)
      if success and inRadio then g.expires=os.time()+O.radioLeaseSeconds else leaveRadio(src) end
     end
    end
    if p.org and p.org.kind=='police' then gps[src]={shift=s,pos=position(src),name=name(src),rank=p.org.rank_label,viewer=p.gps} end
    if not p.gps then TriggerClientEvent('ub_core:client:orgOpsGPS',src,{enabled=false,units={}}) end
   end
  end
 end
 for dest,v in pairs(gps)do if v.viewer and shifts[dest]==v.shift and cid(dest)==v.shift.cid then
  local units={}
  if v.pos then for src,u in pairs(gps)do if src~=dest and u.pos and u.shift.orgId==v.shift.orgId and shifts[src]==u.shift and cid(src)==u.shift.cid then
   units[#units+1]={id=src,x=u.pos.x,y=u.pos.y,z=u.pos.z,heading=u.pos.heading,name=u.name,rank=u.rank}
  end end end
  TriggerClientEvent('ub_core:client:orgOpsGPS',dest,{enabled=v.pos~=nil,units=units})
 end end
 -- Retry only idempotent closes, never invent a new session or payment.
 for id,c in pairs(closing)do local good,done=pcall(closeRow,id,c.reason);if good and done then closing[id]=nil end end
end
CreateThread(function()
 while not ready do
  local good,result=pcall(MySQL.update.await,"UPDATE ub_org_duty_shifts SET ended_at=last_seen_at,active_slot=NULL,end_reason='restart' WHERE active_slot=1")
  ready=good and result~=nil and result~=false
  if not ready then Wait(10000) end
 end
 while true do Wait(O.heartbeatSeconds*1000);local good,e=pcall(tick);if not good then print('[UB G5 tick] '..tostring(e)) end end
end)
CreateThread(function()
 while true do
  Wait(1000)
  for src,g in pairs(grants)do if not channelAllowed(src,g.channel) then leaveRadio(src) end end
 end
end)
AddEventHandler('playerDropped',function()
 local src=source;epoch[src]=(epoch[src] or 0)+1;busy[src]=nil;rates[src]=nil
 local s=shifts[src];if s then stopShift(src,s,'disconnect') else leaveRadio(src) end
end)
AddEventHandler('onResourceStop',function(resource)
 if resource=='pma-voice' then channels={};grants={};return end
 if resource~=GetCurrentResourceName() then return end
 -- Don't assume async SQL completes during a resource stop; restart recovery closes at last_seen_at.
 for src in pairs(shifts)do leaveRadio(src);clearClient(src) end
end)
