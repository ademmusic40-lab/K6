-- Client NUI/event state mocked; no actual native animation.
local commands,events,contexts,requests={}, {}, {}, {}
local input={2,'RP razlog'};local confirm='confirm';local displayed
function RegisterCommand(n,f)commands[n]=f end
function RegisterNetEvent(n,f)events[n]=f end
function AddEventHandler(n,f)events[n]=f end
function CreateThread()end
function GetCurrentResourceName()return 'ub_police'end
function PlayerPedId()return 11 end
function GetEntityCoords()return {x=1,y=1,z=1}end
function GetPlayerServerId()return 2 end
function NetworkGetEntityIsNetworked()return true end
function NetworkGetNetworkIdFromEntity()return 100 end
function GetGameTimer()return 1000 end
function DoesEntityExist()return true end
local cuffs=false
function SetEnableHandcuffs(_,b)cuffs=b end
function SetCurrentPedWeapon()end
function joaat()return 1 end
function StopAnimTask()end
function GetVehiclePedIsIn()return 80 end
function GetEntitySpeed()return 0 end
local exited=false
function TaskLeaveVehicle()exited=true end
LocalPlayer={state={invBusy=false,invHotkeys=true,canUseWeapons=true,set=function(self,k,v)self[k]=v end}}
UBUI={inputDialog=function()return input end,alertDialog=function()return confirm end,registerContext=function(c)contexts[c.id]=c end,showContext=function(id)displayed=id end}
lib={notify=function()end,getClosestPlayer=function()return 1 end,getClosestVehicle=function()return 80 end,callback={await=function(n,_,d)
 requests[#requests+1]={n=n,d=d}
 if n:find('custodyMenu')then return {ok=true,permissions={'detain','transport','arrest'},target=2} end
 if n:find('custodyHistory')then return {ok=true,rows={{id=1,reason='RP razlog',cash=150,items=4,arrest_state='completed'}}} end
 return {ok=true,message='Uspješno'}
end}}
dofile('resources/ub_police/config.lua');dofile('resources/ub_police/client/custody.lua')
commands.privodjenje();assert(displayed=='ub_police_custody' and #contexts[displayed].options==7)
commands.lisice(0,{'2'});assert(requests[#requests].d.action=='cuff' and requests[#requests].d.reason=='RP razlog')
commands.uauto(0,{'2'});assert(requests[#requests].d.vehicle==100)
local n=#requests;confirm='cancel';commands.uhapsi(0,{'2'});assert(#requests==n);confirm='confirm'
commands.uhapsi(0,{'2'});assert(requests[#requests].d.action=='arrest')
source=1;events['ub_police:client:custodyState']({active=true,id=1});assert(not cuffs)
source=65535;events['ub_police:client:custodyState']({active=true,id=1,vehicle=100});assert(cuffs and LocalPlayer.state.invBusy and not LocalPlayer.state.canUseWeapons)
n=#requests;commands.lisice(0,{'2'});assert(#requests==n)
events['ub_police:client:exitCustodyVehicle']({id=2,vehicle=100});assert(not exited)
events['ub_police:client:exitCustodyVehicle']({id=1,vehicle=100});assert(exited)
events['ub_police:client:custodyState']({active=false,id=1});assert(not cuffs and not LocalPlayer.state.invBusy and LocalPlayer.state.canUseWeapons)
events['ub_police:client:custodyState']({active=true,id=1});assert(not cuffs)
events['ub_police:client:custodyState']({active=true,id=2});assert(cuffs)
events.onResourceStop('ub_police');assert(not cuffs and LocalPlayer.state.invHotkeys)
print('G6.2 NUI mock: shared menu, inputs, confirmation, server-only state, stale packet, vehicle exit, cleanup')
