-- Actual hook/bridge code with fake Ox slots and definitions.
dofile('resources/ub_core/shared/business.lua');dofile('resources/ub_core/shared/business_catalog.lua');dofile('resources/ub_core/shared/consumables.lua')
dofile('resources/ub_inventory_limits/config.lua');dofile('resources/ub_inventory_limits/server/policy.lua')
local hook,ex,events,threads={},{},{},{}
local defs={ub_shop_water={weight=500,stack=true},ub_shop_juice={weight=330,stack=true},ub_shop_burger={weight=300,stack=true},ub_shop_sandwich={weight=250,stack=true},ub_shop_pizza={weight=350,stack=true},ub_shop_meal={weight=500,stack=true},burger={weight=200,stack=true},bread={weight=100,stack=true},water={weight=500,stack=true},juice={weight=300,stack=true},cola={weight=300,stack=true},sprunk={weight=300,stack=true},coffee={weight=300,stack=true},ub_shop_firstaid={weight=600,stack=true},firstaid={weight=500,stack=true},bandage={weight=100,stack=true},weed_bag={weight=500,stack=true},meth_bag={weight=250,stack=true},coke_bag={weight=100,stack=true},bag={weight=200,stack=false}}
local players={[1]={PlayerData={citizenid='A'}},[2]={PlayerData={citizenid='B'}}}
local inventories={[1]={},[2]={},['trunk1']={},['house1']={}}
local failHook,cleanups=nil,0
local now=1000
local function row(name,slot,n,meta)
 local d=defs[name];meta=meta or {}
 return {name=name,slot=slot,count=n,metadata=meta,weight=(d.weight+(meta.weight or 0))*n}
end
local function put(id,name,k,n,meta)local r=row(name,k,n,meta);inventories[id][k]=r;return r end
local function reset()inventories={[1]={},[2]={},trunk1={},house1={}}end
function GetResourceState()return 'started'end
function GetCurrentResourceName()return 'ub_inventory_limits'end
function GetGameTimer()now=now+1000;return now end
function TriggerClientEvent()end
function RegisterCommand()end
function CreateThread(f)threads[#threads+1]=f end
function AddEventHandler(n,f)events[n]=f end
exports=setmetatable({qbx_core={GetPlayer=function(_,s)return players[s]end},ox_inventory={
 Items=function(_,name)return defs[name]end,
 GetInventory=function(_,s)return {type='player',owner=players[s].PlayerData.citizenid}end,
 GetInventoryItems=function(_,s)return inventories[s]end,
 registerHook=function(_,n,f)hook[n]=f;if failHook==n then return nil end;return n end,
 removeHooks=function()cleanups=cleanups+1;hook={}end,
 AddItem=function(_,s,n,count,meta,slot)put(s,n,slot or 99,count,meta);return true end
}},{__call=function(_,n,f)ex[n]=f end})
dofile('resources/ub_inventory_limits/server/main.lua');threads[1]()
assert(ex.GetStatus().ready and hook.swapItems and hook.buyItem and hook.craftItem)
local function move(a,b,f,t,n,action,ft,tt)
 local x=inventories[a][f];local y=inventories[b]and inventories[b][t]or nil
 return hook.swapItems({source=1,fromInventory=a,toInventory=b,fromType=ft or(type(a)=='number' and 'player' or 'stash'),toType=tt or(type(b)=='number' and 'player' or 'stash'),fromSlot=x,toSlot=y or t,count=n,action=action})
end
for i,name in ipairs({'ub_shop_burger','ub_shop_sandwich','ub_shop_pizza','ub_shop_meal','burger'})do put(1,name,i,1)end
assert(ex.GetUsage(1).food==5 and not ex.CanAdd(1,'bread',1,{}))
assert(ex.CanAdd(1,'burger',20,{})) -- same stack, not 20 new slots
assert(not ex.CanAdd(1,'burger',1,{receipt='new'}))
assert(not ex.AddItem(1,'bread',1,{}))
put('house1','bread',1,1);assert(not move('house1',1,1,6,1,'move'))
put('house1','burger',2,2);assert(move('house1',1,2,5,1,'stack'))
assert(move('house1',1,1,5,1,'swap')) -- equal food slot trade
assert(move(1,'house1',1,3,1,'move'))
inventories[1][5].count=2;inventories[1][5].weight=400
assert(not move(1,1,5,6,1,'move')) -- splitting creates sixth food slot
assert(move(1,1,5,6,2,'move')) -- relocating entire stack does not
assert(not hook.buyItem({source=1,toInventory=1,toSlot=6,itemName='bread',count=1,metadata={}}))
assert(not hook.craftItem({source=1,recipe={name='bread',count=1}}))
reset()
for i,name in ipairs({'water','juice','cola','sprunk','coffee'})do put(1,name,i,1)end
assert(ex.GetUsage(1).drink==5 and not ex.CanAdd(1,'ub_shop_water',1,{}))
assert(ex.CanAdd(1,'ub_shop_burger',1,{})) -- separate caps
reset();put(1,'weed_bag',1,3);put(1,'meth_bag',2,2);put('trunk1','coke_bag',1,3)
assert(ex.GetUsage(1).drugs==2000 and not ex.CanAdd(1,'coke_bag',1,{}))
assert(not move('trunk1',1,1,3,1,'move','trunk','player'))
assert(move(1,'trunk1',1,2,1,'move','player','trunk'))
assert(move('trunk1','house1',1,1,3,'move','trunk','stash'))
put(2,'coke_bag',1,1);assert(not move(2,1,1,3,1,'give'))
-- A full swap replaces 500g with a full 300g stack even though payload count=1.
assert(move('trunk1',1,1,2,1,'swap','trunk','player'))
put('trunk1','weed_bag',2,5)
assert(not move('trunk1',1,2,2,1,'swap','trunk','player'))
reset();put(1,'weed_bag',1,3,{weight=100})
assert(ex.GetUsage(1).drugs==1800 and ex.CanAdd(1,'coke_bag',2,{}))
assert(not ex.CanAdd(1,'coke_bag',3,{}))
reset();put(1,'ub_shop_firstaid',1,2);put(1,'firstaid',2,1)
assert(ex.GetUsage(1).firstaid==3 and not ex.CanAdd(1,'firstaid',1,{}))
assert(ex.CanAdd(1,'bandage',20,{}))
put('house1','firstaid',1,10)
assert(not move('house1',1,1,3,1,'move'));assert(move(1,'house1',1,2,2,'move'))
assert(not hook.swapItems({source=1,fromInventory=1,toInventory='bag1',fromType='player',toType='container',fromSlot=inventories[1][1],toSlot=1,count=1,action='move'}))
-- Previously excessive stock is not deleted or trapped: allow removal, not increase.
reset();put(1,'weed_bag',1,6);assert(ex.GetUsage(1).drugs==3000)
assert(move(1,'house1',1,1,1,'move') and not ex.CanAdd(1,'coke_bag',1,{}))
-- Simultaneous capped additions into different slots cannot both pass the same snapshot.
reset();put(1,'weed_bag',1,3);put('trunk1','meth_bag',1,2);put('house1','coke_bag',1,1)
assert(move('trunk1',1,1,2,2,'move','trunk','player'))
assert(not move('house1',1,1,3,1,'move','stash','player'))
put(1,'meth_bag',2,2);assert(not move('house1',1,1,3,1,'move','stash','player'))
-- Setup failure is isolated; known UB grants fail closed and hook registration is not repeated.
events.onResourceStop('ox_inventory');failHook='buyItem';events.onResourceStart('ox_inventory')
assert(ex.GetStatus().blocked and not ex.GetStatus().ready and cleanups==1 and not ex.AddItem(1,'ub_shop_water',1,{}))
events.onResourceStart('ox_inventory');assert(cleanups==1)
events.onResourceStop('ox_inventory');failHook=nil;events.onResourceStart('ox_inventory');assert(ex.GetStatus().ready)
print('K5.1 limits: separate 5-slot caps, stacking/splitting, 2kg metadata weight, 3 aid units, external stashes, partial/full swap, give, shop, provider failure and legacy excess')
