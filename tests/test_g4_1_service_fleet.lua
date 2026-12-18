-- Mock the authoritative civil fleet; no live GTA or MariaDB.
local V={};V.__index=V
function vector3(x,y,z)return setmetatable({x=x,y=y,z=z},V)end
function V.__sub(a,b)return vector3(a.x-b.x,a.y-b.y,a.z-b.z)end
function V.__len(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
local people={[1]='A',[2]='B',[3]='C'}
local employed={A='taxi',B='taxi'}
local callbacks,events,ex,threads,veh,positions,seats,commands={},{},{},{},{},{},{},{}
local seq,revoked,issued,ejected=100,0,0,0
local seatcar={}
local license=true
JobsConfig={PoliceJobNames={},FleetEnabled=true,LockedSpecialJobs={},FleetSlots={taxi={{x=0,y=0,z=0,w=0}}},List={taxi={label='Taxi',vehicle='taxi',vehSpawn=true,base=vector3(0,0,0),fleetCount=1,quitPaydays=0}}}
lib={callback={register=function(n,f)callbacks[n]=f end}}
exports=setmetatable({qbx_core={GetPlayer=function(_,id)return people[id] and {PlayerData={citizenid=people[id],job={name='unemployed'}}}end},ub_core={RecordEmployment=function()return true end},qbx_vehiclekeys={GiveKeys=function()issued=issued+1;return true end,RemoveKeys=function()revoked=revoked+1;return true end}},{__call=function(_,n,f)ex[n]=f end})
function CheckJobLicense()return license end
function RegisterNetEvent(n,f)events[n]=f end
function AddEventHandler(n,f)events[n]=f end
function RegisterCommand(n,f)commands[n]=f end
function TriggerEvent()end
function TriggerClientEvent()end
function CreateThread(fn)threads[#threads+1]=coroutine.create(fn)end
function Wait()coroutine.yield()end
function GetGameTimer()return 10000 end
function GetPlayerPed(src)return people[src] and src or 0 end
function GetPlayers()return {'1','2','3'} end
function GetEntityHealth()return 100 end
function GetPlayerRoutingBucket()return 0 end
function GetEntityCoords(e)return positions[e] or vector3(0,0,0)end
function GetVehiclePedIsIn(ped)return seatcar[ped] or 0 end
function GetPedInVehicleSeat(v,seat)return seats[v] and seats[v][seat] or 0 end
function DoesEntityExist(e)return veh[e]~=nil end
function NetworkGetNetworkIdFromEntity(e)return e end
function joaat(m)return m end
function GetEntityModel(e)return veh[e] and veh[e].model end
function GetAllVehicles()local a={};for v in pairs(veh)do a[#a+1]=v end;return a end
function CreateVehicleServerSetter(model,kind,x,y,z)
 seq=seq+1;veh[seq]={model=model,state={}};positions[seq]=vector3(x,y,z);return seq
end
function SetVehicleNumberPlateText()end
function SetEntityOrphanMode()end
function SetVehicleDoorsLocked(v,n)veh[v].lock=n end
function Entity(e)return {state={set=function(_,k,v)veh[e].state[k]=v end}}end
function DeleteEntity(v)veh[v]=nil end
function TaskLeaveVehicle()ejected=ejected+1 end
function SetVehicleEngineOn()end
MySQL={single={await=function(_,p)return employed[p[1]] and {job=employed[p[1]]}end},update={await=function()return 1 end}}
dofile('resources/ub_jobs/server/main.lua')
local function run(i)local ok,e=coroutine.resume(threads[i]);assert(ok,e)end
local function restore(s)source=s;events['ub_jobs:server:restoreEmployment']()end
run(2);local v=seq
assert(ex.IsJobServiceVehicle(v) and veh[v].lock==2 and veh[v].state.ubServiceDriver==0)
restore(1);restore(2);restore(3)
local claim=callbacks['ub_jobs:server:spawnJobVehicle']
assert(not claim(3))
license=false;assert(not claim(1));license=true
assert(claim(1)==v and issued==1 and veh[v].lock==1 and veh[v].state.ubServiceDriver==1)
assert(IsPlayersJobVehicle(1,v) and not IsPlayersJobVehicle(2,v) and not claim(2))
seats[v]={[0]=3};seatcar[3]=v
run(3);run(3);assert(ejected==0)
assert(ex.RefreshFleet() and seq==v) -- passenger and reservation preserved
seats[v]={[-1]=3};run(3);assert(ejected==1)
seats[v]=nil;seatcar[3]=nil
employed.A=nil;run(4);run(4)
assert(revoked==1 and veh[v].lock==2 and not IsPlayersJobVehicle(1,v))
assert(not claim(1) and claim(2)==v)
people[2]='OTHER';run(3);assert(veh[v].state.ubServiceDriver==0 and not IsPlayersJobVehicle(2,v))
assert(ex.RefreshFleet() and seq~=v and not ex.IsJobServiceVehicle(v))
print('G4.1 civil fleet: employment, licence, reservation, passenger, unauthorized driver, payday, job loss and reused source')
