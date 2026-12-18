local commands,events,threads,registry,notices={}, {}, {}, {}, {}
local admin=true;local driver=0;local exists=false;local clock=0;local hash=123
function RegisterCommand(n,f)commands[n]=f end
function AddEventHandler(n,f)events[n]=f end
function CreateThread(f)threads[#threads+1]=f end
function Wait()coroutine.yield()end
function GetGameTimer()clock=clock+3500;return clock end
function UBFleetAdminIdentity(s)if s==1 and admin then return 'ADMIN',11 end end
function GetPlayerPed(s)return s==1 and 11 or 22 end
function GetPlayers()return {'1','2'}end
function GetPlayerRoutingBucket()return 0 end
function GetVehiclePedIsIn(p)return p==driver and 100 or 0 end
function GetPedInVehicleSeat(v,s)return s==-1 and driver or 0 end
function GetEntityCoords()return {x=10,y=10,z=10}end
function GetEntityHeading()return 0 end
function joaat()return hash end
function CreateVehicleServerSetter(h,k)assert(h==hash and k=='automobile');exists=true;return 100 end
function DoesEntityExist()return exists end
function NetworkGetNetworkIdFromEntity()return 55 end
function GetEntityModel()return hash end
function SetEntityRoutingBucket()end
function SetEntityOrphanMode()end
function SetVehicleNumberPlateText()end
function SetVehicleDoorsLocked()end
function SetVehicleEngineOn()end
function DeleteEntity()exists=false end
local st={set=function(self,k,v)self[k]=v end}
function Entity()return {state=st}end
function TriggerClientEvent(n,s,data)notices[#notices+1]={n,s,data}end
function TaskLeaveVehicle(p)assert(p==22);driver=0 end
function UBFleetRepairPhysical()return true end
local p={PlayerData={citizenid='ADMIN'}}
exports=setmetatable({qbx_core={GetPlayer=function()return p end},ub_core={IsUBHeadAdmin=function()return admin end},qbx_vehiclekeys={GiveKeys=function()return true end,RemoveKeys=function()return true end}},{__call=function(_,n,f)registry[n]=f end})
lib={callback={await=function(_,_,model)return model=='adder' and 'automobile' or nil end}}
dofile('resources/ub_core/server/admin_vehicle.lua')
commands.aveh(2,{'adder'});assert(not exists)
commands.aveh(1,{'bad'});assert(not exists)
commands.aveh(1,{'adder'});assert(exists and st.ubAdminVehicle and st.ubAdminDriver==1 and registry.IsAdminSpawnedVehicle(100))
local t=coroutine.create(threads[1]);assert(coroutine.resume(t));driver=22;assert(coroutine.resume(t));assert(driver==0 and notices[#notices][1]=='ub_core:client:adminVehicleDenied')
driver=11;commands.adveh(1);assert(exists);driver=0;assert(UBAdminVehicleCurrent(1,100,'repair').ok);commands.adveh(1);assert(not exists)
commands.aveh(1,{'adder'});assert(exists);admin=false;assert(coroutine.resume(t));assert(not exists)
print('K5.3 Admin vehicle mock: head only, model check, server protection, non-owner ejected, occupied removal refused, repair, cleanup on authority loss')
