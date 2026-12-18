-- G6.2: character-bound, server-authoritative RP custody; no sentencing yet.
local P=UBPolice.custody
local detained,officers,locks,closing,rate,viewRate,epoch={}, {}, {}, {}, {}, {}, {}
local ready=false
local function player(s)local p=s and exports.qbx_core:GetPlayer(s);return p and p.PlayerData end
local function cid(s)local p=player(s);return p and type(p.citizenid)=='string' and #p.citizenid>0 and #p.citizenid<=50 and p.citizenid or nil end
local function int(v,l,h)return type(v)=='number' and v==v and v%1==0 and v>=l and v<=h end
local function result(ok,msg,more)local t=more or {};t.ok=ok;t.message=msg;return t end
local function fail(msg)return result(false,msg or 'Postupak nije potvrđen.')end
local function notice(s,msg,kind)TriggerClientEvent('ox_lib:notify',s,{title='UnitedBalkan | MUP',description=msg,type=kind or 'inform'})end
local function dist(a,b)
 local x,y=GetEntityCoords(a),GetEntityCoords(b)
 if not x or not y then return math.huge end
 return math.sqrt((x.x-y.x)^2+(x.y-y.y)^2+(x.z-y.z)^2)
end
local function ped(s)
 local d=player(s);local m=d and d.metadata or {};local p=GetPlayerPed(s)
 if d and m.isdead~=true and m.inlaststand~=true and p~=0 and GetEntityHealth(p)>0 then return p end
end
local function reason(v)
 if type(v)~='string' or #v>120 or v:find('[<>^%c]') then return nil end
 v=v:match('^%s*(.-)%s*$');if #v>=5 then return v end
end
local function permission(s,feature,a,orgId)
 if not a or cid(s)~=a or detained[s] or UBPoliceIsJailed and UBPoliceIsJailed(s) then return nil end
 local ok,yes,o=pcall(function()return exports.ub_core:IsOrganizationOnDuty(s,orgId,feature)end)
 if ok and yes==true and type(o)=='table' and o.kind=='police' and tonumber(o.enabled)==1 and int(tonumber(o.id),1,2147483647) and (not orgId or tonumber(o.id)==orgId) and int(tonumber(o.rank_no),1,10) and cid(s)==a and not detained[s] then return o end
end
function UBPoliceCustodyPermissions(s)
 local a=cid(s);local r={}
 for _,k in ipairs({'detain','transport','arrest'})do if permission(s,k,a) then r[#r+1]=k end end
 return r
end
function UBPoliceCustodyRestrained(src)
 local s=detained[src];return s~=nil and not s.closed and cid(src)==s.subject
end
function UBPoliceCustodyBusy(src)return locks[src]~=nil or detained[src] and detained[src].processing or false end
exports('IsPoliceDetainee',UBPoliceCustodyRestrained)
local function valid(s)
 return s and not s.closed and detained[s.target]==s and officers[s.officer]==s
  and (epoch[s.officer] or 0)==s.aEpoch and (epoch[s.target] or 0)==s.bEpoch
  and cid(s.target)==s.subject and cid(s.officer)==s.actor
  and ped(s.target)==s.targetPed and ped(s.officer)==s.officerPed
  and GetPlayerRoutingBucket(s.officer)==s.bucket and GetPlayerRoutingBucket(s.target)==s.bucket
  and GetGameTimer()-s.started<P.maxSeconds*1000
end
local function near(s)return valid(s) and dist(s.officerPed,s.targetPed)<=P.range end
local function onFoot(s)return GetVehiclePedIsIn(s.officerPed,false)==0 and GetVehiclePedIsIn(s.targetPed,false)==0 end
local function guard(s,feature)return near(s) and permission(s.officer,feature,s.actor,s.orgId) and near(s) end
exports('IsActiveArrest',function(id,src,expected)
 local s=detained[src]
 return GetInvokingResource()=='ub_core' and s and s.id==id and s.subject==expected and s.processing==true and guard(s,'arrest') and onFoot(s) and UBPoliceInventoryReady()==true or false
end)
local function push(s)
 if not s.id or not s.confirmed or not valid(s) then return end
 s.lastPush=GetGameTimer()
 TriggerClientEvent('ub_police:client:custodyState',s.target,{active=true,id=s.id,escort=s.escort and s.officer or nil,arrested=s.arrested==true,vehicle=s.vehicleNet})
end
local function release(s,why)
 if not s or s.closed then return end
 s.closed=true
 if detained[s.target]==s then detained[s.target]=nil end
 if officers[s.officer]==s then officers[s.officer]=nil end
 if s.id then closing[s.id]={at=os.time(),reason=why} end
 if s.id and cid(s.target)==s.subject then
  TriggerClientEvent('ub_police:client:custodyState',s.target,{active=false,id=s.id})
  notice(s.target,'Lisice skinute: '..why)
 end
 if s.id and cid(s.officer)==s.actor then notice(s.officer,'Privođenje završeno: '..why) end
end
local function closeRows()
 for id,q in pairs(closing)do
  local ok,n=pcall(MySQL.update.await,[[UPDATE ub_police_custody SET active_slot=NULL,released_at=GREATEST(started_at,?),release_reason=?,arrest_state=IF(arrest_state='pending','review',arrest_state) WHERE id=? AND active_slot=1]],{q.at,q.reason,id})
  if ok and n~=false and n~=nil then closing[id]=nil end
 end
end
local function lock(src,target,fn)
 if locks[src] or locks[target] then return fail('Radnja je već u toku.') end
 local token={};locks[src]=token;locks[target]=token
 local ok,r=pcall(fn)
 if locks[src]==token then locks[src]=nil end;if locks[target]==token then locks[target]=nil end
 if not ok then print('[UB G6.2] '..tostring(r));return fail('Postupak nije potvrđen; provjeri evidenciju.') end
 return r
end
local function cuff(src,target,why)
 if not why then return fail('Navedi RP razlog privođenja.') end
 if UBPoliceIsJailed and (UBPoliceIsJailed(src) or UBPoliceIsJailed(target)) then return fail('Karakter je u zatvorskom postupku.') end
 if not ready or not UBPoliceInventoryReady() then return fail('Policijska evidencija ili inventar nisu spremni.') end
 local a,b=cid(src),cid(target);local ae,be=epoch[src] or 0,epoch[target] or 0
 if not a or not b or a==b or detained[src] or detained[target] or officers[src] or officers[target] or UBPoliceCheckBusy(src) or UBPoliceCheckBusy(target) then return fail('Igrač nije dostupan za privođenje.') end
 local o=permission(src,'detain',a);local x,y=ped(src),ped(target)
 if not o or not x or not y or (epoch[src] or 0)~=ae or (epoch[target] or 0)~=be or cid(src)~=a or cid(target)~=b or GetPlayerRoutingBucket(src)~=GetPlayerRoutingBucket(target) or dist(x,y)>P.range or GetVehiclePedIsIn(x,false)~=0 or GetVehiclePedIsIn(y,false)~=0 then return fail('Potrebna je dužnost, ovlaštenje i udaljenost do 3 m; oboje pješice.') end
 if detained[src] or detained[target] or officers[src] or officers[target] or UBPoliceCheckBusy(src) or UBPoliceCheckBusy(target) then return fail('Postupak promijenjen.') end
 local s={officer=src,target=target,actor=a,subject=b,officerPed=x,targetPed=y,aEpoch=ae,bEpoch=be,orgId=tonumber(o.id),bucket=GetPlayerRoutingBucket(src),started=GetGameTimer()}
 officers[src]=s;detained[target]=s
 local ok,id=pcall(MySQL.insert.await,[[INSERT INTO ub_police_custody(org_id,officer_cid,subject_cid,officer_rank,reason,started_at) VALUES(?,?,?,?,?,?)]],{s.orgId,a,b,tonumber(o.rank_no),why,os.time()})
 if not ok or not int(tonumber(id),1,9007199254740991) then release(s,'evidencija nije potvrđena');return fail('Privođenje nije evidentirano.') end
 s.id=tonumber(id)
 if not guard(s,'detain') or not onFoot(s) then
  if s.closed then closing[s.id]={at=os.time(),reason='uslovi promijenjeni'} else release(s,'uslovi promijenjeni') end
  return fail('Uslovi promijenjeni.')
 end
 s.confirmed=true;push(s);notice(target,'Stavljene su ti lisice. RP razlog: '..why,'warning')
 return result(true,'Lisice stavljene.',{id=s.id})
end
local function evidenceFinish(id,status)
 return MySQL.update.await("UPDATE ub_police_evidence SET status=?,finished_at=GREATEST(created_at,?) WHERE id=? AND status='pending'",{status,os.time(),id})==1
end
local function equal(a,b,n)
 if type(a)~=type(b) then return false end
 if type(a)~='table' then return a==b end
 if (n or 0)>12 then return false end
 for k,v in pairs(a)do if not equal(v,b[k],(n or 0)+1) then return false end end
 for k in pairs(b)do if a[k]==nil then return false end end
 return true
end
local function arrestGuard(s)return UBPoliceInventoryReady() and guard(s,'arrest') and onFoot(s) and not s.escort end
local function confiscate(s)
 local slots=exports.ox_inventory:GetInventoryItems(s.target)
 if type(slots)~='table' then return nil end
 local candidates={}
 for k,v in pairs(slots)do
  if type(v)=='table' and type(v.name)=='string' and P.confiscateItems[v.name:lower()]==true
   and v.name:lower()~='cash' and v.name:lower()~='money' and v.name:lower()~='ub_document' and not v.name:upper():match('^WEAPON_') then
   local slot,qty=tonumber(v.slot or k),tonumber(v.count)
   if not v.name:match('^[%w_%-]+$') or #v.name>80 or not int(slot,1,1000000) or not int(qty,1,100000000) or #candidates>=P.maxItems then return nil end
   local metadata=json.encode(v.metadata or {})
   if not metadata or #metadata>16000 then return nil end
   candidates[#candidates+1]={slot=slot,name=v.name,count=qty,meta=metadata}
  end
 end
 table.sort(candidates,function(a,b)return a.slot<b.slot end)
 local count=0
 for _,i in ipairs(candidates)do
  if not arrestGuard(s) then return nil end
  local id=MySQL.insert.await([[INSERT INTO ub_police_evidence(custody_id,evidence_key,kind,item_name,quantity,before_count,item_slot,item_metadata,created_at) VALUES(?,?,'item',?,?,?,?,?,?)]],{s.id,'slot:'..i.slot,i.name,i.count,i.count,i.slot,i.meta,os.time()})
  if not tonumber(id) or tonumber(id)<1 then return nil end
  if not arrestGuard(s) then evidenceFinish(id,'rejected');return nil end
  local live=exports.ox_inventory:GetSlot(s.target,i.slot);local exact=json.decode(i.meta)
  if not live or live.name~=i.name or live.count~=i.count or not equal(live.metadata or {},exact) or not near(s) then evidenceFinish(id,'rejected');return nil end
  local ok,removed=pcall(function()return exports.ox_inventory:RemoveItem(s.target,i.name,i.count,exact,i.slot,false,true)end)
  if not ok or removed~=true or not near(s) then evidenceFinish(id,'review');return nil end
  local remaining=exports.ox_inventory:GetSlot(s.target,i.slot)
  if remaining~=nil and remaining~=false then evidenceFinish(id,'review');return nil end
  if not evidenceFinish(id,'completed') then return nil end
  count=count+i.count
 end
 -- Do not ignore contraband newly inserted by an external resource mid-procedure.
 local latest=exports.ox_inventory:GetInventoryItems(s.target)
 if type(latest)~='table' then return nil end
 for _,v in pairs(latest)do
  if type(v)=='table' and type(v.name)=='string' and P.confiscateItems[v.name:lower()] and v.name:lower()~='cash' and v.name:lower()~='money' and v.name:lower()~='ub_document' and not v.name:upper():match('^WEAPON_') then return nil end
 end
 return count
end
local function arrest(s,why)
 if s.arrested or s.processing or s.attempted then return fail('Hapšenje je već evidentirano ili zahtijeva pregled administratora.') end
 if not why or not arrestGuard(s) or UBPoliceCheckBusy(s.officer) or UBPoliceCheckBusy(s.target) then return fail('Potreban RP razlog, lisice, ovlaštenje i oboje pješice. Zaustavi sprovođenje.') end
 local outstanding=MySQL.single.await("SELECT id FROM ub_police_custody WHERE subject_cid=? AND id<>? AND arrest_state IN('pending','review') AND reviewed_at IS NULL LIMIT 1",{s.subject,s.id})
 if outstanding then return fail('Postoji neriješeno prethodno hapšenje. Potrebno usklađivanje administratora.') end
 if not arrestGuard(s) then return fail('Uslovi hapšenja su promijenjeni.') end
 s.processing=true;s.attempted=true
 local ok,q=pcall(function()
  if MySQL.update.await([[UPDATE ub_police_custody SET arrest_state='pending',arrested_at=GREATEST(started_at,?),arrest_reason=? WHERE id=? AND active_slot=1 AND arrest_state='none']],{os.time(),why,s.id})~=1 or not arrestGuard(s) then return nil end
  local cash=exports.ub_core:SeizePoliceCash(s.target,s.subject,s.id)
  if type(cash)~='table' or cash.ok~=true or not arrestGuard(s) then return nil end
  local items=confiscate(s)
  if items==nil or not arrestGuard(s) then return nil end
  if MySQL.update.await("UPDATE ub_police_custody SET arrest_state='completed' WHERE id=? AND active_slot=1 AND arrest_state='pending'",{s.id})~=1 then return nil end
  return {cash=cash.amount,unknown=cash.unknown,items=items}
 end)
 s.processing=false
 if not ok or not q then
  print('[UB G6.2 review] '..tostring(s.id)..' '..tostring(ok and 'partial/unavailable' or q))
  pcall(MySQL.update.await,"UPDATE ub_police_evidence SET status='review',finished_at=GREATEST(created_at,?) WHERE custody_id=? AND status='pending'",{os.time(),s.id})
  pcall(MySQL.update.await,"UPDATE ub_police_custody SET arrest_state='review' WHERE id=? AND arrest_state='pending'",{s.id})
  return fail('Hapšenje/zapljena nije potpuno potvrđena. Ne ponavljati; administrator mora uskladiti evidenciju.')
 end
 if valid(s) then s.arrested=true;push(s);notice(s.target,('Hapšenje #%s: zaplijenjeno $%s ilegalne gotovine i %s predmeta. Razlog: %s'):format(s.id,q.cash,q.items,why),'warning') end
 return result(true,('Hapšenje #%s evidentirano. Zaplijenjeno: $%s i %s predmeta.'):format(s.id,q.cash,q.items),{id=s.id,cash=q.cash,items=q.items,unknown=q.unknown})
end
local function serviceVehicle(s,net,access)
 if not int(net,1,65535) then return nil end
 local v=NetworkGetEntityFromNetworkId(net)
 if v==0 or not DoesEntityExist(v) or GetEntityType(v)~=2 or GetEntityRoutingBucket(v)~=s.bucket or GetEntitySpeed(v)>P.vehicleSpeed or dist(v,s.officerPed)>P.vehicleRange or dist(v,s.targetPed)>P.vehicleRange then return nil end
 if exports.ub_core:IsPoliceTransportVehicle(s.officer,s.actor,s.orgId,v,access)~=true then return nil end
 return v
end
local function transport(s,d)
 if not guard(s,'transport') then return fail('Nemaš ovlaštenje ili je igrač predaleko.') end
 if d.action=='escort' then
  if not onFoot(s) then return fail('Oboje morate biti pješice.') end
  s.escort=not s.escort;push(s);return result(true,s.escort and 'Sprovođenje započeto.' or 'Sprovođenje zaustavljeno.')
 end
 local net=d.vehicle;if d.action=='unseat' then net=s.vehicleNet end
 local v=serviceVehicle(s,net,true)
 if not v or not guard(s,'transport') or serviceVehicle(s,net)~=v or GetVehiclePedIsIn(s.officerPed,false)~=0 then return fail('Priđi zaustavljenom zaduženom MUP vozilu. Izađi iz vozila.') end
 if d.action=='seat' then
  if GetVehiclePedIsIn(s.targetPed,false)~=0 then return fail('Igrač je već u vozilu.') end
  local seat;for _,n in ipairs({1,2})do if GetPedInVehicleSeat(v,n)==0 then seat=n;break end end
  if not seat then return fail('Nema slobodnog zadnjeg sjedišta.') end
  s.escort=false;push(s)
  -- Wait for actual replicated seat; RPC is fallible.
  if not pcall(TaskWarpPedIntoVehicle,s.targetPed,v,seat) then return fail('Prevoz nije potvrđen.') end
  for _=1,20 do
   Wait(100)
   if not valid(s) or serviceVehicle(s,net)~=v then break end
   if GetVehiclePedIsIn(s.targetPed,false)==v and GetPedInVehicleSeat(v,seat)==s.targetPed then
    s.vehicleNet=net;s.seat=seat;push(s);return result(true,'Igrač je na zadnjem sjedištu.')
   end
  end
  return fail('Smještaj u vozilo nije potvrđen.')
 end
 if GetVehiclePedIsIn(s.targetPed,false)~=v or GetPedInVehicleSeat(v,s.seat or 1)~=s.targetPed then return fail('Igrač nije u potvrđenom službenom vozilu.') end
 TriggerClientEvent('ub_police:client:exitCustodyVehicle',s.target,{id=s.id,vehicle=net})
 for _=1,20 do
  Wait(100)
  if not valid(s) or serviceVehicle(s,net)~=v then break end
  if GetVehiclePedIsIn(s.targetPed,false)==0 then s.vehicleNet=nil;s.seat=nil;push(s);return result(true,'Igrač izveden iz vozila.') end
 end
 return fail('Izlazak iz vozila nije potvrđen.')
end
local actions={cuff=true,release=true,escort=true,seat=true,unseat=true,arrest=true}
lib.callback.register('ub_police:server:custodyAction',function(src,d)
 if type(d)~='table' or not actions[d.action] or not int(src,1,65535) or not int(d.target,1,65535) or src==d.target then return fail('Odaberi drugog igrača.') end
 local now=GetGameTimer();if rate[src] and now-rate[src]<P.actionCooldownMs then return fail('Sačekaj.') end;rate[src]=now
 local target=d.target
 return lock(src,target,function()
  if d.action=='cuff' then return cuff(src,target,reason(d.reason)) end
  local s=detained[target]
  if not s or not s.id or s.officer~=src or s.processing or not valid(s) then return fail('Nemaš aktivno privođenje ovog igrača.') end
  if d.action=='release' then
   if not guard(s,'detain') then return fail('Priđi igraču i provjeri ovlaštenje.') end
   release(s,'pušten od službenika');return result(true,'Lisice skinute.')
  end
  if not ready or not UBPoliceInventoryReady() then return fail('Policijski sistem nije spreman.') end
  if d.action=='arrest' then return arrest(s,reason(d.reason)) end
  return transport(s,d)
 end)
end)
local function viewAllowed(src)
 local now=GetGameTimer();if viewRate[src] and now-viewRate[src]<500 then return false end;viewRate[src]=now;return true
end
lib.callback.register('ub_police:server:custodyMenu',function(src)
 if not viewAllowed(src) then return fail('Sačekaj.') end
 local a=cid(src);local p=UBPoliceCustodyPermissions(src)
 if not a or #p==0 or cid(src)~=a then return fail('Nemaš policijsko ovlaštenje.') end
 local s=officers[src];return result(true,nil,{permissions=p,target=valid(s) and s.target or nil,arrested=valid(s) and s.arrested or false})
end)
lib.callback.register('ub_police:server:custodyHistory',function(src)
 if not viewAllowed(src) then return fail('Sačekaj.') end
 local a=cid(src);local o=permission(src,'detain',a) or permission(src,'arrest',a) or permission(src,'transport',a)
 if not o then return fail('Nemaš policijsko ovlaštenje.') end
 local id=tonumber(o.id)
 local rows=MySQL.query.await([[SELECT id,reason,arrest_reason,arrest_state,started_at,released_at,release_reason,reviewed_at,
 (SELECT COALESCE(SUM(quantity),0) FROM ub_police_evidence e WHERE e.custody_id=c.id AND e.kind='cash' AND e.status='completed') AS cash,
 (SELECT COALESCE(SUM(quantity),0) FROM ub_police_evidence e WHERE e.custody_id=c.id AND e.kind='item' AND e.status='completed') AS items
 FROM ub_police_custody c WHERE officer_cid=? AND org_id=? ORDER BY id DESC LIMIT 30]],{a,id})
 if not rows or not (permission(src,'detain',a,id) or permission(src,'arrest',a,id) or permission(src,'transport',a,id)) then return fail() end
 return result(true,nil,{rows=rows})
end)
CreateThread(function()
 while not ready do
  ready=pcall(function()
   local e=MySQL.update.await("UPDATE ub_police_evidence SET status='review',finished_at=GREATEST(created_at,?) WHERE status='pending'",{os.time()});assert(e~=nil and e~=false)
   local c=MySQL.update.await("UPDATE ub_police_custody SET active_slot=NULL,released_at=GREATEST(started_at,?),release_reason='restart',arrest_state=IF(arrest_state='pending','review',arrest_state) WHERE active_slot=1",{os.time()});assert(c~=nil and c~=false)
  end)
  if not ready then Wait(10000) end
 end
 local lastRecovery=0
 while true do
  Wait(1500);closeRows()
  if os.time()-lastRecovery>=60 then
   lastRecovery=os.time()
   pcall(MySQL.update.await,"UPDATE ub_police_custody SET active_slot=NULL,released_at=GREATEST(started_at,?),release_reason='expired_recovery',arrest_state=IF(arrest_state='pending','review',arrest_state) WHERE active_slot=1 AND started_at<?",{os.time(),os.time()-P.maxSeconds-60})
  end
  for _,s in pairs(detained)do
   if not valid(s) or not permission(s.officer,'detain',s.actor,s.orgId) or not UBPoliceInventoryReady() then release(s,'dužnost, karakter ili sistem nedostupan')
   elseif s.escort and not permission(s.officer,'transport',s.actor,s.orgId) then s.escort=false;push(s) end
  end
 end
end)
CreateThread(function()
 while true do
  Wait(250)
  for _,s in pairs(detained)do
   if not valid(s) then release(s,'prekinuto ili istekao rok')
   elseif s.escort and (dist(s.officerPed,s.targetPed)>P.escortBreakDistance or not onFoot(s)) then s.escort=false;push(s)
   elseif not s.escort and not locks[s.target] and s.vehicleNet and GetVehiclePedIsIn(s.targetPed,false)==0 then s.vehicleNet=nil;s.seat=nil;push(s)
   elseif s.id and (not s.lastPush or GetGameTimer()-s.lastPush>=1500) then push(s) end
  end
 end
end)
AddEventHandler('playerDropped',function()
 local src=source;release(detained[src] or officers[src],'odjava');epoch[src]=(epoch[src] or 0)+1;rate[src]=nil;viewRate[src]=nil
end)
AddEventHandler('onResourceStop',function(r)
 if r==GetCurrentResourceName() or r=='ox_inventory' or r=='ub_core' then for _,s in pairs(detained)do release(s,'restart sistema') end end
end)
RegisterCommand('uboslobodi',function(src,args)
 if src~=0 and not IsPlayerAceAllowed(src,'ub.org.head') then return end
 local target=tonumber(args and args[1]);local s=target and detained[target];local why=reason(table.concat(args or {},' ',2))
 if not s or not why then
  if src==0 then print('uboslobodi [ID] [razlog]') else notice(src,'Unesi ID privedenog igrača i razlog.','error') end;return
 end
 release(s,('admin %s: %s'):format(src,why):sub(1,100))
 if src==0 then print('[UB G6.2] Privođenje završeno; pričekaj SQL zapis.') else notice(src,'Privođenje prekinuto.','success') end
end,false)
RegisterCommand('ubpolicereview',function(src,args)
 if src~=0 then return end
 local id=tonumber(args and args[1]);local why=reason(table.concat(args or {},' ',2))
 if not int(id,1,9007199254740991) or not why then print('ubpolicereview [ID privođenja] [napomena stvarnog usklađivanja]');return end
 local ok,n=pcall(MySQL.update.await,[[UPDATE ub_police_custody SET reviewed_at=GREATEST(released_at,?),review_note=? WHERE id=? AND active_slot IS NULL AND arrest_state='review' AND reviewed_at IS NULL]],{os.time(),why,id})
 print(ok and n==1 and ('[UB G6.2] Review #'..id..' označen riješenim; novac/predmeti nepromijenjeni.') or '[UB G6.2] Review nije potvrđen.')
end,false)

-- Trusted same-resource bridge: no direct client invocation or arbitrary sentence duration.
function UBPoliceIntake(src,target,fn)
 return lock(src,target,function()
  local s=detained[target]
  if not s or not s.confirmed or not s.arrested or s.officer~=src or s.processing or s.escort or not onFoot(s) or not guard(s,'sentence') then return fail('Potreban je potvrđen G6.2 postupak hapšenja, privođenje i ovlaštenje. Oboje pješice.') end
  s.processing=true
  local ok,r=pcall(fn,s,function()return near(s) and onFoot(s) and not s.escort and guard(s,'sentence') end)
  s.processing=false
  if not ok then print('[UB G6.3 intake] '..tostring(r));return fail('Prijem nije potvrđen; provjeri evidenciju.') end
  if r and r.ok then release(s,'zatvorski prijem') end
  return r
 end)
end
function UBPoliceReleaseForJail(src,expected)
 local s=detained[src];if s and s.subject==expected then release(s,'zatvorski prijem') end
end
