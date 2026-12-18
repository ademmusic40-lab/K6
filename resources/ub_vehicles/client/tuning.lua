-- Tuning preview is a non-networked, non-drivable local clone. Never modifies the real car before payment.
local preview,installation
local opening=false
local seen={}
local function note(msg,kind) lib.notify({title='UB Tuning',description=msg,type=kind or 'inform'}) end
local function nearest()
 local p=GetEntityCoords(PlayerPedId());local best,dist=nil,6.0
 for _,v in ipairs(GetGamePool('CVehicle')) do
  if NetworkGetEntityIsNetworked(v) and Entity(v).state.ubOwnedVin then
   local d=#(GetEntityCoords(v)-p);if d<dist then best,dist=v,d end
  end
 end
 return best
end
local function applyOne(v,d,value,class)
 if d.kind=='mod' or d.kind=='wheels' then
  if d.kind=='wheels' then SetVehicleWheelType(v,(class=='motorcycle' or class=='scooter') and 6 or 0) end
  if value>GetNumVehicleMods(v,d.slot) then return false end
  SetVehicleMod(v,d.slot,value-1,false)
  return GetVehicleMod(v,d.slot)==value-1
 elseif d.kind=='toggle' then
  ToggleVehicleMod(v,d.slot,value==1)
  return IsToggleModOn(v,d.slot)==(value==1)
 elseif d.kind=='xenon' then
  ToggleVehicleMod(v,22,value>0)
  if value>0 then SetVehicleXenonLightsColor(v,value-1) end
  return IsToggleModOn(v,22)==(value>0)
 elseif d.kind=='paint' then
  if value==0 then
   if d.key=='primary' then ClearVehicleCustomPrimaryColour(v) else ClearVehicleCustomSecondaryColour(v) end
  else
   local palette=UBTuning.palette[value];local c=palette.rgb
   if c then
    if d.key=='primary' then SetVehicleCustomPrimaryColour(v,c[1],c[2],c[3]) else SetVehicleCustomSecondaryColour(v,c[1],c[2],c[3]) end
   else
    local primary,secondary=GetVehicleColours(v)
    if d.key=='primary' then ClearVehicleCustomPrimaryColour(v);SetVehicleColours(v,palette.color,secondary);local _,wheel=GetVehicleExtraColours(v);SetVehicleExtraColours(v,palette.pearl,wheel)
    else ClearVehicleCustomSecondaryColour(v);SetVehicleColours(v,primary,palette.color) end
   end
  end
 elseif d.kind=='tint' then SetVehicleWindowTint(v,({[0]=0,3,2,1})[value])
 elseif d.kind=='neon' then
  if value>0 then local c=UBTuning.neonColors[value].rgb;SetVehicleNeonLightsColour(v,c[1],c[2],c[3]) end
  for i=0,3 do SetVehicleNeonLightEnabled(v,i,value>0) end
 end
 return true
end
local function applyMods(v,mods,class)
 if not DoesEntityExist(v) then return false end
 local failed={}
 SetVehicleModKit(v,0)
 for _,d in ipairs(UBTuning.categories) do
  local val=mods[d.key]
  if val~=nil then
   local ok,result=pcall(applyOne,v,d,val,class)
   if not ok or result~=true then failed[#failed+1]=d.label end
  end
 end
 return #failed==0,failed
end
local function cleanup(sendClose)
 local q=preview;preview=nil
 if q then
  if sendClose then TriggerServerEvent('ub_vehicles:server:tuningClose',q.info.token) end
  if q.camera then RenderScriptCams(false,true,250,true,true);DestroyCam(q.camera,false) end
  if q.clone and DoesEntityExist(q.clone) then DeleteEntity(q.clone) end
 end
 SetNuiFocus(false,false);SendNUIMessage({action='tuningHide'})
end
local function pointCamera(q)
 if not q.camera or not DoesEntityExist(q.clone) then return end
 local p=GetEntityCoords(q.clone);local a=math.rad(q.angle)
 SetCamCoord(q.camera,p.x+math.cos(a)*q.distance,p.y+math.sin(a)*q.distance,p.z+q.height)
 PointCamAtCoord(q.camera,p.x,p.y,p.z+0.45)
end
local function initPreview(q)
 local hash=GetEntityModel(q.v)
 RequestModel(hash);local deadline=GetGameTimer()+3500
 while not HasModelLoaded(hash) and GetGameTimer()<deadline do Wait(25) end
 if not HasModelLoaded(hash) or preview~=q then SetModelAsNoLongerNeeded(hash);return false end
 local c=GetEntityCoords(q.v);local h=GetEntityHeading(q.v)
 q.clone=CreateVehicle(hash,c.x,c.y,c.z,h,false,false);SetModelAsNoLongerNeeded(hash)
 if q.clone==0 or not DoesEntityExist(q.clone) then return false end
 SetEntityAsMissionEntity(q.clone,true,true);SetEntityCollision(q.clone,false,false);FreezeEntityPosition(q.clone,true);SetEntityInvincible(q.clone,true)
 SetVehicleDoorsLocked(q.clone,2);SetVehicleEngineOn(q.clone,false,true,true);SetVehicleUndriveable(q.clone,true)
 SetVehicleNumberPlateText(q.clone,'PREVIEW')
 local a,b=GetVehicleColours(q.v);SetVehicleColours(q.clone,a,b)
 local pearl,wheel=GetVehicleExtraColours(q.v);SetVehicleExtraColours(q.clone,pearl,wheel)
 SetVehicleModKit(q.clone,0)
 applyMods(q.clone,q.info.current,q.info.class)
 -- Calculate actual client-side model compatibility on the local clone; no arbitrary property payload sent.
 q.categories={};q.supported={}
 local entry={domain='road',class=q.info.class}
 for _,d in ipairs(UBTuning.categories) do
  if UBTuning.allowed(entry,d) then
   local max=d.max
   if d.kind=='mod' or d.kind=='wheels' then
    if d.kind=='wheels' then SetVehicleWheelType(q.clone,UBTuning.isBike(entry) and 6 or 0) end
    max=math.min(max,math.max(0,GetNumVehicleMods(q.clone,d.slot)))
   end
   if max>0 then
    local options={}
    for n=0,max do if UBTuning.vipAllowed(d,n,q.info.vip) or q.info.current[d.key]==n then options[#options+1]={value=n,label=UBTuning.label(d,n),price=UBTuning.cost(d,n)} end end
    q.supported[d.key]=max;q.categories[#q.categories+1]={key=d.key,label=d.label,group=d.group,options=options}
   end
  end
 end
 q.angle=GetEntityHeading(q.clone)+45
 local low,high=GetModelDimensions(hash);local size=math.max(high.x-low.x,high.y-low.y)
 q.distance=math.max(4.4,math.min(12,size*1.35));q.height=math.max(1.4,math.min(4,size*0.34))
 q.camera=CreateCam('DEFAULT_SCRIPTED_CAMERA',true);pointCamera(q)
 SetCamFov(q.camera,46.0);RenderScriptCams(true,true,250,true,true)
 return true
end
RegisterCommand('tuning',function()
 if opening or preview or installation or IsNuiFocused() or IsPedInAnyVehicle(PlayerPedId(),false) then return note('Ugasi motor i izađi iz vozila prije tuninga.','error') end
 local v=nearest()
 if not v or GetIsVehicleEngineRunning(v) then return note('Priđi svom parkiranom vozilu u tuning radionici.','error') end
 opening=true
 local ok,q=pcall(lib.callback.await,'ub_vehicles:server:tuningOpen',false,NetworkGetNetworkIdFromEntity(v))
 opening=false
 if not ok or not q then return note('Tuning nije dostupan. Provjeri lokaciju, vlasništvo i stanje vozila.','error') end
 preview={info=q,v=v,changes={},anchor=GetEntityCoords(v)}
 local p=preview
 local success,built=pcall(initPreview,p)
 if not success or not built then cleanup(true);return note('Prikaz vozila nije dostupan.','error') end
 SetNuiFocus(true,true)
 SendNUIMessage({action='tuningOpen',info=q,categories=p.categories})
end,false)
RegisterCommand('tuningrad',function(_,args)
 local owner=tonumber(args[1]);local v=nearest()
 if not owner or not v then return note('Upotreba: /tuningrad [ID vlasnika] uz njegovo vozilo u radionici.','error') end
 local ok,r=pcall(lib.callback.await,'ub_vehicles:server:tuningWorker',false,owner,NetworkGetNetworkIdFromEntity(v))
 note(ok and r and 'Ponuda rada poslana vlasniku.' or 'Ponuda odbijena. Provjeri posao, dozvolu i lokaciju.',ok and r and 'success' or 'error')
end,false)
local function checkSelection(q,changes)
 if not q or type(changes)~='table' then return false end
 local count=0
 for key,n in pairs(changes) do
  count=count+1
  if count>UBTuning.maxChanges or not q.supported[key] or type(n)~='number' or n<0 or n%1~=0 or n>q.supported[key] or not UBTuning.vipAllowed(UBTuning.byKey[key],n,q.info.vip) and q.info.current[key]~=n then return false end
 end
 return true
end
RegisterNUICallback('tuningPreview',function(d,cb)
 local q=preview
 if not q or q.awaiting or not checkSelection(q,d.changes) then cb({ok=false});return end
 local wanted={}
 for k,v in pairs(q.info.current) do wanted[k]=v end
 for k in pairs(q.changes) do if wanted[k]==nil then wanted[k]=0 end end
 for k,v in pairs(d.changes) do wanted[k]=v end
 local ok,applied=pcall(applyMods,q.clone,wanted,q.info.class)
 if not ok or not applied then
  -- Reapply the last valid preview; unsupported slots must not be offered as working.
  local restore={};for k,v in pairs(q.info.current) do restore[k]=v end
  for k in pairs(d.changes) do if restore[k]==nil then restore[k]=0 end end
  for k,v in pairs(q.changes) do restore[k]=v end
  pcall(applyMods,q.clone,restore,q.info.class);cb({ok=false,message='Ovaj dio nije podržan na modelu.'});return
 end
 q.changes=d.changes;q.quote=nil;cb({ok=true})
end)
RegisterNUICallback('tuningRotate',function(d,cb)
 if preview and type(d.delta)=='number' then preview.angle=preview.angle+math.max(-45,math.min(45,d.delta));pointCamera(preview) end
 cb({ok=preview~=nil})
end)
RegisterNUICallback('tuningQuote',function(d,cb)
 local q=preview
 if not q or q.awaiting or not checkSelection(q,q.changes) then cb({ok=false});return end
 q.awaiting=true
 local ok,res=pcall(lib.callback.await,'ub_vehicles:server:tuningQuote',false,q.info.token,q.changes,d.worker==true)
 q.awaiting=false
 if preview~=q or not ok or not res then cb({ok=false,message='Ponuda nije dostupna. Provjeri izabrane dijelove, vozilo i radionicu.'});return end
 q.quote=res;cb({ok=true,quote=res})
end)
local function startProgress(id,seconds,worker)
 if installation then TriggerServerEvent('ub_vehicles:server:tuningCancel',id);return end
 installation=id
 CreateThread(function()
  local ok=lib.progressCircle({duration=seconds*1000,label=worker and 'Ugradnja modifikacija...' or 'Vozilo je u radionici...',canCancel=true,useWhileDead=false,disable={move=true,car=true,combat=true},anim=worker and {scenario='WORLD_HUMAN_VEHICLE_MECHANIC'} or nil})
  if not ok and installation==id then TriggerServerEvent('ub_vehicles:server:tuningCancel',id) end
  Wait(15000);if installation==id then installation=nil;note('Server nije potvrdio rezultat. Provjeri račun prije ponavljanja.','error') end
 end)
end
RegisterNUICallback('tuningStart',function(d,cb)
 local q=preview
 if not q or q.awaiting or not q.quote or d.token~=q.quote.token then cb({ok=false});return end
 q.awaiting=true
 local ok,result=pcall(lib.callback.await,'ub_vehicles:server:tuningStart',false,d.token)
 q.awaiting=false
 if not ok or not result then cb({ok=false,message='Ponuda istekla, nedovoljno novca ili vozilo nije spremno.'});return end
 if preview~=q then TriggerServerEvent('ub_vehicles:server:tuningCancel',result.token);cb({ok=false});return end
 cleanup(false);cb({ok=true});startProgress(result.token,result.seconds,false)
end)
RegisterNUICallback('tuningClose',function(_,cb)
 if preview and preview.awaiting then cb({ok=false});return end
 cleanup(true);cb({ok=true})
end)
RegisterNetEvent('ub_vehicles:client:tuningWork',function(id,seconds) startProgress(id,seconds,true) end)
RegisterNetEvent('ub_vehicles:client:tuningResult',function(id,ok,msg)
 if installation==id then installation=nil;if lib.progressActive() then lib.cancelProgress() end end
 note(msg,ok and 'success' or 'error')
end)
CreateThread(function()
 while true do
  if preview then
   Wait(0);local q=preview;local ped=PlayerPedId()
   if not DoesEntityExist(q.v) or IsEntityDead(ped) or IsPedInAnyVehicle(ped,false) or #(GetEntityCoords(ped)-GetEntityCoords(q.v))>6 or #(GetEntityCoords(q.v)-q.anchor)>1 or GetIsVehicleEngineRunning(q.v) then cleanup(true)
   elseif q.clone and DoesEntityExist(q.clone) then
    SetEntityLocallyInvisible(q.v)
    DisableControlAction(0,23,true);DisableControlAction(0,75,true);DisablePlayerFiring(PlayerId(),true)
   end
  else Wait(300) end
 end
end)
CreateThread(function()
 -- Obtain canonical tune from server when GTA transfers entity control or a revision changes.
 -- Periodically reconfirm; state bags are only hints, never the authorisation for payment or tuning.
 while true do
  Wait(500)
  local now=GetGameTimer();local selected,best
  for _,v in ipairs(GetGamePool('CVehicle')) do
   if NetworkGetEntityIsNetworked(v) and NetworkHasControlOfEntity(v) and type(Entity(v).state.ubTuningRevision)=='number' then
    local old=seen[v];local rev=Entity(v).state.ubTuningRevision
    if not old or not old.control or old.rev~=rev or now-old.at>12000 then
     local age=old and now-old.at or math.huge
     if not best or age>best then selected,best=v,age end
    end
   elseif seen[v] then seen[v].control=false end
  end
  if selected then
   local v=selected;local net=NetworkGetNetworkIdFromEntity(v)
   local ok,q=pcall(lib.callback.await,'ub_vehicles:server:tuningSync',false,net)
   if ok and q and DoesEntityExist(v) and NetworkHasControlOfEntity(v) and NetworkGetNetworkIdFromEntity(v)==net then
    local old=seen[v]
    local applied,failed=true,{}
    if next(q.mods) then applied,failed=applyMods(v,q.mods,q.class) end
    if not applied and (not old or old.rev~=q.revision) then
     local driver=GetPedInVehicleSeat(v,-1)
     if driver==PlayerPedId() then note('Neki dijelovi tuninga nisu podržani na ovom modelu: '..table.concat(failed,', '),'error') end
    end
    seen[v]={rev=q.revision,at=now,control=true}
   elseif DoesEntityExist(v) then seen[v]={at=now-10000,rev=Entity(v).state.ubTuningRevision,control=true} end
  end
  for v in pairs(seen) do if not DoesEntityExist(v) then seen[v]=nil end end
 end
end)
CreateThread(function()
 for _,s in ipairs(UBTuning.shops) do
  local b=AddBlipForCoord(s.pos.x,s.pos.y,s.pos.z);SetBlipSprite(b,72);SetBlipColour(b,46);SetBlipScale(b,0.65);SetBlipAsShortRange(b,true)
  BeginTextCommandSetBlipName('STRING');AddTextComponentString(s.name);EndTextCommandSetBlipName(b)
 end
 while true do
  local sleep=1000;local c=GetEntityCoords(PlayerPedId())
  for _,s in ipairs(UBTuning.shops) do
   if #(c-s.pos)<s.radius and not preview and not installation and not IsNuiFocused() then
    sleep=0;BeginTextCommandDisplayHelp('STRING');AddTextComponentSubstringPlayerName('Parkiraj vozilo, ugasi motor i otvori /tuning');EndTextCommandDisplayHelp(0,false,true,-1);break
   end
  end
  Wait(sleep)
 end
end)
AddEventHandler('onResourceStop',function(r)
 if r==GetCurrentResourceName() then if preview then cleanup(true) end;if installation then TriggerServerEvent('ub_vehicles:server:tuningCancel',installation) end end
end)
