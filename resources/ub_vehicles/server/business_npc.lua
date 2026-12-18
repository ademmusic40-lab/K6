-- F5: simulated NPC demand; never callable by a client.
-- SQL is the only money/stock writer, with one permanent receipt per property/slot.
UBNpc={}
do
 local cfg=UBBusinessCatalog.npc
 local function enabled()
  return GetConvarInt('ub_business_npc_enabled',0)==1
 end
 -- Count loaded characters, not player names or a client-provided online flag.
 -- If the framework throws, the scheduler fails closed for this tick.
 local function onlineOwner(cid,ctx)
  for _,id in ipairs(GetPlayers()) do
   local p=ctx.player(tonumber(id))
   if p and p.PlayerData and p.PlayerData.citizenid==cid then return true end
  end
  return false
 end
 function UBNpc.eligibleSlot(id,slot,online)
  return UBBusiness.validInt(id,1,2147483647) and UBBusiness.validInt(slot,0,9007199254740991)
   and (online==true or (online==false and slot%cfg.slotsPerHour==id%cfg.slotsPerHour))
 end
 function UBNpc.runSale(a,slot,ctx)
  if not enabled() or not UBBusiness.isBusiness(a) or type(a.owner)~='string' or a.owner=='' or a.locked
   or tonumber(a.ub_business_open)~=1 or not cfg.limits[a.sub_type] then return false end
  local policy=ctx.policy()
  -- The migration has independent hard limits for the confirmed medium economy.
  -- A deliberate policy change needs a matching SQL migration.
  if not policy or policy.offlineNpcMultiplier~=0.2 or policy.priceVariation~=0.2 or policy.tax~=0.05 then return false end
  local online=onlineOwner(a.owner,ctx)
  if not UBNpc.eligibleSlot(a.id,slot,online) or ctx.pending(a) then return false end
  local rev=tonumber(a.ub_business_revision)
  local balance=tonumber(a.ub_business_balance)
  if not UBBusiness.validInt(rev,1,9007199254740991) or not UBBusiness.validInt(balance,0,UBBusinessCatalog.maxBalance) then return false end
  if MySQL.scalar.await('SELECT id FROM ub_business_npc_sales WHERE property_id=? AND slot_id=?',{a.id,slot}) then return false end
  local rows=MySQL.query.await([[SELECT s.sku,s.quantity,p.price_cents FROM ub_business_stock s
   LEFT JOIN ub_business_prices p ON p.property_id=s.property_id AND p.ownership_revision=s.ownership_revision AND p.sku=s.sku
   WHERE s.property_id=? AND s.ownership_revision=? AND s.quantity>0]],{a.id,rev})
  local options={}
  local budget=math.min(cfg.limits[a.sub_type],UBBusinessCatalog.maxBalance-balance)
  for _,row in ipairs(rows or {}) do
   local item=UBBusinessCatalog.retailItem(a.sub_type,row.sku)
   if item then
    local lo,hi=UBBusinessCatalog.range(item.baseCents,policy.priceVariation)
    local cents=row.price_cents~=nil and tonumber(row.price_cents) or item.baseCents
    local stock=tonumber(row.quantity)
    if UBBusiness.validInt(stock,1,10000) and UBBusiness.validInt(cents,lo,hi) then
     local max=math.min(stock,item.max,cfg.single[a.sub_type] and 1 or 3,math.floor(budget*100/cents))
     if max>=1 then options[#options+1]={item=item,cents=cents,max=max} end
    end
   end
  end
  if #options==0 then return false end
  local selected=options[math.random(#options)]
  local qty=math.random(selected.max)
  local subtotal=UBBusinessCatalog.retailCost(selected.cents,qty)
  local tax=exports.ub_core:CalculateTax('business',subtotal)
  if not UBBusiness.validInt(tax,0,subtotal) then return false end
  -- Re-read owner presence after awaits, and check the switch again.
  online=onlineOwner(a.owner,ctx)
  if not enabled() or not UBNpc.eligibleSlot(a.id,slot,online) then return false end
  MySQL.query.await('CALL ub_npc_sale(?,?,?,?,?,?,?,?,?,?)',
   {a.id,a.owner,rev,slot,online and 1 or 0,selected.item.sku,selected.item.label,qty,selected.cents,tax})
  -- Procedure may decline a stale slot, stale stock or ownership change. Receipt is authoritative.
  return MySQL.scalar.await('SELECT id FROM ub_business_npc_sales WHERE property_id=? AND slot_id=?',{a.id,slot})~=nil
 end
 function UBNpc.candidates(cursor)
  if not enabled() then return {},0 end
  local slot=tonumber(MySQL.scalar.await('SELECT FLOOR(UNIX_TIMESTAMP()/720)'))
  if not UBBusiness.validInt(slot,0,9007199254740991) then return {},0 end
  -- Scan bounded pages of due properties; the caller advances the cursor, wraps when exhausted.
  local rows=MySQL.query.await([[SELECT p.id FROM ub_properties p WHERE p.id>? AND p.slot_cmd='bizz'
   AND p.owner IS NOT NULL AND p.owner<>'' AND p.ub_business_open=1 AND p.locked=0
   AND p.sub_type IN('market','fastfood','trafika','butik','optika','juvelirnica','gunshop')
   AND EXISTS(SELECT 1 FROM ub_business_stock s WHERE s.property_id=p.id AND s.ownership_revision=p.ub_business_revision AND s.quantity>0)
   AND NOT EXISTS(SELECT 1 FROM ub_business_npc_sales n WHERE n.property_id=p.id AND n.slot_id=?)
   ORDER BY p.id LIMIT 25]],{cursor,slot}) or {}
  return rows,slot
 end
 function UBNpc.ownerSnapshot(a,cid)
  local cap=cfg.limits[a.sub_type]
  if not cap then return {supported=false,enabled=false} end
  local args={a.id,a.ub_business_revision,cid}
  local totals=MySQL.single.await([[SELECT COUNT(*) AS sales,COALESCE(SUM(quantity),0) AS units,
   COALESCE(SUM(subtotal),0) AS revenue,COALESCE(SUM(tax),0) AS taxes,
   COALESCE(SUM(CASE WHEN owner_online=0 THEN subtotal ELSE 0 END),0) AS offlineRevenue
   FROM ub_business_npc_sales WHERE property_id=? AND ownership_revision=? AND seller=?]],args) or {}
  local rows=MySQL.query.await([[SELECT id,item_label,quantity,subtotal,tax,owner_online,slot_id,created_at
   FROM ub_business_npc_sales WHERE property_id=? AND ownership_revision=? AND seller=? ORDER BY id DESC LIMIT 15]],args) or {}
  return {supported=true,enabled=enabled(),onlineCap=cap*cfg.slotsPerHour,offlineCap=cap,
   sales=tonumber(totals.sales) or 0,units=tonumber(totals.units) or 0,revenue=tonumber(totals.revenue) or 0,
   taxes=tonumber(totals.taxes) or 0,offlineRevenue=tonumber(totals.offlineRevenue) or 0,rows=rows}
 end
end
