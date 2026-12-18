-- Actual core wallet bridge: durable claim, expected character, source, classified cash and no replay.
local ex={};local caller='ub_jobs';local p={PlayerData={source=1,citizenid='A',money={cash=100,bank=100}}}
local row={role='haker',amount=1300,item_state='none',status='pending'}
local origin={legal=100,illegal=0,observed=100};local jailed=false
function GetInvokingResource()return caller end
function GetResourceState()return 'started'end
function AddEventHandler()end
function CreateThread()end
exports=setmetatable({
 qbx_core={GetPlayer=function(_,s)return s==1 and p end,AddMoney=function(_,s,a,n,why)assert(row.status=='crediting' and a=='cash' and why=='ub-illegal-job:1');p.PlayerData.money[a]=p.PlayerData.money[a]+n;return true end,Save=function()return true end},
 ub_core={GetIllegalSpecialization=function(_,s,j)return j=='haker' and {}end},
 ub_police={IsPoliceJailed=function()return jailed end,IsPoliceDetainee=function()return false end}
},{__call=function(_,n,f)ex[n]=f end})
MySQL={
 insert={await=function()return 1 end},
 single={await=function(q,p)
  if q:find('ub_illegal_job_receipts',1,true)then if p[1]==1 and p[2]=='A'then return row end;return nil end
  return origin
 end},
 update={await=function(q,p)
  if q:find("SET status='crediting'",1,true)then if row.status~='pending'then return 0 end;row.status='crediting'
  elseif q:find("SET status='completed'",1,true)then if row.status~='crediting'then return 0 end;row.status='completed'
  elseif q:find('SET legal=?,illegal=?,observed=?',1,true)then origin.legal=p[1];origin.illegal=p[2];origin.observed=p[3]
  else error(q)end;return 1
 end}
}
dofile('resources/ub_core/server/finance.lua')
caller='evil';assert(not ex.CreditIllegalJobReward(1,'A',1));caller='ub_jobs'
assert(not ex.CreditIllegalJobReward(1,'B',1));jailed=true;assert(not ex.CreditIllegalJobReward(1,'A',1));jailed=false
assert(ex.CreditIllegalJobReward(1,'A',1)==1300 and origin.illegal==1300 and p.PlayerData.money.cash==1400 and p.PlayerData.money.bank==100 and row.status=='completed')
assert(not ex.CreditIllegalJobReward(1,'A',1) and p.PlayerData.money.cash==1400)
print('G8 actual core wallet mock: trusted resource, expected character, arrest gate, crediting claim before provider, classified cash, replay rejection')
