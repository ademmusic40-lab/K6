-- G7.1 physical organization stash: ox_inventory owns the items/weight/metadata/persistence.
-- Only this server callback opens it; all normal opens blocked by group + hook.
local C,S=UBOrgConfig,UBIllegalSpecializations
local A=S.stash
local inv=exports.ox_inventory
local hooksReady=false
local setupBusy,hookBlocked,hookError=false,false,nil
local hooks,registered,leases,busy,rates={},{},{},{},{}
local raidLocks,opening={},{}
local function enabled()return hooksReady and GetConvarInt('ub_org_stash_enabled',0)==1 and GetResourceState('ox_inventory')=='started'end
local function cid(src)
 local p=exports.qbx_core:GetPlayer(src);local d=p and p.PlayerData
 return d and C.text(d.citizenid,1,50) and d.citizenid or nil,d
end
local function bad(m)return {ok=false,message=m or 'Skladište nije dostupno.'}end
local function zone(src,point)
 local a,d=cid(src);local ped=GetPlayerPed(src);local m=d and d.metadata or {}
 if not a or ped==0 or GetPlayerRoutingBucket(src)~=0 or GetEntityHealth(ped)<=0 or GetVehiclePedIsIn(ped,false)~=0 or m.isdead==true or m.inlaststand==true or not point then return false end
 local p=GetEntityCoords(ped);local x,y,z=tonumber(point.x),tonumber(point.y),tonumber(point.z)
 return p and x and y and z and (p.x-x)^2+(p.y-y)^2+(p.z-z)^2<=A.pointRadius^2
end
local function allowed(src,actor,id)
 if not enabled() or cid(src)~=actor then return nil end
 local o,read=UBOrganizationForCid(actor)
 if not read or not o or not S.criminalKinds[o.kind] or tonumber(o.enabled)~=1 or id and tonumber(o.id)~=id or ((tonumber(o.permissions) or 0)&C.permissions.equipment)==0 then return nil end
 local point=MySQL.single.await("SELECT x,y,z FROM ub_org_asset_points WHERE org_id=? AND kind='equipment'",{o.id})
 if not zone(src,point) or GetResourceState('ub_police')~='started' then return nil end
 local duty,free,detained,legal=exports.ub_core:IsOrganizationOnDuty(src,tonumber(o.id),'duty'),exports.ub_police:IsPoliceJailed(src),exports.ub_police:IsPoliceDetainee(src),exports.ub_core:CanTakeIllegalJob(src,false)
 if duty~=true or free~=false or detained~=false or legal~=true or cid(src)~=actor or not zone(src,point) then return nil end
 local current,checked=UBOrganizationForCid(actor)
 if not checked or not current or tonumber(current.id)~=tonumber(o.id) or tonumber(current.revision)~=tonumber(o.revision) or tonumber(current.enabled)~=1 or not S.criminalKinds[current.kind] or ((tonumber(current.permissions) or 0)&C.permissions.equipment)==0 or cid(src)~=actor or not zone(src,point) then return nil end
 return current,point
end
local function parse(v)
 if type(v)=='table' then v=v.id end
 if type(v)~='string' or v:sub(1,#A.prefix)~=A.prefix then return nil,false end
 local n=v:match('^'..A.prefix..'(%d+)$')
 n=tonumber(n)
 return C.int(n,1,2147483647) and n or nil,true
end
local function belongs(v,s)
 if type(v)=='table' then v=v.id end
 return tonumber(v)==s
end
local function permittedSlot(slot)
 if type(slot)~='table' or type(slot.name)~='string' then return false end
 local m=slot.metadata
 if type(m)=='table' and (m.ubOrgLoan~=nil or m.documentId~=nil or m.container~=nil or m.owner~=nil or m.ubEvidence~=nil) then return false end
 if slot.name=='ub_document' then return false end
 local definition=inv:Items(slot.name)
 if type(definition)~='table' then return false end
 return definition.weapon==true or definition.ammo==true or definition.component==true or definition.tint==true or A.ordinary[slot.name]==true
end
local function openHook(p)
 local _,managed=parse(p.inventoryId)
 if managed then return false end
end
-- Validation only: no inventory or database writes from the inventory hook.
local function swapHook(p)
 local f,fm=parse(p.fromInventory);local t,tm=parse(p.toInventory)
 if not fm and not tm then return true end
 if fm and not f or tm and not t or fm and tm and f~=t then return false end
 if not enabled() or type(p.source)~='number' or p.action=='give' then return false end
 local id=f or t;local l=leases[p.source]
 if raidLocks[id] or not l or l.org~=id or l.expires<os.time() or cid(p.source)~=l.actor then return false end
 if fm and p.fromType~='stash' or tm and p.toType~='stash' then return false end
 if not fm and (p.fromType~='player' or not belongs(p.fromInventory,p.source)) then return false end
 if not tm and (p.toType~='player' or not belongs(p.toInventory,p.source)) then return false end
 local good,allowedNow=pcall(allowed,p.source,l.actor,id)
 if not good or not allowedNow or raidLocks[id] or leases[p.source]~=l or cid(p.source)~=l.actor then return false end
 if not fm and tm and not permittedSlot(p.fromSlot) then return false end
 if fm and not tm and p.action=='swap' and not permittedSlot(p.toSlot) then return false end
 return true
end
local function validHook(id)return type(id)=='number' and id>0 or type(id)=='string' and #id>0 end
local function setup()
 if hooksReady or setupBusy or hookBlocked then return end
 if GetResourceState('ox_inventory')~='started' then return end
 setupBusy=true
 local a,b
 local good,err=pcall(function()
  a=inv:registerHook('openInventory',openHook);if not validHook(a) then error('openInventory')end
  b=inv:registerHook('swapItems',function(p)local ok,r=pcall(swapHook,p);return ok and r==true end);if not validHook(b) then error('swapItems')end
 end)
 setupBusy=false
 if not good then
  -- Avoid accumulating unidentifiable hooks when a provider returns nil.
  local cleaned,ret=pcall(function()return inv:removeHooks()end)
  hookBlocked=true
  hookError=tostring(err):sub(1,240)
  print('[UB K5 stash] Protekcija nije potvrđena; skladište zaključano. '..(cleaned and ret~=false and 'Ponovi nakon restarta ox_inventory.' or 'Cleanup nije potvrđen; potreban puni restart.'))
  return
 end
 hooks={a,b};hooksReady=true;hookError=nil
end
lib.callback.register('ub_core:server:orgStashOpen',function(src)
 local a=cid(src);local t=GetGameTimer()
 if not enabled() or not a or busy[a] or rates[src] and t-rates[src]<1000 then return bad()end
 busy[a]=true;rates[src]=t;local openId
 local good,result=pcall(function()
  local o,point=allowed(src,a)
  if not o then return bad('Potrebno je biti na dužnosti kriminalne organizacije sa pravom opreme, pješke kod mapiranog skladišta.')end
  local id=tonumber(o.id);if not C.int(id,1,2147483647) then return bad()end
  if raidLocks[id] then return bad('Skladište je privremeno zaključano.')end
  opening[id]=(opening[id] or 0)+1;openId=id
  local stash=A.prefix..id
  -- Reserved nonexistent group denies ordinary client opens even if this resource stops.
  -- forceOpenInventory bypasses normal group/coords checks only after our explicit server checks.
  local registeredOk=pcall(function()
   inv:RegisterStash(stash,'Skladište | '..o.label,A.slots,A.maxWeight,nil,{[A.reservedGroup]=0},vector3(tonumber(point.x),tonumber(point.y),tonumber(point.z)))
  end)
  if not registeredOk then return bad()end
  registered[stash]=true
  local current,newPoint=allowed(src,a,id)
  if not current or not newPoint or tonumber(point.x)~=tonumber(newPoint.x) or tonumber(point.y)~=tonumber(newPoint.y) or tonumber(point.z)~=tonumber(newPoint.z) then return bad('Pristup ili lokacija promijenjeni.')end
  local lease={actor=a,org=id,expires=os.time()+A.maxSession}
  leases[src]=lease
  local opened=inv:forceOpenInventory(src,'stash',stash)
  if opened~=stash or cid(src)~=a then leases[src]=nil;return bad('Inventar nije potvrđen.')end
  return {ok=true,message='Skladište otvoreno. Ponovo otvori nakon isteka sesije.'}
 end)
 busy[a]=nil;if openId then opening[openId]=opening[openId]-1 end
 if not good then leases[src]=nil;print('[UB G7.1 stash] '..tostring(result));return bad()end
 return result
end)
CreateThread(setup)
if type(exports)~='table' or getmetatable(exports) then
 exports('GetStashProtectionStatus',function()return {hooks=hooksReady,blocked=hookBlocked,error=hookError}end)
end
AddEventHandler('playerDropped',function()local s=source;leases[s]=nil;rates[s]=nil end)
AddEventHandler('onResourceStart',function(n)if n=='ox_inventory' then registered={};leases={};setup()end end)
AddEventHandler('onResourceStop',function(n)
 if n=='ox_inventory' then hooksReady=false;hooks={};registered={};leases={};hookBlocked=false;hookError=nil;setupBusy=false
 elseif n==GetCurrentResourceName() then
  hooksReady=false;leases={}
  -- Evict runtime stash objects (ox_inventory saves persistent stash on removal); do not clear item contents.
  for id in pairs(registered)do pcall(function()inv:RemoveInventory(id)end)end
  for _,id in ipairs(hooks)do pcall(function()inv:removeHooks(id)end)end
 end
end)

-- G8.2: only standard shared stash rows; no client-provided amounts or serialized inventory.
-- Both caches are evicted and their persisted contents compared before a single SQL transaction.
local raids,raidTarget,raidBusy,raidRate,raidEpoch={},{},{},{},{}
local raidReady=false
local raidSeconds=30
local function raidEnabled()return enabled() and raidReady and GetConvarInt('ub_org_raid_enabled',0)==1 end
local function raidSame(c)return cid(c.src)==c.actor and (raidEpoch[c.src] or 0)==c.epoch end
local function raidPoint(id)return MySQL.single.await("SELECT x,y,z FROM ub_org_asset_points WHERE org_id=? AND kind='equipment'",{id})end
local function raidGate(c)
 if not raidEnabled() or not raidSame(c) or not zone(c.src,c.point) then return false end
 local g=exports.ub_core:CanRunOrgSpecialMission(c.src,'burglary',c.target)
 if not g or tonumber(g.org)~=c.org then return false end
 local p=raidPoint(c.target)
 return p and tonumber(p.x)==tonumber(c.point.x) and tonumber(p.y)==tonumber(c.point.y) and tonumber(p.z)==tonumber(c.point.z) and raidSame(c) and zone(c.src,c.point)
end
local function raidEnd(c)
 if raids[c.src]==c then raids[c.src]=nil end
 if raidTarget[c.target]==c then raidTarget[c.target]=nil end
end
local function raidGuard(n,f)
 lib.callback.register('ub_core:server:'..n,function(src,d)
  local a=cid(src);local t=GetGameTimer()
  if not a or not raidEnabled() or raidBusy[a] or raidRate[src] and t-raidRate[src]<800 then return bad('Sačekaj ili provjeri konfiguraciju.')end
  raidBusy[a]=true;raidRate[src]=t
  local good,r=pcall(f,src,a,d);raidBusy[a]=nil
  if not good then print('[UB G8.2 raid] '..tostring(r));return bad('Provala nije potvrđena.')end
  return r
 end)
end
raidGuard('raidStart',function(src,a,target)
 if not C.int(target,1,2147483647) or raids[src] or raidTarget[target] then return bad('Cilj ili zadatak nedostupan.')end
 local g=exports.ub_core:CanRunOrgSpecialMission(src,'burglary',target);local p=raidPoint(target)
 if not g or not zone(src,p) or not raidPoint(g.org) then return bad('Potrebna je specijalizacija provalnika, dužnost i mapirano skladište suparnika.')end
 local org=tonumber(g.org)
 if tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM ub_org_raids WHERE (victim_org=? OR attacker_org=?) AND created_at>UNIX_TIMESTAMP()-3600',{target,org}))~=0 then return bad('Provala je na sigurnosnom čekanju.')end
 local online=false
 for _,s in ipairs(GetPlayers())do local b=cid(tonumber(s));local o=b and UBOrganizationForCid(b);if o and tonumber(o.id)==target then online=true;break end end
 if not online then return bad('Najmanje jedan član suparničke organizacije mora biti online.')end
 local key=MySQL.scalar.await('SELECT UUID()')
 local c={src=src,actor=a,epoch=raidEpoch[src] or 0,org=org,target=target,point=p,key=key}
 if type(key)~='string' or raidTarget[target] or raids[src] or not raidGate(c) or raidTarget[target] or raids[src] then return bad()end
 raids[src]=c;raidTarget[target]=c
 local good,reported=pcall(function()return exports.ub_police:CreateCrimeDispatch(src,'burglary',key)end)
 if not good or reported~=true or raids[src]~=c or not raidGate(c) then raidEnd(c);return bad('Dojava ili uslovi nisu potvrđeni.')end
 c.finish=GetGameTimer()+raidSeconds*1000;c.last=GetGameTimer()
 return {ok=true,duration=raidSeconds*1000,message='Ostani na mapiranoj lokaciji.'}
end)
raidGuard('raidCancel',function(src,a)
 local c=raids[src];if not c or c.actor~=a or c.committing then return bad()end
 raidEnd(c);return {ok=true,message='Provala otkazana.'}
end)
local function eq(a,b)
 if type(a)~=type(b) then return false end;if type(a)~='table' then return a==b end
 for k,v in pairs(a)do if not eq(v,b[k])then return false end end;for k in pairs(b)do if a[k]==nil then return false end end;return true
end
local function encodeItems(items)
 if #items==0 then return '[]' end
 return json.encode(items)
end
local function snapshot(items)
 local t={};local slots={}
 for k,v in pairs(items or {})do
  local slot=tonumber(v.slot or k)
  if not C.int(slot,1,A.slots) or slots[slot] or type(v.name)~='string' or not C.int(tonumber(v.count),1,1000000) or v.metadata~=nil and type(v.metadata)~='table' then return nil end
  slots[slot]=true
  local meta=v.metadata
  t[#t+1]={name=v.name,count=tonumber(v.count),slot=slot,metadata=meta and next(meta) and meta or nil}
 end
 table.sort(t,function(x,y)return x.slot<y.slot end);return t
end
local function loadLocked(id)
 local org=MySQL.single.await('SELECT id,label,kind,enabled FROM ub_organizations WHERE id=?',{id});local p=raidPoint(id)
 if not org or not p or not S.criminalKinds[org.kind] or tonumber(org.enabled)~=1 then return nil end
 local name=A.prefix..id
 inv:RegisterStash(name,'Skladište | '..org.label,A.slots,A.maxWeight,nil,{[A.reservedGroup]=0},vector3(tonumber(p.x),tonumber(p.y),tonumber(p.z)))
 registered[name]=true
 local inventory=inv:GetInventory(name)
 if not inventory or inventory.type~='stash' or inventory.owner and inventory.owner~='' or tonumber(inventory.slots)~=A.slots or tonumber(inventory.maxWeight)~=A.maxWeight then return nil end
 local raw=inv:GetInventoryItems(name);if type(raw)~='table' then return nil end
 local rows=snapshot(raw);local weight=tonumber(inventory.weight)
 if not rows or not weight or weight<0 then return nil end
 local w={}
 for k,v in pairs(raw)do w[tonumber(v.slot or k)]=tonumber(v.weight)end
 return {name=name,rows=rows,weight=weight,weights=w}
end
local function evictVerified(s)
 inv:RemoveInventory(s.name)
 -- GetInventories does not reload the cache; reject incompatible providers.
 local loaded=inv:GetInventories('stash',true)
 if type(loaded)~='table' then return nil end
 for k,v in pairs(loaded)do if k==s.name or v==s.name or type(v)=='table' and v.id==s.name then return nil end end
 local raw=MySQL.scalar.await("SELECT COALESCE(data,'[]') FROM ox_inventory WHERE owner='' AND name=?",{s.name}) or '[]'
 if type(raw)~='string' or #raw>1000000 then return nil end
 local decoded=json.decode(raw);if type(decoded)~='table' then return nil end
 for _,entry in pairs(decoded)do if type(entry)~='table' then return nil end;for k in pairs(entry)do if k~='name' and k~='slot' and k~='count' and k~='metadata' then return nil end end end
 local rows=snapshot(decoded)
 if not rows or not eq(rows,s.rows) then return nil end
 return raw
end
local function raidPlan(src,dst)
 local eligible,total={},0
 for _,v in ipairs(src.rows)do
  local item=inv:Items(v.name)
  if item and item.weapon==true and permittedSlot(v) then
   eligible[#eligible+1]=v;total=total+v.count
  end
 end
 local qty=total>0 and math.max(1,math.floor(total/20)) or 0
 if qty>50 then return nil end
 local slots={}
 for _,v in ipairs(dst.rows)do slots[v.slot]=true end
 local left=qty;local additions={};local newSrc={};local destWeight=dst.weight
 for _,v in ipairs(src.rows)do
  local take=0
  for _,r in ipairs(eligible)do if r==v then take=math.min(left,v.count);break end end
  if take>0 then
   -- Only non-stackable genuine weapons (one weapon per slot); reject custom stack formats.
   if v.count~=1 or take~=1 then return nil end
   local weight=src.weights[v.slot];if not weight or weight<0 then return nil end
   local pos
   for i=1,A.slots do if not slots[i]then pos=i;break end end
   if not pos or destWeight+weight>A.maxWeight then return nil end
   destWeight=destWeight+weight;slots[pos]=true
   additions[#additions+1]={name=v.name,count=1,slot=pos,metadata=v.metadata};left=left-1
  else newSrc[#newSrc+1]=v end
 end
 if left~=0 then return nil end
 local newDst={};for _,r in ipairs(dst.rows)do newDst[#newDst+1]=r end;for _,r in ipairs(additions)do newDst[#newDst+1]=r end
 table.sort(newDst,function(x,y)return x.slot<y.slot end)
 return newSrc,newDst,qty
end
raidGuard('raidFinish',function(src,a)
 local c=raids[src];local t=GetGameTimer()
 if not c or c.actor~=a or not c.finish or t<c.finish or c.committing then return bad('Radnja još traje.')end
 if t>c.finish+5000 or t-c.last>2500 or not raidGate(c) then raidEnd(c);return bad('Uslovi provale nisu potvrđeni.')end
 if raidLocks[c.org] or raidLocks[c.target] or (opening[c.org] or 0)>0 or (opening[c.target] or 0)>0 then raidEnd(c);return bad('Skladište trenutno zauzeto.')end
 c.committing=true;raidLocks[c.org]=true;raidLocks[c.target]=true
 for s,l in pairs(leases)do if l.org==c.org or l.org==c.target then leases[s]=nil end end
 local good,r=pcall(function()
  local sourceStash=loadLocked(c.target);local destStash=loadLocked(c.org)
  if not sourceStash or not destStash then return bad('Skladište ne odgovara provjerenom formatu.')end
  local newSrc,newDst,n=raidPlan(sourceStash,destStash)
  if not newSrc then return bad('Nema dovoljno prostora ili format oružja nije podržan.')end
  local oldSrc=evictVerified(sourceStash);local oldDst=evictVerified(destStash)
  if not oldSrc or not oldDst or not raidGate(c) then return bad('Trajno stanje skladišta nije potvrđeno.')end
  -- Transaction locks both treasury and both persisted stash rows; either all or nothing.
  c.commitAttempted=true
  local callOk=pcall(MySQL.query.await,'CALL ub_org_raid_commit(?,?,?,?,?,?,?,?,?)',{c.key,a,c.org,c.target,oldSrc,oldDst,encodeItems(newSrc),encodeItems(newDst),n})
  local receipt=MySQL.single.await('SELECT weapons,cash FROM ub_org_raids WHERE request_key=? AND actor=?',{c.key,a})
  if not receipt then
   if callOk then c.commitAttempted=false end
   return bad(callOk and 'Provala nije izvršena.' or 'Transakcija nije potvrđena; skladišta ostaju zaključana do provjere i punog restarta.')
  end
  c.commitAttempted=false
  for _,s in ipairs(GetPlayers())do local b=cid(tonumber(s));local o=b and UBOrganizationForCid(b);if o and tonumber(o.id)==c.target then TriggerClientEvent('ox_lib:notify',tonumber(s),{title='UnitedBalkan | Provala baze',description=('Iz skladišta i kase je nestalo %d oružja i $%d.'):format(receipt.weapons,receipt.cash),type='error'})end end
  return {ok=true,message=('U tvoju organizaciju preneseno %d oružja i $%d.'):format(receipt.weapons,receipt.cash)}
 end)
 if not c.commitAttempted then raidLocks[c.org]=nil;raidLocks[c.target]=nil else print('[UB G8.2] Nejasan commit; zaključana skladišta '..c.org..' i '..c.target..' / '..c.key)end;raidEnd(c)
 if not good then print('[UB G8.2 raid commit] '..tostring(r));return bad('Transakcija nije potvrđena; provjeri evidenciju.')end
 return r
end)
CreateThread(function()
 local good,n=pcall(MySQL.scalar.await,[[SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ox_inventory' AND COLUMN_NAME IN('owner','name','data')]])
 local good2,v=pcall(MySQL.scalar.await,[[SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_org_raid_commit']])
 local good3,k=pcall(MySQL.scalar.await,[[SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ox_inventory' AND ENGINE='InnoDB']])
 local good4,u=pcall(MySQL.scalar.await,[[SELECT COUNT(*) FROM (SELECT INDEX_NAME FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ox_inventory' AND NON_UNIQUE=0 GROUP BY INDEX_NAME HAVING GROUP_CONCAT(COLUMN_NAME ORDER BY SEQ_IN_INDEX)='owner,name') t]])
 raidReady=good and tonumber(n)==3 and good2 and tonumber(v)==1 and good3 and tonumber(k)==1 and good4 and (tonumber(u) or 0)>0
 if not raidReady then print('[UB G8.2] Provale zaključane: provjeri migraciju i ox_inventory SQL format.')end
 while true do Wait(750)
  for _,c in pairs(raids)do if c.finish and not c.committing then local t=GetGameTimer();if not raidSame(c) or not raidEnabled() or not zone(c.src,c.point) or t-c.last>2500 or t>c.finish+5000 then raidEnd(c)else c.last=t end end end
 end
end)
AddEventHandler('playerDropped',function()local s=source;raidEpoch[s]=(raidEpoch[s] or 0)+1;raidRate[s]=nil;local c=raids[s];if c and not c.committing then raidEnd(c)end end)
