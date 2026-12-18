function GetConvarInt(_,default) return default end
-- Real F3 commerce callbacks with mock database procedures and server clock.
-- SQL logic is modeled in this harness, not executed by MariaDB.
local V={};V.__index=V
function vector3(x,y,z)return setmetatable({x=x,y=y,z=z},V)end
function V.__sub(a,b)return vector3(a.x-b.x,a.y-b.y,a.z-b.z)end
function V.__len(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
dofile('shared_fuel.lua');dofile('shared_maintenance.lua');dofile('shared_garages.lua');dofile('shared_tuning.lua');dofile('../ub_core/shared/business.lua');dofile('../ub_core/shared/job_companies.lua');dofile('../ub_core/shared/business_catalog.lua')
local cb,ex,orders,fin,stock,commands,threads,events,moves={}, {}, {}, {}, {}, {}, {}, {}, {}
local p={id=1,label='Market',slot_cmd='bizz',sub_type='market',owner='alice',ub_business_slot=1,ub_business_revision=4,ub_business_balance=10000,ub_business_open=0,price=10000,min_level=8,locked=1,rent_price=0,enter_x=0,enter_y=0,enter_z=0,safe_cash=0}
local players={[7]={PlayerData={citizenid='alice',money={bank=100000,cash=100}}},[8]={PlayerData={citizenid='bob',money={bank=100000,cash=100}}}}
local pos={[7]=vector3(0,0,0),[8]=vector3(0,0,0)}
local depots={[1]={id=1,label='Veleprodaja LS',x=500,y=0,z=0,enabled=1},[2]={id=2,label='Preblizu',x=20,y=0,z=0,enabled=1}}
local tick=10000;local seq=0;local unavailable=false
local raw,held=6,0
local function no()end
function GetGameTimer()return tick end
function GetPlayerPed(src)return src end
function GetPlayerRoutingBucket()return 0 end
function GetEntityCoords(ped)return pos[ped] end
function GetEntityHealth()return 100 end
function GetVehiclePedIsIn()return 0 end
function GetInvokingResource()return 'ub_core'end
function GetResourceState()return 'missing'end
function IsPlayerAceAllowed(src,ace)return src==7 and ace=='ub.business.admin'end
RegisterNetEvent=no;TriggerClientEvent=no
function RegisterCommand(n,f)commands[n]=f end
function AddEventHandler(n,f)events[n]=events[n] or {};events[n][#events[n]+1]=f end
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()coroutine.yield()end
lib={callback={register=function(n,f)cb[n]=f end}}
exports=setmetatable({qbx_core={GetPlayer=function(_,src)return players[src]end},ub_core={
 GetPlayerLevelByCid=function()return 20 end,CalculateTax=function(_,_,n)return math.floor(n*.05+.5)end,
 GetEconomyPolicy=function()return {business={maxOwned=3,stateBuyback=.6,tax=.05,priceVariation=.2}}end,
 ChangeMoney=function()error('F3 company procurement must not touch player bank')end,
 GetStateBudget=function()return {balance=500000}end
}},{__call=function(_,n,f)ex[n]=f end})
local function has(s,t)return s:find(t,1,true)~=nil end
local function copy(r)local o={};for k,v in pairs(r)do o[k]=v end;return o end
local function key(rev,sku)return rev..':'..sku end
local function active(rev)for _,o in ipairs(orders)do if o.active_slot==1 and (not rev or o.ownership_revision==rev) then return o end end end
local function balanceEntry(kind,amt,new)
 local id=#fin+1;fin[id]={id=id,property_id=1,citizenid=p.owner,ownership_revision=p.ub_business_revision,kind=kind,amount=amt,balance_before=p.ub_business_balance,balance_after=new,status='complete'}
 p.ub_business_balance=new;return id
end
local function verifyOwner(cid,rev)assert(cid==p.owner and rev==p.ub_business_revision,'owner revision');if unavailable then error('simulated SQL failure before commit') end end
MySQL={
 scalar={await=function(s,a)
  if s=='SELECT UUID()' then seq=seq+1;return ('00000000-0000-4000-8000-%012d'):format(seq) end
  if has(s,'SELECT quantity FROM ub_business_stock')then return stock[key(a[2],a[3])] end
  if has(s,'SELECT property_id FROM ub_business_stock')then for _,n in pairs(stock)do if n>0 then return 1 end end end
  if has(s,'SELECT id FROM ub_business_orders WHERE property_id')then local o=active();return o and o.id end
  if has(s,'SELECT status FROM ub_business_orders')then return orders[a[1]] and orders[a[1]].status end
  if s=='SELECT balance FROM ub_asset_rent_credits WHERE citizenid=?' then return 0 end
 end},
 single={await=function(s,a)
  if has(s,'SELECT * FROM ub_properties WHERE id=')then return a[1]==p.id and copy(p) or nil end
  if has(s,'SELECT * FROM ub_business_orders')then local o=active(a[2]);return o and copy(o) end
  if has(s,'SELECT id,status FROM ub_business_orders WHERE request_key=')then for _,o in ipairs(orders)do if o.request_key==a[1] and o.ownership_revision==a[3] then return copy(o) end end end
  if has(s,'SELECT id,label,x,y,z FROM ub_wholesale_depots WHERE id=')then local d=depots[a[1]];return d and d.enabled==1 and copy(d) or nil end
  if has(s,'AS capitalIn')then
   local t={capitalIn=0,capitalOut=0,revenue=0,expenses=0}
   for _,r in ipairs(fin)do if r.ownership_revision==a[2]and r.citizenid==a[3]then
    if r.kind=='expense'then t.expenses=t.expenses+r.amount elseif r.kind=='expense_refund'then t.expenses=t.expenses-r.amount end
   end end;return t
  end
 end},
 query={await=function(s,a)
  if has(s,'FROM ub_domestic_recipes')then return {{sku='water',units_per_raw=10,discount_percent=10,stock=raw}} end
  if has(s,'CALL ub_supply_create')then
   local req,id,cid,rev,sku,label,n,unit,cap,d=table.unpack(a);verifyOwner(cid,rev);assert(id==1 and not active());local cost=math.ceil(n*unit/100);local before=stock[key(rev,sku)] or 0
   assert(n>0 and before+n<=cap and p.ub_business_balance>=cost)
   local domestic=has(s,'ub_supply_create_local')
   local need=domestic and math.ceil(n/10) or 0
   if domestic then assert(raw>=need);raw=raw-need;held=held+need end
   local fd=balanceEntry('expense',cost,p.ub_business_balance-cost)
   orders[#orders+1]={id=#orders+1,request_key=req,property_id=id,citizenid=cid,ownership_revision=rev,sku=sku,item_label=label,quantity=n,cost=cost,unit_cents=unit,capacity=cap,status='ordered',active_slot=1,depot_label=depots[d].label,pickup_x=depots[d].x,pickup_y=depots[d].y,pickup_z=depots[d].z,finance_id=fd,supply_source=domestic and 'domestic' or 'import',raw_qty=need};return {}
  elseif has(s,'CALL ub_supply_transition')then
   local id,prop,cid,rev,action,cap=table.unpack(a);verifyOwner(cid,rev);local o=orders[id];assert(o and o.active_slot==1 and o.property_id==prop)
   if action=='pickup' then assert(o.status=='ordered');held=held-o.raw_qty;o.status='in_transit'
   elseif action=='cancel' then assert(o.status=='ordered');held=held-o.raw_qty;raw=raw+o.raw_qty;assert(p.ub_business_balance+o.cost<=1000000);o.refund_finance_id=balanceEntry('expense_refund',o.cost,p.ub_business_balance+o.cost);o.status='cancelled';o.active_slot=nil
   elseif action=='deliver'then assert(o.status=='in_transit');local k=key(rev,o.sku);local n=stock[k] or 0;assert(n+o.quantity<=cap);stock[k]=n+o.quantity;moves[#moves+1]={sku=o.sku,delta=o.quantity,order_id=id};o.status='delivered';o.active_slot=nil
   else error('unexpected transition') end;return {}
  elseif has(s,'CALL ub_supply_writeoff')then
   local _,cid,rev,sku,n,b=table.unpack(a);verifyOwner(cid,rev);local k=key(rev,sku);assert(stock[k]==b and n<=b);stock[k]=b-n;moves[#moves+1]={sku=sku,delta=-n};return {}
  end
  local out={}
  if has(s,'FROM ub_wholesale_depots')then for _,d in ipairs(depots)do out[#out+1]=copy(d)end
  elseif has(s,'SELECT sku,quantity FROM ub_business_stock')then local pre=a[2]..':';for k,n in pairs(stock)do if k:sub(1,#pre)==pre then out[#out+1]={sku=k:sub(#pre+1),quantity=n} end end
  elseif has(s,'FROM ub_business_finance')then for _,r in ipairs(fin)do if r.ownership_revision==a[2] and r.citizenid==a[3] then out[#out+1]=copy(r) end end
  elseif has(s,'FROM ub_business_orders')then for _,r in ipairs(orders)do if r.ownership_revision==a[2] and r.citizenid==a[3] then out[#out+1]=copy(r) end end
  elseif has(s,'SELECT id,ub_business_slot FROM ub_properties')and p.owner==a[1]then out[1]=copy(p)
  end;return out
 end},
 insert={await=function(s,a)if has(s,'INSERT INTO ub_wholesale_depots')then local id=#depots+1;depots[id]={id=id,label=a[1],x=a[2],y=a[3],z=a[4],enabled=1};return id end;error(s)end},
 update={await=function()error('unexpected direct update')end}
}
dofile('server/business_supply.lua');dofile('server/business_retail.lua');dofile('server/business_npc.lua');dofile('server/job_companies.lua');dofile('server/commerce.lua')
local function act(action,data,src)
 tick=tick+600;data=data or {};data.revision=data.revision or p.ub_business_revision
 return cb['ub_vehicles:server:businessAction'](src or 7,1,action,data)
end
local function view(src)return cb['ub_vehicles:server:businessView'](src or 7,1)end
local function order(sku,n,depotId,src)return act('supplyOrder',{sku=sku,quantity=n,depot=depotId or 1},src)end
local function confirm(q,extra,src)local d=extra or {};d.token=q.token;return act('supplyConfirm',d,src)end
local function start(phase,id)return act('supplyStart',{phase=phase,order=id})end
local function finish(w,ms)tick=tick+ms;return act('supplyFinish',{token=w.token})end
local function monitor()local ok,err=coroutine.resume(threads[1]);assert(ok,err)end
monitor()
assert(not view(8).ok)
local s=view().snapshot;assert(#s.supply.depots==1 and s.supply.stock[1].wholesaleCents==180 and s.supply.stock[1].quantity==0)
assert(not order('water',10,1,8).ok and not order('turbo',1).ok and not order('water',101).ok and not order('water',1.5).ok and not order('water',10,2).ok)
pos[7]=vector3(50,0,0);assert(not order('water',10).ok);pos[7]=vector3(0,0,0)
local q=assert(order('water',50).quote);assert(q.amount==90 and q.before==10000 and q.after==9910)
assert(not confirm(q,{revision=3}).ok and not confirm(q,{},8).ok)
local r=confirm(q,{quantity=1,cost=0,sku='turbo'});assert(r.ok and r.snapshot.expenses==90 and r.snapshot.profit==-90 and r.snapshot.supply.active.quantity==50)
assert(p.ub_business_balance==9910 and players[7].PlayerData.money.bank==100000 and not stock['4:water'] and #orders==1)
assert(not confirm(q).ok and not order('water',1).ok and #orders==1)
local id=orders[1].id;assert(not start('pickup',id).ok)
pos[7]=vector3(500,0,0);local w=assert(start('pickup',id).work)
assert(not finish(w,200).ok and orders[1].status=='ordered')
pos[7]=vector3(510,0,0);monitor();pos[7]=vector3(500,0,0);assert(not finish(w,12000).ok)
w=assert(start('pickup',id).work);assert(act('supplyAbort',{token=w.token}).ok and not finish(w,12000).ok)
w=assert(start('pickup',id).work);assert(finish(w,12000).ok and orders[1].status=='in_transit')
assert(not finish(w,12000).ok and not stock['4:water'])
pos[7]=vector3(0,0,0);assert(not act('supplyCancel',{order=id}).ok)
w=assert(start('deliver',id).work)
assert(not finish(w,100).ok)
-- Simulate disconnect on the delivery step: active SQL order persists and work is reset.
source=7;for _,fn in ipairs(events.playerDropped or {})do fn()end
assert(not finish(w,10000).ok and orders[1].status=='in_transit')
w=assert(start('deliver',id).work);assert(finish(w,10000).ok)
assert(stock['4:water']==50 and orders[1].status=='delivered' and #moves==1 and not finish(w,10000).ok)
assert(view().snapshot.supply.blocked and ex.GetBusinessRecord(1).balance==9910)
local keep=p.ub_business_balance;p.ub_business_balance=0
tick=tick+1000;assert(not cb['ub_vehicles:server:estateAction'](7,'state','property',1,{}).ok)
p.ub_business_balance=keep
-- Cancel before pickup is a full refund, leaves no additional net expense.
q=assert(order('water',10).quote);assert(confirm(q).ok and p.ub_business_balance==9892)
q=assert(act('supplyCancel',{order=2}).quote);assert(confirm(q).ok and p.ub_business_balance==9910 and orders[2].status=='cancelled')
assert(view().snapshot.expenses==90 and not confirm(q).ok)
-- Write-off confirmation is one use and never grants money.
q=assert(act('supplyWriteoff',{sku='water',quantity=50}).quote);assert(confirm(q).ok and stock['4:water']==0 and p.ub_business_balance==9910)
assert(not confirm(q).ok and not view().snapshot.supply.blocked)
-- Failed order procedure must leave no charge. Stock capacity is checked before quoting.
stock['4:water']=299;assert(not order('water',2).ok);stock['4:water']=0
q=assert(order('water',10).quote);unavailable=true;assert(not confirm(q).ok and p.ub_business_balance==9910 and #orders==2);unavailable=false
q=assert(order('water',10).quote);p.owner='bob';p.ub_business_revision=5
assert(not confirm(q).ok and view(8).snapshot.supply.stock[1].quantity==0 and #view(8).snapshot.supply.orders==0)
-- Admin only; no duplicate nearby.
commands.kreirajveleprodaju(8,{'Neovlašteno'});assert(#depots==2)
pos[7]=vector3(500,0,0);commands.kreirajveleprodaju(7,{'Duplikat'});assert(#depots==2)
pos[7]=vector3(800,0,0);commands.kreirajveleprodaju(7,{'Veleprodaja','Sandy'});assert(#depots==3)
print('F3 mock: owner and quote validation, stock/cash limits, pickup timer, movement and abort, reconnect, delivery once, cancellation refund, write-off, SQL failure, revision isolation and depot permissions passed')
p.owner='alice';p.ub_business_revision=6;p.ub_business_balance=10000;pos[7]=vector3(0,0,0)
local function localOrder(n) return act('supplyOrder',{sku='water',quantity=n,depot=1,source='domestic'}) end
local v=view().snapshot.supply.stock[1];assert(v.domestic.available==60 and v.domestic.wholesaleCents==162)
assert(not localOrder(61).ok)
q=assert(localOrder(20).quote);assert(q.amount==33)
raw=1;assert(not confirm(q).ok and held==0);raw=6
q=assert(localOrder(20).quote);assert(confirm(q,{source='import'}).ok);assert(raw==4 and held==2 and p.ub_business_balance==9967)
local id3=orders[#orders].id;assert(orders[id3].supply_source=='domestic')
q=assert(act('supplyCancel',{order=id3}).quote);assert(confirm(q).ok and raw==6 and held==0 and p.ub_business_balance==10000)
assert(not confirm(q).ok)
q=assert(localOrder(30).quote);assert(confirm(q).ok and raw==3 and held==3)
local id4=orders[#orders].id;pos[7]=vector3(500,0,0);w=assert(start('pickup',id4).work);assert(finish(w,12000).ok and held==0 and raw==3)
pos[7]=vector3(0,0,0);w=assert(start('deliver',id4).work);assert(finish(w,10000).ok and stock['6:water']==30)
assert(not finish(w,10000).ok and raw==3)
print('F8 domestic supply mock: quote discount, shortage, immutable source, atomic reservation, cancellation return, pickup consumption, delivery once')
