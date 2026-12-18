-- Actual wallet export only; independent from supply callback mock.
local ex={};local caller='ub_jobs';local p={PlayerData={source=1,citizenid='A',metadata={},money={cash=200,bank=400}}}
local r={amount=110,status='reserved'};local origin={legal=60,illegal=140,observed=200}
function GetInvokingResource()return caller end
function GetConvarInt()return 1 end
function GetResourceState()return 'started'end
function GetPlayerPed()return 1 end
function GetEntityHealth()return 100 end
function GetPlayerRoutingBucket()return 0 end
function GetVehiclePedIsIn()return 0 end
function AddEventHandler()end
function CreateThread()end
exports=setmetatable({
 qbx_core={GetPlayer=function()return p end,RemoveMoney=function(_,s,a,n)assert(r.status=='debiting' and a=='cash' and n==110);p.PlayerData.money.cash=p.PlayerData.money.cash-n;return true end,Save=function()return true end},
 ub_core={GetIllegalSpecialization=function()return {org=1}end,GetCriminalTerritoryAt=function()return {isOwn=true}end},
 ub_police={IsPoliceJailed=function()return false end,IsPoliceDetainee=function()return false end}
},{__call=function(_,n,f)ex[n]=f end})
MySQL={
 insert={await=function()return 1 end},
 single={await=function(q,a)if q:find('ub_illegal_supply_receipts')then return r end;return origin end},
 update={await=function(q,a)
  if q:find("SET status='debiting'")then assert(r.status=='reserved');r.status='debiting'
  elseif q:find("SET status='debited'")then assert(r.status=='debiting');r.status='debited'
  elseif q:find('SET legal=?,illegal=?,observed=?',1,true)then origin.legal=a[1];origin.illegal=a[2];origin.observed=a[3]
  else error(q)end;return 1
 end}
}
dofile('resources/ub_core/server/finance.lua')
caller='evil';assert(not ex.DebitIllegalSupply(1,'A',1));caller='ub_jobs'
assert(not ex.DebitIllegalSupply(1,'B',1))
assert(ex.DebitIllegalSupply(1,'A',1)==true)
assert(r.status=='debited' and origin.legal==0 and origin.illegal==90 and p.PlayerData.money.cash==90 and p.PlayerData.money.bank==400)
assert(not ex.DebitIllegalSupply(1,'A',1) and p.PlayerData.money.cash==90)
print('G8.4 actual wallet debit: trusted caller, exact bound character, durable claim, origin preservation, cash only and no replay')
