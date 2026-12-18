-- Actual supply endpoints with mock NPC, inventory and wallet.
local cb,threads,events={},{},{}
local clock=100000;local serial=0;local invCount=0;local debits=0;local qty;local row;local npc=false;local caller='A';local own=true
local p={x=10,y=20,z=30}
local site={id=1,label='Fixture',x=10,y=20,z=30,w=0,item_name='weed_bag',unit_price=55,enabled=1,revision=1}
function GetConvarInt()return 1 end
function GetResourceState()return 'started'end
function GetGameTimer()return clock end
function GetPlayerPed(s)return s==1 and 1 or 0 end
function GetPlayerRoutingBucket()return 0 end
function GetEntityHealth()return 100 end
function GetVehiclePedIsIn()return 0 end
function GetEntityCoords(e)return e==1 and p or {x=10,y=20,z=30}end
function GetEntityHeading()return 0 end
function GetCurrentResourceName()return 'ub_jobs'end
function CreatePed()npc=true;return 55 end
function DoesEntityExist(e)return npc and e==55 end
function DeleteEntity()npc=false end
function SetEntityOrphanMode()end
function FreezeEntityPosition()end
function joaat(n)return n end
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()coroutine.yield()end
function AddEventHandler(n,f)events[n]=f end
lib={callback={register=function(n,f)cb[n]=f end}}
exports={
 qbx_core={GetPlayer=function(_,s)return s==1 and {PlayerData={citizenid=caller,metadata={}}}end},
 ub_core={GetIllegalSpecialization=function(_,s,j)return j=='diler_droge' and {org=1}end,GetCriminalTerritoryAt=function()return {isOwn=own}end,
 DebitIllegalSupply=function(_,s,a,id)assert(a=='A' and row.status=='reserved');row.status='debited';debits=debits+row.amount;return true end},
 ub_police={IsPoliceJailed=function()return false end,IsPoliceDetainee=function()return false end},
 ox_inventory={Items=function()return {}end,CanCarryItem=function()return true end,GetItemCount=function(_,s,i,meta,strict)assert(i=='weed_bag' and meta.ubSupplyId and strict);return invCount end,
 AddItem=function(_,s,i,n,meta)assert(row.status=='granting' and n==qty and meta.ubSupplyId==tostring(row.id));invCount=invCount+n;return true end}}
exports.ub_inventory_limits={CanAdd=function()return true end,AddItem=function(_,...)return exports.ox_inventory:AddItem(...)end}
MySQL={
 scalar={await=function(q,p)if q:find('information_schema')then return 1 elseif q:find('UUID')then serial=serial+1;return 'supply-'..serial elseif q:find('SELECT status')then return row.status end;return 0 end},
 single={await=function(q,p)if q:find('FROM ub_illegal_supply_sites')then return site elseif q:find('FROM ub_illegal_supply_receipts')then return row end;error(q)end},
 query={await=function(q,p)assert(q=='CALL ub_illegal_supply_prepare(?,?,?,?,?,?)' and #p==6 and p[2]=='A' and p[3]==1 and p[4]==1 and p[5]==1);qty=p[6];row={id=serial,item_name='weed_bag',quantity=qty,amount=qty*55,status='reserved'};return {}end},
 update={await=function(q,p)if q:find("SET status='granting'")then assert(row.status=='debited');row.status='granting' elseif q:find("SET status='completed'")then assert(row.status=='granting');row.status='completed' elseif q:find("SET status='review'")then row.status='review' else error(q)end;return 1 end}
}
dofile('resources/ub_jobs/shared/illegal_jobs_config.lua');dofile('resources/ub_jobs/server/illegal_supply.lua')
assert(coroutine.resume(threads[1]))
local function c(n,d)clock=clock+900;return cb['ub_jobs:server:'..n](1,d)end
local function tick(n)for i=1,n do clock=clock+750;assert(coroutine.resume(threads[1]))end end
own=false;assert(not c('supplyStart',{id=1,qty=2}).ok);own=true
assert(not c('supplyStart',{id=1,qty=6}).ok);assert(c('supplyStart',{id=1,qty=2}).ok and npc)
assert(not c('supplyFinish').ok);p.x=100;tick(1);assert(not npc and not c('supplyFinish').ok and debits==0)
p.x=10;assert(c('supplyStart',{id=1,qty=2}).ok);tick(14)
assert(c('supplyFinish').ok and row.status=='completed' and invCount==2 and debits==110 and not npc)
assert(not c('supplyFinish').ok and invCount==2)
print('G8.4 supply actual callbacks: own territory, bounded quantity, real NPC lifecycle, progress, exact debit claim, unique inventory metadata and repeat rejection')
