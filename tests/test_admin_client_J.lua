local commands,events,menus,requests={},{},{},{}
local role=2
local duty=true
local selection
local confirm=true
local text='Valid reason'
UBUI={registerContext=function(def)menus=def.options end,showContext=function()end,inputDialog=function()return {text}end,alertDialog=function()return confirm and 'confirm'or 'cancel'end}
lib={notify=function()end,callback={await=function(k,_,d)
 requests[#requests+1]={k,d}
 if k:find('staffHome')then return {ok=true,label=UBAdmin.ranks[role],rank=role,duty=duty}
 elseif k:find('staffPlayers')then return {ok=true,rows={{id=2,name='Test target',token='T1'}}}
 elseif k:find('staffInspect')then assert(d.target==2 and d.token=='T1');return {ok=true,player={id=2,name='Test target',rank='Igrač',token='T2',level=4,warns=0}}
 elseif k:find('staffAction')then assert(d.target==2 and d.token=='T2' and d.reason==text);return {ok=true}
 elseif k:find('staffDuty')then duty=d;return {ok=true}
 elseif k:find('reportList')then return {ok=true,rows={}}end
 return {ok=true}
end}}
function RegisterCommand(k,f)commands[k]=f end
function RegisterNetEvent(k,f)events[k]=f end
function AddEventHandler()end
dofile('resources/ub_core/shared/admin_config.lua')
dofile('resources/ub_core/client/admin.lua')
local function option(t)
 for _,v in ipairs(menus)do if v.title==t then return v end end
end
local function select(t)assert(option(t),t).onSelect()end
commands.admin();assert(option('Igrači online')and not option('Administratorski tim'))
select('Igrači online');select('#2 Test target')
assert(option('Opomena') and not option('Ban računa')and not option('Bankovna korekcija'))
confirm=false;local before=#requests;select('Opomena');assert(#requests==before)
confirm=true;select('Opomena');assert(requests[#requests-1][1]=='ub_core:server:staffAction')
role=1;commands.admin();select('Igrači online');select('#2 Test target');assert(not option('Opomena'))
commands.aduty();commands.admin();assert(not option('Igrači online')and option('Započni dužnost'))
commands.report();assert(option('Nova prijava'))
print('J NUI mock: duty view, rank-specific actions, server-selected identity token, cancel and confirm, player report menu passed')
