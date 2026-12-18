-- Actual finance export with mocked bank and SQL compare-and-set.
local ex={};local p={PlayerData={source=1,citizenid='A',money={bank=900,cash=50}}}
local caller='ub_police';local rows={[1]={bond_state='offered',bond_amount=250,status='open',court_state='pending',jail_active=1},[2]={bond_state='offered',bond_amount=300,status='open',court_state='pending',jail_active=1}}
local mutations=0;local saveFail=false
function GetInvokingResource()return caller end
function GetCurrentResourceName()return 'ub_core'end
function AddEventHandler()end
function CreateThread()end
exports=setmetatable({qbx_core={GetPlayer=function(_,s)return s==1 and p or nil end,
 RemoveMoney=function(_,s,a,n,reason)assert(a=='bank');p.PlayerData.money[a]=p.PlayerData.money[a]-n;mutations=mutations+1;return true end,
 AddMoney=function(_,s,a,n,reason)assert(a=='bank');p.PlayerData.money[a]=p.PlayerData.money[a]+n;mutations=mutations+1;return true end,
 Save=function()if saveFail then error('save failure')end end}}, {__call=function(_,n,f)ex[n]=f end})
MySQL={single={await=function(q,a)return a[2]=='A' and rows[a[1]] or nil end},
 update={await=function(q,a)
  local id,state;if q:find('bond_before=',1,true)then id=a[3];state=a[5] else id=a[2];state=a[4]end
  if rows[id] and rows[id].bond_state==state then rows[id].bond_state=a[1];return 1 end;return 0
 end},insert={await=function()return 1 end}}
dofile('resources/ub_core/server/finance.lua')
caller='evil';assert(not ex.CourtBondWallet(1,'A',1,'deposit'));caller='ub_police'
assert(not ex.CourtBondWallet(1,'B',1,'deposit'))
assert(ex.CourtBondWallet(1,'A',1,'deposit').ok and p.PlayerData.money.bank==650 and p.PlayerData.money.cash==50 and rows[1].bond_state=='debited')
assert(not ex.CourtBondWallet(1,'A',1,'deposit') and mutations==1)
assert(not ex.CourtBondWallet(1,'A',1,'refund'))
rows[1].bond_state='refundable'
assert(ex.CourtBondWallet(1,'A',1,'refund').ok and p.PlayerData.money.bank==900 and rows[1].bond_state=='refunded')
assert(not ex.CourtBondWallet(1,'A',1,'refund') and mutations==2)
saveFail=true;assert(not ex.CourtBondWallet(1,'A',2,'deposit') and rows[2].bond_state=='review_debit' and p.PlayerData.money.bank==600)
assert(not ex.CourtBondWallet(1,'A',2,'deposit') and mutations==3)
print('I bail wallet: exact bank-only deposit/refund, caller and identity, replay, ambiguous save journal passed')
