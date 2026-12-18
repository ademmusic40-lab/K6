-- Read-only shared-NUI flow, timed action, canceled confirmation/progress, command aliases.
local commands,events={},{}
local context,dialog,confirmed,last=nil,{2,'RP kontrola'},true,nil
local done=true;local issued=0;local progress=nil;local expected='identify'
UBUI={registerContext=function(x)context=x end,showContext=function()end,inputDialog=function()return dialog end,alertDialog=function()return confirmed and 'confirm' or 'cancel'end}
lib={notify=function()end,getClosestPlayer=function()return 1 end,progressCircle=function(d)progress=d;return done end,callback={await=function(n,_,arg)
 last={n=n,arg=arg}
 if n=='ub_police:server:menu' then return {ok=true,actions={'identify','documents','search'}} end
 if n=='ub_police:server:history' then return {ok=true,rows={{id=1,action='identify',status='completed',reason='RP kontrola'}}} end
 if n=='ub_police:server:beginCheck' then issued=issued+1;assert(arg.target==2 and arg.action==expected and arg.reason=='RP kontrola');return {ok=true,token='token'..issued,duration=UBPolice.actions[arg.action].duration,label='Provjera'} end
 if n=='ub_police:server:cancelCheck' then return {ok=true,message='Prekinuta'} end
 if n=='ub_police:server:finishCheck' then
  if expected=='search' then return {ok=true,action='search',caseId=7,target=2,reason='RP kontrola',data={cash=50,flagged=1,weapons=1,items={{slot=1,label='Predmet',count=1,flagged=true}},rever={{slot=1,name='WEAPON_PISTOL'}}}} end
  return {ok=true,action=expected,caseId=7,target=2,reason='RP kontrola',data={identityVerified=false,documents={{label='Vozačka dozvola',serial='UB-DOC-4',state='valid',detail='Kategorije',categories={{category='B',state='valid',points=0}}}},missing={'Lična karta'}}}
 end
 error(n)
end}}
function RegisterCommand(n,f)commands[n]=f end
function RegisterNetEvent(n,f)events[n]=f end
function PlayerPedId()return 1 end
function GetEntityCoords()return {} end
function GetPlayerServerId()return 2 end
dofile('resources/ub_police/config.lua');dofile('resources/ub_police/client/main.lua')
local function opt(n)for _,o in ipairs(context.options)do if o.title==n then return o end end end
local function click(n)assert(opt(n),n).onSelect()end
commands.mup();assert(opt('Legitimisanje') and opt('Potpuni pretres') and opt('Moje policijske provjere'))
confirmed=false;click('Legitimisanje');assert(issued==0)
confirmed=true;click('Legitimisanje');assert(issued==1 and progress.duration==3000 and opt('Identitet nije potvrđen'))
assert(not opt('Identitet potvrđen'))
click('Vozačka dozvola');assert(opt('B'));click('Nazad')
expected='search';commands.pretresirever(nil,{'2'});assert(progress.duration==8000)
click('Inventar');assert(opt('Predmet ×1') and not opt('Predmet ×1').onSelect);click('Nazad');click('Unutrašnji rever');assert(opt('Slot 1 | WEAPON_PISTOL') and not opt('Slot 1 | WEAPON_PISTOL').onSelect)
done=false;commands.pretres(nil,{'2'});assert(last.n=='ub_police:server:cancelCheck')
commands.mup();click('Moje policijske provjere');assert(opt('#1 | Legitimisanje | Završena'))
print('G6.1 shared NUI mock: menu, confirmation, timer, canceled progress, missing identification, categories, read-only inventory/rever and history')
