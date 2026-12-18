-- Real dispatcher/lease code, simulated natives and Qbox. No live GTA.
local commands,events,ex,threads={}, {}, {}, {}
local clock=1000
local head=true
local keys=false
local grants,removed,jobReset,orgReset,privateReset,repairs=0,0,0,0,0,0
local pedIn={};local occupied={}
local cid={[1]='ADMIN',[2]='PLAYER'}
local vehicle=100
local coords={[1]={x=0,y=0,z=0},[2]={x=10,y=10,z=0},[100]={x=200,y=20,z=1}}
local function no()end
function GetPlayerPed(s)return cid[s] and s or 0 end
function GetPlayerRoutingBucket()return 0 end
function GetEntityRoutingBucket()return 0 end
function GetEntityHealth()return 100 end
function GetEntitySpeed()return 0 end
function GetVehicleDoorLockStatus()return 2 end
function GetVehicleEngineHealth()return 1000 end
function GetVehicleBodyHealth()return 1000 end
function DoesEntityExist(v)return v==vehicle end
function NetworkGetNetworkIdFromEntity(v)return v+1 end
function GetGameTimer()return clock end
function GetVehiclePedIsIn(p)return pedIn[p] or 0 end
function GetPedInVehicleSeat(v,seat)return occupied[seat] or 0 end
function GetPlayers()return {'1','2'}end
function GetEntityCoords(e)return coords[e]end
function SetEntityCoords(e,x,y,z)coords[e]={x=x,y=y,z=z}end
function GetResourceState()return 'started'end
function GetInvokingResource()return 'ub_jobs'end
SetVehicleDoorsLocked=no;SetVehicleEngineHealth=no;SetVehicleBodyHealth=no
function AddEventHandler(n,f)events[n]=f end
function RegisterCommand(n,f)commands[n]=f end
function TriggerClientEvent(n,s,d)if n=='ub_core:client:fleetAdminEnter' then grants=grants+1 end end
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()coroutine.yield()end
exports=setmetatable({
 ub_core={IsUBHeadAdmin=function(_,s)return s==1 and head end},
 qbx_core={GetPlayer=function(_,s)return cid[s] and {PlayerData={citizenid=cid[s],metadata={}}}end},
 ub_police={IsPoliceJailed=function()return false end,IsPoliceDetainee=function()return false end},
 qbx_vehiclekeys={HasKeys=function()return keys end,GiveKeys=function()keys=true;return true end,RemoveKeys=function()keys=false;removed=removed+1 end},
 ub_jobs={IsJobServiceVehicle=function()return true end,RefreshFleet=function(_,reset)assert(reset);jobReset=jobReset+1;return true end,AdminFleetCurrent=function(_,src,v,action)assert(src==1 and v==100);if action=='repair' then repairs=repairs+1 end;return {ok=true,message=action}end},
 ub_vehicles={AdminResetOwned=function(_,s,a)assert(s==1 and a=='ADMIN');privateReset=privateReset+1;return {reset=2,skipped=1}end}
},{__call=function(_,n,f)ex[n]=f end})
function UBOrgFleetReset()orgReset=orgReset+1;return true end
dofile('resources/ub_core/server/fleet_control.lua')
local function run(i)local ok,e=coroutine.resume(threads[i]);assert(ok,e)end
assert(not UBGrantFleetAdminDrive(2,100,true))
occupied[0]=2;assert(not UBGrantFleetAdminDrive(1,100,true));occupied[0]=nil
assert(UBGrantFleetAdminDrive(1,100,true));assert(grants==1 and keys and UBFleetAdminDriver(100)==1 and coords[1].x==202)
assert(not UBGrantFleetAdminDrive(1,100,true))
occupied[-1]=1;pedIn[1]=100;run(1);run(1)
commands.vr(2);assert(repairs==0)
commands.vr(1);assert(repairs==1)
occupied[-1]=nil;pedIn[1]=nil;run(1);assert(removed==1 and not keys and UBFleetAdminDriver(100)==0)
keys=true;assert(UBGrantFleetAdminDrive(1,100,false));clock=clock+16000;run(1);assert(keys and removed==1)
commands.rac(2);assert(#threads==1)
commands.rac(1);run(2);assert(jobReset==1 and orgReset==1 and privateReset==1)
head=false;assert(not UBGrantFleetAdminDrive(1,100,true));commands.rac(1);assert(#threads==2)
print('K5.2 dispatcher: head/occupant ACL, streamed access, temporary keys, expiration, /vr dispatch, /rac domains once')
