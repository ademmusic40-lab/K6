-- F4/K5.1: entire retail catalog and actual trusted consumption callbacks.
dofile('resources/ub_core/shared/business.lua');dofile('resources/ub_core/shared/business_catalog.lua')
dofile('resources/ub_core/shared/consumables.lua')
local defs=dofile('resources/ub_core/install/ox_inventory_items_F4.lua')
local count=0
for sku,cfg in pairs(UBBusinessCatalog.retail)do
 local item=defs['ub_shop_'..sku];assert(item and item.weight==cfg.weight)
 if cfg.need or cfg.heal then assert(item.consume==1 and item.server.export=='ub_core.useRetailItem')
 elseif sku=='cigarettes' then assert(item.consume==1 and item.server.export=='ub_core.useRPConsumable')
 else assert(item.consume==0)end
 count=count+1
end
local n=0;for _ in pairs(defs)do n=n+1 end;assert(n==count and n==23)
local caller='ox_inventory';local hp=140;local out;local hooks={}
local p={PlayerData={citizenid='abc',metadata={hunger=40,thirst=60}},Functions={}}
p.Functions.SetMetaData=function(k,v)p.PlayerData.metadata[k]=v end
exports=setmetatable({qbx_core={GetPlayer=function(_,src)return src==7 and p or nil end},
 ub_police={IsPoliceDetainee=function()return false end,IsPoliceJailed=function()return false end}},{__call=function(_,n,f)hooks[n]=f end})
function GetInvokingResource()return caller end
function GetPlayerPed(src)return src end
function GetResourceState()return 'started'end
function GetEntityHealth()return hp end
function GetEntityMaxHealth()return 200 end
function SetEntityHealth(_,v)hp=v end
function TriggerClientEvent(n,src,amt)out={n,src,amt}end
function AddEventHandler()end
function CreateThread()end
lib={callback={register=function()end}}
dofile('resources/ub_core/server/consumables.lua')
dofile('resources/ub_core/server/retail_items.lua')
local inv={type='player',id=7,owner='abc',items={}}
local function item(sku,n)
 local name='ub_shop_'..sku;inv.items[1]={name=name,slot=1,count=n or 1,metadata={}}
 return {name=name,consume=1}
end
local function begin(x)return hooks.useRetailItem('usingItem',x,inv,1)end
local function finish(x)
 local r=inv.items[1];if r.count==1 then inv.items[1]=nil else r.count=r.count-1 end
 return hooks.useRetailItem('usedItem',x,inv,1)
end
local water=item('water',2);assert(begin(water)==true and p.PlayerData.metadata.thirst==60)
assert(finish(water)==true and p.PlayerData.metadata.thirst==95)
assert(hooks.useRetailItem('usedItem',water,inv,1)==false and p.PlayerData.metadata.thirst==95)
assert(begin(water) and finish(water));assert(p.PlayerData.metadata.thirst==100)
water=item('water');assert(not begin(water))
local burger=item('burger')
caller='evil';assert(not begin(burger) and p.PlayerData.metadata.hunger==40);caller='ox_inventory'
inv.owner='other';assert(not begin(burger));inv.owner='abc'
assert(begin(burger));assert(not hooks.useRetailItem('usedItem',burger,inv,1) and p.PlayerData.metadata.hunger==40)
assert(begin(burger));assert(finish(burger) and p.PlayerData.metadata.hunger==75)
local aid=item('firstaid');assert(begin(aid) and hp==140);assert(finish(aid) and hp==180)
SetEntityHealth=nil;local bandage=item('bandage');assert(begin(bandage));finish(bandage)
assert(out[1]=='ub_core:client:retailHeal' and out[2]==7 and out[3]==15)
p.PlayerData.metadata.isdead=true;assert(not begin(item('burger')))
print('F4/K5.1 item whitelist/merge, caller and character, no missing or replayed consumption, bounded needs and heal effects passed')
