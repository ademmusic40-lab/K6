local commands,menu,confirmed,dialog,request,gps,editor={},{},'cancel',nil,nil,nil,nil
local function point(x)return {x=x,y=2,z=3,w=4}end
JobsConfig={List={drvosjeca={label='Drvosječa',vehicle='bobcatxl'},farmer={label='Farmer'}},HJobs={farmer=true}}
local allowed=true
local rows={{job='drvosjeca',kind='base',slot=1,label='Baza posla',active=point(11),saved=point(22),mode='mapped',revision=9,pending=true},
 {job='drvosjeca',kind='tree',slot=1,label='Stablo 1',active=point(33),saved=point(33),mode='default',revision=0,pending=false},
 {job='farmer',kind='base',slot=1,label='Baza posla',active=point(44),saved=point(44),mode='default',revision=0,pending=false}}
function RegisterCommand(n,f)commands[n]=f end
function SetNewWaypoint(x,y)gps={x,y}end
function ExecuteCommand(c)editor=c end
function UBOpenCivilRouteAdmin(j)editor=j end
UBUI={registerContext=function(c)menu=c.options end,showContext=function()end,inputDialog=function()return dialog end,alertDialog=function()return confirmed end}
lib={notify=function()end,callback={await=function(n,_,d)
 if n=='ub_jobs:server:jobMapAdminView' then return {ok=allowed,rows=rows} end
 assert(n=='ub_jobs:server:jobMapAdminSave');request=d;return {ok=true,message='Sačuvano'}
end}}
local function click(t)for _,o in ipairs(menu)do if o.title==t then assert(o.onSelect);return o.onSelect()end end error('missing menu '..t)end
dofile('resources/ub_jobs/client/job_layout_admin.lua')
commands.mapaposlova();click('Drvosječa');click('Baza posla')
click('GPS do aktivne tačke');assert(gps[1]==11);click('GPS do sačuvane tačke');assert(gps[1]==22)
click('Mapiraj ovdje');assert(not request)
dialog={'Razlog'};click('Mapiraj ovdje');assert(not request)
confirmed='confirm';click('Mapiraj ovdje');assert(request.job=='drvosjeca' and request.kind=='base' and request.slot==1 and request.revision==9 and request.mode=='mapped' and not request.x)
click('Stablo 1');click('Vrati originalnu lokaciju');assert(request.kind=='tree' and request.mode=='default')
click('Nazad');click('Farmer');click('Radne rute A/B/C');assert(editor=='farmer')
allowed=false;menu={};commands.mapaposlova();assert(#menu==0)
print('K3 NUI: canonical selected job/point, preview waypoints, cancel, confirm, revision, delegated route editor and denied access passed')
