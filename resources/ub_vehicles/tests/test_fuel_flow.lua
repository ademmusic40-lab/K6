function GetConvarInt(_,default) return default end
-- Mocked FiveM/Qbox/SQL flow: verifies Lua state-machine behavior, not actual SQL or natives.
local V={};V.__index=V
function vector3(x,y,z) return setmetatable({x=x,y=y,z=z},V) end
function V.__sub(a,b) return vector3(a.x-b.x,a.y-b.y,a.z-b.z) end
function V.__len(a) return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z) end
dofile('shared_fuel.lua');dofile('shared_maintenance.lua');dofile('shared_garages.lua');dofile('shared_tuning.lua')
local clock=0
local cb,events,threads,ex,results={},{},{},{},{}
local p={PlayerData={citizenid='char1',money={bank=100},license='lic'}}
local pos=vector3(49.4,2778.8,58)
local vehiclePos=pos
local motor=false
local row={ub_vin='vehicle-vin',citizenid='char1',plate='UB1',vehicle='asea',park_x=pos.x,park_y=pos.y,park_z=pos.z,engine_health=1000,body_health=1000,ub_fuel_litres=10}
local stock=50;local journal={};local can={units=0};local debitFail=false
local state={set=function(self,k,v)self[k]=v end}
local function no()end
function GetGameTimer()return clock end
function GetPlayerPed()return 1 end
function GetPlayerRoutingBucket()return 0 end
function GetEntityRoutingBucket()return 0 end
function GetEntityCoords(e)return e==100 and vehiclePos or pos end
function DoesEntityExist(e)return e==100 or e==1 end
function GetVehiclePedIsIn()return 0 end
function GetPedInVehicleSeat()return 0 end
function GetEntitySpeed()return 0 end
function GetEntityHealth()return 100 end
function GetIsVehicleEngineRunning()return motor end
function GetAllVehicles()return {} end
function CreateVehicleServerSetter()return 100 end
function NetworkGetNetworkIdFromEntity()return 5 end
function NetworkGetEntityFromNetworkId(n)return n==5 and 100 or 0 end
function Entity()return {state=state} end
function GetHashKey()return 123 end
SetVehicleNumberPlateText=no;SetEntityOrphanMode=no
function RegisterNetEvent(n,f)events[n]=f end
AddEventHandler=no;RegisterCommand=no
function TriggerClientEvent(n,src,...)
 if n=='ub_vehicles:client:fillResult2' then results[#results+1]={...} end
end
function CreateThread(f) threads[#threads+1]=coroutine.create(f) end
function Wait()coroutine.yield()end
lib={callback={register=function(n,f)cb[n]=f end}}
exports=setmetatable({
 qbx_core={GetPlayer=function()return p end},
 ub_core={ChangeMoney=function(_,src,account,amount)
  if debitFail then return false end
  p.PlayerData.money.bank=p.PlayerData.money.bank+amount;return true
 end},
 ub_vehicles=setmetatable({},{__index=function(_,k)return function(_,...)return ex[k](...)end end})
},{__call=function(_,n,f)ex[n]=f end})
local function has(s,t)return s:find(t,1,true)~=nil end
MySQL={
 scalar={await=function(s,a)
  if has(s,'SELECT citizenid FROM player_vehicles') then return row.citizenid end
  if has(s,'SELECT stock FROM ub_fuel_stock') then return stock end
  if has(s,'SELECT status FROM ub_fuel_operations') then return journal[a[1]].status end
  if has(s,'SELECT id FROM ub_fuel_operations') then
   for i,j in ipairs(journal) do if j.status~='complete' and j.status~='cancelled' and (j.cid==a[1] or j.vin==a[1]) then return i end end
  end
 end},
 single={await=function(s,a)
  if has(s,'player_vehicles')then return row end
  if has(s,'ub_fuel_cans')then return can end
 end},
 insert={await=function(s,a)
  if has(s,'INSERT INTO ub_fuel_operations')then journal[#journal+1]={cid=a[1],vin=a[2],station=a[3],kind=a[4],mode=a[5],units=a[6],amount=a[7],status='pending'};return #journal end
  return 0
 end},
 update={await=function(s,a)
  if has(s,"SET status='cancelled'")then journal[a[1]].status='cancelled'
  elseif has(s,"SET status='debited'")then journal[a[1]].status='debited'
  elseif has(s,"SET status='debit_review'")then journal[a[1]].status='debit_review'
  elseif has(s,"UPDATE ub_fuel_operations o JOIN")then
   local j=journal[has(s,'SET c.units=') and a[1] or a[2]]
   if j.mode=='vehicle' then row.ub_fuel_litres=a[1];stock=stock-j.units
   elseif j.mode=='can' then can.units=can.units+j.units;can.fuel=j.kind;stock=stock-j.units
   else row.ub_fuel_litres=a[1];can.units=can.units-j.units end
   j.status='complete'
  elseif has(s,'UPDATE player_vehicles SET ub_fuel_litres=') then row.ub_fuel_litres=a[1] end
  return 1
 end}
}
dofile('server/catalog.lua');dofile('../ub_core/shared/business.lua');dofile('../ub_core/shared/job_companies.lua');dofile('../ub_core/shared/business_catalog.lua');dofile('server/business_supply.lua');dofile('server/business_retail.lua');dofile('server/business_npc.lua');dofile('server/job_companies.lua');dofile('server/commerce.lua')
assert(cb['ub_vehicles:server:spawnOwned'](7,'v')==5)
local function resumeFuel()
 local ok,err=coroutine.resume(threads[3]);assert(ok,err)
end
resumeFuel()
local function quote(mode,kind)
 clock=clock+1000
 return cb['ub_vehicles:server:fuelQuote2'](7,mode,5,kind)
end
local function start(q,n)return cb['ub_vehicles:server:startFill2'](7,q.token,n)end
local function finish(q)
 clock=clock+q.seconds*1000+250;resumeFuel()
 return results[#results]
end
local q=assert(quote('vehicle'));assert(q.current==10 and q.max==35)
assert(not start(q,36))
q=assert(quote('vehicle'))
local s=assert(start(q,10))
assert(p.PlayerData.money.bank==100 and stock==50)
assert(not start(q,10))
assert(finish(s)[2]==true)
assert(stock==40 and row.ub_fuel_litres==20 and p.PlayerData.money.bank==85)
assert(not start(q,10))
q=assert(quote('vehicle'));s=assert(start(q,5))
source=7;events['ub_vehicles:server:cancelFill2'](s.token)
assert(results[#results][2]==false and p.PlayerData.money.bank==85 and stock==40)
q=assert(quote('vehicle'));s=assert(start(q,5));motor=true
resumeFuel();assert(results[#results][2]==false);motor=false
q=assert(quote('can','petrol'));s=assert(start(q,5));assert(finish(s)[2]==true)
assert(can.units==5 and stock==35 and p.PlayerData.money.bank==77)
assert(not quote('can','diesel'))
q=assert(quote('transfer'));s=assert(start(q,2));assert(finish(s)[2]==true)
assert(can.units==3 and row.ub_fuel_litres==22 and stock==35 and p.PlayerData.money.bank==77)
q=assert(quote('vehicle'));s=assert(start(q,2));debitFail=true
assert(finish(s)[2]==false)
assert(journal[#journal].status=='debit_review' and stock==35 and row.ub_fuel_litres==22)
assert(not quote('vehicle'))
print('E5.2 mocked flow tests passed')
