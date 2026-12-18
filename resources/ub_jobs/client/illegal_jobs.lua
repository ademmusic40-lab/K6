-- G8 common UBUI/HUD flow. Client reports intent, never amount, coordinates or eligible entity.
local U,C=UBUI,UBIllegalJobs
local active,busy,last=nil,false,0
local function say(r)lib.notify({title='UnitedBalkan | Ilegalni posao',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})end
local function api(name,d)
 local t=GetGameTimer();if last>0 and t>=last and t-last<C.requestMs then Wait(C.requestMs-(t-last)+50)end
 last=GetGameTimer();return lib.callback.await('ub_jobs:server:'..name,false,d)
end
local function clear()active=nil;TriggerEvent('ub_hud:client:setTask',nil)end
local function show(task)
 active=task
 if not task then clear();return end
 SetNewWaypoint(task.coords.x,task.coords.y)
 TriggerEvent('ub_hud:client:setTask',{title=task.label,sub=task.stage=='drive' and 'Odvezi NPC vozilo u depo · /ilegalni' or task.stage=='work' and 'RP radnja u toku' or 'GPS do lokacije · /ilegalni'})
end
local function apply(r)
 if r and r.ok then if r.task then show(r.task)else clear()end end;say(r)
end
local function finish()
 local r=api('illegalJobFinish');apply(r)
 if not r or not r.ok then
  local state=api('illegalJobStatus');if state and state.ok then show(state.task)else clear()end
 end
end
local function take(job,args)
 if busy then return end
 if args and #args>0 then
  if job~='dzeparos' or #args~=1 or not tostring(args[1]):match('^%d+$') then say({ok=false,message='Za igrača koristi /kradi [ID]. Ostali zadaci su NPC.'});return end
  if active then say({ok=false,message='Prvo završi ili otkaži NPC zadatak.'});return end
  busy=true
  local r=api('pickpocketStart',tonumber(args[1]))
  if r and r.ok then
   local done=lib.progressBar({duration=r.duration,label='Džeparenje',canCancel=true,useWhileDead=false,disable={move=true,car=true,combat=true}})
   say(api(done and 'pickpocketFinish' or 'pickpocketCancel'))
  else say(r)end
  busy=false;return
 end
 busy=true;apply(api('illegalJobRequest',job));busy=false
end
for j,d in pairs(C.jobs)do local key=j;RegisterCommand(d.cmd,function(_,args)take(key,args)end,false)end
local function action()
 if busy then return end
 busy=true
 local r=api('illegalJobStatus')
 if not r or not r.ok then clear();say(r);busy=false;return end
 show(r.task)
 if r.task.stage=='travel' then
  local b=api('illegalJobBegin')
  if b and b.ok then
   show(b.task)
   local done=lib.progressBar({duration=b.duration,label=b.task.label,canCancel=true,useWhileDead=false,disable={move=true,car=true,combat=true},anim={scenario=b.scenario}})
   if done then finish()else apply(api('illegalJobCancel'))end
  else say(b)end
 elseif r.task.stage=='drive' or r.task.stage=='work' and (r.task.seconds or 1)==0 then finish()
 else say({message='Radnja traje; ostani na lokaciji.'})end
 busy=false
end
RegisterCommand('ilegalni',action,false)
RegisterCommand('otkaziilegalni',function()if busy then return end;busy=true;apply(api('illegalJobCancel'));busy=false end,false)
RegisterNetEvent('ub_jobs:client:illegalEnd',function()clear()end)
AddEventHandler('onResourceStop',function(n)if n==GetCurrentResourceName() then clear()end end)
-- Mark only the currently assigned, server-mapped location.
CreateThread(function()
 while true do
  local wait=800
  if active and active.coords then
   local p=active.coords;local d=#(GetEntityCoords(PlayerPedId())-vector3(p.x,p.y,p.z))
   if d<50 then
    wait=0
    DrawMarker(1,p.x,p.y,p.z-1,0,0,0,0,0,0,4.0,4.0,0.8,215,140,90,130,false,false,2,false,nil,nil,false)
    if d<4 and IsControlJustReleased(0,38) and not busy then CreateThread(action)end
   end
  end
  Wait(wait)
 end
end)
local function opt(title,desc,fn)return {title=title,description=desc,onSelect=fn}end
local function menu(id,title,rows)U.registerContext({id=id,title='UnitedBalkan | '..title,options=rows});U.showContext(id)end
local function confirm(title,body)return U.alertDialog({header=title,content=body,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'end
local function admin()
 local r=api('illegalSiteList');if not r or not r.ok then say(r);return end
 local function write(d)say(api('illegalSiteWrite',d));admin()end
 local rows={opt('Mapiraj NPC lokaciju','Za provale i ATM mapiraj stvarni ulaz/ATM; nove lokacije neaktivne.',function()
  local roles={};for k,v in pairs(C.jobs)do roles[#roles+1]={label=v.label,value=k}end;table.sort(roles,function(a,b)return a.label<b.label end)
  local a=U.inputDialog('Nova ilegalna lokacija',{{type='select',label='Posao',options=roles,required=true},{type='input',label='Naziv stvarne lokacije',min=3,max=80,required=true}})
  if a and confirm('Mapiranje','Sačuvaj trenutnu lokaciju administratora?')then write({action='create',role=a[1],label=a[2]})else admin()end
 end)}
 for _,z in ipairs(r.rows)do rows[#rows+1]=opt(('#%d | %s'):format(z.id,z.label),C.jobs[z.role].label..' | '..(tonumber(z.enabled)==1 and 'Aktivna' or 'Neaktivna'),function()
  local function op(action,flag)write({action=action,id=z.id,revision=z.revision,enabled=flag})end
  local a={opt('GPS',nil,function()SetNewWaypoint(z.x,z.y);admin()end)}
  if z.role=='obijac_auta' and tonumber(z.enabled)==0 then a[#a+1]=opt('Mapiraj depo na trenutnoj lokaciji',z.drop_x and 'Postojeći depo bit će zamijenjen' or 'Najmanje 150m od vozila',function()if confirm('Depo','Sačuvaj trenutnu lokaciju?')then op('drop')else admin()end end)end
  a[#a+1]=opt(tonumber(z.enabled)==1 and 'Deaktiviraj' or 'Aktiviraj','Potvrdi da su stvarna vrata/ATM ili prostor za NPC vozilo i depo provjereni u igri.',function()if confirm('Promjena statusa','Lokacija je provjerena?')then op('enabled',tonumber(z.enabled)==1 and 0 or 1)else admin()end end)
  a[#a+1]=opt('Nazad',nil,admin);menu('ub_illegal_site_detail',z.label,a)
 end)end
 menu('ub_illegal_sites','Ilegalne lokacije',rows)
end
RegisterCommand('ilegalnomap',admin,false)
