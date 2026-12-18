dofile('resources/ub_core/shared/business.lua');dofile('resources/ub_core/shared/business_catalog.lua');dofile('resources/ub_core/shared/consumables.lua')
local defs=dofile('resources/ub_core/install/ox_inventory_items_F4.lua')
local extra=dofile('resources/ub_core/install/ox_inventory_items_K5_1.lua')
dofile('resources/ub_jobs/shared/illegal_jobs_config.lua')
for k in pairs(UBIllegalJobs.drugs)do assert(extra[k])end
for n,d in pairs(UBConsumables.rp)do assert(extra[n] and extra[n].consume==1 and extra[n].server.export=='ub_core.useRPConsumable');defs[n]=extra[n] end
defs.water={label='Water',consume=1};defs.ub_shop_umbrella={label='Umbrella',consume=0}
local cb,ex,events,out={},{},{},{}
local tick=2000;local clock=1000;os.time=function()return clock end
local p={PlayerData={citizenid='A',metadata={}}}
local inv={type='player',id=7,owner='A',items={}}
local sourceResource='ox_inventory';local detained,jailed=false,false
local function row(slot,name,count,m)inv.items[slot]={slot=slot,name=name,count=count,metadata=m or {}}end
row(1,'ub_shop_water',3);row(2,'ub_shop_burger',1);row(3,'ub_shop_cigarettes',2);row(4,'weed_bag',1)
row(5,'ub_shop_firstaid',1);row(6,'ub_shop_umbrella',1);row(7,'ub_shop_meal',1,{ubOrgLoan=9});row(8,'water',1)
exports=setmetatable({qbx_core={GetPlayer=function(_,s)return s==7 and p or nil end},
 ub_police={IsPoliceDetainee=function()return detained end,IsPoliceJailed=function()return jailed end},
 ox_inventory={Items=function(_,n)return defs[n]end,GetInventoryItems=function(_,s)assert(s==7);return inv.items end,GetSlot=function(_,s,k)assert(s==7);return inv.items[k]end}},
 {__call=function(_,n,f)ex[n]=f end})
function GetInvokingResource()return sourceResource end
function GetResourceState()return 'started'end
function GetGameTimer()return tick end
function GetPlayerPed(s)return s end
function GetEntityHealth()return 150 end
function AddEventHandler(n,f)events[n]=f end
function CreateThread()end
function TriggerClientEvent(n,s,a)out[#out+1]={n,s,a}end
lib={callback={register=function(n,f)cb[n]=f end}}
dofile('resources/ub_core/server/consumables.lua')
local list=cb['ub_core:server:consumableList']
local check=cb['ub_core:server:consumableCheck']
local function advance()tick=tick+500 end
local r=list(7);assert(r.ok and #r.items==6)
assert(not list(7).ok);advance()
assert(check(7,1,'ub_shop_water').ok);advance()
assert(not check(7,1,'weed_bag').ok);advance()
assert(not check(7,7,'ub_shop_meal').ok);advance()
detained=true;assert(not list(7).ok and not check(7,1,'ub_shop_water').ok);advance()
detained=false;jailed=true;r=list(7);assert(r.ok and #r.items==4);advance();assert(not check(7,4,'weed_bag').ok);advance()
jailed=false
local drug={name='weed_bag',consume=1}
local rp=ex.useRPConsumable
assert(rp('usingItem',drug,inv,4)==true and #out==0)
assert(not rp('usedItem',drug,inv,4) and #out==0) -- no removal
assert(rp('usingItem',drug,inv,4));inv.items[4]=nil
assert(rp('usedItem',drug,inv,4) and out[1][1]=='ub_core:client:rpConsumption' and out[1][3]==15)
assert(not rp('usedItem',drug,inv,4) and #out==2)
local cig={name='ub_shop_cigarettes',consume=1}
assert(not rp('usingItem',cig,inv,3));clock=clock+31
assert(rp('usingItem',cig,inv,3));inv.items[3].count=1;assert(rp('usedItem',cig,inv,3) and #out==3)
clock=clock+6;sourceResource='evil';assert(not rp('usingItem',cig,inv,3));sourceResource='ox_inventory'
assert(rp('usingItem',cig,inv,3));inv.items[3]=nil;p.PlayerData.citizenid='B';assert(not rp('usedItem',cig,inv,3) and #out==3)
p.PlayerData.citizenid='A';row(3,'ub_shop_cigarettes',1,{ubOrgLoan=3});assert(not rp('usingItem',cig,inv,3))
row(3,'ub_shop_cigarettes',1);assert(rp('usingItem',cig,inv,3));clock=clock+21;inv.items[3]=nil;assert(not rp('usedItem',cig,inv,3))
print('K5.1 menu: actual inventory counts, categories, jailed/detained, stale/protected slot, configured RP items, no unconsumed/replayed effects, cooldown and identity')
