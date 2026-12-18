local commands,menu,request,dialog,confirm={},{},nil,nil,'cancel'
local authorized=true
local r={key='job.farmer.salary',group='job.farmer',label='Osnovica ($)',unit='integer',min=1,max=2000,active=34,desired=34,default=34,revision=3}
function RegisterCommand(n,f)commands[n]=f end
function ExecuteCommand()end
UBUI={registerContext=function(c)menu=c.options end,showContext=function()end,inputDialog=function()return dialog end,alertDialog=function()return confirm end}
lib={notify=function()end,callback={await=function(n,_,d)
 if n=='ub_core:server:k4View' then return {ok=authorized,rows={r}} end
 if n=='ub_core:server:k4Save' then request=d;return {ok=true,message='saved'}end
 if n=='ub_core:server:k4History' then return {ok=true,rows={}}end
 error(n)
end}}
local function click(title)for _,v in ipairs(menu)do if v.title==title then return v.onSelect()end end error(title)end
dofile('resources/ub_core/client/k4_config.lua')
commands.serverkonfig();click('Poslovi');click('farmer');click('Osnovica ($)');dialog={66,'balans'};click('Promijeni vrijednost');assert(not request)
click('Osnovica ($)');confirm='confirm';click('Promijeni vrijednost');assert(request.key==r.key and request.revision==3 and request.value==66 and request.reason=='balans')
click('Osnovica ($)');dialog={'reset'};click('Vrati zadanu vrijednost');assert(request.value==34 and request.revision==3)
authorized=false;menu={};commands.serverkonfig();assert(#menu==0)
print('K4 unified NUI mock: selected keys, confirmation, staged revision, default reset and denied access passed')
