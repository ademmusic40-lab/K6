local U,C=UBUI,UBPolice.court
local task,busy=nil,false
local function say(r)lib.notify({title='UnitedBalkan | Zatvor',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})end
local function api(k,d)return lib.callback.await('ub_police:server:'..k,false,d)end
local function opt(t,d,f)return {title=t,description=d,onSelect=f}end
local function menu(id,t,rows)U.registerContext({id='ub_prison_'..id,title='UnitedBalkan | '..t,options=rows});U.showContext('ub_prison_'..id)end
local function confirm(t,d)return U.alertDialog({header=t,content=d,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'end
local function hud(t)
 task=t
 if t then TriggerEvent('ub_hud:client:setTask',{title='Zatvorski rad',sub=t.label,progress=math.floor((t.step-1)/t.total*100),extra='Umanjenje kazne'});SetNewWaypoint(t.point.x,t.point.y)
 else TriggerEvent('ub_hud:client:setTask',nil)end
end
local function apply(r)
 if r and r.ok then hud(r.task);if r.message then say(r)end else say(r)end
end
local function action()
 if busy or not task then return end;busy=true
 local d={key=task.key,step=task.step};local r=api('prisonStepStart',d)
 if not r or not r.ok then say(r);busy=false;return end
 local t=r.task;local e=t.net and NetworkGetEntityFromNetworkId(t.net);local untilAt=GetGameTimer()+2000
 while (not e or e==0 or not DoesEntityExist(e)) and GetGameTimer()<untilAt do Wait(50);e=t.net and NetworkGetEntityFromNetworkId(t.net)end
 if not e or e==0 or not DoesEntityExist(e)then api('prisonCancel');hud(nil);busy=false;return say({message='Objekt rada nije učitan.'})end
 local ok,done=pcall(lib.progressBar,{duration=t.seconds*1000,label=t.label,canCancel=true,useWhileDead=false,disable={move=true,car=true,combat=true},anim={scenario=t.scenario}})
 if ok and done then r=api('prisonStepFinish',d);if r and r.ok then apply(r)else say(r);api('prisonCancel');hud(nil)end
 else api('prisonCancel');hud(nil)end;busy=false
end
local function open()
 if busy then return end;local r=api('prisonView');if not r or not r.ok then say(r);return end;hud(r.task)
 local rows={}
 if task then
  rows[1]=opt(('%d/%d · %s'):format(task.step,task.total,task.label),'Dođi do označenog mjesta. Pritisni G ili izaberi radnju.',action)
  rows[2]=opt('Otkaži rad',nil,function()apply(api('prisonCancel'))end)
 else for k,v in pairs(C.workKinds)do rows[#rows+1]=opt(v.label,'Tri radnje; do 15 s manje zatvora, bez novčane isplate.',function()apply(api('prisonStart',k))end)end end
 menu('work','Zatvorski rad',rows)
end
RegisterCommand('zatvorskirad',open,false)
RegisterCommand('zatvorradnja',action,false)
RegisterNetEvent('ub_police:client:prisonWorkEnd',function(key)if task and task.key==key then hud(nil)end end)
AddEventHandler('QBCore:Client:OnPlayerUnload',function()hud(nil)end)
CreateThread(function()
 while true do local delay=500
  if task and not busy then
   local p=task.point;local d=#(GetEntityCoords(PlayerPedId())-vector3(p.x,p.y,p.z))
   if d<40 then delay=0;DrawMarker(1,p.x,p.y,p.z-.8,0,0,0,0,0,0,1.8,1.8,.8,40,190,110,140,false,false,2,false,nil,nil,false);if d<C.workRadius and IsControlJustReleased(0,47)then action()end end
  end;Wait(delay)
 end
end)
local function map()
 local r=api('prisonMap');if not r or not r.ok then say(r);return end;local rows={}
 for _,v in ipairs(r.rows or {})do local slot=tonumber(v.slot);local rev=tonumber(v.revision);local live=tonumber(v.enabled)==1
  rows[#rows+1]=opt('GPS tačka '..slot,live and 'Aktivna' or 'Neaktivna',function()SetNewWaypoint(tonumber(v.x),tonumber(v.y))end)
  rows[#rows+1]=opt('Mapiraj tačku '..slot,'Trenutna stvarna lokacija u zatvorskom krugu; deaktivira tačku.',function()
   if confirm('Mapiranje','Sačuvati trenutnu lokaciju?')then say(api('prisonMap',{action='map',slot=slot,rev=rev}));map()end
  end)
  rows[#rows+1]=opt((live and 'Deaktiviraj' or 'Aktiviraj')..' tačku '..slot,'Sve tri moraju biti provjerene i aktivne.',function()
   if confirm('Radna tačka','Potvrdi promjenu?')then say(api('prisonMap',{action='enable',slot=slot,rev=rev,enabled=live and 0 or 1}));map()end
  end)
 end
 menu('map','Mapiranje zatvora',rows)
end
RegisterCommand('zatvorkonfig',map,false)
RegisterNetEvent('ub_police:client:jailState',function(d)if source==65535 and type(d)=='table' and not d.active and task then hud(nil)end end)
