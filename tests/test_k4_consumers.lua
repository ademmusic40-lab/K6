-- Verify the real shared rules, boot job-layout adapter and vehicle catalog consume changed values.
local callbacks,ex,boot={}, {},nil
local function vec(x,y,z,w)return {x=x,y=y,z=z,w=w}end
vec3,vec4,vector3,vector4=vec,vec,vec,vec
function GetConvarInt(k,d)return (k=='ub_k4_enabled' or k=='ub_job_layout_enabled') and 1 or 0 end
function Wait()end
dofile('resources/ub_jobs/shared/jobs_config.lua')
local f=assert(io.open('resources/ub_jobs/shared/drvosjeca_config.lua','r'));local wood=f:read('*a');f:close()
assert(load((wood:gsub('`([^\n`]+)`','"%1"'))))()
dofile('resources/ub_core/server/k4_catalog.lua')
local rules={}
local active={}
for key,m in pairs(UBK4Catalog)do
 active[key]=m.default
 local j,field=key:match('^job%.([%w_]+)%.([%w_]+)$')
 if j then rules[j]=rules[j] or {};rules[j][field]=m.default end
end
for j,c in pairs(JobsConfig.List)do
 local r=assert(rules[j]);for _,field in ipairs({'minLevel','salary','cap','quitPaydays','fleetCount','taskPay'})do if r[field] then assert(c[field]==r[field],j..'.'..field)end end
end
rules.drvosjeca.salary=99;rules.drvosjeca.cap=2300;rules.drvosjeca.taskPay=222;rules.drvosjeca.fleetCount=9;rules.cistac.enabled=0
local coreReady=true
exports=setmetatable({ub_core={IsK4Ready=function()return coreReady end,GetK4JobRules=function()return rules end,GetK4Active=function(_,k)return coreReady and active[k] or nil end}},{__call=function(_,name,fn)ex[name]=fn end})
lib={callback={register=function(n,fn)callbacks[n]=fn end}}
MySQL={ready=function(fn)boot=fn end,query={await=function(q)assert(q=='SELECT * FROM ub_job_map_points');return {}end}}
dofile('resources/ub_jobs/server/job_layout.lua')
assert(not UBJobMapReady() and not callbacks['ub_jobs:server:jobMapPublic']())
boot()
assert(ex.IsJobRulesReady() and JobsConfig.List.drvosjeca.salary==99 and JobsConfig.List.drvosjeca.cap==2300 and JobsConfig.List.drvosjeca.taskPay==222 and JobsConfig.List.drvosjeca.fleetCount==9 and JobsConfig.List.cistac.k4Disabled)
local r=callbacks['ub_jobs:server:jobMapPublic']()
assert(r.rules.drvosjeca.cap==2300 and r.rules.cistac.enabled==0 and #r.forest==14 and #JobsConfig.MechanicPoints==12)
dofile('resources/ub_vehicles/server/catalog.lua')
local rows=ex.GetVehicleCatalog()
assert(#rows==68)
for _,v in ipairs(rows)do assert(v.price==UBK4Catalog['vehicle.'..v.model].default)end
active['vehicle.bobcatxl']=28000
assert(ex.GetVehicleCatalogEntry('BobcatXL').price==28000 and ex.GetVehicleBasePrice('bobcatxl')==28000)
coreReady=false
assert(ex.GetVehicleCatalogEntry('bobcatxl')==nil and #ex.GetVehicleCatalog()==0)
print('K4 consumer mock: all default jobs/68 vehicles match, changed job rules and gated catalog, 14 trees/12 calls preserved')
