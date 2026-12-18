function GetConvarInt(_,default) return default end
-- F1 real commerce callbacks against mock SQL/framework. SQL triggers and constraints are represented, not executed.
local V={};V.__index=V
function vector3(x,y,z)return setmetatable({x=x,y=y,z=z},V)end
function V.__sub(a,b)return vector3(a.x-b.x,a.y-b.y,a.z-b.z)end
function V.__len(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
dofile('shared_fuel.lua');dofile('shared_maintenance.lua');dofile('shared_garages.lua');dofile('shared_tuning.lua');dofile('../ub_core/shared/business.lua');dofile('../ub_core/shared/job_companies.lua')
local cb,ex,ops,props,history,ledger={}, {}, {}, {}, {}, {}
local players={[7]={PlayerData={citizenid='alice',money={bank=100000,cash=100}}},[8]={PlayerData={citizenid='bob',money={bank=100000,cash=100}}}}
local level={alice=20,bob=20}
local pos={[7]=vector3(0,0,0),[8]=vector3(0,0,0)}
local budget=500000
local tick=10000
local offer
local treasuryFails=false
local function no()end
function GetGameTimer()return tick end
function GetPlayerPed(src)return src end
function GetPlayerRoutingBucket()return 0 end
function GetEntityCoords(ped)return pos[ped] end
function GetEntityHealth()return 100 end
function GetVehiclePedIsIn()return 0 end
function GetInvokingResource()return 'ub_core'end
function GetResourceState()return 'missing'end
RegisterNetEvent=no;AddEventHandler=no;RegisterCommand=no;CreateThread=no
function TriggerClientEvent(name,src,data)if name=='ub_properties:client:estateOffer'then offer=data end end
lib={callback={register=function(n,f)cb[n]=f end}}
exports=setmetatable({qbx_core={GetPlayer=function(_,src)return players[src]end},ub_core={
 GetPlayerLevelByCid=function(_,cid)return level[cid] end,CalculateTax=function(_,kind,n)assert(kind=='business');return math.floor(n*.05+.5)end,
 GetEconomyPolicy=function()return {business={maxOwned=3,stateBuyback=.6,tax=.05}}end,
 ChangeMoney=function(_,src,account,n)local p=players[src].PlayerData.money;if p[account]+n<0 then return false end;p[account]=p[account]+n;return true end,
 GetStateBudget=function()return {balance=budget}end,
 RecordStateExpense=function(_,category,n,ref)assert(category=='business_buyback');if budget<n then return false end;budget=budget-n;ledger[#ledger+1]={category=category,amount=-n,ref=ref};return true end,
 RecordStateRevenue=function(_,category,n,ref)assert(category=='state_sale' or category=='business_tax');if treasuryFails then return false end;budget=budget+n;ledger[#ledger+1]={category=category,amount=n,ref=ref};return true end
}},{__call=function(_,n,f)ex[n]=f end})
for i=1,6 do props[i]={id=i,label='Firma '..i,slot_cmd='bizz',sub_type='market',price=10000,min_level=8,locked=1,rent_price=0,enter_x=0,enter_y=0,enter_z=0,safe_cash=0,ub_business_revision=0,ub_business_balance=0,ub_business_open=0}end
local function has(s,t)return s:find(t,1,true)~=nil end
local function copy(r)local o={};for k,v in pairs(r)do o[k]=v end;return o end
local function pending(j)return j.status~='complete' and j.status~='cancelled'end
MySQL={
 scalar={await=function(s,a)
  if has(s,'SELECT status FROM ub_asset_operations')then return ops[a[1]] and ops[a[1]].status end
  if has(s,'j.buyer=?')then for id,j in ipairs(ops)do if pending(j)and j.buyer==a[1]then return id end end end
  if has(s,'SELECT id FROM ub_asset_operations WHERE asset_kind=')then for id,j in ipairs(ops)do if pending(j)and j.kind==a[1]and j.asset==a[2]then return id end end end
  if has(s,'SELECT balance FROM ub_asset_rent_credits')then return 0 end
 end},
 single={await=function(s,a)if has(s,'SELECT * FROM ub_properties WHERE id=')and props[a[1]]then return copy(props[a[1]])end end},
 query={await=function(s,a)
  local out={}
  if has(s,'SELECT id,ub_business_slot FROM ub_properties')then for _,p in ipairs(props)do if p.owner==a[1]then out[#out+1]=copy(p)end end
  elseif has(s,'AS mine')then for _,p in ipairs(props)do if not p.owner or p.owner==a[1]then local r=copy(p);r.mine=p.owner==a[1] and 1 or 0;r.available=p.owner and 0 or 1;out[#out+1]=r end end
  end
  return out
 end},
 insert={await=function(s,a)
  if has(s,'INSERT INTO ub_asset_operations')then ops[#ops+1]={kind=a[1],asset=a[2],op=a[3],buyer=a[4],seller=a[5],amount=a[6],tax=a[7],slot=a[8]~=0 and a[8] or nil,rev=a[9],status='pending'};return #ops end
 end},
 update={await=function(s,a)
  if has(s,'UPDATE ub_asset_operations SET status=')then ops[a[2]].status=a[1]
  elseif has(s,'UPDATE ub_properties a JOIN ub_asset_operations')then
   local j=ops[a[1]];local p=props[j.asset];assert(j.status=='settled')
   if p.ub_business_revision~=j.rev or (p.owner or '')~=j.seller then return 0 end
   for _,other in ipairs(props)do if other.id~=p.id and other.owner==j.buyer and other.ub_business_slot==j.slot then return 0 end end
   p.owner=j.buyer~='' and j.buyer or nil;p.ub_business_slot=j.slot;p.ub_business_revision=p.ub_business_revision+1;p.locked=1;p.rent_price=0;j.status='complete'
   history[#history+1]={id=p.id,owner=p.owner,revision=p.ub_business_revision};return 2
  elseif has(s,'UPDATE ub_properties SET locked=')then props[a[3]].locked=a[1];if a[1]==1 then props[a[3]].ub_business_open=0 end
  elseif has(s,'UPDATE ub_properties SET rent_price=')then props[a[2]].rent_price=a[1]
  end
  return 1
 end}
}
dofile('../ub_core/shared/business_catalog.lua');dofile('server/business_supply.lua');dofile('server/business_retail.lua');dofile('server/business_npc.lua');dofile('server/job_companies.lua');dofile('server/commerce.lua')
local function act(src,id,action,data)tick=tick+1000;return cb['ub_vehicles:server:estateAction'](src,action,'property',id,data or {})end
local function buy(src,id)
 local r=act(src,id,'buy',{price=1,tax=0});assert(r.ok and r.quote and r.quote.amount==10000 and r.quote.tax==500)
 return act(src,id,'confirm',{token=r.quote.token})
end
local function view(src,id)return cb['ub_vehicles:server:estateView'](src,'property',id)end
-- Remote catalogue: browse but cannot buy remotely.
pos[7]=vector3(50,0,0)
local v=view(7,1);assert(v.business and v.registration=='UB-BIZ-000001' and v.purchaseTotal==10500 and v.companyMax==3 and not v.near)
assert(not act(7,1,'buy').ok)
pos[7]=vector3(0,0,0)
level.alice=7;assert(not act(7,1,'buy').ok);level.alice=20
assert(buy(7,1).ok and props[1].owner=='alice' and props[1].ub_business_slot==1)
assert(players[7].PlayerData.money.bank==89500 and budget==510500 and ledger[1].category=='state_sale' and ledger[2].category=='business_tax')
assert(buy(7,2).ok and buy(7,3).ok)
assert(view(7,4).companyCount==3 and not view(7,4).canBuy and not act(7,4,'buy').ok)
-- No sale or toggling by non-owner; genuine private offer pays seller and treasury.
assert(not act(8,1,'lock').ok)
assert(act(7,1,'lock').ok and props[1].locked==0)
assert(act(7,1,'offer',{target=8,price=12000}).ok and offer.tax==600 and offer.business)
assert(not act(7,1,'confirm',{token=offer.token}).ok)
assert(act(8,1,'confirm',{token=offer.token}).ok and props[1].owner=='bob' and props[1].ub_business_revision==2)
assert(not act(8,1,'confirm',{token=offer.token}).ok)
assert(players[8].PlayerData.money.bank==87400 and players[7].PlayerData.money.bank==80500 and ledger[#ledger].amount==600)
assert(buy(7,4).ok and props[4].ub_business_slot==1)
-- Buyback 60%, no tax on government buyback; capacity restored.
local quote=act(7,4,'state').quote;assert(quote.amount==6000)
local prior=budget;assert(act(7,4,'confirm',{token=quote.token}).ok);assert(not props[4].owner and not props[4].ub_business_slot and budget==prior-6000)
-- Stale revision and insufficient state budget fail before money movement.
local stale=act(7,4,'buy').quote;props[4].ub_business_revision=props[4].ub_business_revision+1
assert(not act(7,4,'confirm',{token=stale.token}).ok and not props[4].owner)
budget=0;local buyback=act(8,1,'state').quote;assert(not act(8,1,'confirm',{token=buyback.token}).ok and props[1].owner=='bob')
-- Failed treasury debit remains pending and reserves buyer, no subsequent acquisition.
treasuryFails=true;local before=players[8].PlayerData.money.bank
assert(not buy(8,5).ok and players[8].PlayerData.money.bank==before-10500 and not props[5].owner)
assert(ops[#ops].status=='treasury_review')
assert(not act(8,6,'buy').ok)
-- Business record canonical and listing do not expose others' owned firms.
local record=ex.GetBusinessRecord(1);assert(record.owner=='bob' and record.revision==2 and record.slot==1)
local list=cb['ub_vehicles:server:estateList'](7,'bizz');for _,r in ipairs(list)do assert(r.id~=1)end
print('F1 business mock: browse, locality, level, 3-slot limit, tax, private consent, replay, 60% buyback, revision, review lock passed')
