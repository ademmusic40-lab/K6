-- Actual traffic callbacks with deterministic framework/SQL/native fixtures.
local cb,threads,ex,events={},{},{},{}
local now,clock=1700000000,10000
os.time=function()return now end
local players={[1]={citizenid='COP'},[2]={citizenid='OWNER'},[3]={citizenid='OTHER'}}
local pos={[1]={x=0,y=0,z=0},[2]={x=2,y=0,z=0},[3]={x=0,y=0,z=0},[101]={x=2,y=0,z=0}}
local duty,allow,tracked,inside,bucket=true,true,true,false,0
local speed,driverPed,plate=0,2,'UB123'
local invId,invType=1,'trunk'
local audits,reports={},{}
local invoking
function GetInvokingResource()return invoking end
function GetGameTimer()return clock end
function GetPlayerPed(s)return players[s] and s or 0 end
function GetPlayerRoutingBucket(s)return s==1 and bucket or 0 end
function GetEntityRoutingBucket()return 0 end
function GetVehiclePedIsIn(p)return p==1 and inside and 101 or 0 end
function GetEntityHealth()return 100 end
function GetEntityCoords(e)return pos[e]end
function NetworkGetEntityFromNetworkId(n)return n==5 and 101 or 0 end
function NetworkGetNetworkIdFromEntity()return 5 end
function GetEntityType()return 2 end
function DoesEntityExist(e)return e==101 end
function GetEntitySpeed()return speed end
function GetVehicleNumberPlateText()return plate end
function GetPedInVehicleSeat()return driverPed end
function GetPlayers()return {'1','2','3'}end
function CreateThread(f)threads[#threads+1]=f end
function AddEventHandler(n,f)events[n]=f end
function Wait(n)if coroutine.running() and not select(2,coroutine.running()) then coroutine.yield() else clock=clock+n end end
function UBPoliceIsJailed()return false end
function UBPoliceCustodyRestrained()return false end
function UBPoliceInventoryReady()return true end
exports=setmetatable({
 qbx_core={GetPlayer=function(_,s)return players[s] and {PlayerData=players[s]}end},
 ub_core={IsOrganizationOnDuty=function(_,s,org,feature)return duty and allow and s==1,{id=7,kind='police',enabled=1}end,IsProtectedServiceVehicle=function()return false end},
 ub_vehicles={GetPoliceTrackedVehicle=function(_,s,n)if tracked and n==5 then return {entity=101,vin='VIN',owner='OWNER',plate='UB123',id=1}end end},
 ox_inventory={GetInventory=function(_,d)assert(d.id==(d.type=='trunk' and 'trunkUB123' or 'gloveUB123') and d.netid==5);return {type=invType,dbId=invId,items={{name='weed_bag',label='Test item',count=2,slot=1,metadata={private=true}}}}end}
},{__call=function(_,n,f)ex[n]=f end})
lib={callback={register=function(n,f)cb[n]=f end}}
json={decode=function()return {firstname='Emir',lastname='Test'}end}
local function has(q,x)return q:find(x,1,true)~=nil end
MySQL={
 scalar={await=function(q,p)if has(q,'COUNT(*)')then return 0 end;if has(q,'MAX(created_at)') then return reports[1] and reports[1].created_at end;error(q)end},
 single={await=function(q,p)
  if has(q,'MAX(expires_at)')then assert(p[2]=='VIN' and p[4]=='UB123' and p[5]=='OWNER');return {vehicle='asea',charinfo={},ub_registered_until=now+100,insured_until=now-1,stolen_id=reports[1] and reports[1].status=='active' and 1 or nil}
  elseif has(q,'SELECT ub_vin,plate') and p[1]=='UB123' and p[2]=='OWNER' then return {ub_vin='VIN',plate='UB123'}end
 end},
 insert={await=function(q,p)assert(has(q,'ub_police_traffic_log'));audits[#audits+1]=p;return #audits end},
 query={await=function(q,p)
  if has(q,'ub_player_accessories')then return {{item_name='Test dodatak'}}end
  if has(q,'ub_police_vehicle_reports')then if reports[1] and reports[1].status=='active' then return {{id=1,plate='UB123',reason=reports[1].reason}}end;return {}end
  error(q)
 end},
 update={await=function(q,p)
  if has(q,'INSERT IGNORE INTO ub_police_vehicle_reports')then
   if reports[1] and reports[1].status=='active' then return 0 end
   assert(p[4]=='OWNER');reports[1]={status='active',created_at=p[2],reason=p[1]};return 1
  elseif has(q,"status='withdrawn'")then if reports[1] and reports[1].status=='active' and p[4]=='OWNER' then reports[1].status='withdrawn';return 1 end;return 0 end;error(q)
 end}
}
dofile('resources/ub_police/config.lua');dofile('resources/ub_police/server/traffic.lua')
local function c(s,n,d)clock=clock+1000;return cb['ub_police:server:'..n](s,d)end
assert(not c(1,'trafficPlate',{net=5,reason='Kontrola'}).ok)
local thread=coroutine.create(threads[1]);assert(coroutine.resume(thread))
assert(#UBPoliceTrafficPermissions(1)==4 and #UBPoliceTrafficPermissions(2)==0)
assert(not ex.CanPoliceImpound(1,'COP'));invoking='ub_vehicles';assert(ex.CanPoliceImpound(1,'COP')==7 and not ex.CanPoliceImpound(2,'OWNER'))
assert(not c(2,'trafficPlate',{net=5,reason='Kontrola'}).ok)
local r=c(1,'trafficPlate',{net=5,reason='Kontrola'});assert(r.ok and r.vehicle.verified and r.vehicle.registered and not r.vehicle.insured and not r.vehicle.owner and not r.vehicle.vin)
tracked=false;r=c(1,'trafficPlate',{net=5,reason='Kontrola'});assert(r.ok and not r.vehicle.verified and not r.vehicle.ownerName)
tracked=true;plate='SPOOF';r=c(1,'trafficPlate',{net=5,reason='Kontrola'});assert(r.ok and not r.vehicle.verified);plate='UB123'
bucket=1;assert(not c(1,'trafficPlate',{net=5,reason='Kontrola'}).ok);bucket=0
assert(not c(3,'vehicleTheftReport',{plate='UB123',reason='RP prijava'}).ok)
assert(c(2,'vehicleTheftReport',{plate='UB123',reason='RP prijava'}).ok)
assert(not c(2,'vehicleTheftReport',{plate='UB123',reason='RP prijava'}).ok)
assert(c(1,'trafficPlate',{net=5,reason='Kontrola'}).vehicle.stolenId==1)
assert(not c(3,'vehicleTheftWithdraw',1).ok and c(2,'vehicleTheftWithdraw',1).ok)
assert(not c(2,'vehicleTheftList').ok)
local d={net=5,reason='RP pretres',kind='trunk'}
assert(c(1,'trafficSearchStart',d).ok and not c(1,'trafficSearchFinish').ok)
assert(c(1,'trafficSearchStart',d).ok);clock=clock+8000;invId=9;assert(not c(1,'trafficSearchFinish').ok)
invId=1;assert(c(1,'trafficSearchStart',d).ok);clock=clock+8000
r=c(1,'trafficSearchFinish');assert(r.ok and #r.items==1 and r.items[1].flagged and not r.items[1].metadata)
invType='glovebox';d.kind='glovebox';assert(c(1,'trafficSearchStart',d).ok);clock=clock+8000;r=c(1,'trafficSearchFinish');assert(r.ok and #r.items==2)
duty=false;assert(not c(1,'trafficRadar',{net=5,limit=50}).ok);duty=true
speed=25;assert(not c(1,'trafficRadar',{net=5,limit=900}).ok)
r=c(1,'trafficRadar',{net=5,limit=50});assert(r.ok and r.speed==90 and r.suggested=='major_speed' and audits[#audits][9]=='OWNER')
print('G6.5 traffic mock: canonical plate/owner redaction, ACL, spoof/bucket, theft ownership, timed read-only inventory, provider ID, radar evidence')
