function GetConvarInt(_,default) return default end
-- Mock server/database transitions, not MariaDB or FXServer.
local V={};V.__index=V
function vector3(x,y,z)return setmetatable({x=x,y=y,z=z},V)end
function V.__sub(a,b)return vector3(a.x-b.x,a.y-b.y,a.z-b.z)end
function V.__len(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
dofile('shared_fuel.lua');dofile('shared_maintenance.lua');dofile('shared_garages.lua');dofile('shared_tuning.lua')
local cb,events,ex,threads={},{},{},{}
local clock=10000
local p={PlayerData={citizenid='owner',money={bank=5000,cash=0},license='lic',job={name='unemployed',onduty=false}}}
local cop={PlayerData={citizenid='cop',money={bank=5000,cash=0},license='lic2',job={name='police',onduty=true}}}
local players={[7]=p,[8]=cop}
local pos=vector3(-337,-136,39);local vehiclePos=vector3(-333,-136,39)
local row={id=1,ub_vin='vin-1',citizenid='owner',plate='UB1',vehicle='asea',park_x=-333,park_y=-136,park_z=39,ub_tuning_revision=0,engine_health=1000,body_health=1000,ub_fuel_litres=12,ub_mileage_km=20,state=0}
local g={id=1,garage_type='public',ub_public_key='impound_release',ub_domain='road',label='Depot',enter_x=-337,enter_y=-136,enter_z=39,ub_spawn_x=-330,ub_spawn_y=-136,ub_spawn_z=39,ub_spawn_w=90,price=0}
local g2={id=2,garage_type='small_2',property_owner='owner',ub_domain='road',label='House',enter_x=-337,enter_y=-136,enter_z=39,ub_spawn_x=-330,ub_spawn_y=-136,ub_spawn_z=39,ub_spawn_w=90}
local g3={id=3,garage_type='large_10',ub_domain='road',label='Purchase',enter_x=-337,enter_y=-136,enter_z=39,ub_spawn_x=-330,ub_spawn_y=-136,ub_spawn_z=39,ub_spawn_w=90,price=200,min_level=8}
local garages={[1]=g,[2]=g2,[3]=g3}
local exists,occupied,block,debitFail=false,false,false,false
local state={set=function(self,k,v)self[k]=v end}
local payment,impound={},{}
local tune={}
local encoded={}
local syncOwner=7
json={encode=function(t) encoded[#encoded+1]=t;return tostring(#encoded) end,decode=function(k)return encoded[tonumber(k)] end}
local forcedCount
local function no()end
function GetGameTimer()return clock end
function GetPlayerPed(src)return src end
function NetworkGetEntityOwner()return syncOwner end
function GetResourceState(r)return r=='ub_jobs' and 'started' or 'missing' end
function GetPlayerRoutingBucket()return 0 end
function GetEntityRoutingBucket()return 0 end
function GetEntityCoords(e)return e==100 and vehiclePos or e==200 and vector3(-330,-136,39) or pos end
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
 ub_jobs={CanPerformMechanicWork=function(_,src)return src==8 end},
 ub_core={CreditClassifiedCash=function(_,src,n)players[src].PlayerData.money.cash=players[src].PlayerData.money.cash+n;return true end,GetPlayerLevelByCid=function()return 8 end,RecordStateRevenue=function()return true end,ChangeMoney=function(_,src,account,amount)
  if debitFail then return false end
  local p=players[src];p.PlayerData.money.bank=p.PlayerData.money.bank+amount;return true
 end},
 ub_police={CanPoliceImpound=function(_,src,cid)return src==8 and cid=='cop' and cop.PlayerData.job.onduty and 1 or false end},
 ub_vehicles=setmetatable({},{__index=function(_,k)return function(_,...)return ex[k](...)end end}),
 qbx_vehiclekeys={GiveKeys=function()end}
},{__call=function(_,n,f)ex[n]=f end})
local function has(s,t)return s:find(t,1,true)~=nil end
local function copy(r)local out={};for k,v in pairs(r)do out[k]=v end;return out end
MySQL={
 scalar={await=function(s,a)
  if has(s,'SELECT status FROM ub_vehicle_tuning_operations') then return tune[a[1]].status end
  if has(s,'SELECT id FROM ub_vehicle_tuning_operations') then for i,j in ipairs(tune)do if j.vin==a[1] and j.status~='complete' and j.status~='cancelled' then return i end end end
  if has(s,'SELECT COUNT(*) FROM player_vehicles WHERE stored')then if forcedCount then return forcedCount end;return row.stored_garage_id==a[1] and (not a[2] or a[2]==row.citizenid) and 1 or 0 end
  if has(s,'SELECT status FROM ub_vehicle_impounds')then return impound[a[1]].status end
  if has(s,'SELECT status FROM ub_garage_payments')then return payment[a[1]].status end
  if has(s,'SELECT id FROM ub_garage_payments')then
   for i,j in ipairs(payment)do if j.status~='complete' and j.status~='cancelled' and (j.vin==a[1] or j.garage==a[1] and j.kind==a[2])then return i end end
  end
  if has(s,'SELECT id FROM ub_vehicle_impounds') and has(s,"status='pending'")then for i,j in ipairs(impound)do if j.status=='pending' then return i end end end
 end},
 single={await=function(s,a)
  if has(s,'SELECT citizenid,ub_tuning_revision') then return copy(row) end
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
  if has(s,'INSERT INTO ub_vehicle_tuning_operations')then tune[#tune+1]={vin=a[1],amount=a[5],share=a[6],revision=a[7],json=a[8],status='pending'};return #tune end
  if has(s,'INSERT INTO ub_vehicle_impounds')then impound[#impound+1]={fee=a[5],status='pending'};return #impound end
  if has(s,'INSERT INTO ub_garage_payments')then payment[#payment+1]={kind=a[1],cid=a[2],garage=a[3],vin=a[4],impound=a[5],amount=a[6],status='pending'};return #payment end
 end},
 update={await=function(s,a)
  if has(s,'UPDATE ub_vehicle_tuning_operations SET status=') then
   tune[a[1]].status=has(s,"'debit_review'") and 'debit_review' or has(s,"'debited'") and 'debited' or has(s,"'credit_review'") and 'credit_review' or has(s,"'complete'") and 'complete' or 'cancelled';return 1
  elseif has(s,'UPDATE player_vehicles v JOIN ub_vehicle_tuning_operations') then
   local j=tune[a[1]];assert(j.revision==row.ub_tuning_revision);row.ub_tuning_revision=row.ub_tuning_revision+1;row.ub_tuning_json=j.json;j.status=j.share>0 and 'applied' or 'complete';return 1
  end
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

assert(cb['ub_vehicles:server:spawnOwned'](7,'v')==5)
assert(not cb['ub_vehicles:server:tuningOpen'](8,5))
local function step()local ok,err=coroutine.resume(threads[#threads-2]);assert(ok,err)end
step()
local function open()clock=clock+1000;return cb['ub_vehicles:server:tuningOpen'](7,5)end
local function quote(o,changes,worker)clock=clock+1000;return cb['ub_vehicles:server:tuningQuote'](7,o.token,changes,worker==true)end
local function start(q)return cb['ub_vehicles:server:tuningStart'](7,q.token)end
local o=assert(open())
assert(not quote(o,{engine=99}))
assert(not quote(o,{primary=13})) -- Platinum-only paint
assert(not quote(o,{price=1}))
assert(not quote(o,{engine=-1}))
local q=assert(quote(o,{engine=2,primary=3}));assert(q.amount==1180 and q.serviceKm==107)
assert(not cb['ub_vehicles:server:tuningStart'](8,q.token))
local t=assert(start(q));assert(not start(q))
clock=clock+1000;step();assert(#tune==0 and p.PlayerData.money.bank==5000)
source=7;events['ub_vehicles:server:tuningCancel'](t.token);step();assert(#tune==0)
o=assert(open());q=assert(quote(o,{engine=2,primary=3}));t=assert(start(q))
vehiclePos=vector3(-332,-133,39);step();assert(#tune==0);vehiclePos=vector3(-333,-136,39)
o=assert(open());q=assert(quote(o,{engine=2,primary=3}));t=assert(start(q))
assert(not cb['ub_vehicles:server:garageStore'](7,2,5))
clock=clock+t.seconds*1000+500;step()
assert(tune[1].status=='complete' and row.ub_tuning_revision==1 and p.PlayerData.money.bank==3820)
assert(state.ubMaintenance.interval==107 and state.ubTuningRevision==1);step();assert(#tune==1)
local sync=assert(cb['ub_vehicles:server:tuningSync'](7,5));assert(sync.mods.engine==2 and sync.mods.primary==3)
assert(not cb['ub_vehicles:server:tuningSync'](8,5))
assert(cb['ub_vehicles:server:garageStore'](7,2,5))
assert(cb['ub_vehicles:server:garageRetrieve'](7,2,1)==5)
assert(state.ubTuningRevision==1 and state.ubMaintenance.interval==107)
clock=clock+1000;sync=assert(cb['ub_vehicles:server:tuningSync'](7,5));assert(sync.mods.engine==2)
-- move to the bay and let a real mechanic offer labour; cash is not part of the NPC payday cap.
vehiclePos=vector3(-333,-136,39)
clock=clock+1000;assert(cb['ub_vehicles:server:tuningWorker'](8,7,5))
o=assert(open());assert(o.worker==8)
q=assert(quote(o,{turbo=1},true));assert(q.amount==1500 and q.share==300)
t=assert(start(q));clock=clock+t.seconds*1000+500;step()
assert(p.PlayerData.money.bank==2320 and cop.PlayerData.money.cash==300 and row.ub_tuning_revision==2)
assert(tune[2].status=='complete')
o=assert(open());q=assert(quote(o,{brakes=1}));t=assert(start(q));debitFail=true;clock=clock+t.seconds*1000+500;step()
assert(tune[3].status=='debit_review' and row.ub_tuning_revision==2 and p.PlayerData.money.bank==2320)
assert(not open())
print('E8 mock quote validation, cancellation, movement, once-only debit, garage/reload persistence and mechanic payout passed')
