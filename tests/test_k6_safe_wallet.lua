-- Wallet effects are mocked, SQL CAS and stored procedures represented as state transitions.
local ex={}
local caller='ub_properties';local cash=500;local legal=400;local unknown=100;local depot=200;local safeLegal=100
local active,mode,access=nil,nil,true;local serial=0
local p={PlayerData={source=1,citizenid='CID',money={cash=cash,bank=0}}}
function GetInvokingResource()return caller end
function GetCurrentResourceName()return 'ub_core'end
function GetConvarInt()return 1 end
function RegisterCommand()end
function AddEventHandler()end
function CreateThread()end
function UBK5WalletPending()return active~=nil end
exports=setmetatable({ub_properties={ValidatePropertyStorageAccess=function(_,src,id,cid)return access and src==1 and id==7 and cid=='CID'end},
 qbx_core={GetPlayer=function(_,s)return s==1 and p or nil end,
 RemoveMoney=function(_,_,_,n)if mode=='fail-before'then return false end;p.PlayerData.money.cash=p.PlayerData.money.cash-n;return mode~='fail-after'end,
 AddMoney=function(_,_,_,n)p.PlayerData.money.cash=p.PlayerData.money.cash+n;return mode~='fail-after'end,
 Save=function()return true end}}, {__call=function(_,n,f)ex[n]=f end})
local completed
MySQL={
 single={await=function(q,a)
  if q:find('ub_cash_origin',1,true)then return {legal=legal,illegal=0,observed=p.PlayerData.money.cash}end
  if q:find('ub_estate_safe_ops',1,true)then return active end
  error(q)
 end},
 scalar={await=function()return completed end},
 insert={await=function()return 1 end},
 update={await=function(q,a)
  if q:find('ub_cash_origin',1,true)then legal=a[1];return 1 end
  if q:find('UPDATE ub_estate_safe_ops',1,true)then
   if active and active.status==a[4]then active.status=a[1];return 1 end
   return 0
  end
  error(q)
 end},
 query={await=function(q,a)
  if q:find('safe_prepare',1,true)then
   assert(not active);local kind,n=a[3],a[4];serial=serial+1
   active={id=serial,action=kind,amount=n,legal_amount=kind=='deposit' and n or math.min(n,safeLegal),status='prepared'}
   if kind=='withdraw'then depot=depot-n;safeLegal=safeLegal-active.legal_amount end
  elseif q:find('safe_finish',1,true)then
   assert(active and active.id==a[1])
   local s=a[3];assert(s=='complete' and active.status=='wallet_done' or s=='cancelled' and active.status=='prepared')
   if s=='complete' and active.action=='deposit' or s=='cancelled' and active.action=='withdraw'then depot=depot+active.amount;safeLegal=safeLegal+active.legal_amount end
   completed=s;active=nil
  else error(q)end
  return {}
 end}
}
dofile('resources/ub_core/server/finance.lua')
local f=ex.EstateSafeCash
assert(not f(1,'CID',7,'deposit',401) and not active)
caller='fake';assert(not f(1,'CID',7,'deposit',100));caller='ub_properties'
access=false;assert(not f(1,'CID',7,'withdraw',10));access=true
assert(f(1,'CID',7,'deposit',100));assert(depot==300 and safeLegal==200 and p.PlayerData.money.cash==400 and legal==300)
assert(f(1,'CID',7,'withdraw',250));assert(depot==50 and safeLegal==0 and p.PlayerData.money.cash==650 and legal==500)
mode='fail-after';assert(not f(1,'CID',7,'deposit',20) and active.status=='review')
local before=p.PlayerData.money.cash;assert(not f(1,'CID',7,'deposit',20) and p.PlayerData.money.cash==before)
print('K6 cash: strict legal deposit, mixed legacy withdrawal keeps unknown origin, unauthorized access denied, ambiguous provider write blocks replay')
