-- F3. Invoked only from commerce while the existing shared transaction lock is held.
-- SQL procedures atomically change the business balance, order, stock and finance book.
UBSupply={}
do
 local quotes,work={},{}
 local cfg=UBBusinessCatalog.supply
 local function active(a)
  return MySQL.single.await("SELECT * FROM ub_business_orders WHERE property_id=? AND ownership_revision=? AND active_slot=1",{a.id,a.ub_business_revision})
 end
 local function qty(a,sku)
  return tonumber(MySQL.scalar.await('SELECT quantity FROM ub_business_stock WHERE property_id=? AND ownership_revision=? AND sku=?',{a.id,a.ub_business_revision,sku})) or 0
 end
 local function domesticRows()
  return MySQL.query.await([[SELECT r.sku,r.units_per_raw,r.discount_percent,n.stock FROM ub_domestic_recipes r
   JOIN ub_freight_nodes n ON n.node_key=r.node_key AND n.cargo=r.cargo]]) or {}
 end
 local function domesticItem(item,row)
  if not item or not row then return nil end
  local ratio,discount,stock=tonumber(row.units_per_raw),tonumber(row.discount_percent),tonumber(row.stock)
  if not UBBusiness.validInt(ratio,1,100) or not UBBusiness.validInt(discount,0,30) or not stock or stock<0 then return nil end
  return {available=stock*ratio,wholesaleCents=math.max(1,math.floor(item.wholesaleCents*(100-discount)/100)),discount=discount}
 end
 local function depot(id)
  if not UBBusiness.validInt(id,1,2147483647) then return end
  return MySQL.single.await('SELECT id,label,x,y,z FROM ub_wholesale_depots WHERE id=? AND enabled=1',{id})
 end
 local function finite(n)return type(n)=='number' and n==n and math.abs(n)<100000 end
 local function position(x,y,z)
  return finite(x) and finite(y) and finite(z) and vector3(x,y,z) or nil
 end
 local function route(a,d)
  local p=position(tonumber(a.enter_x),tonumber(a.enter_y),tonumber(a.enter_z))
  local q=d and position(tonumber(d.x),tonumber(d.y),tonumber(d.z))
  return p and q and #(p-q)>=cfg.minRoute
 end
 local function near(src,x,y,z)
  local dest=position(tonumber(x),tonumber(y),tonumber(z));local ped=GetPlayerPed(src)
  return dest and ped~=0 and GetEntityHealth(ped)>0 and GetPlayerRoutingBucket(src)==0 and GetVehiclePedIsIn(ped,false)==0 and #(GetEntityCoords(ped)-dest)<=cfg.radius
 end
 local function orderView(src,a,o)
  if not o then return end
  return {id=tonumber(o.id),sku=o.sku,label=o.item_label,quantity=tonumber(o.quantity),cost=tonumber(o.cost),unitCents=tonumber(o.unit_cents),status=o.status,source=o.supply_source or 'import',
   depot=o.depot_label,x=tonumber(o.pickup_x),y=tonumber(o.pickup_y),nearPickup=near(src,o.pickup_x,o.pickup_y,o.pickup_z)==true,nearDelivery=near(src,a.enter_x,a.enter_y,a.enter_z)==true}
 end
 function UBSupply.blocksSale(a)
  return MySQL.scalar.await('SELECT property_id FROM ub_business_stock WHERE property_id=? AND quantity>0 LIMIT 1',{a.id})~=nil
   or MySQL.scalar.await('SELECT id FROM ub_business_orders WHERE property_id=? AND active_slot=1 LIMIT 1',{a.id})~=nil
 end
 function UBSupply.snapshot(src,a,cid)
  local stock,depots,orders={}, {}, {}
  local counts,domestic={},{}
  for _,r in ipairs(domesticRows()) do domestic[r.sku]=r end
  for _,r in ipairs(MySQL.query.await('SELECT sku,quantity FROM ub_business_stock WHERE property_id=? AND ownership_revision=?',{a.id,a.ub_business_revision}) or {}) do counts[r.sku]=tonumber(r.quantity) or 0 end
  for _,r in ipairs(UBBusinessCatalog.groups[a.sub_type] or {}) do
   local item=UBBusinessCatalog.stockItem(a.sub_type,r[1])
   if item then item.quantity=counts[r[1]] or 0;item.domestic=domesticItem(item,domestic[r[1]]);item.retailSupported=UBBusinessCatalog.retailItem(a.sub_type,r[1])~=nil;stock[#stock+1]=item;counts[r[1]]=nil end
  end
  -- If a catalog entry is removed later, preserve ability to write off the old units.
  for sku,n in pairs(counts) do if n>0 then stock[#stock+1]={sku=sku,label=sku,quantity=n,capacity=n,maxOrder=0,unit='kom',retired=true} end end
  for _,d in ipairs(MySQL.query.await('SELECT id,label,x,y,z FROM ub_wholesale_depots WHERE enabled=1 ORDER BY id LIMIT 12') or {}) do
   if route(a,d) then depots[#depots+1]={id=tonumber(d.id),label=d.label} end
  end
  local o=active(a);if o and o.citizenid~=cid then return nil end
  for _,r in ipairs(MySQL.query.await([[SELECT id,item_label,quantity,cost,status,depot_label,created_at,supply_source FROM ub_business_orders
   WHERE property_id=? AND ownership_revision=? AND citizenid=? ORDER BY id DESC LIMIT 15]],{a.id,a.ub_business_revision,cid}) or {}) do orders[#orders+1]=r end
  local blocked=o~=nil
  for _,r in ipairs(stock) do if r.quantity>0 then blocked=true;break end end
  return {stock=stock,depots=depots,active=orderView(src,a,o),orders=orders,blocked=blocked}
 end
 local function failure(message)return {ok=false,message=message or 'Uslovi nabavke nisu ispunjeni.'} end
 local function match(src,a,cid,q)
  return q and q.cid==cid and q.property==a.id and q.revision==tonumber(a.ub_business_revision) and q.expires>=GetGameTimer()
 end
 local function orderTerms(a,data)
  local item=UBBusinessCatalog.stockItem(a.sub_type,data.sku)
  local source=data.source or 'import'
  if source~='import' and source~='domestic' then return end
  local n=data.quantity
  if source=='domestic' then
   if not item then return end
   local localStock
   for _,r in ipairs(domesticRows()) do if r.sku==item.sku then localStock=domesticItem(item,r);break end end
   if not localStock or not UBBusiness.validInt(n,1,localStock.available) then return end
   item.wholesaleCents=localStock.wholesaleCents
  end
  local cost=UBBusinessCatalog.orderCost(item,n)
  local d=depot(data.depot)
  if not cost or not route(a,d) or cost>(tonumber(a.ub_business_balance) or 0) or qty(a,item.sku)+n>item.capacity or active(a) then return end
  return item,n,cost,d
 end
 local function atWork(src,w)
  return w.same(src,w.cid) and near(src,w.x,w.y,w.z)==true
 end
 local function call(sql,args)
  -- A procedure either commits all changes or rolls them back. On lost reply do not
  -- repeat blindly: the following read/refresh shows the committed order.
  local ok=pcall(MySQL.query.await,sql,args);return ok
 end
 function UBSupply.action(src,a,cid,action,data,ctx)
  local rev=tonumber(a.ub_business_revision)
  local now=GetGameTimer()
  if action=='supplyOrder' or action=='supplyCancel' or action=='supplyWriteoff' then
   if not ctx.assetNear(src,a) then return failure('Dođi do firme za narudžbu, otkaz ili otpis.') end
   local q={token=ctx.token(src),cid=cid,property=a.id,revision=rev,expires=now+30000}
   local text
   if action=='supplyOrder' then
    local item,n,cost,d=orderTerms(a,data);if not item then return failure('Provjeri saldo, slobodan kapacitet i depo; dozvoljena je jedna aktivna narudžba.') end
    local key=MySQL.scalar.await('SELECT UUID()')
    if type(key)~='string' or #key~=36 then return failure('Narudžba nije pripremljena.') end
    q.kind='supply_order';q.source=data.source or 'import';q.unit=item.wholesaleCents;q.sku=item.sku;q.quantity=n;q.cost=cost;q.depot=tonumber(d.id);q.key=key
    q.before=tonumber(a.ub_business_balance);q.after=q.before-cost
    text=(q.source=='domestic' and 'Domaća nabavka: ' or 'Uvoz: ')..n..' × '..item.label..' iz '..d.label
   elseif action=='supplyCancel' then
    local o=active(a);if not o or o.status~='ordered' or o.citizenid~=cid or tonumber(o.id)~=data.order then return failure('Narudžba se može otkazati samo prije preuzimanja.') end
    local cost=tonumber(o.cost);local bal=tonumber(a.ub_business_balance)
    if bal+cost>UBBusinessCatalog.maxBalance then return failure('Oslobodi dovoljno prostora u kasi za povrat.') end
    q.kind='supply_cancel';q.order=tonumber(o.id);q.cost=cost;q.before=bal;q.after=bal+cost
    text='Otkaži narudžbu #'..o.id..' i vrati novac u kasu'
   else
    if type(data.sku)~='string' or #data.sku>40 then return failure() end
    local before=qty(a,data.sku);if not UBBusiness.validInt(data.quantity,1,before) then return failure() end
    q.kind='supply_writeoff';q.sku=data.sku;q.quantity=data.quantity;q.before=before;q.after=before-data.quantity
    text='Trajno otpiši '..data.quantity..' jedinica robe bez povrata novca'
   end
   if not ctx.same(src,cid) or not ctx.assetNear(src,a) then return failure() end
   quotes[src]=q
   return {ok=true,quote={token=q.token,kind=q.kind,label=text,amount=q.cost,before=q.before,after=q.after}}
  elseif action=='supplyConfirm' then
   local q=quotes[src]
   if not match(src,a,cid,q) or q.token~=data.token or not ctx.assetNear(src,a) then return failure('Ponuda je istekla ili nisi na lokaciji firme.') end
   quotes[src]=nil
   local ok=false
   if q.kind=='supply_order' then
    local item,n,cost,d=orderTerms(a,q)
    if not item or cost~=q.cost or item.wholesaleCents~=q.unit or tonumber(a.ub_business_balance)~=q.before or not ctx.same(src,cid) or not ctx.assetNear(src,a) then return failure('Stanje se promijenilo. Zatraži novu ponudu.') end
    local statement=q.source=='domestic' and 'CALL ub_supply_create_local(?,?,?,?,?,?,?,?,?,?)' or 'CALL ub_supply_create(?,?,?,?,?,?,?,?,?,?)'
    ok=call(statement,{q.key,a.id,cid,rev,item.sku,item.label,n,item.wholesaleCents,item.capacity,d.id})
    local row=MySQL.single.await('SELECT id,status FROM ub_business_orders WHERE request_key=? AND property_id=? AND ownership_revision=?',{q.key,a.id,rev})
    ok=row and row.status=='ordered' or false
   elseif q.kind=='supply_cancel' then
    local o=active(a)
    if not o or tonumber(o.id)~=q.order or o.status~='ordered' or o.citizenid~=cid or tonumber(a.ub_business_balance)~=q.before or not ctx.same(src,cid) or not ctx.assetNear(src,a) then return failure('Narudžba ili kasa se promijenila.') end
    call('CALL ub_supply_transition(?,?,?,?,?,?)',{q.order,a.id,cid,rev,'cancel',0})
    ok=MySQL.scalar.await('SELECT status FROM ub_business_orders WHERE id=?',{q.order})=='cancelled'
   elseif q.kind=='supply_writeoff' then
    if qty(a,q.sku)~=q.before or not ctx.same(src,cid) or not ctx.assetNear(src,a) then return failure('Stanje zalihe se promijenilo.') end
    ok=call('CALL ub_supply_writeoff(?,?,?,?,?,?)',{a.id,cid,rev,q.sku,q.quantity,q.before})
    ok=qty(a,q.sku)==q.after
   end
   return ok and {ok=true} or failure('Nabavka nije potvrđena. Osvježi stanje prije ponavljanja.')
  elseif action=='supplyStart' then
   local o=active(a)
   if not o or o.citizenid~=cid or tonumber(o.id)~=data.order then return failure('Nema dostupne narudžbe.') end
   local phase=o.status=='ordered' and 'pickup' or o.status=='in_transit' and 'deliver'
   if not phase or data.phase~=phase then return failure('Pogrešan korak dostave.') end
   local x,y,z,duration,label
   if phase=='pickup' then x,y,z=o.pickup_x,o.pickup_y,o.pickup_z;duration=cfg.pickupMs;label='Preuzimanje naručene robe'
   else x,y,z=a.enter_x,a.enter_y,a.enter_z;duration=cfg.unloadMs;label='Istovar u poslovno skladište' end
   if not near(src,x,y,z) or not ctx.same(src,cid) then return failure('Dođi pješke na označenu lokaciju.') end
   local existing=work[src]
   if existing and existing.expires>=now and atWork(src,existing) then return failure('Prvo završi ili otkaži aktivni utovar.') end
   local w={token=ctx.token(src),cid=cid,property=a.id,revision=rev,order=tonumber(o.id),phase=phase,x=x,y=y,z=z,ready=now+duration,expires=now+duration+30000,same=ctx.same}
   work[src]=w
   return {ok=true,work={token=w.token,duration=duration,label=label}}
  elseif action=='supplyAbort' then
   local w=work[src]
   if match(src,a,cid,w) and w.token==data.token then work[src]=nil;return {ok=true,message='Radnja otkazana. Narudžba je sačuvana.'} end
   return failure('Radnja više nije aktivna.')
  elseif action=='supplyFinish' then
   local w=work[src]
   if not match(src,a,cid,w) or w.token~=data.token then return failure('Radnja nije aktivna. Pokušaj ponovo.') end
   if now<w.ready then return failure('Sačekaj završetak utovara/istovara.') end
   work[src]=nil
   local o=active(a)
   if not o or tonumber(o.id)~=w.order or o.citizenid~=cid or not atWork(src,w) then return failure('Lokacija ili narudžba se promijenila.') end
   -- Honor the reserved capacity of a paid shipment even if a later catalogue
   -- revision shrinks or retires the SKU. Future orders use the new capacity.
   local cap=tonumber(o.capacity)
   if w.phase=='pickup' and o.status~='ordered' or w.phase=='deliver' and o.status~='in_transit' then return failure() end
   call('CALL ub_supply_transition(?,?,?,?,?,?)',{w.order,a.id,cid,rev,w.phase,cap})
   local expected=w.phase=='pickup' and 'in_transit' or 'delivered'
   return MySQL.scalar.await('SELECT status FROM ub_business_orders WHERE id=?',{w.order})==expected and {ok=true} or failure('Korak nije potvrđen. Osvježi narudžbu.')
  end
  return failure()
 end
 function UBSupply.createDepot(src,args,ctx)
  if src<=0 or not IsPlayerAceAllowed(src,'ub.business.admin') or not ctx.onFoot(src) then return end
  local label=table.concat(args,' '):gsub('^%s+',''):gsub('%s+$','')
  if #label<3 or #label>80 or label:find('%c') then return ctx.notify(src,'/kreirajveleprodaju [naziv od 3–80 znakova]') end
  local ped=GetPlayerPed(src);local p=GetEntityCoords(ped)
  if not position(p.x,p.y,p.z) then return end
  local depots=MySQL.query.await('SELECT id,x,y,z FROM ub_wholesale_depots') or {}
  if #depots>=cfg.maxDepots then return ctx.notify(src,'Dostignut maksimalni broj veleprodajnih lokacija.') end
  for _,d in ipairs(depots) do local v=position(tonumber(d.x),tonumber(d.y),tonumber(d.z));if v and #(v-p)<20 then return ctx.notify(src,'Veleprodaja već postoji u blizini.') end end
  if not IsPlayerAceAllowed(src,'ub.business.admin') or GetPlayerPed(src)~=ped or not ctx.onFoot(src) or #(GetEntityCoords(ped)-p)>2 then return end
  local id=MySQL.insert.await('INSERT INTO ub_wholesale_depots(label,x,y,z) VALUES (?,?,?,?)',{label,p.x,p.y,p.z})
  if id then ctx.notify(src,'Veleprodaja #'..id..' je kreirana.','success') end
 end
 AddEventHandler('playerDropped',function() quotes[source]=nil;work[source]=nil end)
 -- The timer is monitored server-side; leaving the radius, dying or changing character cancels work.
 CreateThread(function()
  while true do
   Wait(500)
   local now=GetGameTimer()
   for src,w in pairs(work) do if now>w.expires or not atWork(src,w) then work[src]=nil end end
  end
 end)
end
