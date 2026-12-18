-- Conservative provenance: untracked cash is never eligible for deposit.
local busy, internal = {}, {}
local function player(src) return exports.qbx_core:GetPlayer(tonumber(src)) end
local function balance(p,a) return p.PlayerData.money[a] or 0 end
local function valid(n) return type(n)=='number' and n==n and n%1==0 and n>0 and n<=1000000 end
local function account(a) return a=='cash' or a=='bank' end
local function locked(p,t,fn)
 local a,b=p.PlayerData.citizenid,t.PlayerData.citizenid
 if busy[a] or busy[b] then return false end
 busy[a],busy[b]=true,true
 local ok,r=pcall(fn,a,b)
 busy[a],busy[b]=nil,nil
 if not ok then print('[ub_core finance] '..tostring(r)) end
 return ok and r or false
end
local function log(cid,a,n,reason,origin)
 MySQL.insert.await('INSERT INTO ub_core_money (citizenid,account,amount,reason,origin) VALUES (?,?,?,?,?)',{cid,a,n,reason,origin})
end
local function state(cid,cash)
 local r=MySQL.single.await('SELECT legal,illegal,observed FROM ub_cash_origin WHERE citizenid=?',{cid})
 if not r then
  MySQL.insert.await('INSERT IGNORE INTO ub_cash_origin (citizenid,legal,illegal,observed) VALUES (?,0,0,?)',{cid,cash})
  r=MySQL.single.await('SELECT legal,illegal,observed FROM ub_cash_origin WHERE citizenid=?',{cid})
 end
 if type(r)~='table' then error('cash origin not available')end
 r.legal,r.illegal,r.observed=tonumber(r.legal),tonumber(r.illegal),tonumber(r.observed)
 if not r.legal or not r.illegal or not r.observed or r.legal<0 or r.illegal<0 or r.observed<0 or r.legal%1~=0 or r.illegal%1~=0 or r.observed%1~=0 then error('invalid cash origin')end
 if r.observed~=cash or r.legal+r.illegal>cash then
  -- Any unexplained change invalidates classification, not the actual balance.
  r.legal,r.illegal,r.observed=0,0,cash
  if MySQL.update.await('UPDATE ub_cash_origin SET legal=0,illegal=0,observed=? WHERE citizenid=?',{cash,cid})~=1 then error('cash origin reset not confirmed')end
 end
 return r
end
local function save(cid,r,cash)
 return MySQL.update.await('UPDATE ub_cash_origin SET legal=?,illegal=?,observed=? WHERE citizenid=?',{r.legal,r.illegal,cash,cid})==1
end
-- Provider return alone is insufficient: verify the exact delta on the current character.
local function mutate(p,a,n,reason,expectedCid)
 local cid=expectedCid or p.PlayerData.citizenid
 local src=p.PlayerData.source
 local current=player(src)
 if not current or current.PlayerData.citizenid~=cid then return false,'not_started' end
 local before=balance(current,a)
 if type(before)~='number' or before%1~=0 or before<0 or before+n<0 or before+n>9007199254740991 then return false,'not_started' end
 internal[cid]=true
 local ok,r=pcall(function() if n>0 then return exports.qbx_core:AddMoney(src,a,n,reason) else return exports.qbx_core:RemoveMoney(src,a,-n,reason) end end)
 internal[cid]=nil
 local after=player(src)
 if not ok or r~=true or not after or after.PlayerData.citizenid~=cid or balance(after,a)~=before+n then
  return false,'uncertain'
 end
 return true
end
local function change(src,a,n,reason,origin,expectedCid,strictDebit)
 local p=player(src)
 if not p or (expectedCid and p.PlayerData.citizenid~=expectedCid) or not account(a) or type(n)~='number' or not valid(math.abs(n)) or type(reason)~='string' or #reason>100 then return false end
 if origin~='legal' and origin~='illegal' and origin~='unknown' then return false end
 if a=='bank' and origin=='illegal' then return false end
 return locked(p,p,function(cid)
  local before=balance(p,a); if before+n<0 then return false end
  local r=a=='cash' and state(cid,before) or nil
  if strictDebit and n<0 and a=='cash' and (not r or (r[origin] or 0)<-n) then return false end
  local current=player(src)
  if not current or current.PlayerData.citizenid~=cid or balance(current,a)~=before then return false end
  if not mutate(current,a,n,reason,cid) then return false end
  if r then
   if n>0 then if origin=='legal' then r.legal=r.legal+n elseif origin=='illegal' then r.illegal=r.illegal+n end
   elseif strictDebit then r[origin]=r[origin]+n
   else local spend=-n; local x=math.min(r.legal,spend); r.legal=r.legal-x; spend=spend-x; r.illegal=math.max(0,r.illegal-spend) end
   local after=player(src)
   if not after or after.PlayerData.citizenid~=cid or balance(after,a)~=before+n or not save(cid,r,before+n) then return false end
  end
  log(cid,a,n,reason,origin); return true
 end)
end
exports('ChangeMoney',function(src,a,n,reason,expectedCid) return change(src,a,n,reason,'unknown',expectedCid) end)
exports('CreditClassifiedCash',function(src,n,reason,origin,expectedCid) if not valid(n) or (origin~='legal' and origin~='illegal') then return false end return change(src,'cash',n,reason,origin,expectedCid) end)
-- G3 wallet bridge is core-only, expected character bound, and never accepts an unknown cash origin.
exports('OrgWalletMoney',function(src,expectedCid,a,n,origin,reason)
 local caller=GetInvokingResource() or GetCurrentResourceName()
 if caller~='ub_core' or type(expectedCid)~='string' or #expectedCid<1 or #expectedCid>50 then return false end
 if not (a=='bank' and origin=='legal' or a=='cash' and origin=='illegal') then return false end
 return change(src,a,n,reason,origin,expectedCid,true)
end)
exports('GetCashOrigin',function(src)
 local p=player(src); if not p then return false end
 return locked(p,p,function(cid) local cash=balance(p,'cash'); local r=state(cid,cash); local q=player(src); if not q or q.PlayerData.citizenid~=cid or balance(q,'cash')~=cash then return false end; return {legal=r.legal,illegal=r.illegal,unknown=cash-r.legal-r.illegal} end)
end)
exports('MoveFunds',function(src,from,target,to,n,fee)
 fee=fee or 0
 local p,t=player(src),player(target)
 if not p or not t or not valid(n) or not account(from) or not account(to) or type(fee)~='number' or fee%1~=0 or fee<0 or fee>50 then return false end
 if not UBK5WalletPrepare or not UBK5WalletStage or not UBK5WalletPending then return false end
 if from=='cash' and (src~=target or to~='bank' or fee~=0) then return false end
 if to=='cash' and (src~=target or from~='bank' or fee~=0) then return false end
 if src==target and from==to then return false end
 return locked(p,t,function(a,b)
  -- Same-character account changes or cross-character bank-only moves.
  if (a==b)~=(src==target) or UBK5WalletPending(a) or (a~=b and UBK5WalletPending(b)) then return false end
  local function current()
   local x,y=player(src),player(target)
   if not x or not y or x.PlayerData.citizenid~=a or y.PlayerData.citizenid~=b then return end
   return x,y
  end
  local x,y=current();if not x then return false end
  local before,dest=balance(x,from),balance(y,to)
  if type(before)~='number' or before%1~=0 or before< n+fee or type(dest)~='number' or dest%1~=0 or dest<0 or before>9007199254740991 or dest+n>9007199254740991 then return false end
  local r=(from=='cash' or to=='cash') and state(a,balance(x,'cash')) or nil
  if from=='cash' and r.legal<n then return false end
  local function amounts(f,d)
   local u,v=current()
   return u and balance(u,from)==f and balance(v,to)==d
  end
  if not amounts(before,dest) then return false end
  local id=UBK5WalletPrepare(a,b,from,to,n,fee,before,dest)
  if not id then return false end
  local stage='prepared'
  local function advance(new)
   if not UBK5WalletStage(id,stage,new) then return false end
   stage=new;return true
  end
  local function review()
   -- An unconfirmed SQL stage itself is reviewable; do not try to replay it.
   pcall(advance,'review');return false
  end
  if not amounts(before,dest) then advance('rejected');return false end
  if not advance('debiting') then return false end
  if not amounts(before,dest) then advance('rejected');return false end
  if not mutate(x,from,-n-fee,'ub-wallet-debit:'..id,a) then return review()end
  if not amounts(before-n-fee,dest) then return review()end
  if not advance('debited') then return false end
  if not amounts(before-n-fee,dest) then return review()end
  local saved=exports.qbx_core:Save(src)
  if saved==false or not amounts(before-n-fee,dest) then return review()end
  if not advance('crediting') then return false end
  if not amounts(before-n-fee,dest) then return review()end
  if not mutate(y,to,n,'ub-wallet-credit:'..id,b) then return review()end
  if not amounts(before-n-fee,dest+n) then return review()end
  if not advance('credited') then return false end
  if not amounts(before-n-fee,dest+n) then return review()end
  if r then
   r.legal=r.legal+(to=='cash' and n or -n)
   local u=current()
   if not u or MySQL.update.await('UPDATE ub_cash_origin SET legal=?,illegal=?,observed=? WHERE citizenid=?',{r.legal,r.illegal,balance(u,'cash'),a})~=1 then return review()end
  end
  if not amounts(before-n-fee,dest+n) then return review()end
  if exports.qbx_core:Save(target)==false or not amounts(before-n-fee,dest+n) then return review()end
  log(a,from,-n-fee,'K5 wallet debit #'..id,'legal');log(b,to,n,'K5 wallet credit #'..id,'legal')
  if not amounts(before-n-fee,dest+n) then return review()end
  return advance('completed')
 end)
end)
-- External changes invalidate cash classification even if net balance later returns to the same value.
AddEventHandler('QBCore:Server:OnMoneyChange',function(src,a,n,op,reason)
 if source and tonumber(source) and tonumber(source)>0 then return end
 local p=player(src); if not p or not account(a) or type(n)~='number' or n~=n then return end
 local cid=p.PlayerData.citizenid; if internal[cid] then return end
 if a=='cash' then MySQL.update('UPDATE ub_cash_origin SET legal=0,illegal=0,observed=? WHERE citizenid=?',{balance(p,a),cid}) end
 if op=='add' or op=='remove' or op=='set' then MySQL.insert('INSERT INTO ub_core_money (citizenid,account,amount,reason,origin) VALUES (?,?,?,?,?)',{cid,a,op=='remove' and -math.abs(n) or n,(op..':'..tostring(reason)):sub(1,120),'unknown'}) end
end)

-- B3: persistent account numbers and queued delivery. Never automatically retry
-- ambiguous debit/credit operations after a crash; administrator reconciliation required.
local function bankAccount(src)
 local p=player(src); if not p then return nil end
 local cid=p.PlayerData.citizenid
 MySQL.insert.await('INSERT IGNORE INTO ub_bank_accounts (citizenid) VALUES (?)',{cid})
 local id=MySQL.scalar.await('SELECT id FROM ub_bank_accounts WHERE citizenid=?',{cid})
 local current=player(src)
 if id and current and current.PlayerData.citizenid==cid then return 'UB-'..tostring(id) end
end
exports('GetBankAccount',bankAccount)
exports('TransferToAccount',function(src,number,n)
 if UBK4Ready and not UBK4Ready() then return false end
 local p=player(src)
 if not p or not valid(n) or type(number)~='string' or #number>23 then return false end
 local id=number:upper():match('^UB%-(%d+)$'); if not id then return false end
 return locked(p,p,function(cid)
  if UBK5WalletPending and UBK5WalletPending(cid) then return false end
  local recipient=MySQL.scalar.await('SELECT a.citizenid FROM ub_bank_accounts a JOIN players p ON p.citizenid=a.citizenid WHERE a.id=?',{id})
  if not recipient or recipient==cid then return false end
  local b=UBEconomyPolicy and UBEconomyPolicy.banking
  local fee=math.min(b and b.maxFee or 50,math.floor(n*(b and b.transferFee or 0.01)+0.5))
  if (not player(src) or player(src).PlayerData.citizenid~=cid) or balance(p,'bank')<n+fee then return false end
  local tx=MySQL.insert.await('INSERT INTO ub_bank_transfers (sender,recipient,amount,fee) VALUES (?,?,?,?)',{cid,recipient,n,fee})
  if not tx then return false end
  if not player(src) or player(src).PlayerData.citizenid~=cid then
   MySQL.update.await("UPDATE ub_bank_transfers SET status='rejected' WHERE id=? AND status='debiting'",{tx});return false
  end
  local confirmed,why=mutate(p,'bank',-n-fee,'ub-b3-debit:'..tx,cid)
  if not confirmed then
   if why=='not_started' then MySQL.update.await("UPDATE ub_bank_transfers SET status='rejected' WHERE id=? AND status='debiting'",{tx})end
   return false -- ambiguous: retain debiting
  end
  -- Save before publishing the credit. Qbox persistence is not an SQL transaction with this journal.
  if exports.qbx_core:Save(src)==false then return false end
  log(cid,'bank',-n-fee,'B3 transfer #'..tx,'legal')
  return MySQL.update.await("UPDATE ub_bank_transfers SET status='pending' WHERE id=? AND status='debiting'",{tx})==1
 end)
end)
local function deliver(src)
 local p=player(src); if not p then return end
 locked(p,p,function(cid)
  if UBK5WalletPending and UBK5WalletPending(cid) then return false end
  local rows=MySQL.query.await("SELECT id,amount FROM ub_bank_transfers WHERE recipient=? AND status='pending' ORDER BY id LIMIT 20",{cid})
  for _,r in ipairs(rows or {}) do
   if (not player(src) or player(src).PlayerData.citizenid~=cid) then break end
   local claimed=MySQL.update.await("UPDATE ub_bank_transfers SET status='crediting' WHERE id=? AND status='pending'",{r.id})
   if claimed==1 then
    if (not player(src) or player(src).PlayerData.citizenid~=cid) then MySQL.update.await("UPDATE ub_bank_transfers SET status='pending' WHERE id=? AND status='crediting'",{r.id}); break end
    if not mutate(p,'bank',tonumber(r.amount),'ub-b3-credit:'..r.id) then break end
    if exports.qbx_core:Save(src)==false then break end
    log(cid,'bank',tonumber(r.amount),'B3 transfer #'..r.id,'legal')
    if MySQL.update.await("UPDATE ub_bank_transfers SET status='completed' WHERE id=? AND status='crediting'",{r.id})~=1 then break end
   end
  end
  return true
 end)
end
local function deliverOnline()
 local cids,byCid={},{}
 for _,id in ipairs(GetPlayers())do
  local src=tonumber(id);local p=player(src);local cid=p and p.PlayerData.citizenid
  if type(cid)=='string' and not byCid[cid] then cids[#cids+1]=cid;byCid[cid]=src end
 end
 for i=1,#cids,32 do
  local params,marks={},{}
  for k=i,math.min(i+31,#cids)do params[#params+1]=cids[k];marks[#marks+1]='?'end
  local rows=MySQL.query.await("SELECT DISTINCT recipient FROM ub_bank_transfers WHERE status='pending' AND recipient IN ("..table.concat(marks,',')..")",params)
  if type(rows)~='table' then return end
  for _,r in ipairs(rows)do
   local src=byCid[r.recipient];local p=src and player(src)
   if p and p.PlayerData.citizenid==r.recipient then deliver(src)end
  end
 end
end
CreateThread(function()
 while true do
  Wait(10000)
  local ok,err=pcall(deliverOnline);if not ok then print('[UB K5 transfer delivery] '..tostring(err))end
 end
end)
exports('GetBankHistory',function(src)
 local p=player(src); if not p then return {} end
 local cid=p.PlayerData.citizenid
 local rows=MySQL.query.await('SELECT amount,reason,created_at FROM ub_core_money WHERE citizenid=? AND account=\'bank\' ORDER BY id DESC LIMIT 30',{cid})
 local current=player(src)
 return current and current.PlayerData.citizenid==cid and rows or {}
end)

-- G6.2: same wallet lock as all core cash mutations. Journal before provider debit.
exports('SeizePoliceCash',function(src,expectedCid,custodyId)
 if GetInvokingResource()~='ub_police' or type(expectedCid)~='string' or type(custodyId)~='number' or custodyId%1~=0 or custodyId<1 then return false end
 local p=player(src)
 if not p or p.PlayerData.citizenid~=expectedCid then return false end
 local function active()
  local current=player(src)
  return current and current.PlayerData.citizenid==expectedCid and exports.ub_police:IsActiveArrest(custodyId,src,expectedCid)==true
 end
 return locked(p,p,function(c)
  if not active() then return false end
  local row=MySQL.single.await("SELECT id FROM ub_police_custody WHERE id=? AND subject_cid=? AND active_slot=1 AND arrest_state='pending'",{custodyId,c})
  if not row or not active() then return false end
  local before=balance(p,'cash')
  if type(before)~='number' or before<0 or before%1~=0 or before>9007199254740991 then return false end
  local r=state(c,before);local n=tonumber(r.illegal)
  if not n or n<0 or n>before or n%1~=0 or not active() or balance(p,'cash')~=before then return false end
  local unknown=before-tonumber(r.legal)-n
  if n==0 then return {ok=true,amount=0,unknown=unknown} end
  local id=MySQL.insert.await([[INSERT INTO ub_police_evidence(custody_id,evidence_key,kind,item_name,quantity,before_count,created_at) VALUES(?,'cash','cash','cash',?,?,?)]],{custodyId,n,before,os.time()})
  if not tonumber(id) or tonumber(id)<1 then return false end
  local function finish(status)
   return MySQL.update.await("UPDATE ub_police_evidence SET status=?,finished_at=GREATEST(created_at,?) WHERE id=? AND status='pending'",{status,os.time(),id})==1
  end
  if not active() or balance(p,'cash')~=before then finish('rejected');return false end
  if not mutate(p,'cash',-n,'ub-arrest:'..custodyId) then finish('review');return false end
  if not active() or balance(p,'cash')~=before-n then finish('review');return false end
  r.illegal=0
  if MySQL.update.await('UPDATE ub_cash_origin SET legal=?,illegal=?,observed=? WHERE citizenid=?',{r.legal,r.illegal,before-n,c})~=1 then finish('review');return false end
  if not active() or balance(p,'cash')~=before-n then finish('review');return false end
  exports.qbx_core:Save(src)
  log(c,'cash',-n,'police seizure #'..custodyId,'illegal')
  if not finish('completed') then return false end
  return {ok=true,amount=n,unknown=unknown}
 end)
end)

-- G6.3: voluntary payment of the character's own fine from bank.
-- Debit intent precedes Qbox; SQL settlement is retriable only after confirmed debit.
exports('DebitPoliceFine',function(src,expected,id)
 if GetInvokingResource()~='ub_police' or type(expected)~='string' or type(id)~='number' or id%1~=0 or id<1 or id>9007199254740991 then return false end
 local p=player(src);if not p or p.PlayerData.citizenid~=expected then return false end
 return locked(p,p,function(c)
  local function same() local q=player(src);return q and q.PlayerData.citizenid==c end
  local row=MySQL.single.await("SELECT fine_amount,fine_state FROM ub_police_cases WHERE id=? AND subject_cid=?",{id,c})
  if not row or row.fine_state~='unpaid' or not same() then return false end
  local n=tonumber(row.fine_amount);local before=balance(p,'bank')
  if not valid(n) or before<n then return {ok=false,message='Nemaš dovoljno novca na bankovnom računu.'} end
  if MySQL.update.await("UPDATE ub_police_cases SET fine_state='debiting' WHERE id=? AND subject_cid=? AND fine_state='unpaid' AND court_state<>'pending' AND fine_amount=?",{id,c,n})~=1 then return false end
  local function status(s)return MySQL.update.await("UPDATE ub_police_cases SET fine_state=? WHERE id=? AND subject_cid=? AND fine_state='debiting'",{s,id,c})==1 end
  if not same() or balance(p,'bank')~=before then status('unpaid');return false end
  if not mutate(p,'bank',-n,'ub-fine:'..id) or not same() or balance(p,'bank')~=before-n then status('review');return false end
  local ok=pcall(function()exports.qbx_core:Save(src);log(c,'bank',-n,'police fine #'..id,'legal')end)
  if not ok then status('review');return false end
  if not status('debited') then return false end
  return {ok=true,amount=n}
 end)
end)

-- G8: only a durable NPC job receipt may credit classified illegal cash.
-- The wallet lock is shared with police seizure; uncertain provider writes are never replayed.
exports('CreditIllegalJobReward',function(src,expected,id)
 if GetInvokingResource()~='ub_jobs' or type(expected)~='string' or (type(id)~='number' or id%1~=0 or id<1 or id>9007199254740991) then return false end
 local p=player(src);if not p or p.PlayerData.citizenid~=expected then return false end
 return locked(p,p,function(c)
  local function same()local q=player(src);return q and q.PlayerData.citizenid==c end
  local function free()
   return same() and GetResourceState('ub_police')=='started' and exports.ub_police:IsPoliceJailed(src)==false and exports.ub_police:IsPoliceDetainee(src)==false
  end
  local row=MySQL.single.await("SELECT role,amount,item_state,status FROM ub_illegal_job_receipts WHERE id=? AND citizenid=?",{id,c})
  if not row or row.status~='pending' or not (row.item_state=='none' or row.item_state=='removed') or not free() or not exports.ub_core:GetIllegalSpecialization(src,row.role,false) then return false end
  local n=tonumber(row.amount);local before=balance(p,'cash')
  if not valid(n) or n>2000 or type(before)~='number' or before<0 or before%1~=0 then return false end
  local r=state(c,before)
  if not free() or balance(p,'cash')~=before then return false end
  if MySQL.update.await("UPDATE ub_illegal_job_receipts SET status='crediting' WHERE id=? AND citizenid=? AND status='pending' AND item_state IN('none','removed')",{id,c})~=1 then return false end
  if not free() or balance(p,'cash')~=before or not mutate(p,'cash',n,'ub-illegal-job:'..id) then return false end
  if not same() or balance(p,'cash')~=before+n then return false end
  r.illegal=r.illegal+n
  if MySQL.update.await('UPDATE ub_cash_origin SET legal=?,illegal=?,observed=? WHERE citizenid=?',{r.legal,r.illegal,before+n,c})~=1 then return false end
  if not same() or exports.qbx_core:Save(src)==false or not same() then return false end
  log(c,'cash',n,'ub-illegal-job:'..id,'illegal')
  if MySQL.update.await("UPDATE ub_illegal_job_receipts SET status='completed',completed_at=UNIX_TIMESTAMP() WHERE id=? AND citizenid=? AND status='crediting'",{id,c})~=1 then return false end
  return n
 end)
end)

-- G8.0.1: both player wallets locked; the server calculates exactly floor(victim cash / 4).
-- Persistent intent precedes each provider mutation; no automatic replay of ambiguous writes.
local function pickCash(n)return type(n)=='number' and n==n and n>=0 and n%1==0 and n<=9007199254740991 end
local function pickSame(src,cid)local p=player(src);return p and p.PlayerData.citizenid==cid end
local function pickFree(src,cid)
 if not pickSame(src,cid) or GetResourceState('ub_police')~='started' then return false end
 local p=player(src).PlayerData;local m=p.metadata or {};local ped=GetPlayerPed(src)
 return ped and ped~=0 and not m.isdead and not m.inlaststand and GetEntityHealth(ped)>0 and GetPlayerRoutingBucket(src)==0 and GetVehiclePedIsIn(ped,false)==0
  and exports.ub_police:IsPoliceJailed(src)==false and exports.ub_police:IsPoliceDetainee(src)==false
end
local function pickNear(src,target,a,b)
 if not pickFree(src,a) or not pickFree(target,b) then return false end
 local x,y=GetEntityCoords(GetPlayerPed(src)),GetEntityCoords(GetPlayerPed(target))
 return (x.x-y.x)^2+(x.y-y.y)^2+(x.z-y.z)^2<=4
end
exports('TransferPickpocketCash',function(src,target,expected,victim,key)
 if GetInvokingResource()~='ub_jobs' or GetConvarInt('ub_illegal_jobs_enabled',0)~=1 or src==target or expected==victim or type(expected)~='string' or type(victim)~='string' or type(key)~='string' or #key<1 or #key>100 then return false end
 local p,t=player(src),player(target)
 if not p or not t or p.PlayerData.citizenid~=expected or t.PlayerData.citizenid~=victim then return false end
 return locked(p,t,function(a,b)
  local function validPair()return pickNear(src,target,a,b) and exports.ub_core:GetIllegalSpecialization(src,'dzeparos',false)~=nil end
  if not validPair() then return false end
  local vb,ab=balance(t,'cash'),balance(p,'cash')
  if not pickCash(vb) or not pickCash(ab) then return false end
  local n=math.floor(vb/4)
  if n<1 or n>2000 or ab+n>9007199254740991 then return {ok=false,message='25% gotovine ne stane u dozvoljeni limit ili meta nema dovoljno gotovine.'}end
  local vr,ar=state(b,vb),state(a,ab)
  local l=math.min(n,vr.legal);local i=math.min(n-l,vr.illegal)
  local result=MySQL.query.await('CALL ub_player_pickpocket_prepare(?,?,?,?,?,?,?)',{key,a,b,vb,ab,l,i})
  local row=result and MySQL.single.await('SELECT id,amount,status FROM ub_player_pickpockets WHERE task_key=? AND attacker=? AND victim=?',{key,a,b})
  if not row or row.status~='reserved' or tonumber(row.amount)~=n then return false end
  local id=tonumber(row.id)
  local function step(old,new)
   return MySQL.update.await('UPDATE ub_player_pickpockets SET status=? WHERE id=? AND status=?',{new,id,old})==1
  end
  local function review()
   pcall(MySQL.update.await,"UPDATE ub_player_pickpockets SET status='review' WHERE id=? AND status IN('reserved','debiting','debited','crediting')",{id})
   return {ok=false,message='Transakcija zahtijeva provjeru administratora; ne ponavljaj.'}
  end
  local function exact(x,y)return balance(t,'cash')==x and balance(p,'cash')==y end
  if not validPair() or not exact(vb,ab) then step('reserved','rejected');return false end
  if not step('reserved','debiting') then return review()end
  if not pickNear(src,target,a,b) or not exact(vb,ab) then return review()end
  if not mutate(t,'cash',-n,'ub-pickpocket-debit:'..id) or not pickSame(target,b) or balance(t,'cash')~=vb-n then return review()end
  if MySQL.update.await('UPDATE ub_cash_origin SET legal=?,illegal=?,observed=? WHERE citizenid=?',{vr.legal-l,vr.illegal-i,vb-n,b})~=1 then return review()end
  if not pickSame(target,b) or balance(t,'cash')~=vb-n or exports.qbx_core:Save(target)==false or not pickSame(target,b) then return review()end
  log(b,'cash',-n,'player pickpocket #'..id,'unknown')
  if not step('debiting','debited') then return review()end
  if not pickSame(src,a) or not pickSame(target,b) or not exact(vb-n,ab) then return review()end
  if not step('debited','crediting') then return review()end
  if not pickSame(src,a) or balance(p,'cash')~=ab or not mutate(p,'cash',n,'ub-pickpocket-credit:'..id) or not pickSame(src,a) or balance(p,'cash')~=ab+n then return review()end
  if MySQL.update.await('UPDATE ub_cash_origin SET legal=?,illegal=?,observed=? WHERE citizenid=?',{ar.legal,ar.illegal+n,ab+n,a})~=1 then return review()end
  if not pickSame(src,a) or balance(p,'cash')~=ab+n or exports.qbx_core:Save(src)==false or not pickSame(src,a) then return review()end
  log(a,'cash',n,'player pickpocket #'..id,'illegal')
  if MySQL.update.await("UPDATE ub_player_pickpockets SET status='completed',completed_at=UNIX_TIMESTAMP() WHERE id=? AND status='crediting'",{id})~=1 then return review()end
  return {ok=true,amount=n}
 end)
end)

-- Returns are backed by an actual, completed police seizure. Offline victims receive the
-- pending credit on reconnect; classified original cash is restored without laundering.
local function deliverPickpocketReturns(src)
 local p=player(src);if not p then return end
 locked(p,p,function(cid)
  local rows=MySQL.query.await("SELECT id,amount,legal_part,illegal_part FROM ub_player_pickpocket_returns WHERE victim=? AND status='pending' ORDER BY id LIMIT 20",{cid})
  for _,r in ipairs(rows or {})do
   local n,l,i=tonumber(r.amount),tonumber(r.legal_part),tonumber(r.illegal_part)
   local before=balance(p,'cash')
   if not pickSame(src,cid) or not valid(n) or not pickCash(l) or not pickCash(i) or l+i>n or not pickCash(before) or before+n>9007199254740991 then break end
   local origin=state(cid,before)
   if not pickSame(src,cid) or balance(p,'cash')~=before then break end
   if MySQL.update.await("UPDATE ub_player_pickpocket_returns SET status='crediting' WHERE id=? AND victim=? AND status='pending'",{r.id,cid})==1 then
    local function review()pcall(MySQL.update.await,"UPDATE ub_player_pickpocket_returns SET status='review' WHERE id=? AND status='crediting'",{r.id})end
    if not pickSame(src,cid) or balance(p,'cash')~=before or not mutate(p,'cash',n,'ub-pickpocket-return:'..r.id) or not pickSame(src,cid) or balance(p,'cash')~=before+n then review();break end
    if MySQL.update.await('UPDATE ub_cash_origin SET legal=?,illegal=?,observed=? WHERE citizenid=?',{origin.legal+l,origin.illegal+i,before+n,cid})~=1 or not pickSame(src,cid) or balance(p,'cash')~=before+n or exports.qbx_core:Save(src)==false or not pickSame(src,cid) then review();break end
    log(cid,'cash',n,'police pickpocket restitution #'..r.id,'unknown')
    if MySQL.update.await("UPDATE ub_player_pickpocket_returns SET status='completed',completed_at=UNIX_TIMESTAMP() WHERE id=? AND status='crediting'",{r.id})~=1 then review();break end
    TriggerClientEvent('ox_lib:notify',src,{title='UnitedBalkan | MUP',description=('$%d ukradene gotovine vraćeno je u tvoj novčanik.'):format(n),type='success'})
   end
  end
  return true
 end)
end
CreateThread(function()
 while true do
  Wait(15000)
  local yes,n=pcall(MySQL.scalar.await,"SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ub_player_pickpocket_returns'")
  if yes and tonumber(n)==1 then
   for _,src in ipairs(GetPlayers())do
    local ok,err=pcall(deliverPickpocketReturns,tonumber(src));if not ok then print('[UB G8.0.1 returned cash] '..tostring(err))end
   end
  end
 end
end)

-- G8.4 fictional packet acquisition: debit only a durable server-created receipt.
exports('DebitIllegalSupply',function(src,expected,id)
 if GetInvokingResource()~='ub_jobs' or GetConvarInt('ub_illegal_supply_enabled',0)~=1 or type(expected)~='string' or type(id)~='number' or id%1~=0 or id<1 then return false end
 local p=player(src);if not p or p.PlayerData.citizenid~=expected then return false end
 return locked(p,p,function(c)
  local function free()
   if not pickFree(src,c) then return false end
   local g=exports.ub_core:GetIllegalSpecialization(src,'diler_droge',false);local z=exports.ub_core:GetCriminalTerritoryAt(src)
   return g and z and z.isOwn==true
  end
  local r=MySQL.single.await('SELECT amount,status FROM ub_illegal_supply_receipts WHERE id=? AND citizenid=?',{id,c})
  if not r or r.status~='reserved' or not free() then return false end
  local n=tonumber(r.amount);local before=balance(p,'cash')
  if not valid(n) or n>495 or not pickCash(before) then return false end
  if before<n then MySQL.update.await("UPDATE ub_illegal_supply_receipts SET status='rejected' WHERE id=? AND status='reserved'",{id});return false end
  local o=state(c,before)
  if not free() or balance(p,'cash')~=before then return false end
  if MySQL.update.await("UPDATE ub_illegal_supply_receipts SET status='debiting' WHERE id=? AND status='reserved'",{id})~=1 then return false end
  local function review()pcall(MySQL.update.await,"UPDATE ub_illegal_supply_receipts SET status='review' WHERE id=? AND status='debiting'",{id});return false end
  if not free() or balance(p,'cash')~=before or not mutate(p,'cash',-n,'ub-rp-supply:'..id) or not pickSame(src,c) or balance(p,'cash')~=before-n then return review()end
  local l=math.min(n,o.legal);local i=math.min(n-l,o.illegal)
  if MySQL.update.await('UPDATE ub_cash_origin SET legal=?,illegal=?,observed=? WHERE citizenid=?',{o.legal-l,o.illegal-i,before-n,c})~=1 then return review()end
  if not pickSame(src,c) or balance(p,'cash')~=before-n or exports.qbx_core:Save(src)==false or not pickSame(src,c) then return review()end
  log(c,'cash',-n,'RP supply #'..id,'unknown')
  return MySQL.update.await("UPDATE ub_illegal_supply_receipts SET status='debited' WHERE id=? AND status='debiting'",{id})==1
 end)
end)

-- I: court deposits/refunds are from/to the subject's bank, bound to a durable court row.
-- Uncertain provider writes are never replayed. The police resource settles confirmed debit in SQL.
exports('CourtBondWallet',function(src,expected,id,action)
 if GetInvokingResource()~='ub_police' or type(expected)~='string' or type(id)~='number' or id%1~=0 or id<1 or id>9007199254740991 or (action~='deposit' and action~='refund') then return false end
 local p=player(src);if not p or p.PlayerData.citizenid~=expected then return false end
 return locked(p,p,function(c)
  local function same()local q=player(src);return q and q.PlayerData.citizenid==c end
  local row=MySQL.single.await('SELECT r.bond_state,r.bond_amount,r.status,p.court_state,p.jail_active FROM ub_court_reviews r JOIN ub_police_cases p ON p.id=r.case_id WHERE r.case_id=? AND r.subject_cid=? AND p.subject_cid=?',{id,c,c})
  local deposit=action=='deposit';local initial=deposit and 'offered' or 'refundable';local phase=deposit and 'debiting' or 'refunding'
  local uncertain=deposit and 'review_debit' or 'review_refund';local done=deposit and 'debited' or 'refunded'
  if not row or row.bond_state~=initial or not same() or deposit and (row.court_state~='pending' or row.status=='final' or tonumber(row.jail_active)~=1) then return false end
  local n=tonumber(row.bond_amount);local before=balance(p,'bank')
  if not valid(n) or n<200 or n>1500 or deposit and before<n then return {ok=false,message='Nedovoljan saldo ili nevažeća kaucija.'}end
  local extra=deposit and " AND EXISTS(SELECT 1 FROM ub_police_cases WHERE id=? AND subject_cid=? AND jail_active=1 AND court_state='pending') AND status<>'final'" or ''
  local args={phase,before,id,c,initial,n};if deposit then args[#args+1]=id;args[#args+1]=c end
  if MySQL.update.await('UPDATE ub_court_reviews SET bond_state=?,bond_before=?,revision=revision+1 WHERE case_id=? AND subject_cid=? AND bond_state=? AND bond_amount=?'..extra,args)~=1 then return false end
  local function status(v)return MySQL.update.await('UPDATE ub_court_reviews SET bond_state=?,revision=revision+1 WHERE case_id=? AND subject_cid=? AND bond_state=?',{v,id,c,phase})==1 end
  if not same() or balance(p,'bank')~=before then status(initial);return false end
  local delta=deposit and -n or n
  if not mutate(p,'bank',delta,'ub-court-bond:'..id..':'..action) or not same() or balance(p,'bank')~=before+delta then status(uncertain);return false end
  local saved=pcall(function()exports.qbx_core:Save(src);log(c,'bank',delta,'court bond #'..id..' '..action,'legal')end)
  if not saved then status(uncertain);return false end
  if not status(done)then return false end
  return {ok=true,amount=n}
 end)
end)

-- J: internal only. Do not expose as a net event or resource export.
function UBAdminBankCorrection(src,cid,license,n)
 local p=player(src)
 if not p or p.PlayerData.citizenid~=cid or not UBAdminLicense or UBAdminLicense(src)~=license then return false end
 return locked(p,p,function()
  local r=MySQL.single.await("SELECT a.delta_amount,a.actor_license,a.actor_cid,a.status FROM ub_admin_actions a JOIN ub_admin_duty d ON d.session_key=a.duty_key AND d.active_slot=1 AND d.rank_no=5 AND d.license=a.actor_license AND d.citizenid=a.actor_cid WHERE a.id=? AND a.action='bankAdjust' AND a.actor_rank=5 AND a.target_cid=? AND a.target_license=? AND a.status='prepared'",{n,cid,license})
  local delta=r and tonumber(r.delta_amount)
  local function current()
   local q=player(src);return q and q.PlayerData.citizenid==cid and UBAdminLicense(src)==license and q
  end
  local function outcome(v,from)
   return MySQL.update.await('UPDATE ub_admin_actions SET status=?,updated_at=? WHERE id=? AND status=?',{v,os.time(),n,from})==1
  end
  if not r or not delta or delta%1~=0 or delta==0 or math.abs(delta)>5000 or r.actor_license==license then return false end
  local actor
  for _,s in ipairs(GetPlayers())do s=tonumber(s);local q=player(s);if q and q.PlayerData.citizenid==r.actor_cid and UBAdminLicense(s)==r.actor_license and (IsPlayerAceAllowed(s,'ub.org.head')or IsPlayerAceAllowed(s,'ub.admin.head'))then actor=s;break end end
  if not actor or not current()then outcome('failed','prepared');return false end
  local before=balance(p,'bank')
  if type(before)~='number' or before%1~=0 or before+delta<0 then outcome('failed','prepared');return false end
  if MySQL.update.await("UPDATE ub_admin_actions SET status='executing',before_amount=?,updated_at=? WHERE id=? AND status='prepared' AND target_cid=? AND target_license=? AND delta_amount=? AND EXISTS(SELECT 1 FROM ub_admin_duty d WHERE d.session_key=ub_admin_actions.duty_key AND d.active_slot=1)",{before,os.time(),n,cid,license,delta})~=1 then return false end
  local q=current();local staff=player(actor)
  if not q or balance(q,'bank')~=before or not staff or staff.PlayerData.citizenid~=r.actor_cid or UBAdminLicense(actor)~=r.actor_license or not (IsPlayerAceAllowed(actor,'ub.org.head')or IsPlayerAceAllowed(actor,'ub.admin.head'))then outcome('failed','executing');return false end
  local reason='ub-admin-correction:'..n
  if not mutate(q,'bank',delta,reason)then outcome('review','executing');return false end
  q=current();if not q or balance(q,'bank')~=before+delta then outcome('review','executing');return false end
  local saved=pcall(function()if exports.qbx_core:Save(src)==false or not current() then error('Save/identity not confirmed')end;log(cid,'bank',delta,reason,'legal')end)
  if not saved or not current() then outcome('review','executing');return false end
  return MySQL.update.await("UPDATE ub_admin_actions SET status='completed',after_amount=?,updated_at=? WHERE id=? AND status='executing'",{before+delta,os.time(),n})==1
 end)
end

-- K6: legal cash escrow in private estate safe. Other existing/unknown safe cash stays unknown.
-- Ambiguous wallet writes remain in review, with property sale and repeat safe operation blocked.
exports('EstateSafeCash',function(src,expected,propertyId,action,n)
 if GetInvokingResource()~='ub_properties' or not valid(n) or (action~='deposit' and action~='withdraw') or type(propertyId)~='number' or propertyId%1~=0 or propertyId<1 or propertyId>2147483647 then return false end
 local p=player(src);if not p or p.PlayerData.citizenid~=expected then return false end
 return locked(p,p,function(cid)
  if GetConvarInt('ub_estate_storage_enabled',0)~=1 or UBK5WalletPending(cid) or not exports.ub_properties:ValidatePropertyStorageAccess(src,propertyId,cid) then return false end
  local q=player(src);if not q or q.PlayerData.citizenid~=cid then return false end
  local before=balance(q,'cash');local r=state(cid,before)
  if action=='deposit' and r.legal<n then return false end
  if action=='withdraw' and before+n>9007199254740991 then return false end
  MySQL.query.await('CALL ub_estate_safe_prepare(?,?,?,?,?)',{propertyId,cid,action,n,os.time()})
  local op=MySQL.single.await("SELECT id,amount,action,legal_amount FROM ub_estate_safe_ops WHERE property_id=? AND citizenid=? AND active_slot=1 AND status='prepared'",{propertyId,cid})
  if not op or tonumber(op.amount)~=n or op.action~=action then return false end
  local l=tonumber(op.legal_amount)
  if not l or l<0 or l>n or l%1~=0 or action=='deposit' and l~=n then return false end
  local function finish(s)
   MySQL.query.await('CALL ub_estate_safe_finish(?,?,?)',{op.id,cid,s})
   return MySQL.scalar.await('SELECT status FROM ub_estate_safe_ops WHERE id=?',{op.id})==s
  end
  q=player(src)
  if not q or q.PlayerData.citizenid~=cid or balance(q,'cash')~=before or not exports.ub_properties:ValidatePropertyStorageAccess(src,propertyId,cid) then finish('cancelled');return false end
  local function stage(a,b)return MySQL.update.await('UPDATE ub_estate_safe_ops SET status=? WHERE id=? AND citizenid=? AND status=? AND active_slot=1',{b,op.id,cid,a})==1 end
  if not stage('prepared','executing')then return false end
  local delta=action=='deposit' and -n or n
  local changed=mutate(q,'cash',delta,'ub-estate-safe:'..op.id,cid)
  if not changed then stage('executing','review');return false end
  r.legal=r.legal+(action=='deposit' and -l or l)
  local after=player(src)
  if not after or after.PlayerData.citizenid~=cid or balance(after,'cash')~=before+delta or not save(cid,r,before+delta)then stage('executing','review');return false end
  local ok=pcall(function()if exports.qbx_core:Save(src)==false then error('save not confirmed')end;log(cid,'cash',delta,'estate safe #'..op.id,l==n and 'legal' or 'unknown')end)
  if not ok then stage('executing','review');return false end
  if not stage('executing','wallet_done')then return false end
  return finish('complete')
 end)
end)
