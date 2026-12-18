-- F6 admin client bridge: permission, focus, stable request/refresh and safe close.
local commands,nui,events,notes,messages,calls={},{},{},{},{},{}
local row={job='drvosjeca',label='Pilana',min_level=17,price=385000,share_percent=12,hourly_cap=972,enabled=true,revision=1,mapped=false}
local allowed,focused,estateBusy=true,false,false
function RegisterCommand(n,f)commands[n]=f end
function RegisterNUICallback(n,f)nui[n]=f end
function AddEventHandler(n,f)events[n]=f end
function GetCurrentResourceName()return 'ub_properties'end
function IsNuiFocused()return focused end
function UBPropertiesEstateBusy()return estateBusy end
function SetNuiFocus(a,b)assert(a==b);focused=a end
function SendNUIMessage(d)messages[#messages+1]=d end
lib={notify=function(d)notes[#notes+1]=d end,callback={await=function(name,_,action,job,d)
 calls[#calls+1]={name,action,job,d}
 if name=='ub_vehicles:server:jobCompanyConfig' then return allowed and {ok=true,rows={row}} or {ok=false,message='Nema dozvole.'} end
 assert(name=='ub_vehicles:server:jobCompanyAdmin' and job=='drvosjeca')
 if action=='configure' then assert(d.price==450000 and d.revision==1);row.price=d.price;row.revision=2
 elseif action=='map' then row.mapped=true;row.property_id=123
 else error(action)end
 return {ok=true,message='Promjena trajno snimljena.'}
end}}
dofile('client/job_company_admin.lua')
local function request(name,d)local result;nui[name](d or {},function(r)result=r end);return result end
assert(not request('jobCompanyAdminAction',{action='map',job='drvosjeca'}).ok)
focused=true;commands.firmakonfig();assert(#calls==0);focused=false
estateBusy=true;commands.firmakonfig();assert(#calls==0);estateBusy=false
allowed=false;commands.firmakonfig();assert(#notes==1 and not focused)
allowed=true;commands.firmakonfig();assert(focused and messages[#messages].action=='jobCompanyAdminOpen')
assert(not request('jobCompanyAdminAction',{action='map',job='unknown'}).ok)
assert(not request('jobCompanyAdminAction',{action='unknown',job='drvosjeca'}).ok)
local r=request('jobCompanyAdminAction',{action='configure',job='drvosjeca',data={price=450000,revision=1}})
assert(r.ok and r.rows[1].price==450000 and r.rows[1].revision==2)
assert(request('jobCompanyAdminAction',{action='map',job='drvosjeca'}).rows[1].mapped)
assert(request('jobCompanyAdminRefresh').ok)
allowed=false;assert(not request('jobCompanyAdminRefresh').ok and not focused and messages[#messages].action=='jobCompanyAdminHide')
allowed=true;commands.firmakonfig();assert(request('jobCompanyAdminClose').ok and not focused)
assert(not request('jobCompanyAdminAction',{action='map',job='drvosjeca'}).ok)
print('F6 admin NUI bridge: ACE, focus/estate guard, selected configuration, refresh, map and close passed')
