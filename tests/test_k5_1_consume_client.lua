dofile('resources/ub_core/shared/business.lua');dofile('resources/ub_core/shared/business_catalog.lua');dofile('resources/ub_core/shared/consumables.lua')
local commands,events,contexts,used,out={},{},{},{},{}
local now=1000;local focused=false;local canUse=true
local rows={{name='ub_shop_water',slot=4,count=2,kind='drink',label='Voda'},{name='ub_shop_cigarettes',slot=9,count=1,kind='tobacco',label='Cigareta'}}
local inventory={{name='ub_shop_water',slot=4,count=2},{name='ub_shop_cigarettes',slot=9,count=1}}
LocalPlayer={state={isLoggedIn=true}}
function RegisterCommand(n,f)commands[n]=f end
function RegisterNetEvent(n,f)events[n]=f end
function AddEventHandler(n,f)events[n]=f end
function GetGameTimer()return now end
function IsNuiFocused()return focused end
function PlayerPedId()return 1 end
function IsEntityDead()return false end
function CreateThread()end
function AnimpostfxPlay(n)out[#out+1]='play'end
function AnimpostfxStop(n)out[#out+1]='stop'end
lib={notify=function(d)out[#out+1]=d.description end,callback={await=function(name,_,slot,item)
 if name:match('List$')then return {ok=true,items=rows}end
 assert(name:match('Check$') and (slot==4 or slot==9))
 return {ok=canUse,message='Odbijeno'}
end}}
UBUI={registerContext=function(d)contexts[d.id]=d end,showContext=function(n)out[#out+1]=n end}
exports={ox_inventory={GetPlayerItems=function()return inventory end,useSlot=function(_,s)used[#used+1]=s end}}
dofile('resources/ub_core/client/consumables.lua')
commands.koristi();assert(#contexts.ub_consume_root.options==2 and out[#out]=='ub_consume_root')
assert(contexts.ub_consume_drink.options[1].title=='Voda ×2')
contexts.ub_consume_drink.options[1].onSelect();assert(used[1]==4)
inventory[1].name='ub_shop_burger';contexts.ub_consume_drink.options[1].onSelect();assert(#used==1)
canUse=false;contexts.ub_consume_tobacco.options[1].onSelect();assert(#used==1)
canUse=true;LocalPlayer.state.invBusy=true;contexts.ub_consume_tobacco.options[1].onSelect();assert(#used==1)
LocalPlayer.state.invBusy=false;events['QBCore:Client:OnPlayerUnload']();contexts.ub_consume_tobacco.options[1].onSelect();assert(#used==1)
source=7;events['ub_core:client:rpConsumption'](15);assert(out[#out]~='play')
source=65535;events['ub_core:client:rpConsumption'](15);assert(out[#out]=='play')
events['QBCore:Client:OnPlayerUnload']();assert(out[#out]=='stop')
print('K5.1 client menu: counted current categories, selected native slot, stale check, blocked busy/request, character change and bounded server-only RP effect')
