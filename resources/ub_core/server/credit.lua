-- Server-only financial products. Pending operations require manual reconciliation.
local busy={}
local function get(src) return exports.qbx_core:GetPlayer(tonumber(src)) end
local function run(src,fn)
 local p=get(src); if not p then return false end
 local cid=p.PlayerData.citizenid
 if busy[cid] then return false end
 busy[cid]=true
 local ok,result=pcall(fn,p,cid)
 busy[cid]=nil
 if not ok then print('[ub B4] '..tostring(result)); return false end
 return result
end
local function amount(n) return type(n)=='number' and n==n and n%1==0 and n>=1 and n<=1000000 end
local function week() return math.floor((os.time()+259200)/604800) end
local function savings(cid)
 MySQL.insert.await('INSERT IGNORE INTO ub_savings (citizenid,week_id) VALUES (?,?)',{cid,week()})
 MySQL.update.await('UPDATE ub_savings SET week_id=?,paydays=0,interest_paid=0 WHERE citizenid=? AND week_id<>?', {week(),cid,week()})
 return MySQL.single.await('SELECT * FROM ub_savings WHERE citizenid=?',{cid})
end
local function pending(cid) return MySQL.scalar.await("SELECT COUNT(*) FROM ub_finance_operations WHERE citizenid=? AND status='pending'",{cid})>0 end
local function operation(src,p,cid,action,n,delta,commit)
 if pending(cid) then return false end
 local id=MySQL.insert.await('INSERT INTO ub_finance_operations (citizenid,action,amount) VALUES (?,?,?)',{cid,action,n})
 if not id then return false end
 local current=get(src)
 if not current or current.PlayerData.citizenid~=cid then MySQL.update.await("UPDATE ub_finance_operations SET status='rejected' WHERE id=?",{id}); return false end
 -- A false result may follow a partial Qbox mutation; leave pending, never retry automatically.
 if not exports.ub_core:ChangeMoney(src,'bank',delta,'B4 '..action..' #'..id,cid) then return false end
 exports.qbx_core:Save(src)
 if commit()~=1 then return false end
 MySQL.update.await("UPDATE ub_finance_operations SET status='completed' WHERE id=?",{id})
 return true
end
-- Public display-only policy, derived from the same active K4 values used by the server.
exports('GetBankingPolicy',function()
 if UBK4Ready and not UBK4Ready() then return false end
 local p=UBEconomyPolicy
 return {transferFee=p.banking.transferFee,maxFee=p.banking.maxFee,weeklyRate=p.savings.weeklyRate,interestCap=p.savings.interestCap,minPaydays=p.savings.minPaydays,tiers=p.credit.tiers}
end)
exports('GetFinancialProducts',function(src)
 return run(src,function(p,cid)
  local data={credit=MySQL.single.await('SELECT * FROM ub_credit WHERE citizenid=?',{cid}),savings=savings(cid),pending=pending(cid) or (UBK5WalletPending and UBK5WalletPending(cid))==true}
  local current=get(src);return current and current.PlayerData.citizenid==cid and data or false
 end)
end)
exports('FinancialProductAction',function(src,action,n)
 if UBK4Ready and not UBK4Ready() then return false end
 if not amount(n) then return false end
 return run(src,function(p,cid)
  if pending(cid) or (UBK5WalletPending and UBK5WalletPending(cid)) then return false end
  local policy=UBEconomyPolicy
  local bank=p.PlayerData.money.bank or 0
  if action=='loan' then
   local old=MySQL.single.await('SELECT * FROM ub_credit WHERE citizenid=?',{cid})
   if old and old.status~='paid' then return false end
   local level=exports.ub_core:GetPlayerLevelByCid(cid)
   local tier; for _,t in ipairs(policy.credit.tiers) do if level>=t[1] then tier=t end end
   local employment=MySQL.scalar.await('SELECT paydays FROM ub_job_work WHERE citizenid=?',{cid}) or 0
   if not tier or n>tier[2] or employment<policy.credit.minEmploymentPaydays then return false end
   local total=math.ceil(n*(1+tier[3])); local installment=math.ceil(total/tier[4])
   return operation(src,p,cid,action,n,n,function()
    if old then return MySQL.update.await("UPDATE ub_credit SET principal=?,remaining=?,installment=?,missed=0,status='active' WHERE citizenid=? AND status='paid'",{n,total,installment,cid}) end
    return MySQL.update.await("INSERT INTO ub_credit (citizenid,principal,remaining,installment,status) VALUES (?,?,?,?,'active')",{cid,n,total,installment})
   end)
  elseif action=='save' or action=='withdraw_savings' then
   local s=savings(cid); local d=action=='save' and n or -n
   if (d>0 and (n<policy.savings.minimum or bank<n)) or s.balance+d<0 then return false end
   return operation(src,p,cid,action,n,-d,function() return MySQL.update.await('UPDATE ub_savings SET balance=balance+? WHERE citizenid=? AND balance=?',{d,cid,s.balance}) end)
  elseif action=='repay' then
   local l=MySQL.single.await('SELECT * FROM ub_credit WHERE citizenid=?',{cid})
   if not l or l.remaining<n or bank<n or (l.status~='active' and l.status~='defaulted') then return false end
   return operation(src,p,cid,action,n,-n,function()
    local status=l.status=='defaulted' and 'defaulted' or (l.remaining==n and 'paid' or 'active')
    return MySQL.update.await('UPDATE ub_credit SET remaining=?,status=? WHERE citizenid=? AND remaining=?',{l.remaining-n,status,cid,l.remaining})
   end)
  end
  return false
 end)
end)
exports('FinancePayday',function(src,hour,expectedCid)
 if UBK4Ready and not UBK4Ready() then return false end
 return run(src,function(p,cid)
  if expectedCid~=cid or type(hour)~='number' then return false end
  if pending(cid) then return false end
  if MySQL.update.await('INSERT IGNORE INTO ub_finance_paydays (citizenid,hour_id) VALUES (?,?)',{cid,hour})~=1 then return false end
  local s=savings(cid)
  local interest=0
  if s.paydays+1>=UBEconomyPolicy.savings.minPaydays and s.interest_paid==0 then interest=math.floor(math.min(s.balance,UBEconomyPolicy.savings.interestCap)*UBEconomyPolicy.savings.weeklyRate) end
  MySQL.update.await('UPDATE ub_savings SET paydays=paydays+1,balance=balance+?,interest_paid=? WHERE citizenid=?',{interest,(interest>0 or s.interest_paid==1) and 1 or 0,cid})
  local l=MySQL.single.await("SELECT * FROM ub_credit WHERE citizenid=? AND status='active'",{cid})
  if not l then return true end
  local n=math.min(l.remaining,l.installment)
  if (p.PlayerData.money.bank or 0)<n then
   local missed=l.missed+1
   MySQL.update.await('UPDATE ub_credit SET missed=?,status=? WHERE citizenid=?',{missed,missed>=UBEconomyPolicy.credit.maxMissed and 'defaulted' or 'active',cid})
   return true
  end
  return operation(src,p,cid,'installment',n,-n,function() return MySQL.update.await('UPDATE ub_credit SET remaining=?,status=? WHERE citizenid=? AND remaining=?',{l.remaining-n,l.remaining==n and 'paid' or 'active',cid,l.remaining}) end)
 end)
end)
