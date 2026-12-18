-- K3: persisted desired layout; immutable active layout for the entire server boot.
-- No client-supplied coordinates and no changes to job rules, fleet slots or payouts.
local enabled=GetConvarInt('ub_job_layout_enabled',0)==1
local k4=GetConvarInt("ub_k4_enabled",0)==1
local ready=not enabled and not k4
local catalog,active={},{}
local busy=false
local function key(j,k,n)return j..':'..k..':'..n end
local function copy(p)return {x=p.x,y=p.y,z=p.z,w=type(p)=='vector3' and 0 or (p.w or 0)}end
local function int(v,l,h)return type(v)=='number' and v%1==0 and v>=l and v<=h end
local function valid(p)return p and type(p.x)=='number' and type(p.y)=='number' and type(p.z)=='number' and type(p.w)=='number' and math.abs(p.x)<=10000 and math.abs(p.y)<=10000 and math.abs(p.z)<=3000 and p.w>=0 and p.w<360 end
local function add(j,k,n,p,label,apply)
 catalog[key(j,k,n)]={job=j,kind=k,slot=n,default=copy(p),label=label,apply=apply}
end
for j,c in pairs(JobsConfig.List)do
 add(j,'base',1,c.base,'Baza posla',function(p)c.base=vector3(p.x,p.y,p.z)end)
 if c.task and c.task.points and not (JobsConfig.HJobs or {})[j] then
  for n,p in ipairs(c.task.points)do add(j,'task',n,p,'Radna tačka '..n,function(v)c.task.points[n]=vector3(v.x,v.y,v.z)end)end
 end
end
for n,p in ipairs(DrvosjecaConfig.forest)do add('drvosjeca','tree',n,p,'Stablo '..n,function(v)DrvosjecaConfig.forest[n]=vector4(v.x,v.y,v.z,v.w)end)end
for n,p in ipairs(JobsConfig.MechanicPoints)do add('mehanicar','mechanic',n,p,'NPC kvar '..n,function(v)JobsConfig.MechanicPoints[n]=vector4(v.x,v.y,v.z,v.w)end)end
local function load()
 local rows=MySQL.query.await('SELECT * FROM ub_job_map_points')
 if type(rows)~='table' then error('Job layout query not confirmed')end
 local result={}
 for _,r in ipairs(rows)do
  local n=tonumber(r.slot_no);local rev=tonumber(r.revision)
  local id=type(r.job)=='string' and type(r.point_kind)=='string' and n and key(r.job,r.point_kind,n)
  if not id or not catalog[id] or result[id] or not int(rev,1,9007199254740991) or (r.mode~='mapped' and r.mode~='default') then error('Invalid canonical job mapping')end
  local p=r.mode=='mapped' and {x=tonumber(r.x),y=tonumber(r.y),z=tonumber(r.z),w=tonumber(r.w)} or catalog[id].default
  if not valid(p) then error('Invalid job map coordinates')end
  result[id]={revision=rev,mode=r.mode,pos=copy(p)}
 end
 for id,c in pairs(catalog)do if not result[id] then result[id]={revision=0,mode='default',pos=copy(c.default)}end end
 return result
end
function UBJobMapReady()return ready end
if k4 then exports('IsJobRulesReady',UBJobMapReady)end
function UBJobMapBaseMapped(job)local a=active[key(job,'base',1)];return a and a.mode=='mapped' or false end
function UBJobMapBasePublic()
 if not ready then return end
 local out={bases={},forest={},rules={}}
 for j,c in pairs(JobsConfig.List)do
  out.bases[j]=copy(c.base)
  out.rules[j]={minLevel=c.minLevel,salary=c.salary,cap=c.cap,quitPaydays=c.quitPaydays,fleetCount=c.fleetCount,taskPay=c.taskPay,enabled=c.k4Disabled and 0 or 1}
 end
 for i,p in ipairs(DrvosjecaConfig.forest)do out.forest[i]=copy(p)end
 return out
end
local function activate()
 if k4 then
  local rules
  for _=1,120 do
   if exports.ub_core:IsK4Ready() then rules=exports.ub_core:GetK4JobRules();break end
   Wait(250)
  end
  if type(rules)~='table' then error('K4 job rules unavailable')end
  for j,c in pairs(JobsConfig.List)do
   local v=rules[j]
   if type(v)~='table' or not int(v.minLevel,0,100) or not int(v.salary,1,2000) or not int(v.cap,1,10000) or not int(v.quitPaydays,0,100) or not int(v.enabled,0,1)
    or (c.vehicle and not int(v.fleetCount,1,20)) then error('Invalid K4 job '..j)end
   c.minLevel=v.minLevel;c.salary=v.salary;c.cap=v.cap;c.quitPaydays=v.quitPaydays;c.k4Disabled=v.enabled==0
   if v.taskPay then c.taskPay=v.taskPay end
   if v.fleetCount then c.fleetCount=v.fleetCount end
  end
 end
 if not enabled then ready=true;return end
 local result=load()
 for id,c in pairs(catalog)do c.apply(result[id].pos)end
 DrvosjecaConfig.base=JobsConfig.List.drvosjeca.base
 active=result;ready=true
 print('[UB K3] Job layout loaded; staged edits apply on next full restart.')
end
if enabled or k4 then MySQL.ready(function()
 local ok,err=pcall(activate)
 if not ok then print('[UB K3] Job layout unavailable: '..tostring(err)..'. Job work disabled until a successful restart.')end
end)end
lib.callback.register('ub_jobs:server:jobMapPublic',function()return UBJobMapBasePublic()end)
local function answer(ok,message,rows)return {ok=ok,message=message,rows=rows}end
local function actor(src)
 if not int(src,1,65535) or not exports.ub_core:IsUBHeadAdmin(src) then return end
 local p=exports.qbx_core:GetPlayer(src);local id=p and p.PlayerData.citizenid
 if type(id)=='string' and #id>=1 and #id<=50 then return id end
end
local function location(src,id)
 if actor(src)~=id then return end
 local p=exports.qbx_core:GetPlayer(src);local m=p and p.PlayerData.metadata or {};local ped=GetPlayerPed(src)
 if not p or ped==0 or GetEntityHealth(ped)<=0 or GetPlayerRoutingBucket(src)~=0 or GetVehiclePedIsIn(ped,false)~=0 or m.isdead or m.inlaststand then return end
 if GetResourceState('ub_police')~='started' or exports.ub_police:IsPoliceJailed(src)~=false or exports.ub_police:IsPoliceDetainee(src)~=false then return end
 local c=GetEntityCoords(ped);local pos={x=c.x,y=c.y,z=c.z,w=GetEntityHeading(ped)%360}
 if valid(pos) then return pos end
end
lib.callback.register('ub_jobs:server:jobMapAdminView',function(src)
 local id=actor(src);if not id or not enabled or not ready then return answer(false,'Mapiranje poslova nije dostupno.')end
 local ok,desired=pcall(load);if not ok or actor(src)~=id then return answer(false,'Baza mapiranja nije dostupna.')end
 local rows={}
 for k,c in pairs(catalog)do local a,d=active[k],desired[k]
  rows[#rows+1]={job=c.job,jobLabel=JobsConfig.List[c.job].label,kind=c.kind,slot=c.slot,label=c.label,active=a.pos,saved=d.pos,mode=d.mode,revision=d.revision,pending=a.revision~=d.revision}
 end
 table.sort(rows,function(a,b)if a.job~=b.job then return a.job<b.job elseif a.kind~=b.kind then return a.kind<b.kind else return a.slot<b.slot end end)
 return answer(true,nil,rows)
end)
lib.callback.register('ub_jobs:server:jobMapAdminSave',function(src,d)
 local id=actor(src)
 if not id or not enabled or not ready or busy or type(d)~='table' or type(d.job)~='string' or type(d.kind)~='string' or not int(d.slot,1,100) or not int(d.revision,0,9007199254740990) or (d.mode~='mapped' and d.mode~='default') or type(d.reason)~='string' or #d.reason<3 or #d.reason>180 or d.reason:find('[<>^%c]') or not d.reason:match('%S') then return answer(false,'Neispravna ili nedozvoljena promjena.')end
 local k=key(d.job,d.kind,d.slot);if not catalog[k] then return answer(false,'Nepoznata radna tačka.')end
 busy=true
 local ok,r=pcall(function()
  local saved=load();if saved[k].revision~=d.revision then return answer(false,'Zastario prikaz, osvježi meni.')end
  local p=location(src,id);if not p then return answer(false,'Stani pješke u glavnom svijetu kao glavni admin.')end
  local target=d.mode=='mapped' and p or catalog[k].default
  if d.kind=='tree' then
   for other,c in pairs(catalog)do if c.job==d.job and c.kind=='tree' and other~=k then local q=saved[other].pos
    if (q.x-target.x)^2+(q.y-target.y)^2+(q.z-target.z)^2<36 then return answer(false,'Stabla moraju biti udaljena najmanje 6 m.')end
   end end
  end
  MySQL.query.await('CALL ub_job_map_save(?,?,?,?,?,?,?,?,?,?,?,?)',{d.job,d.kind,d.slot,d.revision,d.mode,p.x,p.y,p.z,p.w,id,d.reason,os.time()})
  local result=load()[k]
  if result.revision~=d.revision+1 or result.mode~=d.mode then return answer(false,'Spremanje nije potvrđeno, osvježi meni.')end
  return answer(true,'Sačuvano. Aktivira se nakon potpunog restarta servera.')
 end)
 busy=false
 if not ok then print('[UB K3] Map save failed: '..tostring(r));return answer(false,'Spremanje nije potvrđeno; osvježi meni.')end
 if actor(src)~=id then return answer(false,'Sesija administratora se promijenila.')end
 return r
end)
