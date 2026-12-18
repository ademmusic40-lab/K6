-- Shared UnitedBalkan NUI; client animations never authorize server actions.
local U,C=UBUI,UBPolice.custody
local state,lastAt,attached,restrainedPed,saved,busy,retired=nil,0,false,nil,nil,false,0
local function notify(r)
 lib.notify({title='UnitedBalkan | MUP',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})
end
local function detach()
 if attached and restrainedPed and DoesEntityExist(restrainedPed) then DetachEntity(restrainedPed,true,false) end
 attached=false
end
local function clean()
 detach()
 if restrainedPed and DoesEntityExist(restrainedPed) then SetEnableHandcuffs(restrainedPed,false);StopAnimTask(restrainedPed,'mp_arresting','idle',2.0) end
 restrainedPed=nil
 if saved then
  local p=LocalPlayer.state
  if p.invBusy==true then p:set('invBusy',saved.busy,true) end
  if p.invHotkeys==false then p:set('invHotkeys',saved.hotkeys,true) end
  if p.canUseWeapons==false then p:set('canUseWeapons',saved.weapons,true) end
  saved=nil
 end
 state=nil
end
RegisterNetEvent('ub_police:client:custodyState',function(d)
 if source~=65535 or type(d)~='table' then return end
 if d.active~=true then
  if type(d.id)=='number' then retired=math.max(retired,d.id) end
  if state and (not d.id or state.id==d.id) then clean() end;return
 end
 if type(d.id)~='number' or d.id<=retired or state and d.id<state.id then return end
 if not state or state.id~=d.id then
  clean();restrainedPed=PlayerPedId()
  local p=LocalPlayer.state
  saved={busy=p.invBusy==true,hotkeys=p.invHotkeys~=false,weapons=p.canUseWeapons~=false}
  p:set('invBusy',true,true);p:set('invHotkeys',false,true);p:set('canUseWeapons',false,true)
  SetCurrentPedWeapon(restrainedPed,joaat('WEAPON_UNARMED'),true);SetEnableHandcuffs(restrainedPed,true)
 end
 if state and (state.escort~=d.escort or d.vehicle) then detach() end
 state=d;lastAt=GetGameTimer()
end)
RegisterNetEvent('ub_police:client:exitCustodyVehicle',function(d)
 if source~=65535 or not state or type(d)~='table' or d.id~=state.id or state.vehicle~=d.vehicle then return end
 local p=PlayerPedId();local v=GetVehiclePedIsIn(p,false)
 if v~=0 and NetworkGetNetworkIdFromEntity(v)==d.vehicle and GetEntitySpeed(v)<=C.vehicleSpeed then TaskLeaveVehicle(p,v,0) end
end)
CreateThread(function()
 while true do
  if not state then Wait(500)
  else
   Wait(0)
   if state then
    if GetGameTimer()-lastAt>8000 or restrainedPed~=PlayerPedId() or IsEntityDead(restrainedPed) then
     if restrainedPed~=PlayerPedId() or IsEntityDead(restrainedPed) then retired=math.max(retired,state.id) end
     clean()
    else
     local p=restrainedPed
     for _,key in ipairs({21,22,23,24,25,37,44,45,47,58,59,60,63,64,71,72,75,140,141,142,143,257,263,264,289})do DisableControlAction(0,key,true) end
     DisablePlayerFiring(PlayerId(),true)
     if GetSelectedPedWeapon(p)~=joaat('WEAPON_UNARMED') then SetCurrentPedWeapon(p,joaat('WEAPON_UNARMED'),true) end
     local inCar=IsPedInAnyVehicle(p,false)
     if state.escort and not inCar then
      local index=GetPlayerFromServerId(state.escort);local other=index~=-1 and GetPlayerPed(index) or 0
      if other~=0 and DoesEntityExist(other) and #(GetEntityCoords(p)-GetEntityCoords(other))<C.escortBreakDistance then
       if not attached or not IsEntityAttachedToEntity(p,other) then
        detach();AttachEntityToEntity(p,other,GetPedBoneIndex(other,11816),0.25,0.45,0.0,0.0,0.0,0.0,false,false,false,false,2,true);attached=true
       end
      else detach() end
     else detach() end
     if not inCar then
      if not HasAnimDictLoaded('mp_arresting') then RequestAnimDict('mp_arresting')
      elseif not IsEntityPlayingAnim(p,'mp_arresting','idle',3) then TaskPlayAnim(p,'mp_arresting','idle',4.0,-4.0,-1,49,0.0,false,false,false) end
     else StopAnimTask(p,'mp_arresting','idle',2.0) end
    end
   end
  end
 end
end)
AddEventHandler('onResourceStop',function(n)if n==GetCurrentResourceName() then clean() end end)
local labels={cuff='Stavi lisice',release='Skini lisice',escort='Započni / zaustavi sprovođenje',seat='Smjesti u službeno vozilo',unseat='Izvedi iz službenog vozila',arrest='Uhapsi i evidentiraj zapljenu'}
local function nearest()
 local p=lib.getClosestPlayer(GetEntityCoords(PlayerPedId()),C.range,false);return p and p~=-1 and GetPlayerServerId(p) or nil
end
local function nearestVehicle()
 local v=lib.getClosestVehicle(GetEntityCoords(PlayerPedId()),C.vehicleRange,false)
 if v and v~=0 and NetworkGetEntityIsNetworked(v) then return NetworkGetNetworkIdFromEntity(v) end
end
local function action(kind,id)
 if busy or state then return notify({message='Radnja nije dostupna.'}) end
 local fields={{type='number',label='ID igrača',min=1,max=65535,required=true,default=tonumber(id) or nearest()}}
 if kind=='cuff' or kind=='arrest' then fields[#fields+1]={type='input',label='RP razlog',required=true,min=5,max=120} end
 local v=U.inputDialog(labels[kind],fields);if not v then return end
 local d={action=kind,target=v[1],reason=v[2]}
 if kind=='seat' then d.vehicle=nearestVehicle();if not d.vehicle then return notify({message='Nema mrežnog vozila u blizini.'}) end end
 if kind=='arrest' and U.alertDialog({header='Potvrdi hapšenje',content='Evidentirat će se hapšenje i zaplijeniti potvrđena ilegalna gotovina i nezakoniti predmeti s konfigurirane liste. Legalni novac i banka ostaju igraču.',cancel=true,labels={confirm='Uhapsi',cancel='Odustani'}})~='confirm' then return end
 busy=true;local ok,r=pcall(function()return lib.callback.await('ub_police:server:custodyAction',false,d)end);busy=false;notify(ok and r or nil)
end
local function opt(title,description,fn)return {title=title,description=description,onSelect=fn}end
local function show(id,title,rows)
 U.registerContext({id='ub_police_'..id,title='UnitedBalkan | '..title,options=rows});U.showContext('ub_police_'..id)
end
function UBPoliceCustodyMenu()
 local r=lib.callback.await('ub_police:server:custodyMenu',false)
 if not r or not r.ok then return notify(r) end
 local can={};for _,k in ipairs(r.permissions or {})do can[k]=true end
 local rows={}
 if can.detain then
  rows[#rows+1]=opt(labels.cuff,'Privedi igrača uz RP razlog.',function()action('cuff',r.target)end)
  rows[#rows+1]=opt(labels.release,'Završi privođenje.',function()action('release',r.target)end)
 end
 if can.transport then
  for _,k in ipairs({'escort','seat','unseat'})do rows[#rows+1]=opt(labels[k],nil,function()action(k,r.target)end)end
 end
 if can.arrest then rows[#rows+1]=opt(labels.arrest,'Evidencija i automatska zapljena. Nema automatske zatvorske kazne.',function()action('arrest',r.target)end)end
 rows[#rows+1]=opt('Moja privođenja i zapljene','Posljednjih 30 postupaka.',function()
  local h=lib.callback.await('ub_police:server:custodyHistory',false)
  if not h or not h.ok then return notify(h) end
  local a={}
  for _,i in ipairs(h.rows or {})do
   local status=i.reviewed_at and 'Administrativno usklađeno' or ({none='Privođenje',pending='U toku',completed='Hapšenje evidentirano',review='Provjera administratora'})[i.arrest_state] or 'Nepoznato'
   a[#a+1]=opt(('#%s | %s'):format(i.id,status),('%s | $%s | Predmeti: %s%s'):format(i.arrest_reason or i.reason,i.cash or 0,i.items or 0,i.released_at and ' | Pušten' or ''),nil)
  end
  if #a==0 then a[#a+1]=opt('Nema evidencije.',nil,nil) end
  a[#a+1]=opt('Nazad',nil,UBPoliceCustodyMenu);show('custody_history','MUP | Evidencija privođenja',a)
 end)
 show('custody','MUP | Privođenje i hapšenje',rows)
end
RegisterCommand('lisice',function(_,a)action('cuff',a and a[1])end,false)
RegisterCommand('skinilisice',function(_,a)action('release',a and a[1])end,false)
RegisterCommand('sprovedi',function(_,a)action('escort',a and a[1])end,false)
RegisterCommand('uauto',function(_,a)action('seat',a and a[1])end,false)
RegisterCommand('izauta',function(_,a)action('unseat',a and a[1])end,false)
RegisterCommand('uhapsi',function(_,a)action('arrest',a and a[1])end,false)
RegisterCommand('privodjenje',UBPoliceCustodyMenu,false)
