-- Mocks the client/NUI bridge: selected property ID, revision and token forwarded, purchase notification.
local nui,events,calls,notes={}, {}, {}, {}
local current={id=9,kind='property',business=true,retailSupported=true,owned=true,owner=false,near=true,businessOpen=true}
local snap={open=true,blocked=false,revision=4,products={},receipts={}}
local function no()end
function SetNuiFocus()end
function SendNUIMessage()end
function IsNuiFocused()return false end
function RegisterNUICallback(n,f)nui[n]=f end
function RegisterNetEvent(n,f)events[n]=f end
RegisterCommand=no;AddEventHandler=no
lib={notify=function(n)notes[#notes+1]=n end,callback={await=function(name,_,id,action,data)
 calls[#calls+1]={name=name,id=id,action=action,data=data}
 if name=='ub_vehicles:server:estateView'then return current end
 assert(id==9)
 if name=='ub_vehicles:server:retailView'then return {ok=true,snapshot=snap} end
 assert(name=='ub_vehicles:server:retailAction' and data.revision==4)
 if action=='prepare'then return {ok=true,quote={token='q',total=5}} end
 assert(action=='confirm' and data.token=='q')
 return {ok=true,message='Kupljeno',receipt={id=1,total=5},snapshot=snap}
end}}
dofile('client/estate.lua')
events['ub_properties:client:openEstate']('property',9)
local function request(route,data)local r;nui[route](data or {},function(v)r=v end);return r end
assert(request('retailView',{id=999}).ok and calls[#calls].id==9)
assert(request('retailAction',{id=999,action='prepare',data={revision=4,sku='water',quantity=1,priceCents=300}}).quote.token=='q')
assert(request('retailAction',{id=999,action='confirm',data={revision=4,token='q'}}).receipt.total==5)
assert(notes[#notes].type=='success')
current={id=9,kind='property',business=true,owned=true,owner=true}
events['ub_properties:client:openEstate']('property',9)
assert(not request('retailView').ok)
print('F4 mocked client bridge: canonical selected ID, receipt notification and owner/customer access passed')
