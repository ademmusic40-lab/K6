-- Runtime mock: no MariaDB/FXServer native tests. Mocks receipt behavior.
local callbacks,threads,events={}, {}, {}
local positions={[1]={x=0,y=0,z=0},[2]={x=100,y=0,z=0}}
local entities={[1]=true};local current='worker';local activeJob=true
local now=1000;os.time=function()return now end
local data={route_key='wood',label='Balvani',origin='wood_base',destination='sawmill',cargo='wood',quantity=6,payout=350,model='trailerlogs',px=100,py=0,pz=0,ph=0,dx=500,dy=0,dz=0,enabled=1}
local row;local earnings=0;local stock=12;local serial=0;local requests=0
JobsConfig={List={kamiondzija={cap=1850,base={x=0,y=0,z=0}}}}
exports={qbx_core={GetPlayer=function()return {PlayerData={citizenid=current}}end}}
lib={callback={register=function(n,f)callbacks[n]=f end}}
function CreateThread(f) threads[#threads+1]=coroutine.create(f) end
function Wait() coroutine.yield() end
function AddEventHandler(n,f)events[n]=f end
function RegisterCommand()end
function GetConvarInt()return 1 end
function IsCurrentJobSession()return activeJob end
function IsServerPolice()return false end
function CheckJobLicense()return true end
function GetPlayerPed()return 11 end
function GetEntityHealth()return 100 end
function GetPlayerRoutingBucket()return 0 end
function GetEntityRoutingBucket()return 0 end
function GetVehiclePedIsIn()return 1 end
function IsPlayersJobVehicle(_,v)return v==1 end
function GetPedInVehicleSeat()return 11 end
function GetEntityModel()return 'packer' end
function joaat(x)return x end
function GetEntitySpeed()return 0 end
function DoesEntityExist(v)return entities[v] end
function GetEntityCoords(v)return positions[v] end
function IsNear2D()return true end
function GetAllVehicles()return {1} end
function CreateVehicleServerSetter()entities[2]=true;return 2 end
function SetEntityOrphanMode()end
function Entity()return {state={set=function()end}}end
function SetVehicleNumberPlateText()end
function TriggerClientEvent()end
function DeleteEntity(v)entities[v]=nil end
function GetVehicleTrailerVehicle()return true,2 end
MySQL={
 scalar={await=function(q)if q=='SELECT UUID()' then serial=serial+1;return tostring(serial) end;return earnings end},
 single={await=function(q,a) if q:find('ub_freight_routes',1,true) then return data end;if row and a[1]==row.req then return row end end},
 query={await=function(q,a)
  if q:find('CALL ub_freight_reserve',1,true) then
   if stock>=6 and earnings<1850 and (not row or row.status~='reserved') then stock=stock-6;row={req=a[1],status='reserved',paid=0} end
  elseif q:find('CALL ub_freight_complete',1,true) then
   requests=requests+1;if row.status=='reserved' then row.status='complete';row.paid=math.min(350,1850-earnings);earnings=earnings+row.paid end
  elseif q:find('CALL ub_freight_cancel',1,true) then
   if row and row.status=='reserved' and row.req==a[1] then row.status='cancelled';stock=stock+6 end
  else return {} end
 end}}
setmetatable(exports,{__call=function()end})
dofile('resources/ub_jobs/server/logistics.lua')
local function tick(i) local ok,err=coroutine.resume(threads[i]);assert(ok,err) end
tick(1);tick(2)
local function cb(n,...)return callbacks['ub_jobs:server:freight'..n](7,...)end
assert(not cb('Deliver'))
assert(cb('Claim','wood'));assert(HasActiveFreight(7));assert(stock==6)
assert(not cb('Claim','wood'))
assert(not cb('Pickup')) -- truck at depot, trailer at origin
positions[1]={x=94,y=0,z=0};assert(cb('Pickup'))
assert(not cb('Deliver')) -- position and time
for i=1,20 do
 now=now+1;positions[2]={x=100+20*i,y=0,z=0};positions[1]={x=94+20*i,y=0,z=0};tick(2)
end
assert(cb('Deliver'));assert(earnings==350 and requests==1 and row.status=='complete')
assert(not cb('Deliver'));assert(requests==1 and not HasActiveFreight(7))
positions[1]={x=0,y=0,z=0};positions[2]={x=100,y=0,z=0}
assert(cb('Claim','wood'));assert(stock==0);assert(cb('Cancel'));assert(stock==6 and earnings==350)
assert(cb('Claim','wood'));positions[1]={x=94,y=0,z=0};assert(cb('Pickup'))
now=now+1;positions[2]={x=500,y=0,z=0};positions[1]={x=494,y=0,z=0};tick(2)
assert(not HasActiveFreight(7) and stock==6 and earnings==350)
print('F7 freight mock: signed-in driver, reservation, arrival, time, travel, cancellation, teleport, replay')
