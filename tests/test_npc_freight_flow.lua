-- F7.1 runtime simulation. SQL is mocked, not a MariaDB transaction test.
local callbacks,threads,events={}, {}, {}
local positions={[1]={x=0,y=0,z=0},[2]={x=100,y=0,z=0}}
local entities={[1]=true};local now=1000;os.time=function()return now end
local enabled=true;local earnings=0;local stock=12;local serial=0;local row,last,cancelAt
local a={route_key='npc_mail',contract_type='npc',label='Pošta',origin='npc_sender',destination='npc_customer',cargo='mail',quantity=1,payout=320,model='trailers2',px=100,py=0,pz=0,ph=0,dx=500,dy=0,dz=0,enabled=1}
local b={route_key='npc_machinery',contract_type='npc',label='Mašine',origin='npc_sender',destination='npc_customer',cargo='machinery',quantity=1,payout=430,model='trflat',px=150,py=0,pz=0,ph=0,dx=550,dy=0,dz=0,enabled=1}
local real={route_key='wood',contract_type='stock',label='Drvo',origin='wood_base',destination='sawmill',cargo='wood',quantity=6,payout=350,model='trailerlogs',px=200,py=0,pz=0,ph=0,dx=600,dy=0,dz=0,enabled=1,stock=12,free_qty=100,taken=0}
local all={[a.route_key]=a,[b.route_key]=b,wood=real}
JobsConfig={List={kamiondzija={cap=1850,base={x=0,y=0,z=0}}}}
exports={qbx_core={GetPlayer=function()return {PlayerData={citizenid='worker'}}end}}
lib={callback={register=function(n,f)callbacks[n]=f end}}
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()coroutine.yield()end
function AddEventHandler(n,f)events[n]=f end
function RegisterCommand()end
function GetConvarInt(k)if k=='ub_logistics_npc_enabled' then return enabled and 1 or 0 end;return 1 end
function IsCurrentJobSession()return true end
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
function GetAllVehicles()local list={1};if entities[2] then list[#list+1]=2 end;return list end
function CreateVehicleServerSetter(_,_,x,y,z)entities[2]=true;positions[2]={x=x,y=y,z=z};return 2 end
function SetEntityOrphanMode()end
function Entity()return {state={set=function()end}}end
function SetVehicleNumberPlateText()end
function TriggerClientEvent()end
function DeleteEntity(v)entities[v]=nil end
function GetVehicleTrailerVehicle()return true,2 end
local function cd()return cancelAt and math.max(0,60-(now-cancelAt)) or 0 end
math.random=function(n)assert(n>=1);return 1 end
MySQL={
 scalar={await=function(q)
  if q=='SELECT UUID()' then serial=serial+1;return tostring(serial) end
  if q:find('TIMESTAMPDIFF',1,true) then return cd() end
  if q:find('SELECT route_key',1,true) then return last end
  return earnings
 end},
 single={await=function(q,p)
  if q:find('ub_freight_routes',1,true) then local r=all[p[1]];if r and r.contract_type=='stock' then return r end end
  if row and p[1]==row.req then return row end
 end},
 query={await=function(q,p)
  if q:find('SELECT r.*',1,true) then
   local result={};for _,r in ipairs({a,b}) do if r.enabled==1 and (not row or row.status~='reserved' or row.key~=r.route_key) then result[#result+1]=r end end;return result
  elseif q:find('SELECT r.route_key',1,true) then return {real}
  elseif q:find('CALL ub_freight_reserve',1,true) then
   local r=assert(all[p[3]]);if earnings>=1850 or (row and row.status=='reserved') then return end
   if r.contract_type=='npc' then if cd()>0 then return end;last=r.route_key else if stock<6 then return end;stock=stock-6 end
   row={req=p[1],status='reserved',paid=0,key=r.route_key,kind=r.contract_type,payout=r.payout}
  elseif q:find('CALL ub_freight_complete',1,true) then
   if row.status=='reserved' and earnings<1850 then row.status='complete';row.paid=math.min(row.payout,1850-earnings);earnings=earnings+row.paid end
  elseif q:find('CALL ub_freight_cancel',1,true) then
   if row and row.status=='reserved' then row.status='cancelled';if row.kind=='npc' then cancelAt=now else stock=stock+6 end end
  else return {} end
 end}}
setmetatable(exports,{__call=function()end})
dofile('resources/ub_jobs/server/logistics.lua')
local function tick(i)local ok,err=coroutine.resume(threads[i]);assert(ok,err)end
tick(1);tick(2)
local function cb(n,...)return callbacks['ub_jobs:server:freight'..n](7,...)end
local menu=assert(cb('Menu'));assert(#menu.routes==1 and menu.npc.available==2 and menu.npc.minPay==320 and menu.npc.maxPay==430)
assert(not cb('Claim','npc_machinery')) -- client cannot select premium NPC route
enabled=false;assert(not cb('Claim','npc_random'));enabled=true
assert(cb('Claim','npc_random'));assert(row.key==a.route_key and stock==12)
assert(not cb('Claim','wood')) -- shared active slot/runtime
assert(not cb('Deliver'));assert(cb('Cancel'));assert(stock==12 and earnings==0)
assert(not cb('Claim','npc_random'));assert(cb('Menu').npc.cooldown==60)
-- Stock mode remains available during the NPC-specific cooldown.
assert(cb('Claim','wood'));assert(stock==6);assert(cb('Cancel'));assert(stock==12)
now=now+61;earnings=1700
assert(cb('Claim','npc_random'));assert(row.key==b.route_key and stock==12) -- no immediate repeat
positions[1]={x=144,y=0,z=0};assert(cb('Pickup'));assert(not cb('Deliver'))
for i=1,20 do now=now+1;positions[2]={x=150+20*i,y=0,z=0};positions[1]={x=144+20*i,y=0,z=0};tick(2)end
assert(cb('Deliver'));assert(row.paid==150 and earnings==1850 and stock==12)
assert(not cb('Deliver'));assert(not cb('Claim','npc_random'))
assert(cb('Menu').remaining==0)
print('F7.1 NPC mock: random server selection, explicit-key rejection, no repeat, toggle, independent stock, cooldown, shared limit, replay')
