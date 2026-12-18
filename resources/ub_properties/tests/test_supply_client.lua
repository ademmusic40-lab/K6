-- Client bridge mocked: real NUI callback converts supply work into cancellable native progress.
local nui,events,calls,messages,focus={}, {}, {}, {}, {}
local progress=true
local view={id=9,owner=true,business=true,kind='property',x=11,y=22}
local snap={open=false,balance=0,locked=true,pending=false,near=true,supply={blocked=true,active={status='ordered',x=111,y=222}}}
local function no()end
function SetNuiFocus(a,b)focus[#focus+1]={a,b}end
function SendNUIMessage(m)messages[#messages+1]=m end
function IsNuiFocused()return false end
function SetNewWaypoint(x,y)calls[#calls+1]={waypoint=true,x=x,y=y}end
function RegisterNUICallback(n,f)nui[n]=f end
function RegisterNetEvent(n,f)events[n]=f end
RegisterCommand=no;AddEventHandler=no
lib={notify=no,callback={await=function(n,_,id,action,data)
 calls[#calls+1]={name=n,id=id,action=action,data=data}
 if n=='ub_vehicles:server:estateView'then return view end
 if n=='ub_vehicles:server:businessView'then return {ok=true,snapshot=snap} end
 if action=='supplyStart'then return {ok=true,work={duration=12000,token='server-token',label='Preuzimanje'}} end
 if action=='supplyFinish'or action=='supplyAbort'then
  assert(id==9 and data.token=='server-token' and data.revision==4)
  return {ok=true,snapshot=snap}
 end
end},progressBar=function(q)assert(q.duration==12000 and q.canCancel and q.disable.move and q.disable.combat);return progress end}
dofile('client/estate.lua')
events['ub_properties:client:openEstate']('property',9)
-- estateView arguments are kind/id rather than owner action; response is mock canonical view.
local function request(route,data)local r;nui[route](data or {},function(s)r=s end);return r end
assert(request('estateBusiness').ok)
assert(request('supplyGPS').ok and calls[#calls].waypoint and calls[#calls].x==111)
assert(request('businessAction',{action='supplyStart',data={revision=4,order=1,phase='pickup'}}).ok)
assert(calls[#calls].action=='supplyFinish' and messages[#messages-1].action=='estateWork' and messages[#messages-1].active and messages[#messages].active==false)
assert(focus[#focus-1][1]==false and focus[#focus][1]==true)
progress=false
assert(request('businessAction',{action='supplyStart',data={revision=4,order=1,phase='pickup'}}).ok)
assert(calls[#calls].action=='supplyAbort')
print('F3 mocked client progress bridge: server token, focus restoration, cancel and GPS passed')
