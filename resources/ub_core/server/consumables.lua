-- The menu cannot remove, add, or apply an item. Ox Inventory owns consumption.
local C=UBConsumables
local rate,pending,cooldown={},{},{}
local function integer(n,a,b)return type(n)=='number' and n%1==0 and n>=a and n<=b end
local function bad(msg)return {ok=false,message=msg or 'Predmet nije dostupan.'}end
local function player(src,kind)
 local p=exports.qbx_core:GetPlayer(src);if not p or not p.PlayerData or type(p.PlayerData.citizenid)~='string' then return end
 local m=p.PlayerData.metadata or {};local ped=GetPlayerPed(src)
 if ped==0 or GetEntityHealth(ped)<=0 or m.isdead or m.inlaststand or m.ishandcuffed then return end
 if GetResourceState('ub_police')~='started' then return end
 local ok,detained,jailed=pcall(function() return exports.ub_police:IsPoliceDetainee(src),exports.ub_police:IsPoliceJailed(src)end)
 if not ok or detained~=false or type(jailed)~='boolean' then return end
 if jailed and (kind=='drugs' or kind=='tobacco') then return end
 return p,ped,jailed
end
local function entry(r)
 if type(r)~='table' or type(r.name)~='string' or not integer(r.slot,1,1000000) or not integer(r.count,1,1000000) or C.protected(r.metadata) then return end
 local d=C.items[r.name];if not d then return end
 local item=exports.ox_inventory:Items(r.name)
 if type(item)~='table' then return end
 -- Legacy F4 cigarettes consume=0 until the merge is done; do not offer.
 if not d.native and item.consume~=1 then return end
 if d.native and item.consume==0 then return end
 return d,item
end
local function label(d,item,name)
 local l=d.rp and d.rp.label or item.label or name
 if type(l)~='string' or #l>120 or l:find('%c') then return name end
 return l
end
local function limited(src,k)
 local t=rate[src] or {};rate[src]=t;local now=GetGameTimer()
 if t[k] and now>=t[k] and now-t[k]<400 then return true end
 t[k]=now;return false
end
local function rpAvailable(p,d)
 if not d.rp then return true end
 local untilAt=cooldown[p.PlayerData.citizenid] or 0
 return os.time()>=untilAt
end
lib.callback.register('ub_core:server:consumableList',function(src)
 if limited(src,'list') then return bad('Sačekaj trenutak.') end
 local ok,r=pcall(function()
  local p,_,jailed=player(src);if not p then return bad('Trenutno ne možeš koristiti predmete.')end
  local items=exports.ox_inventory:GetInventoryItems(src)
  if type(items)~='table' then return bad('Inventar nije spreman.')end
  local list={}
  for _,slot in pairs(items)do
   local d,item=entry(slot)
   if d and not (jailed and (d.kind=='drugs' or d.kind=='tobacco')) then
    list[#list+1]={name=slot.name,label=label(d,item,slot.name),count=slot.count,slot=slot.slot,kind=d.kind}
   end
  end
  table.sort(list,function(a,b)if a.label~=b.label then return a.label<b.label end;return a.slot<b.slot end)
  local q=exports.qbx_core:GetPlayer(src)
  if not q or q.PlayerData.citizenid~=p.PlayerData.citizenid then return bad()end
  local worked,usage=pcall(function()return exports.ub_inventory_limits:GetUsage(src)end)
  return {ok=true,items=list,usage=worked and type(usage)=='table' and usage or nil}
 end)
 return ok and r or bad('Inventar nije dostupan.')
end)
lib.callback.register('ub_core:server:consumableCheck',function(src,slot,name)
 if limited(src,'check') then return bad('Sačekaj trenutak.')end
 if not integer(slot,1,1000000) or type(name)~='string' or not C.items[name] then return bad()end
 local ok,r=pcall(function()
  local p=player(src,C.items[name].kind);if not p then return bad('Trenutno ne možeš koristiti predmete.')end
  local row=exports.ox_inventory:GetSlot(src,slot)
  local d=entry(row)
  if not d or row.name~=name or row.slot~=slot then return bad('Predmet je premješten ili potrošen. Ponovo otvori /koristi.')end
  local q=exports.qbx_core:GetPlayer(src)
  if not q or q.PlayerData.citizenid~=p.PlayerData.citizenid then return bad()end
  if not rpAvailable(p,d) then return bad('Sačekaj da trenutni RP efekat prođe.')end
  return {ok=true}
 end)
 return ok and r or bad('Inventar nije dostupan.')
end)
-- Trusted Ox callbacks include the actual slot. Record identity and count before
-- use; require exactly one item gone after use, never credit on usingItem.
function UBConsumableBegin(item,inventory,slot)
 if GetInvokingResource()~='ox_inventory' or type(item)~='table' or type(inventory)~='table' or inventory.type~='player' or not integer(slot,1,1000000) then return end
 local d=C.items[item.name];if not d or d.native or item.consume~=1 then return end
 local src=tonumber(inventory.id);if not src then return end
 local p,ped=player(src,d.kind)
 if not p or inventory.owner~=p.PlayerData.citizenid or not rpAvailable(p,d) then return end
 local row=inventory.items and inventory.items[slot]
 if not row or row.name~=item.name or row.slot~=slot or not integer(row.count,1,1000000) or C.protected(row.metadata) then return end
 return p,ped,src,d,row
end
function UBConsumableRemember(src,p,item,slot,row)
 local slots=pending[src]
 if not slots then slots={};pending[src]=slots end
 -- A canceled use can retry; stale records expire and cannot be completed twice.
 for k,v in pairs(slots)do if v.untilAt<os.time() or v.cid~=p.PlayerData.citizenid then slots[k]=nil end end
 slots[slot]={cid=p.PlayerData.citizenid,name=item.name,count=row.count,untilAt=os.time()+20}
end
function UBConsumableFinish(item,inventory,slot)
 if GetInvokingResource()~='ox_inventory' or type(item)~='table' or type(inventory)~='table' or inventory.type~='player' or not integer(slot,1,1000000) then return end
 local d=C.items[item.name];if not d or d.native or item.consume~=1 then return end
 local src=tonumber(inventory.id);local slots=src and pending[src];local q=slots and slots[slot]
 if not q or q.name~=item.name or q.cid~=inventory.owner then return end
 slots[slot]=nil
 if q.untilAt<os.time() then return end
 local p,ped=player(src,d.kind)
 if not p or p.PlayerData.citizenid~=q.cid then return end
 local row=inventory.items and inventory.items[slot]
 local count=row and row.name==q.name and row.count or (row==nil and 0 or -1)
 if count~=q.count-1 or row and C.protected(row.metadata) then return end
 return p,ped,src,d
end
exports('useRPConsumable',function(event,item,inventory,slot)
 if event=='usingItem' then
  local p,_,src,d,row=UBConsumableBegin(item,inventory,slot)
  if not p or not d.rp then return false end
  UBConsumableRemember(src,p,item,slot,row)
  return true
 elseif event=='usedItem' then
  local p,_,src,d=UBConsumableFinish(item,inventory,slot)
  if not p or not d.rp or not rpAvailable(p,d) then return false end
  cooldown[p.PlayerData.citizenid]=os.time()+d.rp.cooldown
  -- Visual RP only. No money, health, armor, speed or other advantage.
  if d.rp.visual>0 then TriggerClientEvent('ub_core:client:rpConsumption',src,d.rp.visual) end
  TriggerClientEvent('ox_lib:notify',src,{title='UnitedBalkan | Koristi',description=d.kind=='tobacco' and 'Iskoristio si jednu cigaretu.' or 'Iskoristio si jedan ilegalni RP predmet.',type='inform'})
  return true
 end
 return false
end)
AddEventHandler('playerDropped',function()rate[source]=nil;pending[source]=nil end)
CreateThread(function()
 while true do
  Wait(60000)
  local now=os.time()
  for cid,t in pairs(cooldown)do if t<=now then cooldown[cid]=nil end end
  for src,slots in pairs(pending)do
   for slot,q in pairs(slots)do if q.untilAt<now then slots[slot]=nil end end
   if next(slots)==nil then pending[src]=nil end
  end
 end
end)
