local cb,hook,handlers,ex,threads={},{},{},{},{}
local cid='OWNER';local access=true;local data,items,loaded=nil,{},false
local clock=0;local caller='ub_vehicles'
function GetGameTimer()clock=clock+1000;return clock end
function GetConvarInt()return 1 end
function GetResourceState()return 'started'end
function GetInvokingResource()return caller end
function GetCurrentResourceName()return 'ub_properties'end
function RegisterCommand()end
function AddEventHandler(n,f)handlers[n]=f end
function CreateThread(f)threads[#threads+1]=f end
function UBPropertyStorageAccess(_,id,expected)
 if access and id==1 and expected==cid and cid=='OWNER'then return {id=1,label='House',safe_cash=0,safe_gold=0,safe_diamonds=0},{point={x=1,y=2,z=3}}end
end
local registered=false
exports=setmetatable({qbx_core={GetPlayer=function()return {PlayerData={citizenid=cid,money={cash=100}}}end},ub_inventory_limits={GetStatus=function()return {ready=true}end},ub_core={EstateSafeCash=function()return true end},ox_inventory={
 registerHook=function(_,n,f)hook[n]=f;return n end,
 RegisterStash=function(_,name,_,slots,weight)assert(name=='ub_house_stash_1' and slots==100 and weight==1000000);registered=true end,
 forceOpenInventory=function(_,_,_,name)assert(registered);loaded=true;return name end,
 Items=function()return {name='water'}end,
 GetInventories=function()return loaded and {ub_house_stash_1=true}or {}end,
 GetInventoryItems=function()return items end,
 RemoveInventory=function()loaded=false end,
}},{__call=function(_,n,f)ex[n]=f end})
local tracked=false;local pending=false;local changed
MySQL={insert={await=function()tracked=true;return 1 end},scalar={await=function(q)
 if q:find('information_schema.COLUMNS')then return 3 end
 if q:find('ub_estate_safe_ops')then return pending and 1 or nil end
 if q:find('ub_estate_storage')then return tracked and 1 or nil end
end},single={await=function()return {gold_grams=0,diamonds=0}end},query={await=function(q)if q:find('ox_inventory')then return data and {{data=data}} or {}end;return {}end},update={await=function(q,args)changed=q;return 2 end}}
json={decode=function(s)return s=='[]' and {} or {{name='water'}}end}
lib={callback={register=function(n,f)cb[n]=f end}}
dofile('resources/ub_properties/server/house_safe.lua');threads[1]()
local open=cb['ub_properties:server:houseStorageOpen']
assert(ex.IsEstateStorageEmpty(1))
access=false;assert(not open(4,1).ok);access=true
assert(open(4,1).ok and loaded)
assert(hook.openInventory({inventoryId='ub_house_stash_1'})==false)
local move={source=4,fromInventory=4,fromType='player',toInventory='ub_house_stash_1',toType='stash',fromSlot={name='water'},action='move'}
assert(hook.swapItems(move));move.fromSlot.metadata={documentId=1};assert(not hook.swapItems(move));move.fromSlot.metadata=nil
access=false;assert(not hook.swapItems(move));access=true
items={{name='water'}};assert(not ex.IsEstateStorageEmpty(1));items={};data='[water]';assert(not ex.IsEstateStorageEmpty(1));data='[]';assert(ex.IsEstateStorageEmpty(1))
pending=true;assert(not ex.IsEstateStorageEmpty(1));pending=false
local safe=cb['ub_properties:server:houseSafeMove'];assert(safe(4,1,'gold','deposit',10).ok and changed:find('UPDATE ub_properties p JOIN ub_players_meta',1,true))
assert(not safe(4,1,'gold','deposit',-10).ok);access=false;assert(not safe(4,1,'cash','withdraw',10).ok)
print('K6 estate mock: owner and session, direct-open denied, lease movement, protected documents, nonempty/pending sale protection, atomic metals')
