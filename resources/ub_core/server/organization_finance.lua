-- G3 finance. Internal wallet mutations are never retried after a durable claim.
-- SQL owns balances, treasury transfers, salary cap, receipt uniqueness and audit.
local C=UBOrgConfig
local F=C.finance
local quotes,busy={},{}
local function player(src)
 local p=exports.qbx_core:GetPlayer(src)
 return p and p.PlayerData
end
local function cid(src)
 local p=player(src);return p and C.text(p.citizenid,1,50) and p.citizenid or nil
end
local function fail(s)return {ok=false,message=s or 'Finansijska radnja nije potvrđena. Osvježi i provjeri evidenciju.'}end
local function ok(s)return {ok=true,message=s}end
local function safe(fn)
 local good,r=pcall(fn);if not good then print('[UB G3 finance] '..tostring(r));return fail() end;return r
end
local function guard(actor,fn)
 if busy[actor] then return fail('Finansijska radnja je već u toku.') end
 busy[actor]=true;local r=safe(fn);busy[actor]=nil;return r
end
local function same(src,actor)return cid(src)==actor end
local function scope(src,mode,id)
 local actor=cid(src)
 if not actor or not C.int(id,1,2147483647) then return end
 if mode=='admin' then
  local org=MySQL.single.await('SELECT * FROM ub_organizations WHERE id=?',{id})
  local role=UBOrganizationAuthorityRole(src,org,actor)
  if role==1 or role==2 then return actor,org,true,role end
 elseif mode=='authority' then
  local org=MySQL.single.await('SELECT * FROM ub_organizations WHERE id=?',{id})
  if org and same(src,actor) and org.authority_cid==actor and (org.authority_mode=='delegate' or org.authority_mode=='private') then
   org.permissions=31
   return actor,org,false,3
  end
 elseif mode=='member' then
  local org,read=UBOrganizationForCid(actor)
  if read and org and tonumber(org.id)==id and same(src,actor) then return actor,org,false,0 end
 end
end
local function financeRight(org)
 return ((tonumber(org.permissions) or 0)&C.permissions.finance)~=0
end
local function canDo(org,isAdmin,kind,bucket,amount)
 if bucket~='legal' and bucket~='illegal' then return false end
 if bucket=='illegal' and C.legal[org.kind] then return false end
 if isAdmin then
  return C.public[org.kind] and bucket=='legal' and C.int(amount,1,F.maxStateTransfer)
   and (kind=='state_return' or kind=='state_grant' and tonumber(org.enabled)==1)
 end
 if not C.int(amount,1,F.maxMemberTransfer) or tonumber(org.enabled)~=1 then return false end
 return kind=='deposit' or kind=='withdraw' and financeRight(org) and not C.public[org.kind]
end
local function ledgerRow(key)
 return MySQL.single.await('SELECT * FROM ub_org_finance WHERE request_key=?',{key})
end
local function pending(actor)
 return tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM ub_org_finance WHERE citizenid=? AND status IN('pending','review')",{actor})) or 1
end
local function reservedDeposits(id,bucket)
 return tonumber(MySQL.scalar.await("SELECT COALESCE(SUM(amount),0) FROM ub_org_finance WHERE org_id=? AND bucket=? AND kind='deposit' AND status IN('pending','review')",{id,bucket})) or F.maxBucket
end
local function walletAvailable(src,actor,bucket,n)
 local p=player(src);if not p or p.citizenid~=actor then return false end
 if bucket=='legal' then return tonumber(p.money and p.money.bank or 0)>=n end
 local origin=exports.ub_core:GetCashOrigin(src)
 return same(src,actor) and type(origin)=='table' and (tonumber(origin.illegal) or 0)>=n
end
local function precheck(src,actor,org,kind,bucket,n)
 local bal=tonumber(bucket=='legal' and org.balance or org.illegal_balance) or 0
 if pending(actor)>0 then return false,'Postoji neriješena finansijska radnja. Obrati se administratoru.' end
 if kind=='deposit' then
  if bal+reservedDeposits(org.id,bucket)+n>F.maxBucket then return false,'Kasa je puna.' end
  if not walletAvailable(src,actor,bucket,n) then return false,'Nemaš dovoljno odgovarajućih sredstava.' end
 elseif kind=='withdraw' or kind=='state_return' then
  if bal<n then return false,'Nema dovoljno sredstava u kasi.' end
  if kind=='withdraw' then
   local used=tonumber(MySQL.scalar.await("SELECT COALESCE(SUM(amount),0) FROM ub_org_finance WHERE org_id=? AND hour_id=? AND kind='withdraw'",{org.id,math.floor(os.time()/3600)})) or F.maxHourlyWithdrawal
   if used+n>F.maxHourlyWithdrawal then return false,'Dosegnut je limit isplate organizacije za ovaj sat.' end
  end
 elseif kind=='state_grant' then
  local state=tonumber(MySQL.scalar.await('SELECT balance FROM ub_state_budget WHERE id=1'))
  if not state or state<n then return false,'Državni budžet nema dovoljno sredstava.' end
  if bal+reservedDeposits(org.id,bucket)+n>F.maxBucket then return false,'Kasa je puna.' end
 end
 if not same(src,actor) then return false,'Karakter se promijenio.' end
 return true
end
lib.callback.register('ub_core:server:orgFinanceView',function(src,d)
 if type(d)~='table' then return fail() end
 return safe(function()
  local actor,org,isAdmin,role=scope(src,d.mode,d.id)
  if not actor then return fail('Nemaš pristup finansijama organizacije.') end
  local full=isAdmin or financeRight(org)
  local rows
  if full then rows=MySQL.query.await('SELECT id,citizenid,kind,bucket,amount,org_delta,state_delta,reserve_amount,status,created_at FROM ub_org_finance WHERE org_id=? ORDER BY id DESC LIMIT 40',{org.id})
  else rows=MySQL.query.await('SELECT id,citizenid,kind,bucket,amount,org_delta,state_delta,reserve_amount,status,created_at FROM ub_org_finance WHERE org_id=? AND citizenid=? ORDER BY id DESC LIMIT 30',{org.id,actor}) end
  local hour=math.floor(os.time()/3600)
  local paid=tonumber(MySQL.scalar.await('SELECT COALESCE(SUM(amount),0) FROM ub_org_finance WHERE org_id=? AND salary_hour=?',{org.id,hour})) or 0
  local state=isAdmin and C.public[org.kind] and MySQL.single.await('SELECT balance,reserve_total FROM ub_state_budget WHERE id=1') or nil
  local blocked=pending(actor)>0
  local reviewCount=full and (tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM ub_org_finance WHERE org_id=? AND status IN('pending','review')",{org.id})) or 0) or nil
  local check,newer,adminAgain,newRole=scope(src,d.mode,d.id)
  if check~=actor or not newer or adminAgain~=isAdmin or newRole~=role or tonumber(newer.revision)~=tonumber(org.revision) then return fail('Stanje se promijenilo. Osvježi meni.') end
  local data={id=tonumber(org.id),revision=tonumber(org.revision),label=org.label,kind=org.kind,enabled=tonumber(org.enabled)==1,mode=d.mode,salary=d.mode=='member' and tonumber(org.salary) or nil,canDeposit=not isAdmin and tonumber(org.enabled)==1,canWithdraw=not isAdmin and tonumber(org.enabled)==1 and full and not C.public[org.kind],canGrant=isAdmin and C.public[org.kind] and tonumber(org.enabled)==1 or false,canReturn=isAdmin and C.public[org.kind] or false,blocked=blocked,rows=rows or {}}
  if full then
   data.balance=tonumber(org.balance);data.illegalBalance=not C.legal[org.kind] and tonumber(org.illegal_balance) or nil
   data.paid=paid;data.cap=tonumber(org.payroll_cap);data.state=state
   data.reviewCount=reviewCount
  end
  return {ok=true,data=data}
 end)
end)
lib.callback.register('ub_core:server:orgFinanceQuote',function(src,d)
 if type(d)~='table' or not C.int(d.revision,1,9007199254740991) then return fail('Neispravan zahtjev.') end
 return safe(function()
  local actor,org,isAdmin,role=scope(src,d.mode,d.id)
  if not actor or tonumber(org.revision)~=d.revision or not canDo(org,isAdmin,d.kind,d.bucket,d.amount) then return fail('Radnja nije dozvoljena ili je stanje promijenjeno.') end
  local available,reason=precheck(src,actor,org,d.kind,d.bucket,d.amount)
  if not available then return fail(reason) end
  local key=MySQL.scalar.await('SELECT UUID()')
  if not C.text(key,1,100) then return fail('Nije moguće pripremiti transakciju.') end
  local current,newer,newAdmin,newRole=scope(src,d.mode,d.id)
  if current~=actor or not newer or newAdmin~=isAdmin or newRole~=role or tonumber(newer.revision)~=d.revision or not canDo(newer,isAdmin,d.kind,d.bucket,d.amount) then return fail('Stanje se promijenilo.') end
  quotes[actor]={key=key,src=src,org=d.id,rev=d.revision,mode=d.mode,role=role,kind=d.kind,bucket=d.bucket,amount=d.amount,expires=os.time()+F.quoteSeconds}
  return {ok=true,token=key,amount=d.amount,bucket=d.bucket,kind=d.kind,expires=F.quoteSeconds}
 end)
end)
local function finishWallet(src,actor,row)
 local id=tonumber(row.id);local amount=tonumber(row.amount)
 if not C.int(id,1,9007199254740991) or not C.int(amount,1,50000) or row.citizenid~=actor or row.status~='pending' then return false end
 local debit=row.kind=='deposit'
 if not debit and row.kind~='withdraw' and row.kind~='salary' then return false end
 local a=row.bucket=='legal' and 'bank' or 'cash'
 local posted=false
 if same(src,actor) then
  local good,r=pcall(function()
   local n=debit and -amount or amount
   if not exports.ub_core:OrgWalletMoney(src,actor,a,n,row.bucket,'ub-org:'..id) then return false end
   if not same(src,actor) then return false end
   local saved=exports.qbx_core:Save(src)
   return saved~=false and same(src,actor)
  end)
  posted=good and r==true
 end
 -- No refund or retry for uncertain wallet/save results, leave reserved money or unposted deposit for review.
 local result=MySQL.query.await('CALL ub_org_finance_finish(?,?,?)',{id,actor,posted and 1 or 0})
 if result==nil or result==false then return false end
 local final=MySQL.scalar.await('SELECT status FROM ub_org_finance WHERE id=?',{id})
 return posted and final=='completed'
end
lib.callback.register('ub_core:server:orgFinanceConfirm',function(src,token)
 local actor=cid(src)
 if not actor or not C.text(token,1,100) then return fail('Neispravna potvrda.') end
 return guard(actor,function()
  local q=quotes[actor]
  if not q or q.key~=token or q.src~=src or q.expires<=os.time() then return fail('Ponuda je istekla ili nije važeća.') end
  quotes[actor]=nil
  local current,org,isAdmin,role=scope(src,q.mode,q.org)
  if current~=actor or not org or role~=q.role or tonumber(org.revision)~=q.rev or not canDo(org,isAdmin,q.kind,q.bucket,q.amount) then return fail('Ovlasti ili stanje su promijenjeni.') end
  local available,reason=precheck(src,actor,org,q.kind,q.bucket,q.amount)
  if not available then return fail(reason) end
  local finalActor,finalOrg,finalAdmin,finalRole=scope(src,q.mode,q.org)
  if finalActor~=actor or not finalOrg or finalRole~=role or finalAdmin~=isAdmin or tonumber(finalOrg.revision)~=q.rev then return fail('Sesija ili nadležnost promijenjena.') end
  local result=MySQL.query.await('CALL ub_org_finance_prepare(?,?,?,?,?,?,?,?,?)',{q.key,actor,q.org,q.rev,q.kind,q.bucket,q.amount,math.floor(os.time()/3600),isAdmin and (role==2 and 3 or 1) or (q.mode=='authority' and 2 or 0)})
  if result==nil or result==false then return fail() end
  local row=ledgerRow(q.key)
  if not row or row.citizenid~=actor or tonumber(row.org_id)~=q.org or tonumber(row.amount)~=q.amount or row.kind~=q.kind or row.bucket~=q.bucket then return fail() end
  if q.kind=='state_grant' or q.kind=='state_return' then
   return row.status=='completed' and ok('Prijenos između državnog budžeta i organizacije evidentiran.') or fail()
  end
  if not finishWallet(src,actor,row) then return fail('Transakcija je zaustavljena radi provjere. Nemoj je ponavljati.') end
  return ok(('Transakcija $%d evidentirana.'):format(q.amount))
 end)
end)
-- Only called from the claimed core payday, never a client event/export.
function UBOrganizationPayday(src,actor,hour)
 if not same(src,actor) or not C.int(hour,0,9007199254740991) then return nil end
 if busy[actor] then return nil end
 local r=guard(actor,function()
  local org,read=UBOrganizationForCid(actor)
  if not read then return fail('Registar nedostupan.') end
  if not org or tonumber(org.enabled)~=1 or tonumber(org.salary)<=0 or tonumber(org.payroll_cap)<=0 then return {ok=true,amount=0} end
  local key='salary:'..actor..':'..tostring(hour)
  local before=ledgerRow(key)
  -- Never re-execute a previously claimed wallet credit, even if completed.
  if before then return fail('Plata već ima trajnu evidenciju.') end
  if not same(src,actor) then return fail() end
  local result=MySQL.query.await('CALL ub_org_pay_prepare(?,?,?,?,?,?)',{key,actor,hour,tonumber(org.id),tonumber(org.revision),UBEconomyPolicy.state.reserveFunding==true and 1 or 0})
  if result==nil or result==false then return fail() end
  local row=ledgerRow(key)
  if not row then
   if same(src,actor) then TriggerClientEvent('ox_lib:notify',src,{title='Organizacija',description='Plata nije isplaćena: limit, sredstva ili stanje organizacije.',type='inform'}) end
   return {ok=true,amount=0}
  end
  if row.kind~='salary' or row.bucket~='legal' or tonumber(row.salary_hour)~=hour or tonumber(row.org_id)~=tonumber(org.id) or not finishWallet(src,actor,row) then return fail('Org plata zahtijeva provjeru.') end
  return {ok=true,amount=tonumber(row.amount)}
 end)
 return r and r.ok and r.amount or nil
end
AddEventHandler('playerDropped',function()
 local src=source
 for a,q in pairs(quotes) do if q.src==src then quotes[a]=nil end end
end)
CreateThread(function()
 while true do Wait(30000);local now=os.time();for a,q in pairs(quotes) do if q.expires<=now then quotes[a]=nil end end end
end)
