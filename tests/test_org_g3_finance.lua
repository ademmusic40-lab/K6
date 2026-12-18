-- Server orchestration and authorization against fake wallet/SQL; not a MariaDB transaction test.
local callbacks,notices,commands={}, {}, {}
local orgs={
 [1]={id=1,label='MUP',kind='police',enabled=1,revision=1,balance=0,illegal_balance=0,payroll_cap=300},
 [2]={id=2,label='MC',kind='mc',enabled=1,revision=1,balance=0,illegal_balance=0,payroll_cap=200},
 [3]={id=3,label='Legal',kind='legal',enabled=1,revision=1,balance=0,illegal_balance=0,payroll_cap=200}}
local member={CHIEF={id=1,permissions=31,salary=150},LEADER={id=2,permissions=31,salary=120},NORMAL={id=2,permissions=0,salary=100},PRIVATE={id=3,permissions=31,salary=80}}
local p={
 [1]={citizenid='ADMIN',money={bank=100,cash=0}},[2]={citizenid='CHIEF',money={bank=100,cash=100}},
 [3]={citizenid='LEADER',money={bank=1000,cash=500},illegal=300},[4]={citizenid='NORMAL',money={bank=500,cash=100},illegal=0},[5]={citizenid='PRIVATE',money={bank=0,cash=0}},
 [6]={citizenid='OUTSIDE',money={bank=1000,cash=100}}}
local rows,keys={},{}
local state,reserve=500,0
local clock=360000;os.time=function()return clock end
local nextKey,walletCalls,saveCalls=0,0,0
local saveFails,changeAfterPrepare,ace=false,false,true
local function copy(o)local r={};for k,v in pairs(o) do r[k]=v end;return r end
function UBOrganizationForCid(cid)local m=member[cid];if not m then return nil,true end;local o=copy(orgs[m.id]);o.permissions=m.permissions;o.salary=m.salary;return o,true end
function IsPlayerAceAllowed(s,a)return s==1 and ace and a=='ub.org.admin'end
function UBOrganizationAuthorityRole(s,o,c)
 if not o or not p[s] or p[s].citizenid~=c then return end
 if IsPlayerAceAllowed(s,'ub.org.admin') and not o.authority_cid then return 1 end
 if o.authority_cid==c then return 3 end
end
function CreateThread()end
function AddEventHandler()end
function TriggerClientEvent(n,s,d)notices[#notices+1]=d end
lib={callback={register=function(n,f)callbacks[n]=f end}}
exports={qbx_core={GetPlayer=function(_,s)return p[s] and {PlayerData=p[s]}end,Save=function()saveCalls=saveCalls+1;return not saveFails end},
 ub_core={GetCashOrigin=function(_,s)return {illegal=p[s].illegal or 0}end,
 OrgWalletMoney=function(_,s,c,a,n,b,reason)
  if p[s].citizenid~=c then return false end
  assert(a=='bank' and b=='legal' or a=='cash' and b=='illegal')
  assert(reason:find('ub-org:',1,true));walletCalls=walletCalls+1
  if p[s].money[a]+n<0 or b=='illegal' and (p[s].illegal or 0)+n<0 then return false end
  p[s].money[a]=p[s].money[a]+n
  if b=='illegal' then p[s].illegal=(p[s].illegal or 0)+n end
  return true
 end}}
local function pending(id,c)
 local n=0;for _,r in ipairs(rows) do if ((id and r.org_id==id) or (c and r.citizenid==c)) and (r.status=='pending' or r.status=='review') then n=n+1 end end;return n
end
local function sum(id,hour,kind)
 local n=0;for _,r in ipairs(rows) do if r.org_id==id and r.hour_id==hour and r.kind==kind then n=n+r.amount end end;return n
end
local function add(k,o,c,h,kind,b,n,delta)
 assert(not keys[k]);local r={id=#rows+1,request_key=k,org_id=o.id,citizenid=c,hour_id=h,kind=kind,bucket=b,amount=n,org_delta=delta or 0,state_delta=0,reserve_amount=0,status='pending',created_at='fixture'}
 if kind=='salary' then r.salary_hour=h end
 rows[#rows+1]=r;keys[k]=r;o.revision=o.revision+1;return r
end
MySQL={
 single={await=function(q,a)
  if q:find('SELECT * FROM ub_organizations',1,true) then return orgs[a[1]] and copy(orgs[a[1]]) end
  if q:find('SELECT * FROM ub_org_finance',1,true) then return keys[a[1]] and copy(keys[a[1]]) end
  if q:find('SELECT balance,reserve_total',1,true) then return {balance=state,reserve_total=reserve} end
  error(q)
 end},
 scalar={await=function(q,a)
  if q=='SELECT UUID()' then nextKey=nextKey+1;return 'key-'..nextKey end
  if q:find('COUNT(*) FROM ub_org_finance',1,true) then if q:find('WHERE org_id=',1,true) then return pending(a[1],nil) end;return pending(nil,a[1]) end
  if q:find("kind='deposit' AND status",1,true) then local n=0;for _,r in ipairs(rows) do if r.org_id==a[1] and r.bucket==a[2] and r.kind=='deposit' and r.status~='completed' then n=n+r.amount end end;return n end
  if q:find('SUM(amount)',1,true) then return sum(a[1],a[2],q:find("kind='withdraw'",1,true) and 'withdraw' or 'salary') end
  if q=='SELECT balance FROM ub_state_budget WHERE id=1' then return state end
  if q:find('SELECT status FROM ub_org_finance',1,true) then return rows[a[1]].status end
  error(q)
 end},
 query={await=function(q,a)
  if q:find('SELECT id,citizenid,kind',1,true) then
   local out={};for _,r in ipairs(rows) do if r.org_id==a[1] and (not a[2] or r.citizenid==a[2]) then out[#out+1]=copy(r) end end;return out
  end
  if q:find('CALL ub_org_finance_prepare',1,true) then
   local k,c,id,rev,kind,b,n,h,admin=table.unpack(a);local o=orgs[id]
   assert(o.revision==rev and pending(nil,c)==0)
   local r=add(k,o,c,h,kind,b,n,0);local field=b=='legal' and 'balance' or 'illegal_balance'
   if kind=='state_grant' or kind=='state_return' then
    assert(admin==1 and o.kind=='police' and b=='legal')
    local delta=kind=='state_grant' and n or -n
    assert(state-delta>=0 and o.balance+delta>=0);state=state-delta;o.balance=o.balance+delta;r.org_delta=delta;r.state_delta=-delta;r.status='completed'
   elseif kind=='withdraw' then assert((admin==0 or admin==2 and o.authority_cid==c) and o.kind~='police' and o[field]>=n);o[field]=o[field]-n;r.org_delta=-n
   else assert(kind=='deposit' and (admin==0 or admin==2 and o.authority_cid==c)) end
   if changeAfterPrepare then p[3].citizenid='CHANGED';changeAfterPrepare=false end
   return {}
  elseif q:find('CALL ub_org_finance_finish',1,true) then
   local id,c,success=table.unpack(a);local r=rows[id];assert(r.citizenid==c and r.status=='pending')
   local o=orgs[r.org_id];o.revision=o.revision+1
   if success==1 and r.kind=='deposit' then local f=r.bucket=='legal' and 'balance' or 'illegal_balance';o[f]=o[f]+r.amount;r.org_delta=r.amount end
   r.status=success==1 and 'completed' or 'review';return {}
  elseif q:find('CALL ub_org_pay_prepare',1,true) then
   local k,c,h,id,rev,allow=table.unpack(a);local o=orgs[id];local m=member[c]
   assert(o.revision==rev and m.id==id and not keys[k])
   local n=m.salary
   if pending(nil,c)>0 or sum(id,h,'salary')+n>o.payroll_cap or o.enabled~=1 then return {} end
   local short=math.max(0,n-o.balance)
   if short>0 and o.kind~='police' then return {} end
   local extra=math.max(0,short-state);if extra>0 and allow~=1 then return {} end
   local r=add(k,o,c,h,'salary','legal',n,short-n);o.balance=o.balance+short-n;state=state+extra-short;reserve=reserve+extra;r.state_delta=-short;r.reserve_amount=extra
   return {}
  end
  error(q)
 end}}
dofile('resources/ub_core/shared/organizations.lua')
dofile('resources/ub_core/shared/organization_assets.lua')
UBEconomyPolicy={state={reserveFunding=true}}
dofile('resources/ub_core/server/organization_finance.lua')
local function c(n,s,a)return callbacks['ub_core:server:'..n](s,a)end
local function quote(s,id,mode,kind,b,n,rev)return c('orgFinanceQuote',s,{id=id,mode=mode,kind=kind,bucket=b,amount=n,revision=rev or orgs[id].revision})end
local function confirm(s,q)return c('orgFinanceConfirm',s,q.token)end
local function tx(s,id,mode,kind,b,n)local q=quote(s,id,mode,kind,b,n);assert(q.ok,q.message);local r=confirm(s,q);assert(r.ok,kind..' '..mode..' '..tostring(r.message));return q end
assert(not c('orgFinanceView',6,{id=2,mode='member'}).ok)
assert(not c('orgFinanceView',3,{id=2,mode='admin'}).ok)
local v=c('orgFinanceView',4,{id=2,mode='member'});assert(v.ok and v.data.balance==nil and not v.data.canWithdraw and v.data.canDeposit)
assert(c('orgFinanceView',3,{id=2,mode='member'}).data.balance==0)
assert(not quote(2,1,'member','withdraw','legal',1).ok)
assert(not quote(2,1,'member','deposit','illegal',1).ok)
assert(not quote(3,2,'member','salary','legal',1).ok)
assert(not quote(1,2,'admin','state_grant','legal',20).ok)
assert(not quote(1,1,'admin','state_grant','legal',501).ok)
local q=quote(1,1,'admin','state_grant','legal',200);assert(q.ok);ace=false;assert(not confirm(1,q).ok);ace=true
q=tx(1,1,'admin','state_grant','legal',200);assert(state==300 and orgs[1].balance==200 and walletCalls==0)
assert(not confirm(1,q).ok)
tx(1,1,'admin','state_return','legal',50);assert(state==350 and orgs[1].balance==150)
q=quote(3,2,'member','deposit','legal',500);assert(q.ok);assert(not confirm(4,q).ok);clock=clock+26;assert(not confirm(3,q).ok and walletCalls==0)
q=quote(3,2,'member','deposit','legal',500);orgs[2].revision=orgs[2].revision+1;assert(not confirm(3,q).ok)
tx(3,2,'member','deposit','legal',500);assert(orgs[2].balance==500 and p[3].money.bank==500)
assert(not quote(4,2,'member','withdraw','legal',1).ok and not quote(4,2,'member','deposit','illegal',1).ok)
tx(3,2,'member','deposit','illegal',200);assert(orgs[2].illegal_balance==200 and orgs[2].balance==500 and p[3].illegal==100 and p[3].money.cash==300)
tx(3,2,'member','withdraw','illegal',75);assert(orgs[2].illegal_balance==125 and p[3].illegal==175 and p[3].money.bank==500)
tx(3,2,'member','withdraw','legal',100);assert(orgs[2].balance==400 and p[3].money.bank==600)
assert(UBOrganizationPayday(3,'LEADER',100)==120 and orgs[2].balance==280 and p[3].money.bank==720 and orgs[2].illegal_balance==125)
assert(UBOrganizationPayday(3,'LEADER',100)==nil and p[3].money.bank==720)
assert(UBOrganizationPayday(4,'NORMAL',100)==0) -- cap
assert(UBOrganizationPayday(5,'PRIVATE',100)==0) -- no public subsidy
assert(UBOrganizationPayday(2,'CHIEF',100)==150 and state==350 and orgs[1].balance==0 and p[2].money.bank==250)
state=10;assert(UBOrganizationPayday(2,'CHIEF',101)==150 and state==0 and reserve==140)
q=quote(3,2,'member','withdraw','legal',50);assert(q.ok);saveFails=true
assert(not confirm(3,q).ok and rows[#rows].status=='review' and orgs[2].balance==230 and p[3].money.bank==770)
assert(not confirm(3,q).ok and not quote(3,2,'member','withdraw','legal',1).ok )
assert(quote(4,2,'member','deposit','legal',1).ok) -- another member is not frozen by the first member's review
assert(c('orgFinanceView',3,{id=2,mode='member'}).data.blocked)
-- A nonmember owner manages only the assigned organization; membership remains unchanged.
saveFails=false
orgs[2].authority_cid='OUTSIDE';orgs[2].authority_mode='private';orgs[2].revision=orgs[2].revision+1
local own=c('orgFinanceView',6,{id=2,mode='authority'})
assert(own.ok and own.data.canWithdraw and own.data.salary==nil and own.data.balance==230)
assert(not c('orgFinanceView',6,{id=1,mode='authority'}).ok and not c('orgFinanceView',6,{id=2,mode='member'}).ok)
tx(6,2,'authority','withdraw','legal',10);assert(p[6].money.bank==1010 and orgs[2].balance==220)
q=quote(6,2,'authority','withdraw','legal',5);assert(q.ok)
orgs[2].authority_cid=nil;orgs[2].authority_mode='none';orgs[2].revision=orgs[2].revision+1
assert(not confirm(6,q).ok and p[6].money.bank==1010)
orgs[1].authority_cid='OUTSIDE';orgs[1].authority_mode='delegate';orgs[1].revision=orgs[1].revision+1
own=c('orgFinanceView',6,{id=1,mode='authority'})
assert(own.ok and not own.data.canWithdraw and not own.data.canGrant and own.data.balance==0)
assert(not quote(6,1,'authority','state_grant','legal',1).ok and not quote(6,1,'authority','withdraw','legal',1).ok)
print('G3 finance mock: role and ACE scope, grant/return, bank and classified cash separation, eligibility, one-use quotes, cap, public reserve, salary replay, save uncertainty')
