-- G6.3 unified NUI; catalog is display-only here. Server determines actual penalties.
local U,C=UBUI,UBPolice.justice
local prison,previousWeapons=nil,nil
local retired={}
local busy=false
local function notify(r)lib.notify({title='UnitedBalkan | MUP',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})end
local function opt(t,d,f)return {title=t,description=d,onSelect=f}end
local function show(id,title,rows)
 U.registerContext({id='ub_police_'..id,title='UnitedBalkan | '..title,options=rows});U.showContext('ub_police_'..id)
end
local function call(name,d)
 if busy then return nil end
 busy=true;local ok,r=pcall(function()return lib.callback.await(name,false,d)end);busy=false
 if not ok or not r or not r.ok then notify(ok and r or nil);return nil end
 return r
end
local function nearest()
 local i=lib.getClosestPlayer(GetEntityCoords(PlayerPedId()),C.range,false)
 return i and i~=-1 and GetPlayerServerId(i) or nil
end
local function issue(kind,target)
 if prison then return end
 local cat=kind=='fine' and C.fines or C.crimes;local options={}
 if type(GetConvarInt)=='function' and GetConvarInt('ub_k4_enabled',0)==1 then
  local r=call('ub_police:server:k4Tariffs',kind);if not r or type(r.rows)~='table' then return end
  cat=r.rows
 end
 for k,x in pairs(cat)do
  options[#options+1]={value=k,label=('%s • $%d%s'):format(x.label,x.fine,kind=='criminal' and (' • %d min'):format(math.ceil(x.seconds/60)) or '')}
 end
 table.sort(options,function(a,b)return a.label<b.label end)
 local title=kind=='fine' and 'Novčana kazna' or 'Zatvorski prijem'
 local f=U.inputDialog(title,{{type='number',label='ID igrača',required=true,min=1,max=65535,default=tonumber(target) or nearest()},{type='select',label='Prekršaj / djelo',options=options,required=true},{type='input',label='RP razlog i okolnosti',required=true,min=5,max=120}})
 if not f then return end
 local x=cat[f[2]];if not x then return end
 local category,radarId
 if kind=='fine' and (f[2]=='minor_speed' or f[2]=='major_speed') then
  local q=U.inputDialog('Dokaz mjerenja',{{type='number',label='Broj radarskog mjerenja',required=true,min=1}})
  if not q then return end;radarId=q[1]
 end
 if kind=='fine' and x.points then
  local a={};for _,k in ipairs(C.categories)do a[#a+1]={value=k,label=k}end
  local q=U.inputDialog('Kategorija vozačke dozvole',{{type='select',label='Stvarna kategorija prekršaja',options=a,required=true}})
  if not q then return end;category=q[1]
 end
 local more=kind=='criminal' and (' • zatvor %d min (online vrijeme)'):format(math.ceil(x.seconds/60)) or ''
 if U.alertDialog({header='Potvrdi '..title,content=('%s – $%d%s. Zapis ostaje u kaznenoj evidenciji.'):format(x.label,x.fine,more),cancel=true,labels={confirm='Evidentiraj',cancel='Odustani'}})~='confirm' then return end
 local r=call('ub_police:server:justiceIssue',{kind=kind,target=f[1],code=f[2],reason=f[3],category=category,radarId=radarId})
 if r then notify(r)end
end
local fineLabels={none='Bez novčane kazne',unpaid='Neplaćeno',debiting='Obrada',debited='Knjiženje',paid='Plaćeno',review='Administrativna provjera'}
local pointLabels={none='',pending='Bodovi: obrada',posted='Bodovi: evidentirani',review='Bodovi: provjera'}
local myCases
local function pay(id,amt)
 local content=amt and ('Platiti $%d sa svog bankovnog računa?'):format(tonumber(amt)) or ('Platiti neplaćenu kaznu #%s sa svog bankovnog računa?'):format(id)
 if U.alertDialog({header='Plaćanje kazne',content=content,cancel=true,labels={confirm='Plati',cancel='Odustani'}})~='confirm' then return end
 local r=call('ub_police:server:payFine',id);if r then notify(r);myCases()end
end
local function rowsFor(r,mine)
 local rows={}
 for _,x in ipairs(r.rows or {})do
  local info=('$%s | %s'):format(x.fine_amount or 0,fineLabels[x.fine_state] or 'Nepoznato')
  if tonumber(x.jail_total or 0)>0 then info=info..(' | Zatvor: %d/%d s preostalo'):format(tonumber(x.jail_remaining) or 0,tonumber(x.jail_total)) end
  if x.points_state and x.points_state~='none' then info=info..' | '..(pointLabels[x.points_state] or '') end
  if x.court_state and x.court_state~='police' then info=info..' | Sud: '..({pending='pregled u toku',upheld='potvrđeno',reduced='ublaženo',dismissed='poništeno',conditional='uslovno'})[x.court_state] end
  local id,n=tonumber(x.id),tonumber(x.fine_amount)
  rows[#rows+1]=opt(('#%s | %s'):format(x.id,x.offense_label),info..' | '..(x.reason or ''),mine and x.fine_state=='unpaid' and x.court_state~='pending' and function()pay(id,n)end or nil)
 end
 if #rows==0 then rows[1]=opt('Nema evidentiranih prekršaja.',nil,nil)end
 return rows
end
myCases=function()
 local r=call('ub_police:server:myCases');if not r then return end;local rows=rowsFor(r,true);table.insert(rows,1,opt('Sudski pregled / žalbe i kaucije',nil,function()ExecuteCommand('sud')end));show('my_fines','Moje kazne i dosje',rows)
end
local function record(target)
 local f=U.inputDialog('Kazneni dosje',{{type='number',label='ID legitimisanog igrača',required=true,min=1,max=65535,default=tonumber(target) or nearest()}})
 if not f then return end;local r=call('ub_police:server:policeRecord',f[1]);if not r then return end
 local rows=rowsFor(r,false);if UBPoliceWantedRow then table.insert(rows,1,UBPoliceWantedRow(r.warrant))end
 if r.investigations and #r.investigations>0 then rows[#rows+1]=opt('Aktivne RP istrage','Nisu presude niti automatske kazne.',function()
  local a={};for _,v in ipairs(r.investigations)do a[#a+1]=opt(('#%s | %s'):format(v.id,v.title),(UBPolice.investigations.roles[v.role] or v.role)..' | '..v.status,nil)end
  show('record_investigations','Povezane istrage',a)
 end)end
 show('record','Kazneni dosje',rows)
end
function UBPoliceJusticeMenu()
 local r=call('ub_police:server:justiceMenu');if not r then return end
 local can={};for _,k in ipairs(r.permissions or {})do can[k]=true end
 local rows={}
 if can.fine then rows[#rows+1]=opt('Izdaj novčanu kaznu','Nakon završene provjere dokumenata ili legitimisanja.',function()issue('fine')end)end
 if can.sentence then
  rows[#rows+1]=opt('Zatvorski prijem','Samo potvrđeno hapšenje kod zatvora.',function()issue('criminal')end)
  rows[#rows+1]=opt('GPS zatvorski prijem','Postavi odredište na mapi.',function()SetNewWaypoint(C.jail.intake.x,C.jail.intake.y)end)
 end
 if can.record then rows[#rows+1]=opt('Otvori kazneni dosje','Potreban potvrđen fizički identitet.',function()record()end)end
 rows[#rows+1]=opt('Moje kazne',nil,myCases)
 rows[#rows+1]=opt('Sudski predmeti',nil,function()ExecuteCommand('sud')end)
 show('justice','MUP | Kazneni sistem',rows)
end
RegisterCommand('kazna',function(_,a)issue('fine',a and a[1])end,false)
RegisterCommand('zatvor',function(_,a)issue('criminal',a and a[1])end,false)
RegisterCommand('dosje',function(_,a)record(a and a[1])end,false)
RegisterCommand('kazne',myCases,false)
RegisterCommand('platikaznu',function(_,a)local id=tonumber(a and a[1]);if id and id>0 and id%1==0 then pay(id)else myCases()end end,false)
local function clear()
 if prison then
  if LocalPlayer.state.canUseWeapons==false and previousWeapons~=nil then LocalPlayer.state:set('canUseWeapons',previousWeapons,true)end
  prison=nil;previousWeapons=nil
 end
 TriggerEvent('ub_hud:client:setJailHud',0)
end
RegisterNetEvent('ub_police:client:jailState',function(d)
 if source~=65535 or type(d)~='table' or type(d.id)~='number' then return end
 local generation=tonumber(d.generation) or 0
 if not d.active then retired[d.id]=math.max(retired[d.id] or -1,generation);if prison and prison.id==d.id and (prison.generation or 0)<=generation then clear()end;return end
 if generation<=(retired[d.id] or -1) or prison and (prison.id~=d.id or generation<(prison.generation or 0)) then return end
 d.generation=generation
 if type(d.remaining)~='number' or d.remaining<0 or d.remaining>7200 then return end
 if not prison then previousWeapons=LocalPlayer.state.canUseWeapons~=false end
 prison=d
 LocalPlayer.state:set('canUseWeapons',false,true)
 SetCurrentPedWeapon(PlayerPedId(),joaat('WEAPON_UNARMED'),true)
 TriggerEvent('ub_hud:client:setJailHud',math.floor(d.remaining))
end)
CreateThread(function()
 while true do
  if not prison then Wait(500)else Wait(0);if prison then
   DisablePlayerFiring(PlayerId(),true)
   for _,k in ipairs({24,25,37,45,47,58,140,141,142,143,257,263,264})do DisableControlAction(0,k,true)end
   if GetSelectedPedWeapon(PlayerPedId())~=joaat('WEAPON_UNARMED') then SetCurrentPedWeapon(PlayerPedId(),joaat('WEAPON_UNARMED'),true)end
   local ped=PlayerPedId();local car=GetVehiclePedIsIn(ped,false);if car~=0 and not IsPedGettingIntoAVehicle(ped) then TaskLeaveVehicle(ped,car,0)end
  end end
 end
end)
AddEventHandler('QBCore:Client:OnPlayerUnload',function()clear();retired={} end)
AddEventHandler('onResourceStop',function(r)if r==GetCurrentResourceName() then clear()end end)
