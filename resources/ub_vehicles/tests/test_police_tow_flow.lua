function GetConvarInt(_,default) return default end
-- Mock server/database transitions, not MariaDB or FXServer.
local V={};V.__index=V
function vector3(x,y,z)return setmetatable({x=x,y=y,z=z},V)end
function V.__sub(a,b)return vector3(a.x-b.x,a.y-b.y,a.z-b.z)end
function V.__len(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
dofile('shared_fuel.lua');dofile('shared_maintenance.lua');dofile('shared_garages.lua');dofile('shared_tuning.lua')
local cb,events,ex,threads={},{},{},{}
local clock=10000
local p={PlayerData={citizenid='owner',money={bank=500},license='lic',job={name='unemployed',onduty=false}}}
local cop={PlayerData={citizenid='cop',money={bank=500},license='lic2',job={name='police',onduty=true}}}
local players={[7]=p,[8]=cop}
local pos=vector3(0,0,0);local vehiclePos=vector3(4,0,0)
local row={id=1,ub_vin='vin-1',citizenid='owner',plate='UB1',vehicle='asea',park_x=4,park_y=0,park_z=0,engine_health=1000,body_health=1000,ub_fuel_litres=12,ub_mileage_km=20,state=0}
local g={id=1,garage_type='public',ub_public_key='impound_release',ub_domain='road',label='Depot',enter_x=0,enter_y=0,enter_z=0,ub_spawn_x=7,ub_spawn_y=0,ub_spawn_z=0,ub_spawn_w=90,price=0}
local g2={id=2,garage_type='small_2',property_owner='owner',ub_domain='road',label='House',enter_x=0,enter_y=0,enter_z=0,ub_spawn_x=7,ub_spawn_y=0,ub_spawn_z=0,ub_spawn_w=90}
local g3={id=3,garage_type='large_10',ub_domain='road',label='Purchase',enter_x=0,enter_y=0,enter_z=0,ub_spawn_x=7,ub_spawn_y=0,ub_spawn_z=0,ub_spawn_w=90,price=200,min_level=8}
local garages={[1]=g,[2]=g2,[3]=g3}
local exists,occupied,block,debitFail=false,false,false,false
players[9]={PlayerData={citizenid='tow',money={bank=0}}}
UBGarage.tow.enabled=true
local state={set=function(self,k,v)self[k]=v end}
local payment,impound={},{}
local forcedCount
local function no()end
function GetGameTimer()return clock end
function GetPlayerPed(src)return src end
function GetPlayerRoutingBucket()return 0 end
function GetEntityRoutingBucket()return 0 end
function GetEntityCoords(e)return e==100 and vehiclePos or e==200 and vector3(7,0,0) or pos end
function DoesEntityExist(e)return e==100 and exists or e==200 and block or e==7 or e==8 end
function GetVehiclePedIsIn()return 0 end
function GetPedInVehicleSeat(v,seat)return occupied and seat==0 and 9 or 0 end
function GetEntitySpeed()return 0 end
function GetEntityHealth()return 100 end
function GetIsVehicleEngineRunning()return false end
function GetAllVehicles()local r={};if exists then r[#r+1]=100 end;if block then r[#r+1]=200 end;return r end
function GetPlayers()return {'7','8'}end
function CreateVehicleServerSetter(_,_,x,y,z)exists=true;vehiclePos=vector3(x,y,z);return 100 end
function DeleteEntity(e)if e==100 then exists=false end end
function NetworkGetNetworkIdFromEntity()return 5 end
function NetworkGetEntityFromNetworkId(n)return n==5 and exists and 100 or 0 end
function Entity(e)return {state=e==100 and state or {}}end
function GetVehicleNumberPlateText(e)return e==100 and row.plate or 'OTHER' end
function GetHashKey()return 123 end
SetVehicleNumberPlateText=no;SetEntityOrphanMode=no
function RegisterNetEvent(n,f)events[n]=f end
AddEventHandler=no;RegisterCommand=no;TriggerClientEvent=no
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()coroutine.yield()end
lib={callback={register=function(n,f)cb[n]=f end}}
exports=setmetatable({
 qbx_core={GetPlayer=function(_,src)return players[src]end},
 ub_core={GetPlayerLevelByCid=function()return 8 end,RecordStateRevenue=function()return true end,ChangeMoney=function(_,src,account,amount)
  if debitFail then return false end
  local p=players[src];p.PlayerData.money.bank=p.PlayerData.money.bank+amount;return true
 end},
 ub_jobs={GetPoliceTowWorker=function(_,src,net)if src==9 and net==6 and block then return {cid='tow',entity=200,cap=1100,pay=220}end end},
 ub_police={CanPoliceImpound=function(_,src,cid)return src==8 and cid=='cop' and cop.PlayerData.job.onduty and 1 or false end},
 ub_vehicles=setmetatable({},{__index=function(_,k)return function(_,...)return ex[k](...)end end}),
 qbx_vehiclekeys={GiveKeys=function()end}
},{__call=function(_,n,f)ex[n]=f end})
local function has(s,t)return s:find(t,1,true)~=nil end
local function copy(r)local out={};for k,v in pairs(r)do out[k]=v end;return out end
MySQL={
 scalar={await=function(s,a)
  if has(s,'SELECT COUNT(*) FROM player_vehicles WHERE stored')then if forcedCount then return forcedCount end;return row.stored_garage_id==a[1] and (not a[2] or a[2]==row.citizenid) and 1 or 0 end
  if has(s,'SELECT status FROM ub_vehicle_impounds')then return impound[a[1]].status end
  if has(s,'SELECT status FROM ub_garage_payments')then return payment[a[1]].status end
  if has(s,'SELECT id FROM ub_garage_payments')then
   for i,j in ipairs(payment)do if j.status~='complete' and j.status~='cancelled' and (j.vin==a[1] or j.garage==a[1] and j.kind==a[2])then return i end end
  end
  if has(s,'SELECT id FROM ub_vehicle_impounds') and has(s,"status='pending'")then for i,j in ipairs(impound)do if j.status=='pending' then return i end end end
 end},
 single={await=function(s,a)
  if has(s,'FROM ub_garages g')then return garages[a[1]] end
  if has(s,'FROM ub_garages WHERE ub_public_key')then return g end
  if has(s,'FROM player_vehicles v') and has(s,'JOIN ub_vehicle_impounds')then
   if not row.ub_impound_id or row.id~=a[1] or row.citizenid~=a[2] then return end
   local r=copy(row);local i=impound[r.ub_impound_id];r.fee=i.fee;r.impound_status=i.status;return r
  end
  if has(s,'FROM player_vehicles WHERE id=') then
   if row.id==a[1] and row.citizenid==a[2] and row.stored_garage_id==a[3] and not row.ub_impound_id then return copy(row) end
  elseif has(s,'FROM player_vehicles WHERE citizenid=')then
   if a[1]==row.citizenid then return copy(row) end
  elseif has(s,'FROM player_vehicles WHERE ub_vin=')then return copy(row) end
 end},
 query={await=function(s,a)return {}end},
 insert={await=function(s,a)
  if has(s,'INSERT INTO ub_vehicle_impounds')then impound[#impound+1]={fee=a[5],status='pending'};return #impound end
  if has(s,'INSERT INTO ub_garage_payments')then payment[#payment+1]={kind=a[1],cid=a[2],garage=a[3],vin=a[4],impound=a[5],amount=a[6],status='pending'};return #payment end
 end},
 update={await=function(s,a)
  if has(s,'UPDATE player_vehicles v JOIN ub_garages')then row.stored_garage_id=a[1];row.state=1
  elseif has(s,'SET stored_garage_id=NULL,state=0')then row.stored_garage_id=nil;row.state=0;row.park_x=a[1];row.park_y=a[2];row.park_z=a[3]
  elseif has(s,'UPDATE player_vehicles SET ub_fuel_litres=')then row.ub_fuel_litres=a[1];row.ub_mileage_km=a[2]
  elseif has(s,'UPDATE player_vehicles v JOIN ub_vehicle_impounds')then
   if has(s,'JOIN ub_garage_payments')then
    local j=payment[a[1]];impound[j.impound].status='released';j.status='complete';row.ub_impound_id=nil;row.stored_garage_id=j.garage;row.state=1
   else row.ub_impound_id=a[1];row.state=2;impound[a[1]].status='held' end
  elseif has(s,'UPDATE ub_garages g JOIN ub_garage_payments')then local j=payment[a[1]];j.status='complete';garages[j.garage].owner=j.cid
  elseif has(s,'UPDATE ub_garage_payments SET status=')then
   local j=payment[a[1]]
   j.status=has(s,"'debited'")and 'debited' or has(s,"'debit_review'")and 'debit_review' or 'cancelled'
  end
  return 1
 end}
}
dofile('server/catalog.lua');dofile('../ub_core/shared/business.lua');dofile('../ub_core/shared/job_companies.lua');dofile('../ub_core/shared/business_catalog.lua');dofile('server/business_supply.lua');dofile('server/business_retail.lua');dofile('server/business_npc.lua');dofile('server/job_companies.lua');dofile('server/commerce.lua')

local q,earnings,paid=nil,1000,0
local upd,single,scalar,query=MySQL.update.await,MySQL.single.await,MySQL.scalar.await,MySQL.query.await
MySQL.scalar.await=function(s,a)
 if has(s,'FROM ub_police_tows') then return q and q.active_slot==1 and q.id or nil end
 return scalar(s,a)
end
MySQL.single.await=function(s,a)
 if has(s,'FROM ub_police_tows')then
  if not q or q.id~=a[1]then return nil end
  if has(s,"status='open'") then return q.status=='open' and copy(q) or nil end
  if has(s,"status='completed'") then return q.status=='completed' and {reward=q.reward} or nil end
  return q.worker_cid==a[2] and q.status==a[3] and copy(q) or nil
 end
 return single(s,a)
end
MySQL.query.await=function(s,a)
 if has(s,'CALL ub_police_tow_finish')then
  assert(q.status=='loaded' and a[2]=='tow' and a[3]==1100 and a[4]==220 and impound[q.impound_id].status=='transport')
  q.reward=math.min(a[4],a[3]-earnings);earnings=earnings+q.reward;paid=paid+1;q.status='completed';q.active_slot=nil;impound[q.impound_id].status='held';return {}
 end
 if has(s,'FROM ub_police_tows')then return {}end
 return query(s,a)
end
MySQL.update.await=function(s,a)
 if has(s,'INSERT IGNORE INTO ub_police_tows')then
  if q and q.active_slot then return 0 end
  q={id=1,status='open',active_slot=1,vin=row.ub_vin,owner_cid=row.citizenid,plate=row.plate,org_id=a[1],officer_cid=a[2],reason=a[3],x=a[4],y=a[5],z=a[6],expires_at=a[8]};return 1
 elseif has(s,"SET status='assigned'")then
  if not q or q.status~='open' then return 0 end
  q.worker_cid=a[1];q.status='assigned';return 1
 elseif has(s,'JOIN ub_police_tows q')then
  assert(q.status=='assigned' and impound[a[3]].status=='pending')
  q.status='loaded';q.impound_id=a[3];impound[a[3]].status='transport';row.ub_impound_id=a[3];row.state=2;return 3
 elseif has(s,'UPDATE ub_police_tows')then return 0
 end
 return upd(s,a)
end
assert(cb['ub_vehicles:server:spawnOwned'](7,'v')==5)
local sweep=threads[#threads-1];assert(coroutine.resume(sweep));assert(coroutine.resume(sweep))
local function c(n,src,...)clock=clock+1000;return cb['ub_vehicles:server:'..n](src,...)end
assert(not c('policeTowRequest',7,5,'Neovlasten zahtjev').ok)
occupied=true;assert(not c('policeTowRequest',8,5,'Parking violation').ok);occupied=false
assert(c('policeTowRequest',8,5,'Parking violation').ok)
assert(not c('policeTowRequest',8,5,'Parking violation').ok)
assert(not cb['ub_vehicles:server:impoundVehicle'](8,5,'Parking violation'))
assert(not c('towClaim',7,6,1).ok)
block=true
assert(c('towClaim',9,6,1).ok)
assert(not c('towClaim',9,6,1).ok)
assert(not c('towDeliver',9,6,1).ok)
assert(c('towLoadBegin',9,6,1).ok)
assert(not c('towLoadFinish',9,6,1).ok)
clock=clock+10000
assert(c('towLoadFinish',9,6,1).ok)
assert(q.status=='loaded' and row.state==2 and not exists and impound[q.impound_id].status=='transport')
assert(not cb['ub_vehicles:server:impoundQuote'](7,1))
assert(c('towDeliver',9,6,1).ok)
assert(paid==1 and earnings==1100 and q.reward==100 and impound[q.impound_id].status=='held')
assert(not c('towDeliver',9,6,1).ok and paid==1)
assert(cb['ub_vehicles:server:impoundQuote'](7,1))
print('G6.5 tow mock: ACL and empty target, one request/worker, no direct bypass, timed load, transport blocks release, capped payday and no duplicate reward')
