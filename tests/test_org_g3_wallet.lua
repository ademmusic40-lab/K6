-- Exercise actual core cash classification bridge, using mock Qbox and SQL.
local ex={}
local p={PlayerData={source=7,citizenid='A',money={cash=300,bank=1000}}}
local r={legal=100,illegal=150,observed=300}
local caller='ub_core'
function GetInvokingResource()return caller end
function GetCurrentResourceName()return 'ub_core'end
function AddEventHandler()end
function CreateThread()end
function GetPlayers()return {}end
exports=setmetatable({qbx_core={GetPlayer=function()return p end,AddMoney=function(_,src,a,n)p.PlayerData.money[a]=p.PlayerData.money[a]+n;return true end,
 RemoveMoney=function(_,src,a,n)p.PlayerData.money[a]=p.PlayerData.money[a]-n;return true end}},{__call=function(_,name,f)ex[name]=f end})
MySQL={
 insert={await=function()return 1 end},
 single={await=function()return {legal=r.legal,illegal=r.illegal,observed=r.observed}end},
 update={await=function(q,a)
  if q:find('SET legal=?,illegal=?,observed=?',1,true) then r.legal=a[1];r.illegal=a[2];r.observed=a[3]
  elseif q:find('SET legal=0,illegal=0,observed=?',1,true) then r.legal=0;r.illegal=0;r.observed=a[1] else error(q) end
  return 1
 end}}
dofile('resources/ub_core/server/finance.lua')
assert(not ex.OrgWalletMoney(7,'A','cash',-151,'illegal','ub-org:test') and p.PlayerData.money.cash==300)
caller='evil';assert(not ex.OrgWalletMoney(7,'A','cash',-50,'illegal','ub-org:test'));caller='ub_core'
assert(not ex.OrgWalletMoney(7,'B','bank',-100,'legal','ub-org:test'))
assert(not ex.OrgWalletMoney(7,'A','bank',100,'illegal','ub-org:test'))
assert(ex.OrgWalletMoney(7,'A','cash',-100,'illegal','ub-org:test') and p.PlayerData.money.cash==200 and r.legal==100 and r.illegal==50 and r.observed==200)
assert(ex.OrgWalletMoney(7,'A','cash',60,'illegal','ub-org:test') and p.PlayerData.money.cash==260 and r.legal==100 and r.illegal==110)
assert(ex.OrgWalletMoney(7,'A','bank',-250,'legal','ub-org:test') and p.PlayerData.money.bank==750 and r.illegal==110)
p.PlayerData.money.cash=400 -- untracked external cash invalidates all classification
assert(not ex.OrgWalletMoney(7,'A','cash',-50,'illegal','ub-org:test') and r.illegal==0 and r.legal==0 and p.PlayerData.money.cash==400)
print('G3 wallet mock: caller/character guard, legal bank, strict illegal cash debit/credit, unknown cash invalidation')
