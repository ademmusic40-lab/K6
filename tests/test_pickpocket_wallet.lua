-- Real finance bridge in isolated Lua, mock Qbox + SQL for both wallets and restitution.
local ex,threads={},{}; local caller='ub_jobs'
local ps={[1]={PlayerData={source=1,citizenid='A',money={cash=100,bank=500},metadata={}}},[2]={PlayerData={source=2,citizenid='B',money={cash=1003,bank=900},metadata={}}}}
local origins={A={legal=100,illegal=0,observed=100},B={legal=800,illegal=203,observed=1003}}
local row,returned;local allowed=true;local distance=1;local stopped=false
function GetInvokingResource()return caller end
function GetResourceState()return 'started'end
function GetConvarInt()return 1 end
function AddEventHandler()end
function CreateThread(f)threads[#threads+1]=f end
function GetPlayerPed(s)return ps[s] and s or 0 end
function GetEntityHealth()return 100 end
function GetPlayerRoutingBucket()return 0 end
function GetVehiclePedIsIn()return 0 end
function GetEntityCoords(s)return {x=s==1 and 0 or distance,y=0,z=0}end
function TriggerClientEvent()end
function Wait(ms)coroutine.yield(ms)end
function GetPlayers()return {'1','2'}end
exports=setmetatable({
 qbx_core={GetPlayer=function(_,s)return ps[s]end,
  RemoveMoney=function(_,s,a,n,why)assert(s==2 and a=='cash' and n==250 and row.status=='debiting');ps[s].PlayerData.money[a]=ps[s].PlayerData.money[a]-n;return true end,
  AddMoney=function(_,s,a,n,why)
   if why:find('ub%-pickpocket%-return:')then assert(returned.status=='crediting' and s==2 and n==250)
   else assert(row.status=='crediting' and s==1 and n==250)end
   ps[s].PlayerData.money[a]=ps[s].PlayerData.money[a]+n;return true
  end,Save=function()return true end},
 ub_core={GetIllegalSpecialization=function(_,s,j)return s==1 and j=='dzeparos' and allowed and {level=5} or nil end},
 ub_police={IsPoliceJailed=function()return stopped end,IsPoliceDetainee=function()return false end}
},{__call=function(_,n,f)ex[n]=f end})
MySQL={
 insert={await=function()return 1 end}, scalar={await=function()return 1 end},
 single={await=function(q,p)
  if q:find('FROM ub_player_pickpockets',1,true)then return row end
  return origins[p[1]]
 end},
 query={await=function(q,p)
  if q:find('CALL ub_player_pickpocket_prepare',1,true)then
   assert(#p==7 and p[2]=='A' and p[3]=='B' and p[4]==1003 and p[5]==100 and p[6]==250 and p[7]==0)
   if row then return nil end
   row={id=1,status='reserved',amount=250};return {}
  elseif q:find('ub_player_pickpocket_returns',1,true)then return p[1]=='B' and returned and returned.status=='pending' and {returned} or {} end
  error(q)
 end},
 update={await=function(q,p)
  if q:find('UPDATE ub_cash_origin SET legal=',1,true)then local o=origins[p[4]];o.legal=p[1];o.illegal=p[2];o.observed=p[3]
  elseif q:find('UPDATE ub_player_pickpockets SET status=?',1,true)then assert(row.status==p[3]);row.status=p[1]
  elseif q:find("UPDATE ub_player_pickpockets SET status='completed'",1,true)then assert(row.status=='crediting');row.status='completed'
  elseif q:find("UPDATE ub_player_pickpocket_returns SET status='crediting'",1,true)then assert(returned.status=='pending');returned.status='crediting'
  elseif q:find("UPDATE ub_player_pickpocket_returns SET status='completed'",1,true)then assert(returned.status=='crediting');returned.status='completed'
  else error(q)end;return 1
 end}
}
dofile('resources/ub_core/server/finance.lua')
local function attempt()return ex.TransferPickpocketCash(1,2,'A','B','unique')end
caller='evil';assert(not attempt());caller='ub_jobs'
distance=3;assert(not attempt());distance=1
allowed=false;assert(not attempt());allowed=true
stopped=true;assert(not attempt());stopped=false
assert(not ex.TransferPickpocketCash(1,2,'A','C','unique'))
local r=attempt();assert(r.ok and r.amount==250 and row.status=='completed')
assert(ps[1].PlayerData.money.cash==350 and ps[2].PlayerData.money.cash==753)
assert(ps[1].PlayerData.money.bank==500 and ps[2].PlayerData.money.bank==900)
assert(origins.A.illegal==250 and origins.B.legal==550 and origins.B.illegal==203)
-- Refund fixture represents actual police seizure transfer out of attacker.
ps[1].PlayerData.money.cash=100;origins.A.illegal=0;origins.A.observed=100
returned={id=1,amount=250,legal_part=250,illegal_part=0,status='pending'}
local worker=coroutine.create(threads[#threads]);assert(coroutine.resume(worker));assert(coroutine.resume(worker))
assert(ps[2].PlayerData.money.cash==1003 and origins.B.legal==800 and origins.B.illegal==203 and returned.status=='completed')
assert(coroutine.resume(worker));assert(ps[2].PlayerData.money.cash==1003)
print('G8.0.1 real wallet mock: exact quarter floor, cash only, both wallet origins, authorization, proximity, restitution and replay')
