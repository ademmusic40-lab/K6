-- F4/K5.1: only Ox may invoke callbacks. Effects require successful consumption.
exports('useRetailItem',function(event,item,inventory,slot)
 local p,ped,src,kind,row
 if event=='usingItem' then p,ped,src,kind,row=UBConsumableBegin(item,inventory,slot)
 elseif event=='usedItem' then p,ped,src,kind=UBConsumableFinish(item,inventory,slot)
 else return false end
 if not p or not kind.retail then return false end
 local def=UBBusinessCatalog.retail[kind.retail]
 local meta=p.PlayerData.metadata or {}
 if def.need then
  local now=math.max(0,math.min(100,tonumber(meta[def.need]) or 100))
  if event=='usingItem' then
   if now>=100 then return false end
   UBConsumableRemember(src,p,item,slot,row);return true
  end
  p.Functions.SetMetaData(def.need,math.min(100,now+def.effect))
 elseif def.heal then
  local health=GetEntityHealth(ped);local max=200
  if type(GetEntityMaxHealth)=='function' then local ok,n=pcall(GetEntityMaxHealth,ped);if ok and type(n)=='number' and n>=100 then max=math.min(200,n)end end
  if event=='usingItem' then
   if health>=max then return false end
   UBConsumableRemember(src,p,item,slot,row);return true
  end
  if health<max then
   local healed=false
   if type(SetEntityHealth)=='function' then healed=pcall(SetEntityHealth,ped,math.min(max,health+def.heal))end
   if not healed then TriggerClientEvent('ub_core:client:retailHeal',src,def.heal)end
  end
 end
 return true
end)
