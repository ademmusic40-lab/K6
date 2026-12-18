-- F5 mocked server logic. SQL procedure itself is exercised separately on a disposable MariaDB.
dofile('../ub_core/shared/business.lua')
dofile('../ub_core/shared/business_catalog.lua')
local cfg=UBBusinessCatalog.npc
local enabled=true
function GetConvarInt(k,d)assert(k=='ub_business_npc_enabled');return enabled and 1 or 0 end
local currentSlot=501
local stock=100;local override=nil;local taxTotal=0;local income=0;local movements=0;local calls=0
local ownerOnline=true;local pending=false;local abort=false;local disconnectDuringQuery=false
local property={id=1,kind='property',slot_cmd='bizz',sub_type='market',owner='owner',ub_business_revision=4,ub_business_open=1,locked=false,ub_business_balance=0}
local policy={offlineNpcMultiplier=.2,priceVariation=.2,tax=.05}
local history={}
local products=nil
local function context()
 return {player=function(id)if id==7 and ownerOnline then return {PlayerData={citizenid=property.owner}} end end,
  policy=function()return policy end,pending=function()return pending end}
end
function GetPlayers()return ownerOnline and {'7'} or {} end
exports={ub_core={CalculateTax=function(_,kind,n)assert(kind=='business');return math.floor(n*.05+.5)end}}
local function has(q,s)return q:find(s,1,true)~=nil end
local function key(id,slot)return id..':'..slot end
MySQL={
 scalar={await=function(q,a)
  if q=='SELECT FLOOR(UNIX_TIMESTAMP()/720)' then return currentSlot end
  if has(q,'SELECT id FROM ub_business_npc_sales')then return history[key(a[1],a[2])] and 1 or nil end
  error(q)
 end},
 query={await=function(q,a)
  if has(q,'LEFT JOIN ub_business_prices')then
   if disconnectDuringQuery then ownerOnline=false end
   return products or {{sku='water',quantity=stock,price_cents=override}}
  elseif has(q,'SELECT p.id FROM ub_properties')then
   assert(a[2]==currentSlot);return a[1]<property.id and {{id=property.id}} or {}
  elseif q=='CALL ub_npc_sale(?,?,?,?,?,?,?,?,?,?)' then
   calls=calls+1
   local id,cid,rev,slot,online,sku,label,qty,cents,tax=table.unpack(a)
   assert(id==property.id and cid==property.owner and rev==property.ub_business_revision)
   assert(online==(ownerOnline and 1 or 0))
   assert(UBNpc.eligibleSlot(id,slot,online==1))
   assert(type(label)=='string' and qty>=1 and qty<=3 and qty<=stock)
   assert(UBBusinessCatalog.retailItem(property.sub_type,sku))
   local subtotal=math.ceil(cents*qty/100)
   assert(subtotal<=cfg.limits[property.sub_type] and tax==math.floor(subtotal*.05+.5))
   if abort or slot~=currentSlot or pending or property.locked or property.ub_business_open~=1 or history[key(id,slot)] then return {} end
   -- Mock the atomic SQL commit: no external player cash or inventory operations.
   stock=stock-qty;income=income+subtotal;taxTotal=taxTotal+tax;movements=movements+1
   property.ub_business_balance=property.ub_business_balance+subtotal
   history[key(id,slot)]={id=movements,item_label=label,quantity=qty,subtotal=subtotal,tax=tax,owner_online=online,slot_id=slot,cid=cid,rev=rev}
   return {}
  elseif has(q,'FROM ub_business_npc_sales WHERE property_id=')then
   local rows={};for _,h in pairs(history) do if h.rev==a[2] and h.cid==a[3]then rows[#rows+1]=h end end;return rows
  end
  error(q)
 end},
 single={await=function(q,a)
  assert(has(q,'AS offlineRevenue'));local t={sales=0,units=0,revenue=0,taxes=0,offlineRevenue=0}
  for _,h in pairs(history) do if h.rev==a[2] and h.cid==a[3]then t.sales=t.sales+1;t.units=t.units+h.quantity;t.revenue=t.revenue+h.subtotal;t.taxes=t.taxes+h.tax;if h.owner_online==0 then t.offlineRevenue=t.offlineRevenue+h.subtotal end end end
  return t
 end}
}
dofile('server/business_npc.lua')
math.randomseed(50)
local function run(slot)return UBNpc.runSale(property,slot or currentSlot,context()) end
-- All properties receive exactly 1/5 opportunities offline, independent of SKU price.
for id=1,40 do
 local count=0
 for slot=500,504 do assert(UBNpc.eligibleSlot(id,slot,true));if UBNpc.eligibleSlot(id,slot,false)then count=count+1 end end
 assert(count==1)
end
assert(not UBNpc.eligibleSlot(0,501,true) and not UBNpc.eligibleSlot(1,-1,true))
local list,slot=UBNpc.candidates(0);assert(#list==1 and slot==501)
assert(#UBNpc.candidates(1)==0)
assert(run());assert(movements==1 and stock<100 and income==property.ub_business_balance)
assert(not run() and movements==1)
-- Reset Lua module (resource restart) while persisted receipts remain.
dofile('server/business_npc.lua');assert(not run() and movements==1)
-- Same slot cannot be reused by a new owner/revision.
property.owner='other';property.ub_business_revision=5;assert(not run());property.owner='owner';property.ub_business_revision=4
currentSlot=502;ownerOnline=false;assert(not run())
currentSlot=506;assert(run() and movements==2)
local snap=UBNpc.ownerSnapshot(property,'owner');assert(snap.sales==2 and snap.onlineCap==375 and snap.offlineCap==75 and snap.offlineRevenue>0 and snap.taxes==taxTotal)
assert(UBNpc.ownerSnapshot(property,'other').sales==0)
-- Guards and stale quote paths, without sale or external grant.
currentSlot=507;ownerOnline=true
property.locked=true;assert(not run());property.locked=false
property.ub_business_open=0;assert(not run());property.ub_business_open=1
pending=true;assert(not run());pending=false
enabled=false;assert(not run() and #UBNpc.candidates(0)==0);enabled=true
policy.offlineNpcMultiplier=.3;assert(not run());policy.offlineNpcMultiplier=.2
local old=stock;stock=0;assert(not run());stock=old
override=361;assert(not run());override=239;assert(not run());override=360
products={{sku='phone',quantity=50,price_cents=25000}};assert(not run());products=nil
local before=property.ub_business_balance;property.ub_business_balance=1000000;assert(not run());property.ub_business_balance=before
disconnectDuringQuery=true;assert(not run());disconnectDuringQuery=false;ownerOnline=true
assert(not run(currentSlot-2)) -- stale slot rejected by SQL even if no sale yet
abort=true;assert(not run() and movements==2);abort=false;assert(run() and movements==3)
-- Five online slots (not five transactions in one slot).
for n=508,512 do currentSlot=n;assert(run());assert(not run()) end
assert(movements==8)
-- Expensive single-item goods and maximum-price market first aid are allowed.
property.sub_type='juvelirnica';currentSlot=513;products={{sku='necklace',quantity=2,price_cents=30000}};assert(run())
local h=history[key(1,513)];assert(h.quantity==1 and h.subtotal==300)
property.sub_type='market';currentSlot=514;products={{sku='firstaid',quantity=2,price_cents=7200}};assert(run());assert(history[key(1,514)].subtotal==72)
property.sub_type='pump';currentSlot=515;assert(not run());assert(not UBNpc.ownerSnapshot(property,'owner').supported)
assert(calls>movements)
print('F5 NPC mock: 5:1 windows, persistent slot replay, owner revision, stock/price/cap, offline owner, policy/closed/pending guards, stale slot/rollback, revenue and tax passed')
