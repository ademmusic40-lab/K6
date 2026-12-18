-- Execute the real existing fuel update thread; verify no duplicate HUD and no loss of fuel safety.
local threads,messages={},{}
local vehicle,resource=100,'started'
local state={ubFuelPercent=60,ubFuelKind='petrol'}
local applied,engine,disabled=nil,nil,false
function RegisterCommand()end
function RegisterNUICallback()end
function RegisterNetEvent()end
function AddEventHandler()end
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()coroutine.yield()end
function PlayerPedId()return 1 end
function GetVehiclePedIsIn()return vehicle end
function GetPedInVehicleSeat()return 1 end
function Entity()return {state=state}end
function SetVehicleFuelLevel(v,p)applied=p end
function SetVehicleEngineOn(v,enabled)engine=enabled end
function SetVehicleUndriveable(v,on)disabled=on end
function GetResourceState(n)assert(n=='ub_hud');return resource end
function DoesEntityExist()return true end
function NetworkHasControlOfEntity()return true end
function SendNUIMessage(m)messages[#messages+1]=m end
dofile('resources/ub_vehicles/client/fuel.lua')
assert(#threads==3)
local function tick()local ok,err=coroutine.resume(threads[2]);assert(ok,err)end
tick();tick();assert(applied==60 and #messages==0)
resource='stopped';tick();assert(messages[#messages].visible==true and messages[#messages].percent==60)
resource='started';tick();assert(messages[#messages].visible==false)
local count=#messages;state.ubFuelPercent=0;tick();assert(applied==0 and engine==false and disabled and #messages==count)
state.ubFuelPercent=25;tick();assert(applied==25 and not disabled)
state.ubMaintenance={road=true,fault=true};tick();assert(engine==false and disabled)
state.ubMaintenance.fault=false;tick();assert(not disabled)
resource='stopped';tick();assert(messages[#messages].visible)
vehicle=0;tick();assert(messages[#messages].visible==false)
print('K3.2 fuel overlay: integrated HUD suppresses duplicate, fallback if stopped, fuel depletion/maintenance protection and exit still work')
