local command,events,context,dialog,last,confirmChoice={}, {},nil,nil,nil,'confirm'
local org={id=1,label='Legal',kind='legal',revision=4}
local model='male'
local captured,applied,restored,waypoint=0,0,0,nil
local wearing=false
UBUI={registerContext=function(x)context=x end,showContext=function()end,inputDialog=function()return dialog end,alertDialog=function()return confirmChoice end}
function PlayerPedId()return 10 end
function GetEntityModel()return model=='male' and 'mp_m_freemode_01' or 'mp_f_freemode_01'end
function joaat(s)return s end
function GetPedDrawableVariation()captured=captured+1;return 1 end
function GetPedTextureVariation()return 0 end
function GetPedPropIndex()return -1 end
function GetPedPropTextureIndex()return 0 end
function GetNumberOfPedDrawableVariations()return 20 end
function GetNumberOfPedTextureVariations()return 10 end
function GetNumberOfPedPropDrawableVariations()return 20 end
function GetNumberOfPedPropTextureVariations()return 10 end
function SetPedComponentVariation(_,_,d)if d==2 then applied=applied+1 elseif d==1 then restored=restored+1 end end
function SetPedPropIndex()end
function ClearPedProp()end
function SetNewWaypoint(x,y)waypoint={x,y}end
function RegisterCommand(n,f)command[n]=f end
function RegisterNetEvent(n,f)events[n]=f end
function AddEventHandler(n,f)events[n]=f end
function GetCurrentResourceName()return 'ub_core'end
dofile('resources/ub_core/shared/organizations.lua')
dofile('resources/ub_core/shared/organization_assets.lua')
local outfit={components={},props={}}
for _,s in ipairs(UBOrgAssets.components)do outfit.components[#outfit.components+1]={slot=s,drawable=2,texture=0}end
for _,s in ipairs(UBOrgAssets.props)do outfit.props[#outfit.props+1]={slot=s,drawable=-1,texture=0}end
lib={notify=function()end,callback={await=function(n,_,d)
  if n=='ub_core:server:orgAssetAdminView' then return {ok=true,org=org,points={},templates={{model='bison',quantity=2}},slots={{id=1,model='bison',slot_no=1,x=10,y=20,z=30}},ranks={{rank_no=1,label='Član'}},uniforms={},gear={},loans={}} end
  if n=='ub_core:server:orgAssetAdminAction' then last=d;return {ok=true}end
  if n=='ub_core:server:orgAssetsView' then return {ok=true,label='Legal',points={{kind='equipment',x=10,y=20,z=30}},vehicles={{id=1,model='bison',plate='UO000001',available=true,own=false,pos={x=10,y=20,z=30}}},gear={{item_name='radio',quantity=1,used=0}},loans={},uniforms={{id=1,label='Uniforma',min_rank=1}}} end
  if n=='ub_core:server:orgVehicleClaim' or n=='ub_core:server:orgEquipmentIssue' then last={name=n,data=d};return {ok=true} end
  if n=='ub_core:server:orgUniformWear' then wearing=true;return {ok=true,model='male',token='one',appearance=outfit}end
  if n=='ub_core:server:orgUniformRemove' then assert(d=='one');wearing=false;return {ok=true} end
  error(n)
end}}
dofile('resources/ub_core/client/organization_assets.lua')
local function click(t)
 for _,o in ipairs(context.options)do if o.title==t then assert(o.onSelect,t);o.onSelect();return end end;error('Missing '..t)
end
UBOrgAssetsAdminMenu(1,function()end)
confirmChoice='cancel';click('Mapiraj Skladište');assert(not last)
confirmChoice='confirm';click('Mapiraj Skladište');assert(last.action=='map' and last.kind=='equipment' and last.revision==4)
click('Parking mjesta');click('bison #2');click('Mapiraj mjesto');assert(last.kind=='vehicle' and last.slot==2 and last.model=='bison')
click('Uniforme');dialog={'Članska',1};click('Dodaj uniformu');assert(last.action=='uniform_save' and last.model=='male' and #last.appearance.components==9)
command.orgoprema();click('GPS do skladišta');assert(waypoint[1]==10)
click('Službena vozila');click('bison | UO000001');click('Zaduži vozilo');assert(last.name:find('orgVehicleClaim') and last.data==1)
click('Skladište opreme');click('radio');assert(last.name:find('orgEquipmentIssue') and last.data=='radio')
click('Garderoba');click('Uniforma');assert(wearing and applied==9)
command.uniformaskini();assert(not wearing and restored==9)
print('G4 NUI mock: mapping confirmation, individual slot, captured uniform, GPS, vehicle/equipment issue and restore civilian outfit')
