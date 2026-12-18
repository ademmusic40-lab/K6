local C,P=UBCarryConfig,UBCarryPolicy
local inv=exports.ox_inventory
local ready,blocked,installing=false,false,false
local hookIds,busy,notifyAt,holds={},{},{},{}
local failure=nil
local function lookup(name)return inv:Items(name)end
local function notify(src,msg)
 if not src or src<1 then return end
 local now=GetGameTimer()
 if notifyAt[src] and now-notifyAt[src]<750 then return end
 notifyAt[src]=now
 TriggerClientEvent('ox_lib:notify',src,{title='UnitedBalkan | Inventar',description=msg or 'Limit inventara dostignut.',type='error'})
end
local function invId(id)
 if type(id)=='table'then id=id.id end
 local n=tonumber(id)
 return P.int(n,1,65535) and n or nil
end
local function isPersonal(t)return t=='player' or t=='otherplayer'end
local function rows(src)
 local p=exports.qbx_core:GetPlayer(src);if not p then return end
 local data=inv:GetInventory(src)
 if type(data)~='table' or not isPersonal(data.type) or data.owner~=p.PlayerData.citizenid then return end
 return inv:GetInventoryItems(src)
end
-- Guard simultaneous cap-increasing moves on different slots while Ox finishes
-- the first hook. Release when observed usage reaches the projection or on timeout.
local function held(src,usage)
 local h=holds[src];if not h then return false end
 local now=GetGameTimer()
 if now<h.at or now-h.at>=5000 or P.equal(usage,h.expected)then holds[src]=nil;return false end
 return true
end
local function reserve(src,before,after)
 if P.increases(before,after)then holds[src]={at=GetGameTimer(),expected=after}end
end
local function canAdd(src,name,count,metadata,slot,incoming,within)
 if not C.kind(name)then return true end
 if not src or not ready or not within and busy[src] or GetResourceState('ox_inventory')~='started' then return false,'Zaštita limita nije spremna.'end
 local r=rows(src);if type(r)~='table'then return false,'Inventar nije potvrđen.'end
 local usage=P.usage(r,lookup)
 if held(src,usage)then return false,'Sačekaj završetak prethodnog premještanja.'end
 return P.add(r,name,count,metadata,slot,lookup,incoming)
end
exports('CanAdd',function(src,name,count,metadata,slot)
 local ok,a,b=pcall(canAdd,invId(src),name,count,metadata,slot)
 if not ok then return false,'Provjera limita nije dostupna.'end
 return a,b
end)
exports('AddItem',function(src,name,count,metadata,slot)
 src=invId(src)
 if not src or busy[src] then return false,'Inventar je zauzet.'end
 busy[src]=true
 local ok,a,b=pcall(function()
  local allowed,msg,_,before=canAdd(src,name,count,metadata,slot,nil,true)
  if not allowed then return false,msg end
  local given,result=inv:AddItem(src,name,count,metadata,slot)
  if given==true and before then
   local after=P.usage(rows(src),lookup);local confirmed=P.compare(before,after)
   if not confirmed then print('[UB K5.1 limits] Provider grant requires review for player '..src);return false,'Izdavanje zahtijeva provjeru.'end
  end
  return given,result
 end)
 busy[src]=nil
 if not ok then return false,'Izdavanje nije potvrđeno.'end
 return a,b
end)
exports('GetUsage',function(src)
 local ok,r=pcall(function()return P.usage(rows(invId(src)),lookup)end)
 if ok and r then r.limits=C.limits;return r end
 return false
end)
exports('GetStatus',function()return {ready=ready,blocked=blocked,error=failure}end)
local function portable(row)
 return type(row)=='table' and type(row.metadata)=='table' and row.metadata.container~=nil
end
local function hasPortableContent(row)
 if not portable(row)then return false end
 local m=row.metadata
 if type(m.weight)=='number' and m.weight<=0 then return false end
 local ok,r=pcall(function()return inv:GetInventoryItems(m.container)end)
 if not ok or type(r)~='table'then return true end -- do not carry an unverified loaded container
 for _,x in pairs(r)do if type(x)=='table' and (C.kind(x.name) or portable(x))then return true end end
 return false
end
local function move(p)
 if type(p)~='table' or type(p.fromSlot)~='table'then return false end
 local from,to=p.fromSlot,type(p.toSlot)=='table' and p.toSlot or nil
 local fk,tk=C.kind(from.name),to and C.kind(to.name)
 local a,b=isPersonal(p.fromType) and invId(p.fromInventory) or nil,isPersonal(p.toType) and invId(p.toInventory) or nil
 if C.blockPortableConsumables then
  if fk and p.toType=='container' or p.action=='swap' and tk and p.fromType=='container' then return false,'Potrošne predmete drži u direktnom inventaru ili skladištu.'end
  if b and a~=b and hasPortableContent(from) or p.action=='swap' and a and a~=b and hasPortableContent(to) then return false,'Prvo isprazni nepravilno napunjenu prenosivu torbu.'end
 end
 if not fk and not tk then return true end
 if not a and not b then return true end -- no category limits in external storage
 if isPersonal(p.fromType) and not a or isPersonal(p.toType) and not b then return false end
 local action=p.action
 if action=='give' and a~=b and b then
  if busy[b]then return false end
  local ok,msg,after,before=canAdd(b,from.name,p.count,from.metadata,type(p.toSlot)=='number' and p.toSlot or to and to.slot,from)
  if ok then reserve(b,before,after)end
  return ok,msg
 end
 if action~='move' and action~='stack' and action~='swap' then return false end
 if not P.int(p.count,1,from.count or 0) or not P.int(from.slot,1,1000000)then return false end
 if a and busy[a] or b and busy[b] then return false end
 local toSlot=to and to.slot or p.toSlot
 if b and not P.int(toSlot,1,1000000)then return false end
 local projected,original={},{}
 for _,src in ipairs({a or false,b or false})do if src and not projected[src] then
  local r=rows(src);if type(r)~='table'then return false end
  original[src]=P.usage(r,lookup);projected[src]=P.clone(r)
  if not original[src] then return false end
 end end
 if a and b and a==b and from.slot==toSlot then return true end
 local function set(src,slot,row,count)
  if not src then return true end
  if not row or count==0 then projected[src][slot]=nil;return true end
  local r=P.copy(row,count,lookup(row.name))
  if not r then return false end
  projected[src][slot]=r;return true
 end
 if action=='swap' then
  if not to or not P.int(to.count,1,1000000)then return false end
  if not set(a,from.slot,to,to.count) or not set(b,toSlot,from,from.count) then return false end
 else
  if not set(a,from.slot,from,from.count-p.count)then return false end
  if b then
   if action=='stack' then
    if not to or to.name~=from.name then return false end
    local merged=P.copy(to,to.count+p.count,lookup(to.name));if not merged then return false end
    if fk=='drugs' then
     local inc=P.copy(from,p.count,lookup(from.name));if not inc then return false end
     merged.unitWeight=math.max(merged.unitWeight,inc.unitWeight)
    end
    projected[b][toSlot]=merged
   elseif not set(b,toSlot,from,p.count)then return false end
  end
 end
 local future={}
 for src,r in pairs(projected)do
  local after=P.usage(r,lookup);local ok,msg=P.compare(original[src],after);if not ok then return false,msg end
  if P.increases(original[src],after) and held(src,original[src])then return false,'Sačekaj prethodno premještanje.'end
  future[src]=after
 end
 for src,after in pairs(future)do reserve(src,original[src],after)end
 return true
end
local function safe(handler)
 return function(payload)
  local ok,a,b=pcall(handler,payload)
  if ok and a==true then return true end
  notify(type(payload)=='table' and tonumber(payload.source) or nil,b)
  return false
 end
end
local function shop(p)
 if not C.kind(p.itemName)then return true end
 local s=invId(p.toInventory or p.source)
 local ok,msg,after,before=canAdd(s,p.itemName,p.count,p.metadata,p.toSlot)
 if ok then reserve(s,before,after)end
 return ok,msg
end
local function craft(p)
 local r=p.recipe
 if type(r)~='table'then return false end
 if not C.kind(r.name)then return true end
 -- Crafting can finish after a long asynchronous progress period; without
 -- provider-level recheck we do not enable capped outputs through native craft.
 return false,'Za ovaj predmet koristi UB prodavnicu ili odgovarajući posao.'
end
local function valid(id)return type(id)=='number' and id>0 or type(id)=='string' and #id>0 end
local function setup()
 if ready or installing or blocked or GetResourceState('ox_inventory')~='started'then return end
 installing=true
 local ok,err=pcall(function()
  for _,r in ipairs({{'swapItems',move},{'buyItem',shop},{'craftItem',craft}})do
   local id=inv:registerHook(r[1],safe(r[2]))
   if not valid(id)then error(r[1]..' hook not confirmed')end
   hookIds[#hookIds+1]=id
  end
 end)
 installing=false
 if not ok then
  ready=false;blocked=true;failure=tostring(err)
  pcall(function()inv:removeHooks()end);hookIds={}
  print('[UB K5.1 limits] '..failure..' | UB capped grants blocked; verify ox_inventory version.')
 else ready=true;failure=nil;print('[UB K5.1 limits] Food 5 slots, drink 5 slots, drugs 2000g, first aid 3.')end
end
CreateThread(setup)
AddEventHandler('onResourceStart',function(r)if r=='ox_inventory'then setup()end end)
AddEventHandler('onResourceStop',function(r)
 if r=='ox_inventory'then ready=false;blocked=false;failure=nil;hookIds={};holds={}
 elseif r==GetCurrentResourceName()then ready=false;for _,id in ipairs(hookIds)do pcall(function()inv:removeHooks(id)end)end end
end)
AddEventHandler('playerDropped',function()notifyAt[source]=nil;holds[source]=nil end)
RegisterCommand('ubcarrycheck',function(src)
 if src~=0 then return end
 print(('[UB K5.1 limits] Hooks: %s | %s'):format(ready and 'confirmed' or 'NOT CONFIRMED',failure or '-'))
 for _,raw in ipairs(GetPlayers())do
  local s=tonumber(raw);local ok,u=pcall(function()return P.usage(rows(s),lookup)end)
  if ok and u then
   for k,max in pairs(C.limits)do if u[k]>max then print(('[UB K5.1 limits] ID %d: %s %s > %s (existing excess, no auto-deletion)'):format(s,k,u[k],max))end end
  end
 end
end,false)
