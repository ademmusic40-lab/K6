function GetConvarInt(_,default) return default end
-- E7.1 mock asset/lease engine. Verifies Lua guards and replay; not live SQL.
local V={};V.__index=V
function vector3(x,y,z)return setmetatable({x=x,y=y,z=z},V)end
function V.__sub(a,b)return vector3(a.x-b.x,a.y-b.y,a.z-b.z)end
function V.__len(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
dofile('shared_fuel.lua');dofile('shared_maintenance.lua');dofile('shared_garages.lua');dofile('shared_tuning.lua')
local cb,ex,ops,ls,rents,credits={},{},{},{},{},{}
local clock=10000
local players={[7]={PlayerData={citizenid='one',money={bank=1000,cash=300}}},[8]={PlayerData={citizenid='two',money={bank=1000,cash=300}}}}
local prop={id=1,label='House',slot_cmd='kuca',sub_type='mala_kuca',owner='one',price=500,min_level=5,locked=1,rent_price=0,enter_x=0,enter_y=0,enter_z=0,safe_cash=0}
local offer
local function no()end
function GetGameTimer()return clock end
function GetPlayerPed(src)return src end
function GetPlayerRoutingBucket()return 0 end
function GetEntityCoords()return vector3(0,0,0)end
function GetEntityHealth()return 100 end
function GetVehiclePedIsIn()return 0 end
function GetInvokingResource()return 'ub_core'end
function GetResourceState(r)return r=='ub_properties' and 'started' or 'missing'end
RegisterNetEvent=no;AddEventHandler=no;RegisterCommand=no;CreateThread=no
function TriggerClientEvent(n,src,data)if n=='ub_properties:client:estateOffer'then offer=data end end
lib={callback={register=function(n,f)cb[n]=f end}}
exports=setmetatable({ub_properties={HasEstateOccupants=function()return false end,IsEstateStorageEmpty=function()return true end},qbx_core={GetPlayer=function(_,src)return players[src]end},ub_core={
 GetPlayerLevelByCid=function()return 10 end,CalculateTax=function(_,_,n)return math.floor(n*.1)end,
 ChangeMoney=function(_,src,account,n)local p=players[src].PlayerData.money;if p[account]+n<0 then return false end;p[account]=p[account]+n;return true end,
 GetStateBudget=function()return {balance=10000}end,RecordStateExpense=function()return true end,RecordStateRevenue=function()return true end
}},{__call=function(_,n,f)ex[n]=f end})
local function has(s,t)return s:find(t,1,true)~=nil end
local function copy(r)local o={};for k,v in pairs(r)do o[k]=v end;return o end
MySQL={
 scalar={await=function(s,a)
  if has(s,'COUNT(*) FROM ub_properties')then return prop.owner==a[1] and 1 or 0 end
  if has(s,'SELECT status FROM ub_asset_operations')then return ops[a[1]].status end
  if has(s,'SELECT status FROM ub_asset_rent_payments')then return rents[a[1]].status end
  if has(s,'SELECT balance FROM ub_asset_rent_credits')then return credits[a[1]] or 0 end
  if has(s,'SELECT id FROM ub_asset_leases WHERE tenant')then for i,l in ipairs(ls)do if l.tenant==a[1] and l.asset_kind==a[2] and l.status=='active'then return i end end end
  if has(s,'SELECT id FROM ub_asset_rent_payments WHERE lease_id') and has(s,'hour_id=')then for i,r in ipairs(rents)do if r.lease==a[1] and r.hour==a[2]then return i end end end
 end},
 single={await=function(s,a)if has(s,'SELECT * FROM ub_properties WHERE id=')and a[1]==1 then return copy(prop)end end},
 query={await=function(s,a)
  local out={}
  if has(s,'FROM ub_asset_leases WHERE asset_kind')then for _,l in ipairs(ls)do if l.asset_kind==a[1] and l.asset_id==a[2] and l.status=='active'then out[#out+1]=copy(l)end end
  elseif has(s,'FROM ub_asset_leases WHERE tenant')then for _,l in ipairs(ls)do if l.tenant==a[1] and l.status=='active'then out[#out+1]=copy(l)end end end
  return out
 end},
 insert={await=function(s,a)
  if has(s,'INSERT INTO ub_asset_operations')then ops[#ops+1]={kind=a[1],asset=a[2],op=a[3],buyer=a[4],seller=a[5],amount=a[6],status='pending'};return #ops
  elseif has(s,'INSERT INTO ub_asset_leases')then ls[#ls+1]={id=#ls+1,asset_kind=a[1],asset_id=a[2],landlord=a[3],tenant=a[4],price=a[5],status='active'};return #ls
  elseif has(s,'INSERT INTO ub_asset_rent_payments')then rents[#rents+1]={lease=a[1],hour=a[2],landlord=a[3],tenant=a[4],amount=a[5],status='pending'};return #rents
  elseif has(s,'INSERT IGNORE INTO ub_asset_rent_credits')then credits[a[1]]=credits[a[1]] or 0;return 1 end
 end},
 update={await=function(s,a)
  if has(s,'UPDATE ub_properties SET locked=')then prop.locked=a[1]
  elseif has(s,'UPDATE ub_properties SET rent_price=')then prop.rent_price=a[1]
  elseif has(s,'UPDATE ub_asset_leases SET status=')then for _,l in ipairs(ls)do if l.asset_kind==a[1] and l.asset_id==a[2] and l.tenant==a[3]then l.status='cancelled'end end
  elseif has(s,'UPDATE ub_asset_operations SET status=')then ops[a[2]].status=a[1]
  elseif has(s,'UPDATE ub_properties a JOIN ub_asset_operations')then local j=ops[a[2]];prop.owner=j.buyer~='' and j.buyer or nil;prop.locked=1;prop.rent_price=0;j.status='complete'
  elseif has(s,'UPDATE ub_asset_rent_payments SET status=')then rents[a[1]].status=has(s,"'debited'") and 'debited' or 'debit_review'
  elseif has(s,'JOIN ub_asset_rent_payments')then local j=rents[a[1]];credits[j.landlord]=credits[j.landlord]+j.amount;j.status='complete'
  elseif has(s,'UPDATE ub_asset_rent_credits c JOIN ub_asset_operations')then local j=ops[a[1]];credits[j.seller]=credits[j.seller]-j.amount;j.status='debited'
  end
  return 1
 end}
}
dofile('../ub_core/shared/business.lua');dofile('../ub_core/shared/job_companies.lua');dofile('../ub_core/shared/business_catalog.lua');dofile('server/business_supply.lua');dofile('server/business_retail.lua');dofile('server/business_npc.lua');dofile('server/job_companies.lua');dofile('server/commerce.lua')
local function act(src,action,data)clock=clock+1000;return cb['ub_vehicles:server:estateAction'](src,action,'property',1,data or {})end
assert(not act(8,'lock').ok and prop.locked==1)
assert(act(7,'lock').ok and prop.locked==0)
assert(not act(7,'rentSetting',{price=-3}).ok)
assert(act(7,'rentSetting',{price=50}).ok and prop.rent_price==50)
assert(not act(8,'rent',{price=1}).ok)
assert(act(8,'rent',{price=50}).ok)
assert(not act(7,'state').ok)
assert(ex.ProcessEstateRent(8,100,players[8].PlayerData.citizenid));assert(players[8].PlayerData.money.cash==250 and credits.one==50)
-- mocked status lookup for repeating an existing hour uses same id (lease=1)
assert(ex.ProcessEstateRent(8,100,players[8].PlayerData.citizenid));assert(players[8].PlayerData.money.cash==250)
assert(act(7,'claim').ok and credits.one==0 and players[7].PlayerData.money.bank==1050)
assert(not act(7,'claim').ok)
assert(act(8,'cancelRent').ok)
assert(act(7,'offer',{target=8,price=200}).ok and offer)
assert(not act(7,'confirm',{token=offer.token}).ok)
assert(act(8,'confirm',{token=offer.token}).ok and prop.owner=='two')
assert(players[8].PlayerData.money.bank==780 and players[7].PlayerData.money.bank==1250)
assert(not act(8,'confirm',{token=offer.token}).ok)
local q=assert(act(8,'state').quote);assert(act(8,'confirm',{token=q.token}).ok and not prop.owner)
assert(players[8].PlayerData.money.bank==1030)
print('E7.1 mocked lock authorization, rent consent, one payday charge, rent claim, private/state sale and replay passed')
