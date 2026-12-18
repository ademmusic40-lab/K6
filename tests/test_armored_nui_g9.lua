-- Client menu and progress wiring using the real G9 client script and a fake UBUI bridge.
local commands,menus,events={}, {}, {}
local current,task,gps,progress,calls=nil,nil,nil,nil,{}
local resultMode='driver';local cancelProgress=false;local lastWrite
local function notify()end
function RegisterCommand(n,f)commands[n]=f end
function RegisterNetEvent(n,f)events[n]=f end
function AddEventHandler(n,f)events[n]=f end
function TriggerEvent(n,d)assert(n=='ub_hud:client:setTask');task=d end
function SetNewWaypoint(x,y)gps={x,y}end
lib={notify=notify,progressBar=function(d)progress=d;return not cancelProgress end,callback={await=function(k,_,d)
 local n=k:match('([^:]+)$');calls[#calls+1]=n
 if n=='armoredView' then return {ok=true,role=resultMode=='passenger' and 'passenger' or resultMode=='queued' and 'queued' or 'driver',crewSize=1,payRate=525,task=resultMode=='transit' and {stage='transit',key='receipt',label='Test',cargo='cash',value=4000,coords={x=1,y=2,z=3}} or nil}end
 if n=='armoredLoadStart' then return {ok=true,duration=15000,task={stage='loading',key='receipt',label='Test'}}end
 if n=='armoredLoadFinish' then return {ok=true,task={stage='transit',key='receipt',label='Test',cargo='cash',value=4000,coords={x=1,y=2,z=3}}}end
 if n=='armoredUnloadStart' or n=='armoredRobStart' then return {ok=true,duration=20000}end
 if n=='armoredMapList' then return {ok=true,rows={{id=5,revision=3,label='Test',enabled=0,cash_chance=35,min_value=3000,max_value=6000,cooldown=300,x=10,y=20}}}end
 if n=='armoredMapWrite' then lastWrite=d end
 return {ok=true,message='OK'}
end}}
UBUI={registerContext=function(c)menus[c.id]=c end,showContext=function(id)current=menus[id]end,
 alertDialog=function()return 'confirm'end,inputDialog=function()return {'Edited',40,3500,6500,600}end}
dofile('resources/ub_jobs/shared/armored_config.lua');dofile('resources/ub_jobs/client/armored.lua')
commands.bankar();assert(current.id=='ub_armored_driver');current.options[2].onSelect()
assert(progress.duration==15000 and gps[1]==1 and task and calls[#calls]=='armoredLoadFinish')
resultMode='transit';commands.bankar();assert(current.options[1].title=='Bankovni novac')
current.options[3].onSelect();assert(gps[2]==2)
cancelProgress=true;current.options[4].onSelect();assert(calls[#calls]=='armoredCancel' and task==nil)
cancelProgress=false;resultMode='passenger';commands.bankar();current.options[1].onSelect();assert(calls[#calls]=='armoredJoin')
resultMode='queued';commands.bankar();current.options[2].onSelect();assert(calls[#calls]=='armoredLeave')
commands.opljackajtransport();assert(current.id=='ub_armored_robbery');current.options[1].onSelect();assert(calls[#calls]=='armoredRobFinish')
commands.transportkonfig();assert(current.id=='ub_armored_map');current.options[2].onSelect();assert(current.id=='ub_armored_route');current.options[2].onSelect()
assert(lastWrite.action=='settings' and lastWrite.id==5 and lastWrite.revision==3 and lastWrite.cashChance==40 and lastWrite.minValue==3500 and lastWrite.maxValue==6500 and lastWrite.cooldown==600)
commands.transportkonfig();current.options[1].onSelect();assert(lastWrite.action=='new' and lastWrite.label=='Edited')
print('G9 client NUI: driver GPS, progress/cancel, RP robbery, admin settings and mapping')
