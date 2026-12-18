-- Test actual wallet debit and provider ambiguity; SQL state credit tested separately.
local ex={};local p={PlayerData={source=2,citizenid='B',money={cash=80,bank=500}}}
local caller='ub_police';local rows={[1]={subject='B',fine_state='unpaid',fine_amount=150},[2]={subject='B',fine_state='unpaid',fine_amount=400},[3]={subject='B',fine_state='unpaid',fine_amount=100},[4]={subject='OTHER',fine_state='unpaid',fine_amount=80}}
local debit=0;local fail,saveFail=false,false
function GetInvokingResource()return caller end
function GetCurrentResourceName()return 'ub_core'end
function AddEventHandler()end
function CreateThread()end
exports=setmetatable({qbx_core={GetPlayer=function(_,s)if s==2 then return p end end,
 RemoveMoney=function(_,s,a,n,reason)
  local id=tonumber(reason:match('ub%-fine:(%d+)'));assert(id and rows[id].fine_state=='debiting' and a=='bank')
  if fail then return false end;p.PlayerData.money[a]=p.PlayerData.money[a]-n;debit=debit+1;return true
 end,Save=function()if saveFail then error('save unavailable')end end}
},{__call=function(_,n,f)ex[n]=f end})
MySQL={
 single={await=function(q,a)local r=rows[a[1]];if r and r.subject==a[2] then return {fine_state=r.fine_state,fine_amount=r.fine_amount} end end},
 update={await=function(q,a)
  if q:find("SET fine_state='debiting'",1,true)then local r=rows[a[1]];if r and r.subject==a[2] and r.fine_state=='unpaid' then r.fine_state='debiting';return 1 end
  elseif q:find("SET fine_state=?",1,true)then local r=rows[a[2]];if r and r.subject==a[3] and r.fine_state=='debiting' then r.fine_state=a[1];return 1 end end
  return 0
 end},insert={await=function()return 1 end}
}
dofile('resources/ub_core/server/finance.lua')
caller='evil';assert(not ex.DebitPoliceFine(2,'B',1));caller='ub_police'
assert(not ex.DebitPoliceFine(2,'OTHER',1) and not ex.DebitPoliceFine(2,'B',4))
assert(not ex.DebitPoliceFine(2,'B',0.5))
local r=ex.DebitPoliceFine(2,'B',1);assert(r.ok and r.amount==150 and p.PlayerData.money.bank==350 and p.PlayerData.money.cash==80 and rows[1].fine_state=='debited')
assert(not ex.DebitPoliceFine(2,'B',1) and debit==1)
r=ex.DebitPoliceFine(2,'B',2);assert(type(r)=='table' and not r.ok and rows[2].fine_state=='unpaid' and debit==1)
fail=true;assert(not ex.DebitPoliceFine(2,'B',3) and rows[3].fine_state=='review' and debit==1);fail=false
rows[5]={subject='B',fine_state='unpaid',fine_amount=100};saveFail=true
assert(not ex.DebitPoliceFine(2,'B',5) and rows[5].fine_state=='review' and debit==2 and p.PlayerData.money.bank==250)
print('G6.3 finance: wallet lock, caller/owner, exact bank debit, no replay, insufficient balance and ambiguous provider/save handling')
