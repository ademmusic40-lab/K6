function GetConvarInt(_,default) return default end
-- F2 callbacks execute the real Lua logic, with mocked Qbox/SQL and represented SQL constraints.
local V={};V.__index=V
function vector3(x,y,z)return setmetatable({x=x,y=y,z=z},V)end
function V.__sub(a,b)return vector3(a.x-b.x,a.y-b.y,a.z-b.z)end
function V.__len(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
dofile('shared_fuel.lua');dofile('shared_maintenance.lua');dofile('shared_garages.lua');dofile('shared_tuning.lua');dofile('../ub_core/shared/business.lua');dofile('../ub_core/shared/job_companies.lua');dofile('../ub_core/shared/business_catalog.lua')
local cb,ex,fin,prices={}, {}, {}, {}
local players={[7]={PlayerData={citizenid='alice',money={bank=100000,cash=100}}},[8]={PlayerData={citizenid='bob',money={bank=200000,cash=100}}}}
local p={id=1,label='Market',slot_cmd='bizz',sub_type='market',owner='alice',ub_business_slot=1,ub_business_revision=4,ub_business_balance=0,ub_business_open=0,price=10000,min_level=8,locked=1,rent_price=0,enter_x=0,enter_y=0,enter_z=0,safe_cash=0}
local pos={[7]=vector3(0,0,0),[8]=vector3(0,0,0)}
local tick=10000;local saves=0;local failBank=false;local failSave=false
local function no()end
function GetGameTimer()return tick end
function GetPlayerPed(src)return src end
function GetPlayerRoutingBucket()return 0 end
function GetEntityCoords(ped)return pos[ped] end
function GetEntityHealth()return 100 end
function GetVehiclePedIsIn()return 0 end
function GetInvokingResource()return 'ub_core'end
function GetResourceState()return 'missing'end
RegisterNetEvent=no;AddEventHandler=no;RegisterCommand=no;CreateThread=no;TriggerClientEvent=no
lib={callback={register=function(n,f)cb[n]=f end}}
exports=setmetatable({qbx_core={GetPlayer=function(_,src)return players[src]end,Save=function()saves=saves+1;if failSave then error('save failed') end end},ub_core={
 GetPlayerLevelByCid=function()return 20 end,CalculateTax=function(_,_,n)return math.floor(n*.05+.5)end,
 GetEconomyPolicy=function()return {business={maxOwned=3,stateBuyback=.6,tax=.05,priceVariation=.2}}end,
 ChangeMoney=function(_,src,account,n)if failBank then return false end;local m=players[src].PlayerData.money;if m[account]+n<0 then return false end;m[account]=m[account]+n;return true end,
 GetStateBudget=function()return {balance=500000}end
}},{__call=function(_,n,f)ex[n]=f end})
local function has(s,t)return s:find(t,1,true)~=nil end
local function copy(r)local o={};for k,v in pairs(r)do o[k]=v end;return o end
local function key(id,rev,sku)return id..':'..rev..':'..sku end
local function pending(r)return r.status~='complete' and r.status~='cancelled'end
MySQL={
 scalar={await=function(s,a)
  if has(s,'SELECT status FROM ub_business_finance')then return fin[a[1]] and fin[a[1]].status end
  if has(s,'SELECT id FROM ub_business_finance WHERE property_id=')then for i,r in ipairs(fin)do if r.property_id==a[1] and pending(r)then return i end end end
  if has(s,'SELECT price_cents FROM ub_business_prices')then return prices[key(a[1],a[2],a[3])] end
  if has(s,'SELECT balance FROM ub_asset_rent_credits')then return 0 end
 end},
 single={await=function(s,a)
  if has(s,'SELECT * FROM ub_properties WHERE id=')and a[1]==p.id then return copy(p)end
  if has(s,'AS capitalIn')then
   local t={capitalIn=0,capitalOut=0,revenue=0,expenses=0}
   for _,r in ipairs(fin)do if r.property_id==a[1]and r.ownership_revision==a[2]and r.citizenid==a[3]and r.status=='complete'then
    local name=({capital_in='capitalIn',capital_out='capitalOut',revenue='revenue',expense='expenses'})[r.kind];t[name]=t[name]+r.amount
   end end;return t
  end
 end},
 query={await=function(s,a)
  local out={}
  if has(s,'SELECT sku,price_cents')then for k,v in pairs(prices)do local prefix=a[1]..':'..a[2]..':';if k:sub(1,#prefix)==prefix then out[#out+1]={sku=k:sub(#prefix+1),price_cents=v}end end
  elseif has(s,'FROM ub_business_finance')then for i=#fin,1,-1 do local r=fin[i];if r.property_id==a[1]and r.ownership_revision==a[2]and r.citizenid==a[3]then out[#out+1]=copy(r)end end
  elseif has(s,'SELECT id,ub_business_slot FROM ub_properties')and p.owner==a[1]then out[1]=copy(p)
  end
  return out
 end},
 insert={await=function(s,a)
  if has(s,'INSERT INTO ub_business_finance')then local id=#fin+1;fin[id]={id=id,property_id=a[1],citizenid=a[2],ownership_revision=a[3],kind=a[4],amount=a[5],balance_before=a[6],balance_after=a[7],status='pending'};return id end
  error('Unexpected insert '..s)
 end},
 update={await=function(s,a)
  if has(s,'UPDATE ub_business_finance SET status=')then local r=fin[a[2]];if r.status==a[3]then r.status=a[1];return 1 end;return 0
  elseif has(s,'UPDATE ub_properties p JOIN ub_business_finance')then
   local r=fin[a[2]];if r.status==a[3]and p.id==r.property_id and p.owner==r.citizenid and p.ub_business_revision==r.ownership_revision and p.ub_business_balance==r.balance_before then
    p.ub_business_balance=r.balance_after;r.status=a[1];return 2
   end;return 0
  elseif has(s,'UPDATE ub_properties SET ub_business_open=')then
   if p.id==a[3]and p.owner==a[4]and p.ub_business_revision==a[5]then p.ub_business_open=a[1];p.locked=a[2];return 1 end;return 0
  elseif has(s,'UPDATE ub_properties SET locked=')then
   if p.id==a[3]and p.owner==a[4]and p.ub_business_revision==a[5]then p.locked=a[1];if a[2]==1 then p.ub_business_open=0 end;return 1 end;return 0
  elseif has(s,'INSERT INTO ub_business_prices')then
   if p.id==a[3]and p.owner==a[4]and p.ub_business_revision==a[5]then prices[key(a[3],a[5],a[1])]=a[2];return 1 end;return 0
  else error('Unexpected update '..s)end
 end}
}
dofile('server/business_supply.lua');dofile('server/business_retail.lua');dofile('server/business_npc.lua');dofile('server/job_companies.lua');dofile('server/commerce.lua')
local function act(src,action,data,id)tick=tick+1000;data=data or {};if data.revision==nil then data.revision=p.ub_business_revision end;return cb['ub_vehicles:server:businessAction'](src,id or 1,action,data)end
local function view(src)return cb['ub_vehicles:server:businessView'](src,1)end
local function estate(src,action,data)tick=tick+1000;return cb['ub_vehicles:server:estateAction'](src,action,'property',1,data or {})end
local function quote(src,kind,n)return act(src,'prepare',{kind=kind,amount=n}).quote end
local function confirm(src,q,extra)local d=extra or {};d.token=q.token;return act(src,'confirm',d)end
local function bank(src)return players[src].PlayerData.money.bank end
assert(view(7).ok and not view(8).ok)
assert(not act(8,'setOpen',{open=true}).ok)
pos[7]=vector3(50,0,0);assert(view(7).snapshot.near==false)
assert(not act(7,'setOpen',{open=true}).ok)
assert(not quote(7,'capital_in',500))
assert(act(7,'setPrice',{sku='water',priceCents=360}).ok)
assert(not act(7,'setPrice',{sku='water',priceCents=361}).ok)
assert(not act(7,'setPrice',{sku='water',priceCents=239}).ok)
assert(not act(7,'setPrice',{sku='turbo',priceCents=150000}).ok)
assert(not act(7,'setPrice',{sku='water',priceCents=350.5}).ok)
assert(view(7).snapshot.prices[1].priceCents==360)
assert(act(7,'setPrice',{sku='water',priceCents=300}).ok)
pos[7]=vector3(0,0,0);assert(act(7,'setOpen',{open=true}).ok and p.locked==0 and p.ub_business_open==1)
assert(not estate(7,'state').ok)
assert(estate(7,'lock').ok and p.locked==1 and p.ub_business_open==0)
assert(act(7,'setOpen',{open=true}).ok)
pos[7]=vector3(50,0,0);assert(act(7,'setOpen',{open=false}).ok and p.ub_business_open==0)
pos[7]=vector3(0,0,0)
assert(not quote(7,'capital_in',-1)and not quote(7,'capital_in',100001)and not quote(7,'capital_in',1.5)and not quote(7,'capital_out',1))
local q=quote(7,'capital_in',2000);assert(q.before==0 and q.after==2000 and bank(7)==100000)
assert(not confirm(8,q).ok);assert(not confirm(7,q,{revision=3}).ok)
local r=confirm(7,q,{amount=90000,kind='capital_out'});assert(r.ok and r.snapshot.balance==2000 and bank(7)==98000 and saves==1)
assert(not confirm(7,q).ok and bank(7)==98000 and #fin==1)
assert(r.snapshot.capitalIn==2000 and r.snapshot.profit==0 and #r.snapshot.history==1)
assert(not estate(7,'state').ok)
q=quote(7,'capital_out',500);assert(confirm(7,q).ok and p.ub_business_balance==1500 and bank(7)==98500)
q=quote(7,'capital_out',500);pos[7]=vector3(50,0,0);assert(not confirm(7,q).ok and p.ub_business_balance==1500)
pos[7]=vector3(0,0,0);q=quote(7,'capital_out',500);tick=tick+31000;assert(not confirm(7,q).ok)
q=quote(7,'capital_out',1500);assert(confirm(7,q).ok and p.ub_business_balance==0 and bank(7)==100000)
assert(estate(7,'state').quote) -- now closed and empty
assert(act(7,'setPrice',{sku='water',priceCents=360}).ok)
q=quote(7,'capital_in',500)
-- Simulated legitimate ownership change: old quotes, prices and book are revision-scoped.
p.owner='bob';p.ub_business_revision=5
assert(not view(7).ok and not confirm(7,q).ok)
local s=view(8).snapshot;assert(s.balance==0 and #s.history==0 and s.capitalIn==0 and s.prices[1].priceCents==300)
assert(not confirm(8,q).ok)
-- Failure on deposit leaves a review, blocks all other mutations and F1 sale.
q=quote(8,'capital_in',1000);failBank=true;r=confirm(8,q)
assert(not r.ok and r.snapshot.pending and fin[#fin].status=='debit_review' and bank(8)==200000 and p.ub_business_balance==0)
assert(not quote(8,'capital_in',1000) and not estate(8,'state').ok and not act(8,'setPrice',{sku='water',priceCents=360}).ok)
-- Simulate admin reconciliation only inside mock, then test credit failure.
fin[#fin].status='cancelled';failBank=false
q=quote(8,'capital_in',1000);assert(confirm(8,q).ok and p.ub_business_balance==1000)
q=quote(8,'capital_out',500);failBank=true;assert(not confirm(8,q).ok)
assert(fin[#fin].status=='credit_review' and p.ub_business_balance==500 and bank(8)==199000 and view(8).snapshot.pending)
assert(not confirm(8,q).ok)
-- Simulate reconciliation and a failure after bank mutation: pending survives, no automatic retry.
fin[#fin].status='complete';failBank=false;failSave=true
q=quote(8,'capital_in',300);assert(not confirm(8,q).ok and bank(8)==198700 and p.ub_business_balance==500)
assert(fin[#fin].status=='debit_review' and view(8).snapshot.pending)
print('F2 mock: owner/revision, local money, price bounds, operating state, confirmation/expiry/replay, capital not profit, old owner isolation and ambiguous bank/save failures passed')

function IsPlayerAceAllowed()return false end
assert(not cb["ub_vehicles:server:jobCompanyConfig"](7).ok)
assert(not cb["ub_vehicles:server:jobCompanyAdmin"](7,"configure","drvosjeca",{}).ok)
