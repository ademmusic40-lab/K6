-- Shared UB NUI and map lifecycle mock; no live render/native test.
local context,dialog,last,confirmed=nil,nil,nil,true
local commands,events,threads={}, {}, {}
local on=false;local voice=true;local clock=1000
local created,deleted,blips=0,0,{}
local view={ok=true,org={id=7,label='MUP',kind='police',rank=10},canDuty=true,canNotice=true,canHistory=true,online={{name='Patrola',rank='Patrola',onDuty=true,seconds=120}},notices={},history={},shifts={}}
local config={ok=true,org={id=7,label='MUP',kind='police',revision=8},settings={chat_color=0,duty_mask=1023,radio_mask=1023,shared_mask=1023,gps_mask=1022,panic_mask=1022,notice_mask=512,history_mask=512},ranks={{rank_no=1,label='Kadet'},{rank_no=2,label='Patrola'},{rank_no=10,label='Lider'}}}
UBUI={registerContext=function(c)context=c end,showContext=function()end,inputDialog=function()return dialog end,alertDialog=function()return confirmed and 'confirm' or 'cancel'end}
lib={notify=function()end,callback={await=function(n,_,arg)
 if n=='ub_core:server:orgOpsView' then view.onDuty=on;view.mode=on and 'org' or nil;view.voice=voice;view.canPanic=on;view.canRadio=on;view.canShared=on;return view end
 if n=='ub_core:server:orgOpsConfigView' then return config end
 last={n=n,arg=arg}
 if n=='ub_core:server:orgOpsDuty' then on=not on end
 return {ok=true}
end}}
function RegisterCommand(n,f)commands[n]=f end
function RegisterNetEvent(n,f)events[n]=f end
function AddEventHandler(n,f)events[n]=f end
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()coroutine.yield()end
function GetGameTimer()return clock end
function AddBlipForCoord()created=created+1;blips[created]=true;return created end
function DoesBlipExist(b)return blips[b]==true end
function RemoveBlip(b)blips[b]=nil;deleted=deleted+1 end
for _,n in ipairs({'SetBlipSprite','SetBlipColour','SetBlipScale','SetBlipAsShortRange','SetBlipCoords','SetBlipRotation','SetBlipFlashes','BeginTextCommandSetBlipName','AddTextComponentString','EndTextCommandSetBlipName'})do _G[n]=function()end end
function GetResourceState()return 'stopped'end
function GetCurrentResourceName()return 'ub_core'end
dofile('resources/ub_core/shared/organizations.lua');dofile('resources/ub_core/shared/organization_ops.lua');dofile('resources/ub_core/client/organization_ops.lua')
local function opt(n)for _,r in ipairs(context.options)do if r.title==n then return r end end end
local function click(n)assert(opt(n),n).onSelect()end
commands.sluzba();assert(opt('Započni dužnost organizacije') and not opt('PANIC – pošalji lokaciju'))
click('Započni dužnost organizacije');assert(last.arg=='org' and opt('Završi dužnost') and opt('Interni radio') and opt('PANIC – pošalji lokaciju'))
click('Interni radio');assert(last.n=='ub_core:server:orgOpsRadio' and last.arg=='org')
click('Online članovi');assert(opt('Patrola'));click('Nazad')
click('Interne obavijesti');dialog={'Brifing'};confirmed=false;local prior=last;click('Objavi obavijest');assert(last==prior)
click('Interne obavijesti');confirmed=true;click('Objavi obavijest');assert(last.n=='ub_core:server:orgOpsNotice' and last.arg=='Brifing')
click('Operativne dozvole i boja chata');dialog={false,true,true};click('MUP GPS')
assert(last.n=='ub_core:server:orgOpsConfigSet' and last.arg.feature=='gps' and last.arg.value==(2|512) and last.arg.revision==8)
dialog={4};click('Boja /f chata');assert(last.arg.feature=='color' and last.arg.value==4)
voice=false;commands.sluzba();assert(opt('Glasovni radio nije dostupan') and not opt('Interni radio'))
events['ub_core:client:orgOpsGPS']({enabled=true,units={{id=2,x=10,y=20,z=30,heading=90,name='Patrola',rank='Patrola'}}})
assert(created==1 and deleted==0)
events['ub_core:client:orgOpsGPS']({enabled=true,units={{id=2,x=11,y=20,z=30,heading=90}}})
assert(created==1)
events['ub_core:client:orgOpsPanic']({id=2,x=11,y=20,z=30,name='Patrola'});assert(created==2)
events['ub_core:client:orgOpsGPS']({enabled=false,units={}});assert(deleted==2)
events['ub_core:client:orgOpsGPS']({enabled=true,units={{id=2,x=11,y=20,z=30,heading=90}}})
local function run()local ok,e=coroutine.resume(threads[1]);assert(ok,e)end
run();clock=17000;run();assert(deleted==3)
commands.duznost(0,{});assert(last.n=='ub_core:server:orgOpsDuty' and not on)
print('G5 NUI/GPS mock: shared menus, duty/radio controls, notice confirmation, rank/color settings, no-voice mode and marker cleanup')
