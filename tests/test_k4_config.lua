local callbacks,ex,convars,db,history={},{},{},{},{}
local players={}
local isHead=true
local cid='admin-char'
local boot
function SetConvarReplicated(k,v)convars[k]=v end
function SetConvar(k,v)convars[k]=v end
function GetConvarInt(k,d)return tonumber(convars[k]) or d end
function GetPlayers()return players end
function GetPlayerIdentifierByType()return 'license:abcdef' end
exports=setmetatable({ub_core={IsUBHeadAdmin=function(_,s)return s==1 and isHead end},qbx_core={GetPlayer=function(_,s)return s==1 and {PlayerData={citizenid=cid}} or nil end}},{__call=function(_,k,v)ex[k]=v end})
lib={callback={register=function(k,v)callbacks[k]=v end}}
dofile('resources/ub_core/shared/economy_policy.lua')
dofile('resources/ub_core/server/k4_catalog.lua')
for k,v in pairs(UBK4Catalog)do db[k]={config_key=k,default_value=v.default,min_value=v.min,max_value=v.max,active_value=v.default,desired_value=v.default,revision=0,active_revision=0}end
local function rows()
 local r={}
 for k,v in pairs(db)do local x={};for f,n in pairs(v)do x[f]=n end;r[#r+1]=x end
 return r
end
MySQL={ready=function(fn)boot=fn end,query={await=function(q,p)
 if q=='SELECT * FROM ub_k4_settings' then return rows() end
 if q:find('CALL ub_k4_save',1,true) then
  local k,rev,val,a,why=table.unpack(p);local r=db[k];assert(r and r.revision==rev and val>=r.min_value and val<=r.max_value)
  history[#history+1]={config_key=k,revision=rev+1,old_value=r.desired_value,new_value=val,actor=a,reason=why}
  r.revision=rev+1;r.desired_value=val;return {}
 end
 if q:find('FROM ub_k4_history',1,true) then return history end
 error(q)
end},update={await=function(q)
 assert(q:find('SET active_value=desired_value',1,true))
 for _,r in pairs(db)do r.active_value=r.desired_value;r.active_revision=r.revision end
 return 1
end}}
local function load()dofile('resources/ub_core/server/k4_config.lua');assert(not ex.IsK4Ready());boot()end
local k='job.farmer.salary'
db[k].desired_value=55;db[k].revision=1
db['eco.savingsRate'].desired_value=100;db['eco.savingsRate'].revision=1
load()
assert(ex.IsK4Ready() and ex.GetK4Active(k)==55 and UBEconomyPolicy.savings.weeklyRate==.01)
assert(ex.GetK4JobRules().farmer.salary==55)
local view,save=callbacks['ub_core:server:k4View'],callbacks['ub_core:server:k4Save']
assert(view(1).ok and #view(1).rows==262)
assert(not view(2).ok and not save(2,{key=k,revision=1,value=77,reason='test'}).ok)
isHead=false;assert(not save(1,{key=k,revision=1,value=77,reason='test'}).ok);isHead=true
assert(not save(1,{key='unknown',revision=0,value=1,reason='test'}).ok)
assert(not save(1,{key=k,revision=1,value=0,reason='test'}).ok)
assert(not save(1,{key=k,revision=1,value=66.5,reason='test'}).ok)
assert(not save(1,{key=k,revision=1,value=66,reason='  '}).ok)
assert(save(1,{key=k,revision=1,value=77,reason='balans'}).ok)
assert(not save(1,{key=k,revision=1,value=80,reason='stale'}).ok)
assert(ex.GetK4Active(k)==55 and db[k].desired_value==77)
assert(callbacks['ub_core:server:k4History'](1).rows[1].old_value==55)
load();assert(ex.GetK4Active(k)==55) -- resource restarts do NOT activate
convars.ub_k4_boot_applied=nil;players={'1'};load();assert(ex.GetK4Active(k)==55)
convars.ub_k4_boot_applied=nil;players={};load();assert(ex.GetK4Active(k)==77)
db[k].max_value=99999;load();assert(not ex.IsK4Ready() and ex.GetK4Active(k)==nil)
print('K4 mocks: activation, CAS, authority, bounds, audit, staged values, resource restart and fail-closed boot passed')
