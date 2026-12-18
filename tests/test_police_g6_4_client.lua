-- Real NUI-facing client logic; mock UBUI, ox_lib and waypoint natives.
local commands,contexts,inputs,calls={}, {}, {},{}
local current,waypoint,alert,notices
UBUI={registerContext=function(r)contexts[r.id]=r end,showContext=function(id)current=contexts[id]end,
 inputDialog=function()return table.remove(inputs,1)end,alertDialog=function()return alert end}
local response={}
lib={notify=function(d)notices=d end,callback={await=function(n,_,v)calls[#calls+1]={n=n,v=v};return response[n] or {ok=false,message='denied'}end}}
function RegisterCommand(n,f)commands[n]=f end
function SetNewWaypoint(x,y)waypoint={x,y}end
dofile('resources/ub_police/config.lua');dofile('resources/ub_police/client/dispatch.lua')
local function key(n)return 'ub_police:server:'..n end
UBPoliceDispatchMenu({'dispatch','warrant'});assert(#current.options==3 and current.options[1].title=='Policijske dojave')
response[key('dispatchList')]={ok=true,rows={{id=1,message='Pomoć',status='open',remaining=60},{id=2,message='Prijava',status='assigned',mine=false}}}
commands.dojave();assert(#current.options==2 and current.options[2].onSelect==nil)
alert='cancel';local n=#calls;current.options[1].onSelect();assert(#calls==n and not waypoint)
alert='confirm';response[key('dispatchClaim')]={ok=true,position={x=100,y=200,z=30}};current.options[1].onSelect();assert(waypoint[1]==100 and calls[#calls].v==1)
response[key('dispatchList')].rows={{id=1,message='Pomoć',status='assigned',mine=true}}
commands.dojave();current.options[1].onSelect();assert(current.options[2].title=='Završi dojavu')
inputs[1]={'Situacija smirena'};response[key('dispatchResolve')]={ok=true,message='Završeno'};current.options[2].onSelect();assert(calls[#calls].v.id==1 and calls[#calls].v.reason=='Situacija smirena')
response[key('warrantList')]={ok=true,rows={{id=3,subject_name='Emir Test',severity=3,reason='RP razlog',canCancel=false}}}
commands.potjernice();assert(current.options[1].onSelect==nil)
response[key('warrantList')].rows[1].canCancel=true
commands.potjernice();inputs[1]={'Povučeno'};response[key('warrantCancel')]={ok=true};current.options[1].onSelect();assert(calls[#calls].v.id==3)
inputs[1]={10,'3','Potvrđena krađa'};response[key('warrantIssue')]={ok=true};commands.potjernica(nil,{'10'});assert(calls[#calls].v.checkId==10 and calls[#calls].v.severity==3)
response[key('dispatchCall')]={ok=true};commands.pozovipoliciju(nil,{'Trebam','policiju'});assert(calls[#calls].v=='Trebam policiju')
response[key('dispatchOwn')]={ok=true,row={id=5,status='open',message='Moja dojava'}};commands.mojadojava();assert(current.options[3].title=='Otkaži dojavu')
response[key('dispatchCancel')]={ok=true};current.options[3].onSelect();assert(calls[#calls].v==5)
assert(UBPoliceWantedRow({status='wanted',id=1,severity=2,reason='RP'}).title:find('TRAŽENO',1,true))
assert(UBPoliceWantedRow({status='unavailable'}).title:find('nije dostupna',1,true))
print('G6.4 client mock: unified menu, confirmation, assigned-only GPS and resolution, warrant issue/withdraw, civilian call/withdraw, unavailable record')
