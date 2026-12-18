-- F4 retail: called only from the canonical commerce lock. The SQL reservation,
-- buyer bank and ox_inventory grant are distinct persistence systems.
UBRetail={}
do
 local quotes,rates={},{}
 local inv=exports.ox_inventory
 local function errorResult(message,review)
  return {ok=false,message=message or 'Kupovina nije dostupna.',review=review==true}
 end
 function UBRetail.pending(a)
  return MySQL.scalar.await('SELECT id FROM ub_business_retail WHERE property_id=? AND active_slot=1 LIMIT 1',{a.id})~=nil
 end
 local function buyerPending(cid)
  return MySQL.scalar.await('SELECT id FROM ub_business_retail WHERE buyer=? AND active_slot=1 LIMIT 1',{cid})~=nil
 end
 local function status(id)
  return MySQL.scalar.await('SELECT status FROM ub_business_retail WHERE id=?',{id})
 end
 local function advance(id,from,to)
  MySQL.update.await('UPDATE ub_business_retail SET status=? WHERE id=? AND status=? AND active_slot=1',{to,id,from})
  return status(id)==to
 end
 local function call(sql,args)
  -- Never automatically retry an external debit or item grant. Reads below
  -- distinguish a committed SQL transaction from a failed/unknown response.
  return pcall(MySQL.query.await,sql,args)
 end
 local function available(item)
  local ok,def=pcall(function() return inv:Items(item.item) end)
  return ok and type(def)=='table'
 end
 local function metadata(key)return {ubRetailReceipt=key} end
 local function inventoryOwned(src,cid)
  local ok,data=pcall(function() return inv:GetInventory(src) end)
  return ok and type(data)=='table' and data.type=='player' and data.owner==cid
 end
 local function canCarry(src,cid,item,n,key)
  if not inventoryOwned(src,cid) then return false end
  local ok,r=pcall(function() return exports.ub_inventory_limits:CanAdd(src,item.item,n,metadata(key))==true and inv:CanCarryItem(src,item.item,n,metadata(key)) end)
  return ok and r==true
 end
 local function unitPrice(a,item,ctx)
  local policy=ctx.policy();if not policy then return end
  local lo,hi=UBBusinessCatalog.range(item.baseCents,tonumber(policy.priceVariation))
  if not lo then return end
  local override=MySQL.scalar.await('SELECT price_cents FROM ub_business_prices WHERE property_id=? AND ownership_revision=? AND sku=?',{a.id,a.ub_business_revision,item.sku})
  local cents=override~=nil and tonumber(override) or item.baseCents
  return UBBusiness.validInt(cents,lo,hi) and cents or nil
 end
 local function quantity(a,sku)
  return tonumber(MySQL.scalar.await('SELECT quantity FROM ub_business_stock WHERE property_id=? AND ownership_revision=? AND sku=?',{a.id,a.ub_business_revision,sku})) or 0
 end
 local function eligible(src,a,cid,ctx)
  return UBBusiness.isBusiness(a) and a.owner and a.owner~=cid and tonumber(a.ub_business_open)==1 and not a.locked
   and ctx.same(src,cid) and ctx.near(src,a) and UBBusinessCatalog.retailSupported(a.sub_type) and not ctx.pending(a) and not buyerPending(cid)
 end
 local function bankBalance(src,cid,ctx)
  local p=ctx.player(src)
  return p and p.PlayerData.citizenid==cid and (tonumber(p.PlayerData.money.bank) or 0) or -1
 end
 local function stockItems(a,ctx)
  local counts={};local prices={};local policy=ctx.policy();if not policy then return {} end
  local variation=tonumber(policy.priceVariation)
  for _,s in ipairs(MySQL.query.await('SELECT sku,quantity FROM ub_business_stock WHERE property_id=? AND ownership_revision=?',{a.id,a.ub_business_revision}) or {}) do counts[s.sku]=tonumber(s.quantity) or 0 end
  for _,r in ipairs(MySQL.query.await('SELECT sku,price_cents FROM ub_business_prices WHERE property_id=? AND ownership_revision=?',{a.id,a.ub_business_revision}) or {}) do prices[r.sku]=tonumber(r.price_cents) end
  local out={}
  for _,r in ipairs(UBBusinessCatalog.groups[a.sub_type] or {}) do
   local item=UBBusinessCatalog.retailItem(a.sub_type,r[1])
   if item then
    local lo,hi=UBBusinessCatalog.range(item.baseCents,variation)
    local price=prices[item.sku] or item.baseCents
    local valid=lo and UBBusiness.validInt(price,lo,hi) and available(item) or false
    out[#out+1]={sku=item.sku,label=item.label,priceCents=price,stock=counts[item.sku] or 0,maximum=item.max,rp=item.rp,available=valid}
   end
  end
  return out
 end
 function UBRetail.snapshot(src,a,cid,ctx)
  if not UBBusiness.isBusiness(a) or not a.owner or a.owner==cid or not ctx.same(src,cid) or not ctx.near(src,a) or not UBBusinessCatalog.retailSupported(a.sub_type) then return end
  local blocked=ctx.pending(a) or buyerPending(cid)
  local policy=ctx.policy();if not policy then return end
  local rows=stockItems(a,ctx)
  local receipts=MySQL.query.await([[SELECT id,item_label,quantity,subtotal,tax,total,status,created_at FROM ub_business_retail
   WHERE buyer=? AND property_id=? ORDER BY id DESC LIMIT 5]],{cid,a.id}) or {}
  if not ctx.same(src,cid) or not ctx.near(src,a) then return end
  return {id=a.id,label=a.label,revision=tonumber(a.ub_business_revision),open=tonumber(a.ub_business_open)==1 and not a.locked,blocked=blocked,
   bank=bankBalance(src,cid,ctx),taxRate=tonumber(policy.tax),products=rows,receipts=receipts}
 end
 function UBRetail.ownerSnapshot(a,cid)
  local rows=MySQL.query.await([[SELECT id,item_label,quantity,subtotal,tax,total,status,created_at FROM ub_business_retail
   WHERE property_id=? AND ownership_revision=? AND seller=? ORDER BY id DESC LIMIT 20]],{a.id,a.ub_business_revision,cid}) or {}
  local totals=MySQL.single.await([[SELECT COUNT(*) AS receipts,COALESCE(SUM(quantity),0) AS units,COALESCE(SUM(subtotal),0) AS turnover,COALESCE(SUM(tax),0) AS taxes
   FROM ub_business_retail WHERE property_id=? AND ownership_revision=? AND seller=? AND status='complete']],{a.id,a.ub_business_revision,cid}) or {}
  return {rows=rows,receipts=tonumber(totals.receipts) or 0,units=tonumber(totals.units) or 0,turnover=tonumber(totals.turnover) or 0,taxes=tonumber(totals.taxes) or 0}
 end
 local function terms(src,a,cid,data,ctx)
  if not eligible(src,a,cid,ctx) then return nil,'Firma nije otvorena ili transakcija čeka provjeru.' end
  local item=UBBusinessCatalog.retailItem(a.sub_type,data.sku)
  if not item or not available(item) or not UBBusiness.validInt(data.quantity,1,item.max) then return nil,'Artikal ili količina nisu dostupni.' end
  local n=data.quantity;local price=unitPrice(a,item,ctx)
  if not price or data.priceCents~=price then return nil,'Cijena se promijenila. Osvježi ponudu.' end
  if quantity(a,item.sku)<n then return nil,'Nema dovoljno robe na zalihi.' end
  local subtotal=UBBusinessCatalog.retailCost(price,n)
  if not subtotal then return nil,'Nevažeća cijena.' end
  local tax=exports.ub_core:CalculateTax('business',subtotal)
  if not UBBusiness.validInt(tax,0,subtotal) or subtotal+tax>1000000 then return nil,'Nevažeći obračun poreza.' end
  if (tonumber(a.ub_business_balance) or 1000000)+subtotal>UBBusinessCatalog.maxBalance then return nil,'Poslovna kasa je puna. Firma trenutno ne prima uplate.' end
  if bankBalance(src,cid,ctx)<subtotal+tax then return nil,'Nemaš dovoljno novca na bankovnom računu.' end
  return {item=item,quantity=n,priceCents=price,subtotal=subtotal,tax=tax,total=subtotal+tax}
 end
 local function cancel(id,a,cid)
  call('CALL ub_retail_cancel(?,?,?)',{id,a.id,cid})
  return status(id)=='cancelled'
 end
 function UBRetail.action(src,a,cid,action,data,ctx)
  if not UBBusiness.isBusiness(a) or not ctx.same(src,cid) or type(data)~='table' then return errorResult() end
  local now=GetGameTimer();local rate=rates[src] or {};rates[src]=rate
  local k=action=='confirm' and 'confirm' or 'prepare'
  if rate[k] and now-rate[k]<500 then return errorResult('Pričekaj prije sljedećeg zahtjeva.') end
  rate[k]=now
  local rev=tonumber(a.ub_business_revision)
  if not rev or data.revision~=rev then return errorResult('Vlasništvo se promijenilo. Ponovo otvori trgovinu.') end
  if action=='prepare' then
   local t,message=terms(src,a,cid,data,ctx)
   if not t then return errorResult(message) end
   local key=MySQL.scalar.await('SELECT UUID()')
   if type(key)~='string' or #key~=36 then return errorResult('Ponuda nije pripremljena.') end
   if not canCarry(src,cid,t.item,t.quantity,key) then return errorResult('Nema dovoljno prostora u inventaru.') end
   if not ctx.same(src,cid) or not ctx.near(src,a) then return errorResult('Dođi do ulaza firme.') end
   local q={token=ctx.token(src),key=key,buyer=cid,seller=a.owner,property=a.id,revision=rev,sku=t.item.sku,item=t.item.item,label=t.item.label,quantity=t.quantity,priceCents=t.priceCents,subtotal=t.subtotal,tax=t.tax,total=t.total,expires=now+30000}
   quotes[src]=q
   return {ok=true,quote={token=q.token,label=q.label,quantity=q.quantity,unitCents=q.priceCents,subtotal=q.subtotal,tax=q.tax,total=q.total}}
  elseif action~='confirm' then return errorResult() end
  local q=quotes[src]
  if not q or q.token~=data.token or q.buyer~=cid or q.property~=a.id or q.seller~=a.owner or q.revision~=rev or q.expires<now then return errorResult('Ponuda je nevažeća ili je istekla.') end
  quotes[src]=nil
  local t,message=terms(src,a,cid,q,ctx)
  if not t or t.item.item~=q.item or t.subtotal~=q.subtotal or t.tax~=q.tax or t.total~=q.total then return errorResult(message or 'Iznos se promijenio.') end
  if not canCarry(src,cid,t.item,q.quantity,q.key) or not ctx.same(src,cid) or not ctx.near(src,a) then return errorResult('Nema prostora ili nisi na lokaciji trgovine.') end
  call('CALL ub_retail_reserve(?,?,?,?,?,?,?,?,?,?,?,?)',{q.key,a.id,q.seller,rev,cid,q.sku,q.item,q.label,q.quantity,q.priceCents,q.subtotal,q.tax})
  local row=MySQL.single.await('SELECT id,status FROM ub_business_retail WHERE request_key=? AND buyer=? AND property_id=?',{q.key,cid,a.id})
  if not row or row.status~='reserved' then return errorResult('Rezervacija nije potvrđena. Osvježi stanje prije pokušaja.',row~=nil) end
  local id=tonumber(row.id)
  if not ctx.same(src,cid) or not ctx.near(src,a) or bankBalance(src,cid,ctx)<q.total or not canCarry(src,cid,t.item,q.quantity,q.key) then
   if cancel(id,a,cid) then return errorResult('Kupovina otkazana prije naplate; roba vraćena na zalihu.') end
   return errorResult('Rezervacija čeka administrativnu provjeru.',true)
  end
  if not advance(id,'reserved','debiting') then return errorResult('Naplata nije pokrenuta ili čeka provjeru.',true) end
  if not ctx.same(src,cid) then return errorResult('Identitet se promijenio. Transakcija čeka provjeru.',true) end
  local debited,result=pcall(function() return exports.ub_core:ChangeMoney(src,'bank',-q.total,'Retail F4 #'..id,cid) end)
  if not debited or result~=true or not ctx.same(src,cid) then
   advance(id,'debiting','debit_review')
   return errorResult('Naplata nije sigurno potvrđena. Ne ponavljaj kupovinu; kontaktiraj administraciju.',true)
  end
  local saved,saveResult=pcall(function() return exports.qbx_core:Save(src) end)
  if not saved or saveResult==false or not ctx.same(src,cid) then
   advance(id,'debiting','debit_review');return errorResult('Čuvanje naplate čeka provjeru.',true)
  end
  if not advance(id,'debiting','paid') then return errorResult('Naplata čeka knjiženje. Kontaktiraj administraciju.',true) end
  if not ctx.same(src,cid) or not ctx.near(src,a) or not canCarry(src,cid,t.item,q.quantity,q.key) then return errorResult('Uplata evidentirana; izdavanje robe čeka provjeru. Ne ponavljaj.',true) end
  if not advance(id,'paid','granting') then return errorResult('Izdavanje nije potvrđeno. Kontaktiraj administraciju.',true) end
  if not ctx.same(src,cid) or not inventoryOwned(src,cid) then return errorResult('Izdavanje čeka administrativnu provjeru.',true) end
  local granted,added=pcall(function() return exports.ub_inventory_limits:AddItem(src,q.item,q.quantity,metadata(q.key)) end)
  if not granted or added~=true then
   advance(id,'granting','grant_review')
   return errorResult('Izdavanje robe nije sigurno potvrđeno. Ne ponavljaj kupovinu.',true)
  end
  if not advance(id,'granting','granted') then return errorResult('Roba je izdata; knjiženje čeka provjeru. Ne ponavljaj.',true) end
  call('CALL ub_retail_finalize(?,?,?)',{id,a.id,cid})
  if status(id)~='complete' then return errorResult('Roba je izdata; račun čeka administrativnu provjeru.',true) end
  return {ok=true,message=('Kupljeno: %d × %s za $%d.'):format(q.quantity,q.label,q.total),
   receipt={id=id,label=q.label,quantity=q.quantity,subtotal=q.subtotal,tax=q.tax,total=q.total}}
 end
 AddEventHandler('playerDropped',function() quotes[source]=nil;rates[source]=nil end)
end
