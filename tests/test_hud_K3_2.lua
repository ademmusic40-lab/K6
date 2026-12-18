-- Production HUD client with mocked FiveM/KVP/NUI. No FXServer claim.
local commands,keys,callbacks,threads,messages,kvp={}, {}, {}, {}, {}, {}
local now,veh,class,paused,focus=0,0,0,false,false
local engine=757
local state={ubFuelPercent=52.5,fuel=99,ubFuelKind='electric'}
function RegisterCommand(n,f)commands[n]=f end
function RegisterKeyMapping(n,_,_,k)keys[n]=k end
function RegisterNetEvent()end
function AddEventHandler()end
function RegisterNUICallback(n,f)callbacks[n]=f end
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait(n)coroutine.yield(n)end
function GetResourceKvpString(k)return kvp[k]end
function SetResourceKvp(k,v)kvp[k]=v end
function SendNUIMessage(m)messages[#messages+1]=m end
function GetGameTimer()return now end
function PlayerPedId()return 1 end
function PlayerId()return 1 end
function IsPauseMenuActive()return paused end
function IsNuiFocused()return focus end
function SetNuiFocus(v)focus=v end
function GetVehiclePedIsIn()return veh end
function GetVehicleClass()return class end
function GetPedInVehicleSeat()return 1 end
function GetVehicleFuelLevel()return 15 end
function GetVehicleEngineHealth()return engine end
function GetEntitySpeed()return 20 end
function GetPedArmour()return 15 end
function GetPlayerWantedLevel()return 3 end
function Entity()return {state=state}end
LocalPlayer={state={isLoggedIn=true,seatbelt=true}}
QBX={PlayerData={metadata={hunger=81,thirst=38},money={cash=250,bank=2500}}}
exports=setmetatable({ub_core={GetPlayerMeta=function()return {level=10,respect=15}end}},{__call=function()end})
lib={notify=function()end}
local function loadHud()threads={};dofile('resources/ub_hud/client/main.lua');assert(#threads==5);assert(keys.novac=='F7')end
local function cycle()
 local ok,e=coroutine.resume(threads[5]);assert(ok,e);return messages[#messages]
end
local function payload()local m=cycle();assert(m.type=='hud');return m.data end
local function option(k,v,expected)
 local r;callbacks.hudSettings({key=k,value=v},function(a)r=a end);assert(r.ok==expected)
end
loadHud()
local d=payload();assert(d.moneyVisible==false and d.hp==nil and d.wanted==3 and d.hunger==81 and d.thirst==38 and d.armor==15)
commands.novac();assert(messages[#messages].type=='moneyVisibility');assert(payload().moneyVisible)
now=9999;assert(payload().moneyVisible);now=10000;assert(not payload().moneyVisible)
commands.novac();now=17000;commands.novac();now=26999;assert(payload().moneyVisible);now=27000;assert(not payload().moneyVisible)
-- In-game settings: live preview, clamp and persistence, and no changes from inactive NUI.
option('moneyMode','always',false)
commands.hudpostavke();assert(focus and messages[#messages].panel=='hudSettings');assert(payload().moneyVisible)
option('moneyScale',55,true);option('needsScale',999,true);option('vehicleScale',-1,true)
assert(kvp.ub_hud_moneyScale=='55' and kvp.ub_hud_needsScale=='120' and kvp.ub_hud_vehicleScale=='30')
option('moneyMode','garbage',false);option('scale',0/0,false)
option('moneyMode','always',true)
callbacks.close({},function()end);assert(not focus and payload().moneyVisible)
-- reload retains user settings and always-visible mode
loadHud();assert(payload().moneyVisible)
commands.hudpostavke();local opts=messages[#messages].data;assert(opts.moneyScale==55 and opts.needsScale==120 and opts.vehicleScale==30 and opts.moneyMode=='always')
option('reset',nil,true);assert(kvp.ub_hud_moneyScale=='45' and kvp.ub_hud_needsScale=='70' and kvp.ub_hud_vehicleScale=='50' and kvp.ub_hud_moneyMode=='temporary')
callbacks.close({},function()end);assert(not payload().moneyVisible)
-- Authoritative fuel, fractions, electric battery, real maintenance fault and fallback.
veh=101;d=payload();assert(d.veh.fuel==52.5 and d.veh.fuelKind=='electric' and d.veh.eng==75.7 and d.veh.speed==72 and d.veh.belt)
state.ubMaintenance={road=true,fault=true};assert(payload().veh.engineFault)
state.ubFuelPercent=nil;d=payload();assert(d.veh.fuel==99)
state.fuel=nil;state.ubFuelKind=nil;engine=-3000;d=payload();assert(d.veh.fuel==15 and d.veh.eng==0 and d.veh.fuelKind=='petrol')
class=13;d=payload();assert(not d.veh.conditionApplicable and not d.veh.beltApplicable)
class=8;assert(not payload().veh.beltApplicable)
veh=0;assert(not payload().veh)
commands.novac();commands.hud();assert(messages[#messages].type=='hideHud')
cycle();commands.hud();assert(not payload().moneyVisible)
commands.novac();paused=true;assert(cycle().type=='hideHud');now=45000;paused=false;assert(not payload().moneyVisible)
LocalPlayer.state.isLoggedIn=false;assert(cycle().type=='hideHud');local n=#messages;commands.novac();assert(#messages==n)
print('K3.2 HUD client: 10-second timer, repeated key, persistent per-widget settings/reset, no HP, actual fuel priority, engine fractions, fault, vehicle exits, bike, login and pause verified')
-- K5.1 held TAB, paged server roster and no late reopening on key release.
LocalPlayer.state.isLoggedIn=true
local roster={};for i=1,35 do roster[i]={id=i,name='RP '..i,level=i,ping=30}end
lib.callback={await=function(name)assert(name=='ub_core:server:scoreboard');return {rows=roster,count=35}end}
local scrolling=false
function DisableControlAction()end
function IsDisabledControlJustPressed(_,k)if k==173 and scrolling then scrolling=false;return true end;return false end
assert(keys['+ubscore']=='TAB')
commands['+ubscore']();assert(messages[#messages].data.loading)
local requestThread,controlThread=threads[#threads-1],threads[#threads]
assert(coroutine.resume(requestThread));local score=messages[#messages].data
assert(score.count==35 and #score.rows==16 and score.rows[16].id==16 and score.pages==3 and score.page==1)
scrolling=true;assert(coroutine.resume(controlThread));score=messages[#messages].data;assert(score.page==2 and score.rows[1].id==17)
scrolling=true;assert(coroutine.resume(controlThread));score=messages[#messages].data;assert(score.page==3 and #score.rows==3 and score.rows[3].id==35)
commands['-ubscore']();assert(messages[#messages].show==false)
assert(coroutine.resume(requestThread));assert(messages[#messages].show==false)
focus=true;local n=#threads;commands['+ubscore']();assert(#threads==n);focus=false
print('K5.1 TAB held client: server-wide 35 characters, page 16/16/3, scroll, release, no menu clash')
