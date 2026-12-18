local cmds,events,contexts,requests={}, {}, {}, {}
local confirm='confirm';local inputs={};local shown;local hud=-1
function RegisterCommand(n,f)cmds[n]=f end
function RegisterNetEvent(n,f)events[n]=f end
function AddEventHandler(n,f)events[n]=f end
function CreateThread()end
function PlayerPedId()return 11 end
function GetEntityCoords()return {}end
function GetPlayerServerId()return 2 end
function joaat()return 1 end
function SetCurrentPedWeapon()end
function TriggerEvent(n,v)assert(n=='ub_hud:client:setJailHud');hud=v end
function GetCurrentResourceName()return 'ub_police'end
LocalPlayer={state={canUseWeapons=true,set=function(self,k,v)self[k]=v end}}
UBUI={inputDialog=function()return table.remove(inputs,1)end,alertDialog=function()return confirm end,registerContext=function(c)contexts[c.id]=c end,showContext=function(id)shown=id end}
lib={notify=function()end,getClosestPlayer=function()return 1 end,callback={await=function(n,_,d)
 requests[#requests+1]={n=n,d=d}
 if n:find('justiceMenu')then return {ok=true,permissions={'fine','sentence','record'}}end
 if n:find('myCases')or n:find('policeRecord')then return {ok=true,rows={{id=10,offense_label='Test',fine_state='unpaid',fine_amount=120,jail_total=0,reason='RP'}}}end
 return {ok=true}
end}}
dofile('resources/ub_police/config.lua');dofile('resources/ub_police/client/sentences.lua')
UBPoliceJusticeMenu();assert(shown=='ub_police_justice' and #contexts[shown].options==6)
inputs={{2,'red_light','RP reason'},{'B'}};cmds.kazna(0,{'2'});local d=requests[#requests].d;assert(d.kind=='fine' and d.code=='red_light' and d.category=='B' and not d.amount)
local n=#requests;confirm='cancel';inputs={{2,'theft','RP reason'}};cmds.zatvor(0,{'2'});assert(#requests==n)
confirm='confirm';inputs={{2,'theft','RP reason'}};cmds.zatvor(0,{'2'});assert(requests[#requests].d.kind=='criminal')
cmds.kazne();assert(shown=='ub_police_my_fines');contexts[shown].options[2].onSelect();assert(requests[#requests-1].n=='ub_police:server:payFine' and requests[#requests-1].d==10)
source=1;events['ub_police:client:jailState']({active=true,id=1,remaining=30});assert(hud==-1)
source=65535;events['ub_police:client:jailState']({active=true,id=1,remaining=30});assert(hud==30 and not LocalPlayer.state.canUseWeapons)
events['ub_police:client:jailState']({active=false,id=2});assert(hud==30)
events['ub_police:client:jailState']({active=false,id=1});assert(hud==0 and LocalPlayer.state.canUseWeapons)
events['ub_police:client:jailState']({active=true,id=1,remaining=24,generation=1});assert(hud==24)
events['ub_police:client:jailState']({active=false,id=1,generation=0});assert(hud==24)
events['ub_police:client:jailState']({active=false,id=1,generation=1});assert(hud==0)
print('G6.3 NUI: tariff menu, D6 category, confirmation, payment ID, server-only prison HUD/reset')
