-- Same UnitedBalkan shared NUI for all H workflows. Only server callbacks advance progress.
local H,U=UBCivilWork,UBUI
local task,busy=nil,false
local function api(k,d)return lib.callback.await('ub_jobs:server:'..k,false,d)end
local function say(r)lib.notify({title='UnitedBalkan | Radni zadatak',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})end
local function opt(t,d,f)return {title=t,description=d,onSelect=f}end
local function menu(id,t,o)U.registerContext({id=id,title='UnitedBalkan | '..t,options=o});U.showContext(id)end
local function confirm(t,d)return U.alertDialog({header=t,content=d,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'end
local function gps(p)if p and p.x and p.y then SetNewWaypoint(tonumber(p.x),tonumber(p.y))end end
local function hud(t)
 task=t
 if t then TriggerEvent('ub_hud:client:setTask',{title=JobsConfig.List[t.job].label,sub=('%d/%d · %s%s'):format(t.step,t.total,t.label,t.job=='ribar' and (' · '..(t.fish or 0)..'/7 riba') or '')})
 else TriggerEvent('ub_hud:client:setTask',nil)end
end
local function apply(r)
 say(r)
 if r and r.ok then if r.task then hud(r.task);gps(r.task.coords)elseif task then hud(nil)end end
end
local function entity(net)
 if not net then return nil end
 local untilAt=GetGameTimer()+4000
 repeat if NetworkDoesEntityExistWithNetworkId(net) then local e=NetworkGetEntityFromNetworkId(net);if e~=0 and DoesEntityExist(e) then return e end end;Wait(50)until GetGameTimer()>=untilAt
end
local function control(e)
 if not e then return false end
 local untilAt=GetGameTimer()+2500
 repeat if NetworkHasControlOfEntity(e) then return true end;NetworkRequestControlOfEntity(e);Wait(50)until GetGameTimer()>=untilAt
 return false
end
local function passengerSeat(v)
 for i=0,GetVehicleMaxNumberOfPassengers(v)-1 do if IsVehicleSeatFree(v,i) then return i end end
end
local function action()
 if busy or not task then return end
 busy=true;local d={key=task.key,step=task.step};local r=api('civilStepStart',d)
 if not r or not r.ok then say(r);busy=false;return end
 local t=r.task;local e=t.entity and entity(t.entity);local v=t.vehicle and entity(t.vehicle)
 local valid=not t.entity or e~=nil
 if t.op=='board' or t.op=='alight' or t.op=='tow' or t.op=='towDrop' then valid=valid and e and v and control(e)end
 local flight=t.op=='board' and v and IsThisModelAPlane(GetEntityModel(v))
 local seat=t.op=='board' and v and passengerSeat(v)
 if t.op=='board' and seat==nil then valid=false end
 local fx,tool
 if valid and t.op=='board' then
  ClearPedTasksImmediately(e);FreezeEntityPosition(e,false);SetBlockingOfNonTemporaryEvents(e,true)
  if flight then TaskWarpPedIntoVehicle(e,v,seat)else TaskEnterVehicle(e,v,10000,seat,1.0,1,0)end
 elseif valid and t.op=='alight' then
  TaskLeaveVehicle(e,v,0)
  CreateThread(function()Wait(3500);if DoesEntityExist(e) and not IsPedInAnyVehicle(e,false) then TaskStandStill(e,20000)end end)
 elseif valid and t.op=='tow' then
  AttachEntityToEntity(e,v,0,0,-0.65,1.20,0,0,0,false,false,false,false,2,true)
  valid=IsEntityAttachedToEntity(e,v)
 elseif valid and t.op=='towDrop' then
  -- Target remains attached until the server has validated transport and disposed of the NPC-only vehicle.
  valid=IsEntityAttachedToEntity(e,v)
 elseif valid and t.op=='tend' and e and control(e) then
  TaskStartScenarioInPlace(e,'WORLD_HUMAN_SUNBATHE_BACK',0,true)
 elseif valid and t.op=='fire' then
  RequestNamedPtfxAsset('core');local cutoff=GetGameTimer()+2000
  while not HasNamedPtfxAssetLoaded('core') and GetGameTimer()<cutoff do Wait(25)end
  if HasNamedPtfxAssetLoaded('core') then UseParticleFxAssetNextCall('core');fx=StartParticleFxLoopedAtCoord('ent_amb_fire_ring',t.coords.x,t.coords.y,t.coords.z,0,0,0,1.0,false,false,false,false)end
 elseif valid and t.op=='dj' then SendNUIMessage({action='civilDJStart'})end
 if valid and (t.op=='fish' or t.op=='fire') then
  local m=joaat(t.op=='fish' and 'prop_fishing_rod_01' or 'prop_fire_exting_1a')
  RequestModel(m);local cutoff=GetGameTimer()+2000
  while not HasModelLoaded(m) and GetGameTimer()<cutoff do Wait(25)end
  if HasModelLoaded(m) then
   tool=CreateObjectNoOffset(m,0,0,0,false,false,false)
   if tool~=0 then SetEntityCollision(tool,false,false);AttachEntityToEntity(tool,PlayerPedId(),GetPedBoneIndex(PlayerPedId(),57005),0.08,0.02,0,0,90,0,false,false,false,false,2,true)end
   SetModelAsNoLongerNeeded(m)
  end
 end
 if not valid then api('civilCancel');hud(nil);say({message='NPC, sjedište ili stvarni objekt nije dostupan.'});busy=false;return end
 if t.op=='board' and not flight then
  -- NPC-only fallback for blocked navigation. Server still validates exact passenger and vehicle.
  CreateThread(function()
   Wait(5500)
   if busy and task and task.key==d.key and DoesEntityExist(e) and DoesEntityExist(v) and not IsPedInVehicle(e,v,false) and IsVehicleSeatFree(v,seat) and #(GetEntityCoords(e)-GetEntityCoords(v))<=8 and control(e) then TaskWarpPedIntoVehicle(e,v,seat)end
  end)
 end
 local anim=t.scenario and t.mode=='foot' and {scenario=t.scenario} or nil
 if t.op=='dj' then anim={dict='anim@mp_player_intcelebrationmale@dj',clip='dj'}end
 local ok,done=pcall(lib.progressBar,{duration=t.duration,label=t.label,canCancel=true,useWhileDead=false,disable={move=true,car=true,combat=true},anim=anim})
 if tool and tool~=0 and DoesEntityExist(tool)then DeleteEntity(tool)end
 if fx and fx~=0 then StopParticleFxLooped(fx,false)end
 if t.op=='dj' then SendNUIMessage({action='civilDJStop'})end
 if ok and done then
  r=api('civilStepFinish',d)
  if r and r.ok then apply(r)else say(r);api('civilCancel');hud(nil)end
 else api('civilCancel');hud(nil);say({message='Radnja otkazana.'})end
 busy=false
end
local function work()
 if busy then return end
 local r=api('civilView');if not r or not r.ok then say(r);return end
 local rows={};local j=r.job
 if r.task then
  hud(r.task);local t=r.task
  rows[#rows+1]=opt(('%d/%d · %s'):format(t.step,t.total,t.label),t.route..(j=='ribar' and (' · '..(t.fish or 0)..'/7 riba') or ''),nil)
  rows[#rows+1]=opt('GPS',nil,function()gps(t.coords)end)
  rows[#rows+1]=opt('Izvrši radnju',nil,action)
  if j=='ribar' and t.step==2 and t.fish>0 then rows[#rows+1]=opt('Vrati se i predaj ulov',nil,function()apply(api('civilFishReturn'))end)end
  rows[#rows+1]=opt('Otkaži zadatak','Bez isplate.',function()if confirm('Otkaz','Prekinuti rutu?')then apply(api('civilCancel'))end end)
 else
  rows[#rows+1]=opt('Zatraži novi radni zadatak',('Limit $%d po paydayu.'):format(JobsConfig.List[j].cap),function()apply(api('civilStart'))end)
  if j=='slepa' then rows[#rows+1]=opt('Policijski šlep zahtjevi',nil,function()ExecuteCommand('slepdojave')end)end
  if j=='zastitar' then rows[#rows+1]=opt('Privatni ugovor s igračem',nil,function()ExecuteCommand('pratnjaigraca')end)end
 end
 menu('ub_civil_work',JobsConfig.List[j].label,rows)
end
for j in pairs(H.jobs)do RegisterCommand(JobsConfig.List[j].cmd,work,false)end
RegisterCommand('radni',work,false)
RegisterCommand('radnja',action,false)
RegisterCommand('predajribu',function()if not busy then apply(api('civilFishReturn'))end end,false)
RegisterCommand('otkazirada',function()if not busy then apply(api('civilCancel'))end end,false)
RegisterNetEvent('ub_jobs:client:civilEnded',function(key)if task and task.key==key then hud(nil)end end)
AddEventHandler('ub_jobs:client:jobChanged',function()if task then hud(nil)end;SendNUIMessage({action='civilDJStop'})end)
CreateThread(function()
 while true do
  local delay=400
  if task and not busy then
   local p=GetEntityCoords(PlayerPedId());local c=task.coords;local d=#(p-vector3(c.x,c.y,c.z))
   if d<50 then
    delay=0;DrawMarker(1,c.x,c.y,c.z-0.8,0,0,0,0,0,0,2.0,2.0,0.8,40,190,110,140,false,false,2,false,nil,nil,false)
    if d<((task.mode=='park') and 9 or 6) and IsControlJustReleased(0,47) then action()end
   end
  end
  Wait(delay)
 end
end)
-- Server state describes virtual cargo. Nearby clients render whitelisted local-only props;
-- these props never become tradeable items or the source of payout.
local props={}
local function clearCargo(v)
 local x=props[v];if not x then return end
 for _,o in ipairs(x.objects)do if DoesEntityExist(o)then DeleteEntity(o)end end;props[v]=nil
end
local offsets={crate={0,-1.2,0.8},bag={0,-1.1,0.7},mail={0,-1.1,0.7},ore={0,-1.4,1.0},coffin={0,-1.1,0.7},pallet={0,1.35,0.25}}
CreateThread(function()
 while true do
  Wait(1000)
  local p=GetEntityCoords(PlayerPedId());local visible={}
  for _,v in ipairs(GetGamePool('CVehicle'))do
   if #(GetEntityCoords(v)-p)<100 then
    local state=Entity(v).state.ubCivilCargo
    if type(state)=='table' and type(state.key)=='string' and H.models[state.kind] and type(state.count)=='number' and state.count>=1 and state.count<=4 and state.count%1==0 then
     visible[v]=true;local sig=state.key..':'..state.kind..':'..state.count
     if not props[v] or props[v].sig~=sig then
      clearCargo(v);local model=joaat(H.models[state.kind]);RequestModel(model)
      local untilAt=GetGameTimer()+1500;while not HasModelLoaded(model) and GetGameTimer()<untilAt do Wait(25)end
      if HasModelLoaded(model) then
       local t={sig=sig,objects={}};props[v]=t;local o=offsets[state.kind]
       for i=1,state.count do
        local e=CreateObjectNoOffset(model,0,0,0,false,false,false);if e~=0 then SetEntityCollision(e,false,false);AttachEntityToEntity(e,v,0,o[1]+(i-1)*0.25,o[2],o[3],0,0,0,false,false,false,false,2,true);t.objects[#t.objects+1]=e end
       end;SetModelAsNoLongerNeeded(model)
      end
     end
    end
   end
  end
  for v in pairs(props)do if not visible[v] or not DoesEntityExist(v) then clearCargo(v)end end
 end
end)
AddEventHandler('onResourceStop',function(r)if r==GetCurrentResourceName() then for v in pairs(props)do clearCargo(v)end;SendNUIMessage({action='civilDJStop'})end end)
local function admin(job)
 local r=api('civilMapList',job);if not r or not r.ok then say(r);return end
 local function write(d)d.job=job;say(api('civilMapWrite',d));admin(job)end
 local rows={opt('Mapiraj novu rutu (tačka A)','Nova ruta neaktivna.',function()
  local d=U.inputDialog('Naziv rute',{{type='input',label='Naziv',min=3,max=80,required=true}})
  if d then write({action='new',label=d[1]})end
 end)}
 for _,z in ipairs(r.rows or {})do
  rows[#rows+1]=opt(z.label,tonumber(z.enabled)==1 and 'Aktivna' or 'Neaktivna',function()
   local a={};local def=H.jobs[job]
   for _,s in ipairs(def.steps)do a[#a+1]=opt(s.point:upper()..' · '..s.label,s.mode,nil)end
   for _,k in ipairs({'a','b','c'})do
    local p={x=z[k..'x'],y=z[k..'y']}
    if p.x and p.y then a[#a+1]=opt('GPS '..k:upper(),nil,function()gps(p)end)end
    if tonumber(z.enabled)==0 then a[#a+1]=opt('Mapiraj '..k:upper(),'Trenutna lokacija.',function()if confirm('Mapiranje','Sačuvati stvarnu lokaciju?')then write({action='map',point=k,id=tonumber(z.id),revision=tonumber(z.revision)})end end)end
   end
   a[#a+1]=opt(tonumber(z.enabled)==1 and 'Deaktiviraj' or 'Aktiviraj','Aktiviraj tek nakon provjere svih tačaka u igri.',function()
    if confirm('Potvrda','Potvrdi promjenu statusa?')then write({action='enabled',id=tonumber(z.id),revision=tonumber(z.revision),enabled=tonumber(z.enabled)==1 and 0 or 1})end
   end)
   a[#a+1]=opt('Nazad',nil,function()admin(job)end);menu('ub_civil_map_detail',z.label,a)
  end)
 end
 menu('ub_civil_map',JobsConfig.List[job].label,rows)
end
function UBOpenCivilRouteAdmin(job)if H.jobs[job] then admin(job)end end
RegisterCommand('radnekonfig',function()
 local rows={}
 for j in pairs(H.jobs)do rows[#rows+1]=opt(JobsConfig.List[j].label,nil,function()admin(j)end)end
 table.sort(rows,function(a,b)return a.title<b.title end);menu('ub_civil_admin','Mapiranje legalnih poslova',rows)
end,false)
