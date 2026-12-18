-- Actual G8 callbacks with deterministic FiveM entities, inventory and SQL payout fixtures.
local callbacks,threads,events,exp={},{},{},{}
local clock,now,serial,entSerial=100000,1700000000,0,100
local player={citizenid='A',metadata={}};local target={citizenid='B',metadata={}};local targetPos={x=101,y=100,z=10};local robberLevel=5;local moved=0;local chosen='dzeparos';local period=1;local jail=false
local pos={x=100,y=100,z=10};local veh=0;local invCount=2;local entities={};local receipts={};local alerts,paid=0,0
local sites={}
for i,j in ipairs({'dzeparos','provalnik','obijac_auta','diler_droge','haker'})do
 sites[i]={id=i,role=j,label='Test '..j,x=100,y=100,z=10,w=0,drop_x=260,drop_y=100,drop_z=10,enabled=1,revision=1}
end
os.time=function()return now end
math.random=function(a,b)if b then return a end;return 1 end
function GetConvarInt()return 1 end
function GetGameTimer()return clock end
function GetPlayerPed(s)return (s==1 or s==2) and s or 0 end
function GetEntityHealth(e)return (e==1 or e==2 or entities[e]) and 100 or 0 end
function GetPlayerRoutingBucket()return 0 end
function GetVehiclePedIsIn(p)return p==1 and veh or 0 end
function GetEntityCoords(e)return e==1 and pos or e==2 and targetPos or entities[e].pos end
function GetEntityHeading()return 0 end
function GetEntitySpeed()return 0 end
function GetResourceState()return 'started'end
function GetCurrentResourceName()return 'ub_jobs'end
function GetAllVehicles()local t={};for e,v in pairs(entities)do if v.vehicle then t[#t+1]=e end end;return t end
function GetPedInVehicleSeat(v,seat)return seat==-1 and veh==v and 1 or 0 end
function DoesEntityExist(e)return entities[e]~=nil end
function DeleteEntity(e)entities[e]=nil end
function joaat(n)return n end
local function spawn(x,y,z,v)entSerial=entSerial+1;entities[entSerial]={pos={x=x,y=y,z=z},vehicle=v};return entSerial end
function CreatePed(_,_,x,y,z)return spawn(x,y,z,false)end
function CreateVehicleServerSetter(_,_,x,y,z)return spawn(x,y,z,true)end
function SetEntityOrphanMode()end
function SetVehicleDoorsLocked()end
function FreezeEntityPosition()end
function NetworkGetNetworkIdFromEntity(v)return v end
function Entity()return {state={set=function()end}}end
function Wait(ms)coroutine.yield(ms)end
function CreateThread(f)threads[#threads+1]=f end
function AddEventHandler(n,f)events[n]=f end
function TriggerClientEvent()end
function IsPlayerAceAllowed()return false end
json={encode=function()return '{}'end,decode=function()return {}end}
local function item()return invCount>0 and {slot=1,name='weed_bag',count=invCount,metadata={}} or nil end
exports=setmetatable({
 qbx_core={GetPlayer=function(_,s)return (s==1 or s==2) and {PlayerData=s==1 and player or target}end},
 ub_core={GetIllegalSpecialization=function(_,s,j)return s==1 and j==chosen and {role=j,org=5,level=robberLevel} or nil end,
 TransferPickpocketCash=function(_,s,t,a,b,k)assert(s==1 and t==2 and a=='A' and b=='B' and k);moved=moved+1;return {ok=true,amount=250}end, GetCriminalTerritoryAt=function()return {isOwn=true}end,
 CreditIllegalJobReward=function(_,s,a,id)local r=receipts[id];assert(r.status=='pending' and r.citizenid==a and (r.item_state=='none' or r.item_state=='removed'));r.status='completed';paid=paid+r.amount;return r.amount end},
 ub_police={IsPoliceJailed=function()return jail end,IsPoliceDetainee=function()return false end,CreateCrimeDispatch=function(_,s,c,k)assert(s==1 and c and k);alerts=alerts+1;return true end},
 ox_inventory={GetInventoryItems=function()return item() and {item()} or {}end,GetSlot=function()return item()end,RemoveItem=function(_,s,name,n,meta,slot)assert(name=='weed_bag' and n==1 and slot==1 and invCount>0);invCount=invCount-1;return true end},
 qbx_vehiclekeys={GiveKeys=function()return true end,RemoveKeys=function()end}
},{__call=function(_,n,f)exp[n]=f end})
lib={callback={register=function(n,f)callbacks[n]=f end}}
local function used(a,j)local c,n=0,0;for _,r in pairs(receipts)do if r.citizenid==a and r.role==j and r.period==period then c=c+1;n=n+r.amount end end;return {used_count=c,used_amount=n}end
MySQL={
 scalar={await=function(q,p)if q:find('information_schema')then return 1 elseif q:find('SELECT level',1,true)then return 3 elseif q:find('SELECT UUID',1,true)then serial=serial+1;return 'uuid-'..serial elseif q:find('COUNT(*)',1,true)then return 0 end;error(q)end},
 single={await=function(q,p)
  if q:find('AS used_count',1,true)then return used(p[1],p[2])
  elseif q:find('FROM ub_illegal_sites WHERE id',1,true)then return sites[p[1]]
  elseif q:find('WHERE task_key',1,true)then for _,r in pairs(receipts)do if r.task_key==p[1] then return r end end
  else error(q)end
 end},
 query={await=function(q,p)
  if q:find('CALL ub_illegal_job_prepare',1,true)then
   assert(#p==8);local key,a,j,site,rev,name,slot,meta=table.unpack(p)
   assert(j==chosen and sites[site].revision==rev)
   local id=#receipts+1;receipts[id]={id=id,task_key=key,citizenid=a,role=j,amount=j=='haker' and 1300 or 100,status='pending',period=period,item_state=j=='diler_droge' and 'required' or 'none'}
   return {}
  elseif q:find('FROM ub_illegal_sites',1,true)then local j=p[#p];for _,v in ipairs(sites)do if v.role==j then return {v}end end;return {}
  elseif q:find('ub_illegal_restitution_batches',1,true) then return {}
  else error(q)end
 end},
 update={await=function(q,p)
  local r=receipts[p[1]]
  if q:find("item_state='removing'",1,true) and q:find("SET item_state='removing'",1,true)then assert(r.item_state=='required');r.item_state='removing'
  elseif q:find("SET item_state='removed'",1,true)then assert(r.item_state=='removing');r.item_state='removed'
  elseif q:find("SET status='review'",1,true)then if r then r.status='review'end
  else error(q)end
  return 1
 end}
}
JobsConfig={IllegalLimits={dzeparos={cap=2000},provalnik={cap=2500},obijac_auta={cap=3500},diler_droge={cap=2500},haker={cap=4000,count=2}}}
dofile('resources/ub_jobs/shared/illegal_jobs_config.lua');dofile('resources/ub_jobs/server/illegal_jobs.lua')
local function c(n,d)clock=clock+900;now=now+1;return callbacks['ub_jobs:server:'..n](1,d)end

assert(not c('pickpocketStart',2).ok)
assert(coroutine.resume(coroutine.create(threads[2])))
local monitor=coroutine.create(threads[3]);assert(coroutine.resume(monitor))
local function tick(n)for i=1,n do clock=clock+750;now=now+1;assert(coroutine.resume(monitor))end end
robberLevel=4;assert(not c('pickpocketStart',2).ok);robberLevel=5
assert(not c('pickpocketStart',1).ok)
assert(c('pickpocketStart',2).ok);assert(not c('pickpocketFinish').ok);assert(moved==0)
targetPos={x=105,y=100,z=10};tick(1);assert(not c('pickpocketFinish').ok)
targetPos={x=101,y=100,z=10};assert(c('pickpocketStart',2).ok);tick(20)
assert(c('pickpocketFinish').ok and moved==1)
assert(not c('pickpocketFinish').ok and moved==1)
assert(c('pickpocketStart',2).ok);assert(c('pickpocketCancel').ok);assert(not c('pickpocketFinish').ok)
print('G8.0.1 actual callbacks: level, same player rejection, duration, victim movement, cancellation and player wallet handoff')
