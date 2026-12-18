function GetConvarInt(_,default)return default end
-- Real K5 Lua against deliberately failing fake provider and persistent journal.
local ex,rows,transfers,orig,players={},{},{},{},{}
local mode,sqlStage,onPrepare,calls
local function setp(src,cid,cash,bank)
 players[src]={PlayerData={source=src,citizenid=cid,money={cash=cash,bank=bank}}}
 orig[cid]={legal=cash,illegal=0,observed=cash}
end
local function bal(src,a)return players[src].PlayerData.money[a]end
local function contains(q,s)return q:find(s,1,true)~=nil end
local function provider(src,a,n,kind)
 calls=calls+1
 if mode==kind..'_false_before' then return false end
 players[src].PlayerData.money[a]=bal(src,a)+n
 if mode==kind..'_false_after' then return false end
 return true
end
exports=setmetatable({qbx_core={
 GetPlayer=function(_,s)return players[s]end,
 AddMoney=function(_,s,a,n)return provider(s,a,n,'credit')end,
 RemoveMoney=function(_,s,a,n)return provider(s,a,-n,'debit')end,
 Save=function()return true end
}},{__call=function(_,n,f)ex[n]=f end})
function GetInvokingResource()return 'ub_banking'end
function GetCurrentResourceName()return 'ub_core'end
function RegisterCommand()end
function AddEventHandler()end
function CreateThread()end
MySQL={
 scalar={await=function(q,p)
   if contains(q,'FROM ub_wallet_moves')then
    local n=0;for _,r in pairs(rows)do if (r.a==p[1] or r.b==p[2]) and r.status~='completed' and r.status~='rejected'then n=n+1 end end;return n
   elseif contains(q,'COUNT(*) FROM ub_bank_transfers')then
    local n=0;for _,r in pairs(transfers)do if r.a==p[1] and r.status=='debiting' or r.b==p[2] and r.status=='crediting'then n=n+1 end end;return n
   elseif contains(q,'FROM ub_bank_accounts a')then return 'B'end
   error(q)
 end},
 single={await=function(q,p)
   assert(contains(q,'ub_cash_origin'));local r=orig[p[1]];if r then return {legal=r.legal,illegal=r.illegal,observed=r.observed}end
 end},
 insert={await=function(q,p)
   if contains(q,'INSERT INTO ub_wallet_moves')then
    local id=#rows+1;rows[id]={a=p[1],b=p[2],status='prepared',amount=p[5],fee=p[6],before=p[7],dest=p[8]}
    if onPrepare then onPrepare()end;return id
   elseif contains(q,'INSERT INTO ub_bank_transfers')then local id=#transfers+1;transfers[id]={a=p[1],b=p[2],status='debiting'};return id
   elseif contains(q,'INSERT INTO ub_core_money')then return 1 end
   error(q)
 end},
 update={await=function(q,p)
  if contains(q,'UPDATE ub_wallet_moves')then
   local r=rows[p[3]];if not r or r.status~=p[4]then return 0 end
   local nextStatus=contains(q,"status='review'") and 'review' or p[1]
   if nextStatus==sqlStage then return 0 end
   r.status=nextStatus;if nextStatus=='review'then r.stage=p[1]end;return 1
  elseif contains(q,'UPDATE ub_cash_origin SET legal=0')then orig[p[2]]={legal=0,illegal=0,observed=p[1]};return 1
  elseif contains(q,'UPDATE ub_cash_origin')then orig[p[4]]={legal=p[1],illegal=p[2],observed=p[3]};return 1
  elseif contains(q,'UPDATE ub_bank_transfers')then local r=transfers[p[1]];assert(r.status=='debiting');r.status=contains(q,"status='pending'") and 'pending' or 'rejected';return 1 end
  error(q)
 end}
}
local function reboot()dofile('resources/ub_core/server/k5_wallet.lua');dofile('resources/ub_core/server/finance.lua')end
local function reset()
 rows,transfers,orig,players={},{},{},{};mode,sqlStage,onPrepare,calls=nil,nil,nil,0
 setp(1,'A',100,1000);setp(2,'B',50,500);reboot()
end
local function transfer()return ex.MoveFunds(1,'bank',2,'bank',200,5)end
reset();assert(transfer() and bal(1,'bank')==795 and bal(2,'bank')==700 and rows[1].status=='completed' and calls==2)
assert(not UBK5WalletPending('A') and not UBK5WalletPending('B'))
assert(not ex.MoveFunds(1,'cash',1,'cash',10,0) and not ex.MoveFunds(1,'cash',1,'bank',-1,0))
assert(ex.MoveFunds(1,'bank',1,'cash',30,0));assert(bal(1,'cash')==130 and orig.A.legal==130)
assert(ex.MoveFunds(1,'cash',1,'bank',20,0));assert(bal(1,'cash')==110 and orig.A.legal==110)
orig.A.legal=0;assert(not ex.MoveFunds(1,'cash',1,'bank',20,0))
for _,case in ipairs({'credit_false_before','credit_false_after','debit_false_after'})do
 reset();mode=case;assert(not transfer());assert(rows[1].status=='review' and bal(1,'bank')==795)
 assert(bal(2,'bank')==(case=='credit_false_after' and 700 or 500))
 local old=calls;reboot();assert(not transfer() and calls==old and #rows==1)
 assert(UBK5WalletPending('A') and UBK5WalletPending('B'))
end
reset();sqlStage='debiting';assert(not transfer() and calls==0 and rows[1].status=='prepared')
reset();sqlStage='credited';assert(not transfer() and calls==2 and rows[1].status=='crediting')
reboot();assert(not transfer() and calls==2)
reset();onPrepare=function()setp(1,'OTHER',100,900)end
assert(not transfer() and calls==0 and rows[1].status=='rejected' and bal(1,'bank')==900)
reset();mode='debit_false_after';assert(not ex.TransferToAccount(1,'UB-2',200) and transfers[1].status=='debiting')
reboot();assert(not ex.TransferToAccount(1,'UB-2',200) and calls==1)
reset();assert(ex.TransferToAccount(1,'UB-2',200) and transfers[1].status=='pending' and calls==1)
print('K5 durable wallet success, classification, provider uncertainty, SQL CAS failure, new character, restart hold and B3 ambiguity passed')
