-- G6.1: police inspections are snapshots, not open inventories or seizure operations.
local P=UBPolice
local bySrc,byCid,closing,requestAt,targetAt={}, {}, {}, {}, {}
local ready,hookReady=false,false
local hookIds={}
local hookRetryAt,hookBlocked,hookInstalling=0,false,false
local hookError=nil
local epoch,menuAt,historyAt={}, {}, {}
local nonce=0
local boot=tostring(os.time())..':'..tostring(math.random(1,2147483647))
-- Disable standard live opening/moving of other players' inventories. Give from one's own inventory remains valid.
-- The controlled UB read-only snapshot is the only normal police inspection path.
local function inventoryId(v)
 if type(v)=='table' then return tonumber(v.id) end
 return tonumber(v)
end
local function isPlayerType(v)return v=='player' or v=='otherplayer' end
local function validHook(id)return type(id)=='number' and id>0 or type(id)=='string' and #id>0 end
local function installHooks()
 if hookReady then return true end
 if hookInstalling or hookBlocked or GetGameTimer()<hookRetryAt or GetResourceState('ox_inventory')~='started' then return false end
 hookInstalling=true
 local ids={}
 local ok,err=pcall(function()
  ids[1]=exports.ox_inventory:registerHook('openInventory',function(payload)
   if UBPoliceCustodyRestrained and UBPoliceCustodyRestrained(tonumber(payload.source)) then return false end
   if isPlayerType(payload.inventoryType) and inventoryId(payload.inventoryId)~=tonumber(payload.source) then return false end
  end)
  if not validHook(ids[1]) then error('openInventory hook not confirmed') end
  ids[2]=exports.ox_inventory:registerHook('swapItems',function(payload)
   local src=tonumber(payload.source)
   if UBPoliceCustodyRestrained and (UBPoliceCustodyRestrained(src) or isPlayerType(payload.fromType) and UBPoliceCustodyRestrained(inventoryId(payload.fromInventory)) or isPlayerType(payload.toType) and UBPoliceCustodyRestrained(inventoryId(payload.toInventory))) then return false end
   if isPlayerType(payload.fromType) and inventoryId(payload.fromInventory)~=src then return false end
   if isPlayerType(payload.toType) and inventoryId(payload.toInventory)~=src and not (payload.action=='give' and isPlayerType(payload.fromType) and inventoryId(payload.fromInventory)==src) then return false end
  end)
  if not validHook(ids[2]) then error('swapItems hook not confirmed') end
 end)
 hookInstalling=false
 if not ok then
  -- removeHooks() without id removes only hooks registered by this resource.
  -- An unsupported return token is not evidence that protection is installed.
  local cleaned,ret=pcall(function()return exports.ox_inventory:removeHooks()end)
  hookBlocked=not cleaned or ret==false
  hookRetryAt=GetGameTimer()+60000
  hookError=tostring(err):sub(1,240)
  print('[UB K5 police inventory] '..hookError..(hookBlocked and ' | cleanup failed; retry only after inventory restart.' or ' | checks locked; retry in 60s.'))
  return false
 end
 hookIds=ids;hookReady=true;hookError=nil;return true
end
local function good(msg,data)local r=data or {};r.ok=true;r.message=msg;return r end
local function bad(msg)return {ok=false,message=msg or 'Radnja nije potvrđena.'}end
local function int(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
local function player(src)local p=exports.qbx_core:GetPlayer(src);return p and p.PlayerData end
local function cid(src)local p=player(src);return p and type(p.citizenid)=='string' and #p.citizenid>0 and #p.citizenid<=50 and p.citizenid or nil end
local function text(v,max,fallback)
 if type(v)~='string' or #v<1 or #v>max or v:find('%c') or v:find('[<>^]') or not v:match('%S') then return fallback end
 return v:match('^%s*(.-)%s*$')
end
local function name(src)
 local p=player(src);local c=p and p.charinfo
 return type(c)=='table' and text(tostring(c.firstname or '')..' '..tostring(c.lastname or ''),100,'Policajac') or 'Policajac'
end
local function notify(src,description,kind)
 TriggerClientEvent('ox_lib:notify',src,{title='UnitedBalkan | MUP',description=description,type=kind or 'inform'})
end
local function safe(fn,...)
 local ok,r=pcall(fn,...)
 if not ok then print('[UB G6.1] '..tostring(r));return bad('Policijska provjera nije dostupna.') end
 return r
end
local function authorize(src,action,expected,orgId)
 if UBPoliceIsJailed and UBPoliceIsJailed(src) or cid(src)~=expected or not P.actions[action] then return nil end
 local ok,allowed,org=pcall(function()
  return exports.ub_core:IsOrganizationOnDuty(src,nil,P.actions[action].permission)
 end)
 if not ok or allowed~=true or type(org)~='table' or org.kind~='police' or tonumber(org.enabled)~=1 or not int(tonumber(org.rank_no),1,10) or not int(tonumber(org.id),1,2147483647) or (orgId and tonumber(org.id)~=orgId) or cid(src)~=expected then return nil end
 return org
end
local function dist(a,b)return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)end
local function position(ped)
 local pos=GetEntityCoords(ped)
 if pos and math.abs(pos.x)<10000 and math.abs(pos.y)<10000 and math.abs(pos.z)<3000 then return {x=pos.x,y=pos.y,z=pos.z} end
end
local function context(src,target,action)
 if not int(src,1,65535) or not int(target,1,65535) or src==target then return nil end
 local a,b=GetPlayerPed(src),GetPlayerPed(target)
 if a==0 or b==0 or GetEntityHealth(a)<=0 or GetEntityHealth(b)<=0 then return nil end
 local bucket=GetPlayerRoutingBucket(src)
 if bucket~=GetPlayerRoutingBucket(target) or GetVehiclePedIsIn(a,false)~=0 then return nil end
 local v=GetVehiclePedIsIn(b,false)
 if v~=0 and (action=='search' or GetEntitySpeed(v)>0.5) then return nil end
 local x,y=position(a),position(b)
 if not x or not y or dist(x,y)>P.distance then return nil end
 return {bucket=bucket,a=a,b=b,x=x,y=y,targetVehicle=v}
end
local function valid(s)
 if s.cancelled or (epoch[s.officer] or 0)~=s.officerEpoch or (epoch[s.target] or 0)~=s.targetEpoch or bySrc[s.officer]~=s or bySrc[s.target]~=s or byCid[s.actor]~=s or byCid[s.subject]~=s or cid(s.officer)~=s.actor or cid(s.target)~=s.subject then return false end
 local c=context(s.officer,s.target,s.action)
 if not c or c.bucket~=s.ctx.bucket or c.a~=s.ctx.a or c.b~=s.ctx.b or c.targetVehicle~=s.ctx.targetVehicle or dist(c.x,s.ctx.x)>1.5 or dist(c.y,s.ctx.y)>1.5 then return false end
 if s.started and GetGameTimer()-s.started>P.maxSecondsAfterStart*1000 then return false end
 return true
end
local function release(s)
 if bySrc[s.officer]==s then bySrc[s.officer]=nil end
 if bySrc[s.target]==s then bySrc[s.target]=nil end
 if byCid[s.actor]==s then byCid[s.actor]=nil end
 if byCid[s.subject]==s then byCid[s.subject]=nil end
end
local function queueClose(s,why)
 if s.id then closing[s.id]={reason=why,at=os.time()} end
end
local function cancel(s,why)
 if s.cancelled then return end
 s.cancelled=true;release(s);queueClose(s,why)
 if s.started and cid(s.officer)==s.actor then
  TriggerClientEvent('ub_police:client:cancelled',s.officer,s.token)
  notify(s.officer,'Policijska provjera prekinuta: '..why,'error')
 end
 if s.started and cid(s.target)==s.subject then notify(s.target,'Policijska provjera prekinuta.','inform') end
end
function UBPoliceCheckBusy(src)return bySrc[src]~=nil end
function UBPoliceInventoryReady()return ready and hookReady end
-- Optional diagnostics do not grant inventory access.
if type(exports)~='table' or getmetatable(exports) then
 exports('GetInventoryProtectionStatus',function()return {hooks=hookReady,registry=ready,blocked=hookBlocked,error=hookError}end)
end
local function start(src,d)
 if not ready or not hookReady then return bad('Policijska evidencija ili zaštita inventara nije spremna.') end
 if type(d)~='table' or not P.actions[d.action] or not int(d.target,1,65535) or d.target==src then return bad('Odaberi drugog igrača u blizini.') end
 if UBPoliceIsJailed and (UBPoliceIsJailed(src) or UBPoliceIsJailed(d.target)) or UBPoliceCustodyRestrained and UBPoliceCustodyRestrained(src) or UBPoliceCustodyBusy and (UBPoliceCustodyBusy(src) or UBPoliceCustodyBusy(d.target)) then return bad('Igrač je u postupku privođenja.') end
 local reason=text(d.reason,P.maxReason,nil)
 if not reason or #reason<P.minReason then return bad('Navedi stvarni RP razlog provjere.') end
 local actor,subject=cid(src),cid(d.target)
 local ae,te=epoch[src] or 0,epoch[d.target] or 0
 if not actor or not subject or actor==subject then return bad('Karakter nije dostupan.') end
 local now=GetGameTimer()
 if requestAt[src] and now-requestAt[src]<P.requestCooldownMs then return bad('Sačekaj.') end
 requestAt[src]=now
 if bySrc[src] or bySrc[d.target] or byCid[actor] or byCid[subject] then return bad('Policijska provjera je već u toku.') end
 if targetAt[subject] and now-targetAt[subject]<P.targetCooldownMs then return bad('Ovaj igrač je upravo bio predmet provjere.') end
 local org=authorize(src,d.action,actor)
 if not org then return bad('Samo ovlašteni član MUP-a na dužnosti smije vršiti provjeru.') end
 if cid(d.target)~=subject or (epoch[src] or 0)~=ae or (epoch[d.target] or 0)~=te or bySrc[src] or bySrc[d.target] or byCid[actor] or byCid[subject] then return bad('Karakter ili provjera promijenjeni.') end
 local ctx=context(src,d.target,d.action)
 if not ctx then return bad('Priđi na 3 m, izvan vozila; za pretres oboje izađite iz vozila.') end
 nonce=nonce+1
 local s={officer=src,target=d.target,actor=actor,subject=subject,officerEpoch=ae,targetEpoch=te,orgId=tonumber(org.id),action=d.action,reason=reason,ctx=ctx,requested=GetGameTimer(),token=boot..':'..nonce..':'..math.random(1,2147483647)}
 bySrc[src]=s;bySrc[s.target]=s;byCid[actor]=s;byCid[subject]=s
 local success,id=pcall(MySQL.insert.await,[[INSERT INTO ub_police_checks(org_id,officer_cid,subject_cid,officer_rank,action,reason,started_at) VALUES(?,?,?,?,?,?,?)]],{s.orgId,actor,subject,tonumber(org.rank_no),s.action,reason,os.time()})
 if not success or not int(tonumber(id),1,9007199254740991) then cancel(s,'evidencija nije potvrđena');return bad('Provjera nije evidentirana. Pokušaj kasnije.') end
 s.id=tonumber(id)
 -- If a participant disconnected while the insert yielded, close the exact new row.
 if not valid(s) or not authorize(src,s.action,actor,s.orgId) or not valid(s) then
  cancel(s,'uslovi promijenjeni');queueClose(s,'uslovi promijenjeni');return bad('Uslovi provjere su promijenjeni.')
 end
 s.started=GetGameTimer();targetAt[subject]=s.started
 notify(s.target,('%s (%s) – %s. Razlog: %s'):format(name(src),text(org.rank_label,60,'MUP'),P.actions[s.action].label,reason),'warning')
 return good(nil,{token=s.token,duration=P.actions[s.action].duration,action=s.action,label=P.actions[s.action].label,target=s.target})
end
local function inventory(target,subject)
 local p=player(target)
 if not p or p.citizenid~=subject then return nil end
 local rever=MySQL.query.await('SELECT slot_id,weapon_name,ammo FROM ub_player_rever WHERE citizenid=? ORDER BY slot_id',{subject})
 if type(rever)~='table' then return nil end
 local slots=exports.ox_inventory:GetInventoryItems(target)
 if type(slots)~='table' or cid(target)~=subject then return nil end
 local result={items={},rever={},cash=0,flagged=0,weapons=0}
 local seen=0
 for k,v in pairs(slots)do
  if type(v)=='table' and type(v.name)=='string' and #v.name<=70 and v.name:match('^[%w_%-]+$') and int(tonumber(v.count),1,100000000) and int(tonumber(v.slot or k),1,1000000) then
   seen=seen+1;if seen>P.maxInventorySlots then return nil end
   local item=v.name;local key=item:lower()
   -- The canonical Qbox cash balance is separate. Never send arbitrary metadata or banking data.
   if key~='money' and key~='cash' then
    local definition=exports.ox_inventory:Items(item)
    local label=type(definition)=='table' and text(definition.label,100,item) or item
    local weapon=item:upper():match('^WEAPON_')~=nil
    local flagged=P.flaggedItems[key]==true
    result.items[#result.items+1]={slot=tonumber(v.slot or k),label=label,name=item,count=tonumber(v.count),weapon=weapon,flagged=flagged}
    if weapon then result.weapons=result.weapons+tonumber(v.count) end
    if flagged then result.flagged=result.flagged+tonumber(v.count) end
   end
  end
 end
 for _,v in ipairs(rever)do
  if int(tonumber(v.slot_id),1,4) and type(v.weapon_name)=='string' and v.weapon_name:match('^WEAPON_[%w_]+$') and #v.weapon_name<=60 then
   result.rever[#result.rever+1]={slot=tonumber(v.slot_id),name=v.weapon_name}
   result.weapons=result.weapons+1
  end
 end
 local current=player(target);if not current or current.citizenid~=subject then return nil end
 local cash=current.money and tonumber(current.money.cash)
 if not cash or cash<0 or cash>9007199254740991 then return nil end
 result.cash=math.floor(cash)
 table.sort(result.items,function(a,b)return a.slot<b.slot end)
 return result
end
local function finalize(src,token)
 local s=bySrc[src]
 if not hookReady or not s or s.officer~=src or type(token)~='string' or token~=s.token or not s.started or s.finishing then return bad('Provjera nije aktivna.') end
 local elapsed=GetGameTimer()-s.started
 if elapsed<P.actions[s.action].duration then return bad('Provjera još traje.') end
 s.finishing=true
 if not valid(s) or not authorize(src,s.action,s.actor,s.orgId) or not valid(s) then cancel(s,'uslovi promijenjeni');return bad('Provjera prekinuta.') end
 local r=safe(function()
  local data,summary
  if s.action=='search' then
   data=inventory(s.target,s.subject)
   if data then summary=('inventory_slots=%d; rever=%d; weapons=%d; flagged=%d'):format(#data.items,#data.rever,data.weapons,data.flagged) end
  else
   data=exports.ub_documents:GetPoliceDocumentSnapshot(s.target,s.subject,s.action)
   if data then summary=('identity_verified=%s; documents=%d; unverified=%d'):format(tostring(data.identityVerified==true),#data.documents,tonumber(data.unverified) or 0) end
  end
  if not data or not valid(s) or not authorize(src,s.action,s.actor,s.orgId) or not valid(s) then return bad('Inventar, dokumenti ili ovlaštenje promijenjeni; provjera prekinuta.') end
  local changed=MySQL.update.await([[UPDATE ub_police_checks SET status='completed',active_slot=NULL,finished_at=GREATEST(started_at,?),result_summary=? WHERE id=? AND status='pending' AND officer_cid=? AND subject_cid=?]],{os.time(),summary,s.id,s.actor,s.subject})
  if changed~=1 then return bad('Evidencija nije potvrdila rezultat.') end
  if data.identityVerified==true and UBPoliceWantedSnapshot then data.warrant=UBPoliceWantedSnapshot(s.subject) end
  -- Check again after audit SQL yields. Completed means a snapshot was acquired, not a verdict.
  if not valid(s) or not authorize(src,s.action,s.actor,s.orgId) or not valid(s) then return bad('Rezultat nije dostupan jer je provjera prekinuta.') end
  release(s)
  if cid(s.target)==s.subject then notify(s.target,'Policijska provjera završena. Predmeti nisu oduzeti.','inform') end
  return good('Provjera evidentirana.',{action=s.action,caseId=s.id,target=s.target,data=data,reason=s.reason})
 end)
 if not r.ok then cancel(s,'provjera nije potvrđena') end
 return r
end
lib.callback.register('ub_police:server:beginCheck',function(src,d)return safe(start,src,d)end)
lib.callback.register('ub_police:server:finishCheck',function(src,token)return safe(finalize,src,token)end)
lib.callback.register('ub_police:server:cancelCheck',function(src,token)
 local s=bySrc[src]
 if s and s.officer==src and cid(src)==s.actor and token==s.token then cancel(s,'otkazana');return good('Provjera otkazana.') end
 return bad('Provjera nije aktivna.')
end)
lib.callback.register('ub_police:server:menu',function(src)
 local n=GetGameTimer();if menuAt[src] and n-menuAt[src]<600 then return bad('Sačekaj.') end;menuAt[src]=n
 return safe(function()
  local actor=cid(src);if not actor then return bad() end
  local allowed={}
  for _,action in ipairs({'identify','documents','search'})do if authorize(src,action,actor) then allowed[#allowed+1]=action end end
  local custody=UBPoliceCustodyPermissions and UBPoliceCustodyPermissions(src) or {}
  local justice=UBPoliceJusticePermissions and UBPoliceJusticePermissions(src) or {}
  local dispatch=UBPoliceDispatchPermissions and UBPoliceDispatchPermissions(src) or {}
  local traffic=UBPoliceTrafficPermissions and UBPoliceTrafficPermissions(src) or {}
  local investigations=UBPoliceInvestigationPermissions and UBPoliceInvestigationPermissions(src) or {}
  if (#allowed==0 and #custody==0 and #justice==0 and #dispatch==0 and #traffic==0 and #investigations==0) or cid(src)~=actor then return bad('Nemaš policijsko ovlaštenje ili nisi na dužnosti.') end
  return good(nil,{actions=allowed,custody=custody,justice=justice,dispatch=dispatch,traffic=traffic,investigations=investigations})
 end)
end)
lib.callback.register('ub_police:server:history',function(src)
 local n=GetGameTimer();if historyAt[src] and n-historyAt[src]<1500 then return bad('Sačekaj.') end;historyAt[src]=n
 return safe(function()
  local actor=cid(src);if not actor then return bad() end
  local org=authorize(src,'identify',actor) or authorize(src,'documents',actor) or authorize(src,'search',actor)
  if not org then return bad('Nemaš policijsko ovlaštenje.') end
  local id=tonumber(org.id)
  local rows=MySQL.query.await([[SELECT id,action,reason,status,result_summary,DATE_FORMAT(FROM_UNIXTIME(started_at),'%Y-%m-%d %H:%i') AS started_label FROM ub_police_checks WHERE officer_cid=? AND org_id=? ORDER BY id DESC LIMIT 30]],{actor,id})
  if type(rows)~='table' or not (authorize(src,'identify',actor,id) or authorize(src,'documents',actor,id) or authorize(src,'search',actor,id)) then return bad('Ovlaštenje promijenjeno.') end
  return good(nil,{rows=rows})
 end)
end)
-- Fast continuity monitor: no DB calls in movement checks; pending starts also time out.
CreateThread(function()
 while true do
  Wait(250)
  for src,s in pairs(bySrc)do if src==s.officer then
   if not valid(s) or not s.started and GetGameTimer()-s.requested>P.maxSecondsAfterStart*1000 then cancel(s,'udaljenost, vozilo, vrijeme ili karakter') end
  end end
 end
end)
-- Startup recovery and current duty/rank checks; cancel journal rows only, never award anything.
CreateThread(function()
 while not ready do
  installHooks()
  local ok,n=pcall(MySQL.update.await,"UPDATE ub_police_checks SET status='cancelled',active_slot=NULL,finished_at=GREATEST(started_at,?),result_summary='restart' WHERE status='pending'",{os.time()})
  ready=ok and n~=nil and n~=false
  if not ready then Wait(10000) end
 end
 local lastRecovery=0
 while true do
  Wait(1500)
  if not hookReady then installHooks() end
  for src,s in pairs(bySrc)do if src==s.officer and s.started and not s.cancelled then
   if not authorize(src,s.action,s.actor,s.orgId) then cancel(s,'dužnost ili ovlaštenje izgubljeni') end
  end end
  for id,c in pairs(closing)do
   local ok,n=pcall(MySQL.update.await,[[UPDATE ub_police_checks SET status='cancelled',active_slot=NULL,finished_at=GREATEST(started_at,?),result_summary=? WHERE id=? AND status='pending']],{c.at,c.reason,id})
   if ok and n~=nil and n~=false then closing[id]=nil end
  end
  if os.time()-lastRecovery>=30 then
   lastRecovery=os.time()
   pcall(MySQL.update.await,"UPDATE ub_police_checks SET status='cancelled',active_slot=NULL,finished_at=GREATEST(started_at,?),result_summary='expired_recovery' WHERE status='pending' AND started_at<?",{os.time(),os.time()-60})
  end
  local t=GetGameTimer()
  for c,at in pairs(targetAt)do if t-at>=P.targetCooldownMs then targetAt[c]=nil end end
 end
end)
AddEventHandler('playerDropped',function()
 local s=bySrc[source];if s then cancel(s,'odjava igrača') end
 epoch[source]=(epoch[source] or 0)+1;requestAt[source]=nil;menuAt[source]=nil;historyAt[source]=nil
end)
AddEventHandler('onResourceStop',function(r)
 if r=='ox_inventory' then hookReady=false;hookIds={};hookBlocked=false;hookRetryAt=0;hookInstalling=false;hookError=nil
  for src,s in pairs(bySrc)do if src==s.officer then cancel(s,'inventar restart') end end
  return
 end
 if r~=GetCurrentResourceName() then return end
 for src,s in pairs(bySrc)do if src==s.officer then cancel(s,'restart') end end
 for _,id in pairs(hookIds)do pcall(function()exports.ox_inventory:removeHooks(id)end) end
end)
