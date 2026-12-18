function GetConvarInt(_,default) return default end
-- F4 real Lua callbacks; SQL procedure semantics, Qbox and ox_inventory are modeled.
local V={};V.__index=V
function vector3(x,y,z)return setmetatable({x=x,y=y,z=z},V)end
function V.__sub(a,b)return vector3(a.x-b.x,a.y-b.y,a.z-b.z)end
function V.__len(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
dofile('shared_fuel.lua');dofile('shared_maintenance.lua');dofile('shared_garages.lua');dofile('shared_tuning.lua');dofile('../ub_core/shared/business.lua');dofile('../ub_core/shared/job_companies.lua');dofile('../ub_core/shared/business_catalog.lua')
local cb,ex={},{}
local p={id=1,label='Market',slot_cmd='bizz',sub_type='market',owner='alice',ub_business_slot=1,ub_business_revision=4,ub_business_balance=1000,ub_business_open=1,price=10000,min_level=8,locked=0,rent_price=0,enter_x=0,enter_y=0,enter_z=0,safe_cash=0}
local players={[7]={PlayerData={citizenid='alice',money={bank=5000,cash=100}}},[8]={PlayerData={citizenid='bob',money={bank=1000,cash=100}}},[9]={PlayerData={citizenid='charlie',money={bank=1000,cash=100}}}}
local pos={[7]=vector3(0,0,0),[8]=vector3(0,0,0),[9]=vector3(0,0,0)}
local tick=10000;local seq=0;local budget,rows,stock,moves,fin,grants,priceOverride
local failDebit,failSave,failGrant,failFinal,carryFailAt,carryCalls,failReserve
local function reset()
 budget=500000;rows={};moves={};fin={};grants={};stock=100;priceOverride=nil
 p.owner='alice';p.ub_business_revision=4;p.ub_business_balance=1000;p.ub_business_open=1;p.locked=0
 for _,src in ipairs({7,8,9})do pos[src]=vector3(0,0,0) end
 players[8].PlayerData.citizenid='bob';players[8].PlayerData.money.bank=1000
 failDebit=false;failSave=false;failGrant=false;failFinal=false;failReserve=false;carryFailAt=nil;carryCalls=0
end
reset()
local function no()end
function GetGameTimer()return tick end
function GetPlayerPed(src)return src end
function GetPlayerRoutingBucket()return 0 end
function GetEntityCoords(ped)return pos[ped] end
function GetEntityHealth()return 150 end
function GetVehiclePedIsIn()return 0 end
function GetInvokingResource()return 'ub_core'end
function GetResourceState()return 'missing'end
RegisterNetEvent=no;TriggerClientEvent=no;RegisterCommand=no;CreateThread=no;AddEventHandler=no
lib={callback={register=function(n,f)cb[n]=f end}}
exports=setmetatable({
 qbx_core={GetPlayer=function(_,src)return players[src]end,Save=function()return not failSave end},
 ox_inventory={GetInventory=function(_,src)return {type='player',owner=players[src].PlayerData.citizenid}end,Items=function(_,name)return name=='ub_shop_water' and {label='Voda'} or nil end,
  CanCarryItem=function(_,src,name,n,m)assert(src==8 or src==9);assert(name=='ub_shop_water' and n>0 and type(m.ubRetailReceipt)=='string' and #m.ubRetailReceipt==36);carryCalls=carryCalls+1;return carryCalls~=carryFailAt end,
  AddItem=function(_,src,name,n,m)assert(name=='ub_shop_water');grants[#grants+1]={src=src,n=n,key=m.ubRetailReceipt};return not failGrant end},
 ub_core={GetPlayerLevelByCid=function()return 20 end,CalculateTax=function(_,kind,n)assert(kind=='business');return math.floor(n*.05+.5)end,
  GetEconomyPolicy=function()return {business={maxOwned=3,stateBuyback=.6,tax=.05,priceVariation=.2}}end,
  ChangeMoney=function(_,src,acc,n,reason)assert(acc=='bank' and n<0 and reason:find('Retail F4 #',1,true));local m=players[src].PlayerData.money;m.bank=m.bank+n;return not failDebit end,
  GetStateBudget=function()return {balance=budget}end}
},{__call=function(_,n,f)ex[n]=f end})
exports.ub_inventory_limits={CanAdd=function()return true end,AddItem=function(_,...)return exports.ox_inventory:AddItem(...)end}
local function has(s,t)return s:find(t,1,true)~=nil end
local function copy(r)local o={};for k,v in pairs(r)do o[k]=v end;return o end
local function active(key,value)for _,r in ipairs(rows)do if r.active_slot==1 and r[key]==value then return r end end end
local function receipt(r)return {id=r.id,item_label=r.item_label,quantity=r.quantity,subtotal=r.subtotal,tax=r.tax,total=r.total,status=r.status}end
MySQL={
 scalar={await=function(s,a)
  if s=='SELECT UUID()'then seq=seq+1;return ('00000000-0000-4000-8000-%012d'):format(seq)end
  if has(s,'SELECT id FROM ub_business_retail WHERE property_id=')then local r=active('property_id',a[1]);return r and r.id end
  if has(s,'SELECT id FROM ub_business_retail WHERE buyer=')then local r=active('buyer',a[1]);return r and r.id end
  if has(s,'SELECT status FROM ub_business_retail')then return rows[a[1]] and rows[a[1]].status end
  if has(s,'SELECT price_cents FROM ub_business_prices')then return priceOverride end
  if has(s,'SELECT quantity FROM ub_business_stock')then return a[3]=='water' and stock or nil end
  if has(s,'SELECT property_id FROM ub_business_stock')then return stock>0 and p.id or nil end
  if has(s,'SELECT balance FROM ub_asset_rent_credits')then return 0 end
 end},
 single={await=function(s,a)
  if has(s,'SELECT * FROM ub_properties WHERE id=')then return a[1]==1 and copy(p) or nil end
  if has(s,'SELECT id,status FROM ub_business_retail WHERE request_key=')then
   for _,r in ipairs(rows)do if r.request_key==a[1] and r.buyer==a[2] and r.property_id==a[3] then return receipt(r) end end
  end
  if has(s,'AS turnover')then
   local t={receipts=0,units=0,turnover=0,taxes=0}
   for _,r in ipairs(rows)do if r.ownership_revision==a[2] and r.seller==a[3] and r.status=='complete'then t.receipts=t.receipts+1;t.units=t.units+r.quantity;t.turnover=t.turnover+r.subtotal;t.taxes=t.taxes+r.tax end end
   return t
  end
  if has(s,'AS capitalIn')then local rev=0;for _,f in ipairs(fin)do rev=rev+f.amount end;return {capitalIn=0,capitalOut=0,revenue=rev,expenses=0}end
 end},
 query={await=function(s,a)
  if has(s,'CALL ub_retail_reserve')then
   if failReserve then error('reserve rollback')end
   local key,id,seller,rev,buyer,sku,item,label,n,unit,sub,tax=table.unpack(a)
   assert(id==1 and p.owner==seller and buyer~=seller and rev==p.ub_business_revision and p.ub_business_open==1 and p.locked==0 and not active('property_id',1) and not active('buyer',buyer))
   assert(n<=stock and sku=='water' and item=='ub_shop_water' and sub==math.ceil(unit*n/100) and p.ub_business_balance+sub<=1000000)
   if priceOverride then assert(unit==priceOverride)end
   local r={id=#rows+1,request_key=key,property_id=id,seller=seller,buyer=buyer,ownership_revision=rev,sku=sku,item_name=item,item_label=label,quantity=n,unit_cents=unit,subtotal=sub,tax=tax,total=sub+tax,status='reserved',active_slot=1,stock_before=stock,stock_after=stock-n}
   rows[#rows+1]=r;stock=stock-n;moves[#moves+1]={retail_id=r.id,kind='retail_reserve',delta=-n};return {}
  elseif has(s,'CALL ub_retail_cancel')then
   local id,prop,buyer=table.unpack(a);local r=rows[id];assert(prop==1 and r.buyer==buyer and r.status=='reserved' and stock==r.stock_after)
   stock=stock+r.quantity;moves[#moves+1]={retail_id=id,kind='retail_release',delta=r.quantity};r.status='cancelled';r.active_slot=nil;return {}
  elseif has(s,'CALL ub_retail_finalize')then
   if failFinal then error('finalize rollback')end
   local id,prop,buyer=table.unpack(a);local r=rows[id];assert(prop==1 and r.buyer==buyer and r.status=='granted' and r.active_slot==1)
   budget=budget+r.tax;fin[#fin+1]={id=#fin+1,kind='revenue',amount=r.subtotal,status='complete'}
   p.ub_business_balance=p.ub_business_balance+r.subtotal;r.finance_id=#fin;r.status='complete';r.active_slot=nil;return {}
  end
  local out={}
  if has(s,'SELECT sku,quantity FROM ub_business_stock')then out[1]={sku='water',quantity=stock}
  elseif has(s,'SELECT sku,price_cents')and priceOverride then out[1]={sku='water',price_cents=priceOverride}
  elseif has(s,'FROM ub_business_retail') and has(s,'WHERE buyer=')then for _,r in ipairs(rows)do if r.buyer==a[1]and r.property_id==a[2]then out[#out+1]=receipt(r)end end
  elseif has(s,'FROM ub_business_retail')then for _,r in ipairs(rows)do if r.ownership_revision==a[2]and r.seller==a[3]then out[#out+1]=receipt(r)end end
  elseif has(s,'FROM ub_business_finance')then for _,r in ipairs(fin)do out[#out+1]=copy(r)end
  elseif has(s,'SELECT id,ub_business_slot FROM ub_properties')and p.owner==a[1]then out[1]=copy(p)
  end
  return out
 end},
 insert={await=function()error('unexpected standalone journal insert')end},
 update={await=function(s,a)
  if has(s,'UPDATE ub_business_retail SET status=')then local r=rows[a[2]];if r.status==a[3]and r.active_slot==1 then r.status=a[1];return 1 end;return 0 end
  error('unexpected update '..s)
 end}
}
dofile('server/business_supply.lua');dofile('server/business_retail.lua');dofile('server/business_npc.lua');dofile('server/job_companies.lua');dofile('server/commerce.lua')
local function action(src,name,data,id)
 tick=tick+600;data=data or {};data.revision=data.revision or p.ub_business_revision
 return cb['ub_vehicles:server:retailAction'](src,id or 1,name,data)
end
local function view(src)return cb['ub_vehicles:server:retailView'](src,1)end
local function prep(n,price,src,sku)return action(src or 8,'prepare',{sku=sku or 'water',quantity=n,priceCents=price or 300})end
local function confirm(q,extra,src)local d=extra or {};d.token=q.token;return action(src or 8,'confirm',d)end
local function ownerView()return cb['ub_vehicles:server:businessView'](7,1).snapshot end
-- Only a visitor at the correct open shop may buy; SKU/type and limits are canonical.
assert(not view(7).ok and view(8).ok)
local v=view(8).snapshot;assert(v.bank==1000 and v.balance==nil and v.products[1].sku=='water' and v.products[1].stock==100 and v.products[1].available)
assert(not prep(1,300,7).ok and not prep(1,300,8,'engine1').ok and not prep(1,500,8,'juice').ok)
assert(not prep(-1).ok and not prep(11).ok and not prep(1.5).ok and not prep(1,1).ok)
pos[8]=vector3(100,0,0);assert(not view(8).ok and not prep(1).ok);pos[8]=vector3(0,0,0)
p.ub_business_open=0;p.locked=1;assert(not prep(1).ok);p.ub_business_open=1;p.locked=0
stock=0;assert(not prep(1).ok);stock=100
p.ub_business_balance=1000000;assert(not prep(1).ok);p.ub_business_balance=1000
players[8].PlayerData.money.bank=0;assert(not prep(1).ok);players[8].PlayerData.money.bank=1000
carryFailAt=1;carryCalls=0;assert(not prep(1).ok);carryFailAt=nil
-- Price changed between quote and confirmation: no financial or inventory effect.
local q=assert(prep(10).quote);priceOverride=360;assert(not confirm(q).ok and #rows==0);priceOverride=nil
q=assert(prep(10).quote);assert(q.subtotal==30 and q.tax==2 and q.total==32 and stock==100 and #rows==0)
assert(not confirm(q,{revision=3}).ok and not confirm(q,{},9).ok)
local r=confirm(q,{quantity=1,subtotal=1,tax=0,item='WEAPON_PISTOL'})
assert(r.ok and r.receipt.total==32 and stock==90 and players[8].PlayerData.money.bank==968 and p.ub_business_balance==1030 and budget==500002)
assert(#rows==1 and rows[1].status=='complete' and #grants==1 and grants[1].n==10 and grants[1].key==rows[1].request_key and #fin==1 and #moves==1)
assert(not confirm(q).ok and #grants==1 and stock==90)
assert(ownerView().retail.turnover==30 and ownerView().retail.taxes==2 and ownerView().revenue==30)
assert(#view(8).snapshot.receipts==1 and #view(9).snapshot.receipts==0)
q=assert(prep(2).quote);tick=tick+31000;assert(not confirm(q).ok)
q=assert(prep(2).quote);p.owner='charlie';p.ub_business_revision=5;assert(not confirm(q).ok);p.owner='alice';p.ub_business_revision=4
-- Real buyers pay normal retail even when the owner is disconnected.
reset();local savedOwner=players[7];players[7]=nil
q=assert(prep(10).quote);assert(confirm(q).ok and p.ub_business_balance==1030 and budget==500002)
players[7]=savedOwner
-- If capacity changes after reservation but before debiting, restore stock atomically.
reset();q=assert(prep(2).quote);carryFailAt=3;r=confirm(q)
assert(not r.ok and rows[1].status=='cancelled' and stock==100 and players[8].PlayerData.money.bank==1000 and #moves==2 and #grants==0)
-- SQL reservation error does not debit purchaser.
reset();q=assert(prep(2).quote);failReserve=true;assert(not confirm(q).ok and #rows==0 and players[8].PlayerData.money.bank==1000)
-- External debit may mutate the account and then report failure: freeze, no retry.
reset();q=assert(prep(10).quote);failDebit=true;r=confirm(q)
assert(not r.ok and r.review and rows[1].status=='debit_review' and stock==90 and players[8].PlayerData.money.bank==968 and #grants==0 and p.ub_business_balance==1000)
assert(not confirm(q).ok and not prep(1).ok and not prep(1,300,9).ok and view(8).snapshot.blocked and ownerView().pending)
tick=tick+1000;assert(not cb['ub_vehicles:server:businessAction'](7,1,'setOpen',{revision=4,open=false}).ok)
reset();q=assert(prep(10).quote);failSave=true;assert(confirm(q).review and rows[1].status=='debit_review' and #grants==0)
-- External inventory call can add an item and then fail: no regrant or revenue.
reset();q=assert(prep(10).quote);failGrant=true;r=confirm(q)
assert(r.review and rows[1].status=='grant_review' and #grants==1 and #fin==0 and budget==500000)
assert(not confirm(q).ok and #grants==1)
-- SQL failure after grant leaves the existing receipt 'granted', not an automatic duplicate.
reset();q=assert(prep(10).quote);failFinal=true;r=confirm(q)
assert(r.review and rows[1].status=='granted' and #grants==1 and #fin==0 and budget==500000 and p.ub_business_balance==1000)
assert(not confirm(q).ok and #grants==1)
print('F4 mock: customer location/ownership, item and capacity checks, server price/tax, replay/expiry, stock reservation rollback, bank/inventory/save ambiguity, owner revenue and tax once passed')
