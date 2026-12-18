-- Exercise production callbacks with mocked server identity, position and DB.
local callbacks,db,boot={}, {}, nil
local function vec(x,y,z,w)return {x=x,y=y,z=z,w=w}end
vector3,vector4,vec3,vec4=vec,vec,vec,vec
local function defaults()
 JobsConfig={List={drvosjeca={label='Drvosječa',base=vec(10,20,30)},mehanicar={label='Mehaničar',base=vec(20,30,40)},farmer={label='Farmer',base=vec(100,100,10),task={points={vec(1,2,3)}}}},HJobs={farmer=true},MechanicPoints={vec(400,500,30,90)}}
 DrvosjecaConfig={forest={vec(101,102,30,20),vec(110,120,30,60)}}
end
defaults()
local pos=vec(200,300,40,90);local inVehicle,bucket,dead,jailed,deny=false,0,false,false,false
function GetConvarInt(k)return k=='ub_job_layout_enabled' and 1 or 0 end
function GetPlayerPed(s)return s end
function GetEntityHealth()return dead and 0 or 100 end
function GetVehiclePedIsIn()return inVehicle and 12 or 0 end
function GetPlayerRoutingBucket()return bucket end
function GetEntityCoords()return pos end
function GetEntityHeading()return pos.w end
function GetResourceState()return 'started'end
exports={ub_core={IsUBHeadAdmin=function(_,s)return s==1 and not deny end},qbx_core={GetPlayer=function(_,s)return {PlayerData={citizenid='c'..s,metadata={}}}end},ub_police={IsPoliceJailed=function()return jailed end,IsPoliceDetainee=function()return false end}}
lib={callback={register=function(n,f)callbacks[n]=f end}}
local history=0
MySQL={ready=function(fn)boot=fn end,query={await=function(q,a)
 if q=='SELECT * FROM ub_job_map_points' then local out={};for _,r in pairs(db)do out[#out+1]=r end;return out end
 assert(q:find('CALL ub_job_map_save',1,true));local k=a[1]..':'..a[2]..':'..a[3];local old=db[k];assert((old and old.revision or 0)==a[4])
 db[k]={job=a[1],point_kind=a[2],slot_no=a[3],revision=a[4]+1,mode=a[5],x=a[6],y=a[7],z=a[8],w=a[9],updated_by=a[10]};history=history+1;return {}
end}}
local function run()dofile('resources/ub_jobs/server/job_layout.lua')end
local function api(n,s,d)return callbacks['ub_jobs:server:jobMap'..n](s,d)end
local function row(kind,job,slot)
 local r=api('AdminView',1);assert(r.ok)
 for _,z in ipairs(r.rows)do if z.job==job and z.kind==kind and z.slot==slot then return z end end
end
local function save(job,kind,slot,rev,mode,src)
 return api('AdminSave',src or 1,{job=job,kind=kind,slot=slot,revision=rev,mode=mode,reason='Test mapa',x=9999,y=9999,z=9999})
end
run();assert(not UBJobMapReady() and not api('Public',1));boot();assert(UBJobMapReady())
assert(not api('AdminView',2).ok and not save('drvosjeca','base',1,0,'mapped',2).ok)
assert(not save('farmer','task',1,0,'mapped').ok) -- active H workflow must not expose legacy checkpoints
assert(not save('drvosjeca','tree',99,0,'mapped').ok)
inVehicle=true;assert(not save('drvosjeca','base',1,0,'mapped').ok);inVehicle=false
bucket=2;assert(not save('drvosjeca','base',1,0,'mapped').ok);bucket=0
dead=true;assert(not save('drvosjeca','base',1,0,'mapped').ok);dead=false
jailed=true;assert(not save('drvosjeca','base',1,0,'mapped').ok);jailed=false
pos=vec(0/0,200,20,50);assert(not save('drvosjeca','base',1,0,'mapped').ok)
pos=vec(200,300,40,90)
assert(save('drvosjeca','base',1,0,'mapped').ok)
local z=row('base','drvosjeca',1);assert(z.pending and z.active.x==10 and z.saved.x==200 and z.revision==1)
assert(api('Public',1).bases.drvosjeca.x==10 and JobsConfig.List.drvosjeca.base.x==10)
assert(not save('drvosjeca','base',1,0,'mapped').ok and history==1)
pos=vec(110,120,30,60);assert(not save('drvosjeca','tree',1,0,'mapped').ok)
pos=vec(300,300,30,40);assert(save('drvosjeca','tree',1,0,'mapped').ok)
pos=vec(900,800,40,100);assert(save('mehanicar','mechanic',1,0,'mapped').ok)
assert(JobsConfig.MechanicPoints[1].x==400 and DrvosjecaConfig.forest[1].x==101)
defaults();run();boot();assert(UBJobMapReady() and UBJobMapBaseMapped('drvosjeca'))
assert(api('Public',2).bases.drvosjeca.x==200 and api('Public',2).forest[1].x==300 and JobsConfig.MechanicPoints[1].x==900)
assert(not row('base','drvosjeca',1).pending)
assert(save('drvosjeca','base',1,1,'default').ok and JobsConfig.List.drvosjeca.base.x==200)
defaults();run();boot();assert(JobsConfig.List.drvosjeca.base.x==10 and not UBJobMapBaseMapped('drvosjeca'))
db.invalid={job='invalid',point_kind='base',slot_no=1,revision=1,mode='default'}
defaults();run();boot();assert(not UBJobMapReady() and not api('Public',1))
print('K3 staged mapping, head-only, canonical slots, no injected position, restart, overlap, stale revision and fail-closed tests passed')
