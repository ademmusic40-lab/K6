-- K6: owner-only storage in a server-confirmed interior. No remote net-event withdrawals.
local inv=exports.ox_inventory
local prefix='ub_house_stash_'
local group='ub_property_storage_direct_disabled'
local hooks,registered,leases,locks,rates={},{},{},{},{}
local hooksReady,blocked,installing=false,false,false
local MAX=1000000
local function int(v,a,b)return type(v)=='number' and v%1==0 and v>=a and v<=b end
local function enabled()return GetConvarInt('ub_estate_storage_enabled',0)==1 end
local function bad(m)return {ok=false,message=m or 'Sef ili skladište nije dostupno.'}end
local function good(m)return {ok=true,message=m}end
local function actor(src)local p=exports.qbx_core:GetPlayer(src);return p and p.PlayerData.citizenid end
local function run(src,id,work)
 if not enabled() or not int(id,1,2147483647) then return bad()end
 local cid=actor(src);local now=GetGameTimer()
 if not cid or locks[cid] or rates[src] and now-rates[src]<650 then return bad('Sačekaj prethodnu radnju.')end
 locks[cid]=true;rates[src]=now
 local ok,r=pcall(function()
  local p,q=UBPropertyStorageAccess(src,id,cid);if not p then return bad('Moraš biti vlasnik unutar nekretnine kod ulaza.')end
  return work(p,q,cid)
 end)
 locks[cid]=nil
 if not ok then print('[UB K6 estate] '..tostring(r));return bad('Ishod nije potvrđen. Provjeri stanje prije ponavljanja.')end
 return r
end
local function parse(v)
 if type(v)=='table'then v=v.id end
 if type(v)~='string' or v:sub(1,#prefix)~=prefix then return nil,false end
 local n=tonumber(v:match('^'..prefix..'(%d+)$'));return int(n,1,2147483647) and n or nil,true
end
local function belongs(v,s)if type(v)=='table'then v=v.id end;return tonumber(v)==s end
local function permitted(s)
 if type(s)~='table' or type(s.name)~='string' or s.name=='ub_document' then return false end
 local m=s.metadata
 if type(m)=='table' and (m.ubOrgLoan~=nil or m.ubEvidence~=nil or m.documentId~=nil or m.container~=nil or m.owner~=nil)then return false end
 return type(inv:Items(s.name))=='table'
end
local function openHook(p)local _,managed=parse(p.inventoryId);if managed then return false end end
local function swapHook(p)
 local f,fm=parse(p.fromInventory);local t,tm=parse(p.toInventory)
 if not fm and not tm then return true end
 if not hooksReady or not enabled() or fm and not f or tm and not t or fm and tm and f~=t or p.action=='give' then return false end
 local id=f or t;local l=leases[p.source]
 if not l or l.id~=id or os.time()>l.untilAt or actor(p.source)~=l.cid then return false end
 if fm and p.fromType~='stash' or tm and p.toType~='stash' then return false end
 if not fm and (p.fromType~='player' or not belongs(p.fromInventory,p.source))then return false end
 if not tm and (p.toType~='player' or not belongs(p.toInventory,p.source))then return false end
 local ok,r=pcall(UBPropertyStorageAccess,p.source,id,l.cid)
 if not ok or not r or leases[p.source]~=l then return false end
 -- Personal quantity limits must be installed before any withdrawal, including swaps.
 local limits=exports.ub_inventory_limits:GetStatus()
 if not limits or not limits.ready then return false end
 if not fm and tm and not permitted(p.fromSlot)then return false end
 if fm and not tm and p.action=='swap' and not permitted(p.toSlot)then return false end
 return true
end
local function hookId(v)return type(v)=='number' and v>0 or type(v)=='string' and #v>0 end
local function setup()
 if hooksReady or blocked or installing or GetResourceState('ox_inventory')~='started' or not enabled()then return end
 installing=true
 local ok,err=pcall(function()
  local cols=MySQL.scalar.await("SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ox_inventory' AND COLUMN_NAME IN('owner','name','data')")
  if tonumber(cols)~=3 then error('ox_inventory stash schema not confirmed')end
  local a=inv:registerHook('openInventory',openHook);if not hookId(a)then error('openInventory hook not confirmed')end;hooks[#hooks+1]=a
  local b=inv:registerHook('swapItems',function(p)local ok,r=pcall(swapHook,p);return ok and r==true end);if not hookId(b)then error('swapItems hook not confirmed')end;hooks[#hooks+1]=b
 end)
 installing=false
 if not ok then blocked=true;pcall(function()inv:removeHooks()end);hooks={};print('[UB K6 storage] Locked: '..tostring(err))else hooksReady=true end
end
CreateThread(setup)
AddEventHandler('onResourceStart',function(n)if n=='ox_inventory' then setup()end end)
AddEventHandler('onResourceStop',function(n)
 if n=='ox_inventory'then hooksReady=false;blocked=false;hooks={};registered={};leases={}
 elseif n==GetCurrentResourceName()then
  hooksReady=false;leases={}
  for name in pairs(registered)do pcall(function()inv:RemoveInventory(name)end)end
  for _,id in ipairs(hooks)do pcall(function()inv:removeHooks(id)end)end
 end
end)
AddEventHandler('playerDropped',function()leases[source]=nil;rates[source]=nil end)
lib.callback.register('ub_properties:server:houseStorageOpen',function(src,id)
 return run(src,id,function(p,q,cid)
  if not hooksReady then return bad('Zaštita inventara nije potvrđena. Kontaktiraj administraciju.')end
  local l=exports.ub_inventory_limits:GetStatus();if not l or not l.ready then return bad('Limiti inventara nisu potvrđeni.')end
  local name=prefix..id
  MySQL.insert.await('INSERT IGNORE INTO ub_estate_storage(property_id,created_at) VALUES (?,?)',{id,os.time()})
  if not MySQL.scalar.await('SELECT property_id FROM ub_estate_storage WHERE property_id=?',{id})then return bad()end
  inv:RegisterStash(name,'Skladište | '..p.label,100,1000000,nil,{[group]=0},q.point)
  registered[name]=true
  if not UBPropertyStorageAccess(src,id,cid)then return bad()end
  leases[src]={id=id,cid=cid,untilAt=os.time()+120}
  local opened=inv:forceOpenInventory(src,'stash',name)
  if opened~=name or actor(src)~=cid then leases[src]=nil;return bad('Otvaranje inventara nije potvrđeno.')end
  return good('Skladište otvoreno.')
 end)
end)
-- Sale checks cache and persistent stash contents, never clears items. Unknown provider state blocks sale.
exports('IsEstateStorageEmpty',function(id)
 if GetInvokingResource()~='ub_vehicles' or not int(id,1,2147483647)then return false end
 local ok,r=pcall(function()
  if MySQL.scalar.await("SELECT id FROM ub_estate_safe_ops WHERE property_id=? AND active_slot=1 LIMIT 1",{id})then return false end
  if not MySQL.scalar.await('SELECT property_id FROM ub_estate_storage WHERE property_id=?',{id})then return true end
  if GetResourceState('ox_inventory')~='started' then return false end
  local name=prefix..id
  local loaded=inv:GetInventories('stash',true)
  if type(loaded)~='table'then return false end
  local found=false
  for k,v in pairs(loaded)do if k==name or v==name or type(v)=='table' and v.id==name then found=true;break end end
  if found then
   local items=inv:GetInventoryItems(name);if type(items)~='table' or next(items)then return false end
   inv:RemoveInventory(name)
   local after=inv:GetInventories('stash',true);if type(after)~='table'then return false end
   for k,v in pairs(after)do if k==name or v==name or type(v)=='table' and v.id==name then return false end end
  end
  local rows=MySQL.query.await('SELECT data FROM ox_inventory WHERE name=? LIMIT 2',{name})
  if type(rows)~='table' or #rows>1 then return false end
  if #rows==0 or rows[1].data==nil then return true end
  local decoded=json.decode(rows[1].data);return type(decoded)=='table' and next(decoded)==nil
 end)
 return ok and r==true
end)
lib.callback.register('ub_properties:server:getHouseSafeData',function(src,id)
 return run(src,id,function(p,q,cid)
  local player=exports.qbx_core:GetPlayer(src);if not player or player.PlayerData.citizenid~=cid then return bad()end
  local meta=MySQL.single.await('SELECT gold_grams,diamonds FROM ub_players_meta WHERE citizenid=?',{cid}) or {}
  local safeJewelry=MySQL.query.await("SELECT id,item_name,category FROM ub_player_accessories WHERE citizenid=? AND location='house_safe' AND location_id=?",{cid,id})or {}
  local myJewelry=MySQL.query.await("SELECT id,item_name,category FROM ub_player_accessories WHERE citizenid=? AND location='player'",{cid})or {}
  local pending=MySQL.scalar.await("SELECT id FROM ub_estate_safe_ops WHERE property_id=? AND active_slot=1 LIMIT 1",{id})
  return {ok=true,prop=p,myCash=player.PlayerData.money.cash or 0,myGold=tonumber(meta.gold_grams) or 0,myDiamonds=tonumber(meta.diamonds) or 0,safeJewelry=safeJewelry,myJewelry=myJewelry,pending=pending~=nil,stash=hooksReady}
 end)
end)
local fields={gold={'gold_grams','safe_gold'},diamonds={'diamonds','safe_diamonds'}}
lib.callback.register('ub_properties:server:houseSafeMove',function(src,id,kind,action,n)
 if (action~='deposit' and action~='withdraw') or not int(n,1,MAX) or (kind~='cash' and not fields[kind] and kind~='jewelry')then return bad()end
 return run(src,id,function(p,q,cid)
  if kind=='cash'then
   local ok=exports.ub_core:EstateSafeCash(src,cid,id,action,n)
   return ok and good('Gotovina prebačena.') or bad('Nema dovoljno legalne gotovine / sredstava, ili transakcija čeka provjeru.')
  end
  if kind=='jewelry'then
   local item=MySQL.single.await('SELECT id,category,location,location_id FROM ub_player_accessories WHERE id=? AND citizenid=?',{n,cid})
   if not item or not AccessoryLimits.PlayerCarryMax[item.category] then return bad()end
   local changed
   if action=='deposit' then
    if item.location~='player'then return bad()end
    changed=MySQL.update.await([[UPDATE ub_player_accessories a JOIN ub_properties p ON p.id=? AND p.owner=a.citizenid
    SET a.location='house_safe',a.location_id=p.id,a.equipped=0 WHERE a.id=? AND a.citizenid=? AND a.location='player' AND p.slot_cmd<>'bizz']],{id,n,cid})
   else
    if item.location~='house_safe' or tonumber(item.location_id)~=id then return bad()end
    local count=tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM ub_player_accessories WHERE citizenid=? AND category=? AND location='player'",{cid,item.category}))
    if not count or count>=AccessoryLimits.PlayerCarryMax[item.category]then return bad('Dostignut limit nakita kod igrača.')end
    changed=MySQL.update.await([[UPDATE ub_player_accessories a JOIN ub_properties p ON p.id=? AND p.owner=a.citizenid
    SET a.location='player',a.location_id=NULL,a.equipped=0 WHERE a.id=? AND a.citizenid=? AND a.location='house_safe' AND a.location_id=p.id AND p.slot_cmd<>'bizz']],{id,n,cid})
   end
   if changed==1 then TriggerEvent('ub_properties:server:refreshMyAccessoriesForTarget',src);return good('Nakit prebačen.')end
   return bad()
  end
  -- Single atomic multi-table InnoDB UPDATE, never two independent balance writes.
  local f=fields[kind];local playerCol,safeCol='m.'..f[1],'p.'..f[2]
  local from,to=action=='deposit' and playerCol or safeCol,action=='deposit' and safeCol or playerCol
  local sql=('UPDATE ub_properties p JOIN ub_players_meta m ON m.citizenid=p.owner SET %s=%s-?,%s=%s+? WHERE p.id=? AND p.owner=? AND p.slot_cmd<>\'bizz\' AND %s>=? AND %s<=? AND %s>=0'):format(from,from,to,to,from,to,to)
  if not UBPropertyStorageAccess(src,id,cid)then return bad()end
  local changed=MySQL.update.await(sql,{n,n,id,cid,n,MAX-n})
  return type(changed)=='number' and changed>0 and good('Vrijednosti prebačene.') or bad('Nedovoljno sredstava ili dostignuta granica sefa.')
 end)
end)

RegisterCommand('ubhousecheck',function(src)
 if src~=0 then return end
 local rows=MySQL.query.await("SELECT id,property_id,citizenid,action,amount,legal_amount,status FROM ub_estate_safe_ops WHERE active_slot=1 ORDER BY id LIMIT 50") or {}
 print(('[UB K6] hooks=%s | blocked=%s | active safe records=%d'):format(tostring(hooksReady),tostring(blocked),#rows))
 for _,r in ipairs(rows)do print(('[UB K6] #%s house=%s %s %s %s legal=%s status=%s'):format(r.id,r.property_id,r.citizenid,r.action,r.amount,r.legal_amount,r.status))end
end,false)
