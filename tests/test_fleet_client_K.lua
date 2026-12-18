local commands,menus,requests={},{},{}
local yes=true
local admin=true
local gps
UBUI={registerContext=function(d)menus=d.options end,showContext=function()end,inputDialog=function()return {'Test mapping'}end,alertDialog=function()return yes and 'confirm' or 'cancel'end}
local slot={job='taxi',slot=2,model='taxi',plate='UBJ00002',label='Taxi',mode='mapped',status='available',revision=7,available=true,pos={x=10,y=20,z=30,w=90},hasDraft=true}
lib={notify=function()end,callback={await=function(k,_,d)
 requests[#requests+1]={k,d}
 if k=='ub_jobs:server:jobFleetAdminView'then return {ok=admin,rows={slot}}end
 if k=='ub_jobs:server:jobFleetAdminSet'then assert(d.job=='taxi'and d.slot==2 and d.revision==7 and d.mode=='mapped'and d.x==nil and d.reason=='Test mapping');return {ok=true}end
 if k=='ub_jobs:server:jobFleetView'then return {ok=true,rows={slot}}end
 if k=='ub_jobs:server:spawnJobVehicle'then assert(d==2);return 101 end
 if k=='ub_core:server:staffHome'then return {ok=admin,rank=admin and 5 or 1}end
 if k=='ub_core:server:orgAdminList'then return {ok=true,head=true,rows={{id=3,label='MUP',kind='police'}}}end
 error(k)
end}}
function RegisterCommand(k,f)commands[k]=f end
function ExecuteCommand(k)if commands[k]then commands[k]()end end
function SetNewWaypoint(x,y)gps={x,y}end
local org
function UBOrgAssetsAdminMenu(id)org=id end
dofile('resources/ub_core/client/fleet_admin.lua')
dofile('resources/ub_jobs/client/fleet_admin.lua')
local function select(t)for _,r in ipairs(menus)do if r.title==t then return assert(r.onSelect)()end end;error(t)end
commands.flotaadmin();select('Vozila poslova');select('Taxi');select('#2 | taxi | UBJ00002')
yes=false;local n=#requests;select('Mapiraj na trenutnoj poziciji');assert(#requests==n)
yes=true;select('Mapiraj na trenutnoj poziciji');assert(requests[#requests-1][1]=='ub_jobs:server:jobFleetAdminSet')
commands.flotaadmin();select('Vozila organizacija');select('MUP');assert(org==3)
commands.sluzbenovozilo();select('taxi | UBJ00002');select('GPS do vozila');assert(gps[1]==10 and gps[2]==20);select('Zaduži vozilo');assert(requests[#requests][1]=='ub_jobs:server:spawnJobVehicle')
print('K NUI mock: head root, job/organization parking, stale-safe ID/revision, confirmation, GPS and worker slot selection')
