-- Real production config and high-slot integration, no GTA or MariaDB runtime.
local callbacks,events,db,boot={}, {}, {}, nil
local mt={}
local function vec(x,y,z,w)return setmetatable({x=x,y=y,z=z,w=w},mt)end
mt.__sub=function(a,b)return vec(a.x-b.x,a.y-b.y,a.z-b.z)end
mt.__len=function(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
vec3,vec4,vector3,vector4=vec,vec,vec,vec
function GetConvarInt(k)return k=='ub_job_layout_enabled' and 1 or 0 end
local function readConfig()
 dofile('resources/ub_jobs/shared/jobs_config.lua')
 local f=assert(io.open('resources/ub_jobs/shared/drvosjeca_config.lua','r'))
 local code=f:read('*a');f:close()
 -- FiveM backtick hash literals are mocked as strings; everything else executes verbatim.
 assert(load((code:gsub('`([^\n`]+)`','"%1"')),'wood config'))()
end
local p=vec(1000,1000,30,95)
function GetPlayerPed(s)return s end
function GetEntityHealth()return 100 end
function GetVehiclePedIsIn()return 0 end
function GetPlayerRoutingBucket()return 0 end
function GetEntityHeading()return p.w end
function GetResourceState()return 'started'end
function GetEntityCoords(e)return e==100 and vec(0,0,30) or p end
local players={GetPlayer=function(_,s)return {PlayerData={citizenid='cid'..s,metadata={}}}end}
exports=setmetatable({ub_core={IsUBHeadAdmin=function(_,s)return s==1 end},qbx_core=players,ub_police={IsPoliceJailed=function()return false end,IsPoliceDetainee=function()return false end}},{__call=function()end})
lib={callback={register=function(n,f)callbacks[n]=f end}}
local function key(j,k,n)return j..':'..k..':'..n end
local function dbset(j,k,n,rev,mode,v)db[key(j,k,n)]={job=j,point_kind=k,slot_no=n,revision=rev,mode=mode,x=v.x,y=v.y,z=v.z,w=v.w}end
MySQL={ready=function(fn)boot=fn end,query={await=function(q,a)
 if q=='SELECT * FROM ub_job_map_points' then local out={};for _,r in pairs(db)do out[#out+1]=r end;return out end
 assert(q:find('CALL ub_job_map_save',1,true));local old=db[key(a[1],a[2],a[3])];assert((old and old.revision or 0)==a[4])
 dbset(a[1],a[2],a[3],a[4]+1,a[5],vec(a[6],a[7],a[8],a[9]));return {}
end},single={await=function()return {earnings=0}end}}
local function start()
 readConfig()
 assert(#DrvosjecaConfig.forest==14 and #JobsConfig.MechanicPoints==12)
 for i,v in ipairs(DrvosjecaConfig.forest)do for k=i+1,14 do local a,b=v,DrvosjecaConfig.forest[k];assert(#(a-b)>=6)end end
 dofile('resources/ub_jobs/server/job_layout.lua');boot();assert(UBJobMapReady())
end
local function api(n,s,d)return callbacks['ub_jobs:server:jobMap'..n](s,d)end
local function save(j,k,n,rev)
 return api('AdminSave',1,{job=j,kind=k,slot=n,revision=rev,mode='mapped',reason='Test K3.1'})
end
-- Existing database mappings from K3 must be preserved and not cause a boot failure.
dbset('drvosjeca','tree',8,4,'mapped',vec(-250,5500,35,80))
dbset('mehanicar','mechanic',6,2,'mapped',vec(900,2300,40,90))
start()
local counts={tree=0,mechanic=0}
for _,r in ipairs(api('AdminView',1).rows)do if counts[r.kind]~=nil then counts[r.kind]=counts[r.kind]+1;assert(r.active and r.saved and r.revision>=0)end end
assert(counts.tree==14 and counts.mechanic==12)
assert(DrvosjecaConfig.forest[8].x==-250 and JobsConfig.MechanicPoints[6].x==900)
local oldTree,oldCall=DrvosjecaConfig.forest[14],JobsConfig.MechanicPoints[12]
p=vec(-95,5550,35,65);assert(save('drvosjeca','tree',14,0).ok)
p=vec(2000,2000,30,90);assert(save('mehanicar','mechanic',12,0).ok)
assert(not save('drvosjeca','tree',15,0).ok and not save('mehanicar','mechanic',13,0).ok)
assert(DrvosjecaConfig.forest[14].x==oldTree.x and JobsConfig.MechanicPoints[12].x==oldCall.x)
start()
local public=api('Public',1)
assert(#public.forest==14 and public.forest[14].x==-95 and public.forest[8].x==-250)
assert(JobsConfig.MechanicPoints[12].x==2000 and JobsConfig.MechanicPoints[6].x==900)
-- Actual wood script initializes all 14 standing states.
function RegisterNetEvent(n,f) events[n]=f end
function AddEventHandler()end
function CreateThread()end
local synced
function TriggerClientEvent(n,s,value)if n=='ub_jobs:client:woodSync'then synced=value end end
source=1
dofile('resources/ub_jobs/server/drvosjeca.lua')
events['ub_jobs:server:woodRequestSync']()
assert(#synced==14 and synced[14]=='standing')
-- Actual mechanic script must select the mapped final point, not a fixed six-point list.
function GetGameTimer()return 10000 end
function MechanicServiceVan()return 100 end
function GetPedInVehicleSeat()return 1 end
function GetAllVehicles()return {} end
function GetHashKey(n)return n end
function DoesEntityExist()return true end
function SetEntityOrphanMode()end
function Entity()return {state={set=function()end}}end
function NetworkGetNetworkIdFromEntity(e)return e end
local spawned
function CreateVehicleServerSetter(model,kind,x,y,z,w)spawned=vec(x,y,z,w);return 200 end
dofile('resources/ub_jobs/server/mechanic.lua')
local random=math.random
math.random=function(n)assert(n==12);return n end
local r=callbacks['ub_jobs:server:mechanicCall'](1)
math.random=random
assert(r and r.net==200 and r.pos.x==2000 and spawned.x==2000 and spawned.w==90)
print('K3.1: 14 actual trees, 12 actual mechanic dispatch points, legacy slots, mapping, restart, wood synchronization and NPC dispatch verified')
