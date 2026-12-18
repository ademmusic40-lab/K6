-- Actual finance bridge; mocked Qbox/SQL. No live persistence claim.
local ex={};local p={PlayerData={source=2,citizenid='TARGET',money={cash=300,bank=1000}}}
local origin={legal=100,illegal=150,observed=300}
local caller='ub_police';local active=true;local evidence={};local mutations=0;local failSave=false;local failDebit=false
function GetInvokingResource()return caller end
function GetCurrentResourceName()return 'ub_core'end
function AddEventHandler()end
function CreateThread()end
function GetPlayers()return {}end
exports=setmetatable({
 ub_police={IsActiveArrest=function(_,id,s,c)return active and s==2 and c=='TARGET' end},
 qbx_core={GetPlayer=function(_,s)if s==2 then return p end end,RemoveMoney=function(_,s,a,n,reason)
  assert(s==2 and a=='cash' and evidence[reason:match('ub%-arrest:(%d+)')].status=='pending')
  mutations=mutations+1;if failDebit then return false end;p.PlayerData.money[a]=p.PlayerData.money[a]-n;return true
 end,Save=function()end}
},{__call=function(_,n,f)ex[n]=f end})
MySQL={
 insert={await=function(q,args)
  if q:find('ub_police_evidence',1,true) then
   local k=tostring(args[1]);if evidence[k] then error('unique') end
   evidence[k]={status='pending',amount=args[2],before=args[3]};return args[1]
  end;return 1
 end},
 single={await=function(q,args)
  if q:find('ub_police_custody',1,true) then return {id=args[1]} end
  return {legal=origin.legal,illegal=origin.illegal,observed=origin.observed}
 end},
 update={await=function(q,args)
  if q:find('SET legal=?,illegal=?,observed=?',1,true) then
   if failSave then return 0 end;origin.legal=args[1];origin.illegal=args[2];origin.observed=args[3];return 1
  elseif q:find('SET legal=0,illegal=0,observed=?',1,true) then origin.legal=0;origin.illegal=0;origin.observed=args[1];return 1
  elseif q:find('UPDATE ub_police_evidence',1,true) then evidence[tostring(args[3])].status=args[1];return 1 end;error(q)
 end}
}
dofile('resources/ub_core/server/finance.lua')
caller='evil';assert(not ex.SeizePoliceCash(2,'TARGET',1));caller='ub_police'
assert(not ex.SeizePoliceCash(2,'OTHER',1));active=false;assert(not ex.SeizePoliceCash(2,'TARGET',1));active=true
local r=ex.SeizePoliceCash(2,'TARGET',1)
assert(r.ok and r.amount==150 and r.unknown==50 and p.PlayerData.money.cash==150 and p.PlayerData.money.bank==1000 and origin.legal==100 and origin.illegal==0 and origin.observed==150 and evidence['1'].status=='completed' and mutations==1)
r=ex.SeizePoliceCash(2,'TARGET',1);assert(r.ok and r.amount==0 and mutations==1)
p.PlayerData.money.cash=250;origin.legal=100;origin.illegal=100;origin.observed=250
assert(not ex.SeizePoliceCash(2,'TARGET',1) and p.PlayerData.money.cash==250 and mutations==1)
failDebit=true;assert(not ex.SeizePoliceCash(2,'TARGET',2) and evidence['2'].status=='review' and p.PlayerData.money.cash==250);failDebit=false
failSave=true;assert(not ex.SeizePoliceCash(2,'TARGET',3) and evidence['3'].status=='review' and p.PlayerData.money.cash==150);failSave=false
p.PlayerData.money.cash=500;r=ex.SeizePoliceCash(2,'TARGET',4);assert(r.ok and r.amount==0 and r.unknown==500 and p.PlayerData.money.cash==500)
print('G6.2 finance mock: restricted caller, custody, classified-only debit, legal/bank preserved, journal-before-debit, duplicate guard, unknown cash, ambiguous failure')
