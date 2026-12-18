-- G9: unified NUI for the fictional work and robbery tasks.
local A,U=UBArmored,UBUI
local busy,currentKey=false,nil
local function api(k,d)return lib.callback.await('ub_jobs:server:'..k,false,d)end
local function say(r)lib.notify({title='UnitedBalkan | Blindirani transport',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})end
local function opt(t,d,f)return {title=t,description=d,onSelect=f}end
local function menu(id,t,o)U.registerContext({id=id,title='UnitedBalkan | '..t,options=o});U.showContext(id)end
local function confirm(t,d)return U.alertDialog({header=t,content=d,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'end
local function gps(p)if p and p.x and p.y then SetNewWaypoint(tonumber(p.x),tonumber(p.y))end end
local function hud(c)
 currentKey=c and c.key or nil
 TriggerEvent('ub_hud:client:setTask',c and {title='Blindirani transport',sub=(A.cargoLabels[c.cargo] or 'RP pošiljka')..' · '..c.label} or nil)
end
local function progress(r,label)
 return lib.progressBar({duration=r.duration,label=label,canCancel=true,useWhileDead=false,disable={move=true,car=true,combat=true}})
end
local function run(start,finish,cancel,label)
 if busy then return end
 busy=true
 local r=api(start)
 if r and r.ok then
  if r.task then hud(r.task)end
  local done=progress(r,label)
  r=api(done and finish or cancel)
  if r and r.ok and r.task then hud(r.task);gps(r.task.coords)
  elseif start~='armoredRobStart' then hud(nil)end
 end
 say(r);busy=false
end
local function driver()
 if busy then return end
 local r=api('armoredView')
 if not r or not r.ok then say(r);return end
 local rows={};local c=r.task
 if r.role=='passenger' then
  rows[#rows+1]=opt('Pridruži se posadi','Isti posao, upražnjeno putničko sjedište u bazi i važeća dozvola.',function()say(api('armoredJoin'))end)
 elseif r.role=='queued' then
  rows[#rows+1]=opt('Čekaš vozača','Vozač pokreće utovar na /bankar.',nil)
  rows[#rows+1]=opt('Napusti posadu',nil,function()say(api('armoredLeave'))end)
 elseif r.role=='crew' and c then
  hud(c)
  rows[#rows+1]=opt('Član posade',r.eligible and ('%d članova · $%d po osobi prije limita'):format(c.crewSize,c.payRate) or 'Nema naknade: više nisi aktivan član posade.',nil)
  if c.stage=='transit' then rows[#rows+1]=opt('GPS odredište',c.label,function()gps(c.coords)end)end
  if r.eligible then rows[#rows+1]=opt('Napusti rutu','Bez naknade.',function()if confirm('Napuštanje','Napustiti posadu bez zarade?')then local a=api('armoredLeave');say(a);if a and a.ok then hud(nil)end end end)end
 elseif not c then
  hud(nil)
  rows[#rows+1]=opt('Posada',('%d/3 · $%d po osobi prije limita'):format(r.crewSize or 1,r.payRate or A.payByCrew[1]),nil)
  rows[#rows+1]=opt('Preuzmi pošiljku','Zaustavi dodijeljeni Stockade u bazi posla. Putnici se pridružuju komandom /bankar.',function()run('armoredLoadStart','armoredLoadFinish','armoredCancel','Utovar RP pošiljke')end)
 else
  hud(c)
  rows[#rows+1]=opt(A.cargoLabels[c.cargo] or 'RP pošiljka',c.cargo and ('$%d vrijednost tereta · %s'):format(c.value,c.label) or c.label,nil)
  rows[#rows+1]=opt('Posada',('%d/3 · $%d po osobi prije limita'):format(c.crewSize or 1,c.payRate or A.payByCrew[1]),nil)
  if c.stage=='transit' then
   rows[#rows+1]=opt('GPS odredište',c.label,function()gps(c.coords)end)
   rows[#rows+1]=opt('Istovari pošiljku','Zaustavi se na mapiranom odredištu.',function()run('armoredUnloadStart','armoredUnloadFinish','armoredCancel','Istovar RP pošiljke')end)
   rows[#rows+1]=opt('Otkaži rutu','Bez naknade.',function()if confirm('Otkaz','Prekinuti rutu?')then local a=api('armoredCancel');say(a);if a and a.ok then hud(nil)end end end)
  elseif c.stage=='review' or c.stage=='settling' then rows[#rows+1]=opt('Provjera evidencije','Sačekaj potvrdu servera.',nil)
  else rows[#rows+1]=opt('RP zadatak u toku',nil,nil)end
 end
 menu('ub_armored_driver','Blindirani transport',rows)
end
RegisterCommand('bankar',driver,false)
RegisterCommand('opljackajtransport',function()
 if busy then return end
 menu('ub_armored_robbery','RP pljačka transporta',{
  opt('Započni RP radnju','Samo dostupna pošiljka novca u blizini. MUP dobija dojavu.',function()
   if confirm('RP pljačka','Pokrenuti radnju?')then run('armoredRobStart','armoredRobFinish','armoredRobCancel','RP preuzimanje novčanog tereta')end
  end)})
end,false)
RegisterNetEvent('ub_jobs:client:armoredCrewTask',function(c)if c and c.key then hud(c)end end)
RegisterNetEvent('ub_jobs:client:armoredEnded',function(key)if currentKey==key then hud(nil)end end)
AddEventHandler('ub_jobs:client:jobChanged',function()if currentKey then hud(nil)end end)
local function settings(z)
 z=z or {}
 local d=U.inputDialog('Postavke rute',{{type='input',label='Naziv odredišta',default=z.label,required=true,min=3,max=80},
  {type='number',label='Šansa novčane pošiljke (%)',min=0,max=100,default=tonumber(z.cash_chance) or A.defaultCashChance,required=true},
  {type='number',label='Najmanja vrijednost ($)',min=1000,max=15000,default=tonumber(z.min_value) or A.defaultMin,required=true},
  {type='number',label='Najveća vrijednost ($)',min=1000,max=15000,default=tonumber(z.max_value) or A.defaultMax,required=true},
  {type='number',label='Razmak novih ruta (sekunde)',min=60,max=3600,default=tonumber(z.cooldown) or A.defaultCooldown,required=true}})
 return d and {label=d[1],cashChance=tonumber(d[2]),minValue=tonumber(d[3]),maxValue=tonumber(d[4]),cooldown=tonumber(d[5])}
end
local function admin()
 local r=api('armoredMapList');if not r or not r.ok then say(r);return end
 local function write(d)say(api('armoredMapWrite',d));admin()end
 local rows={opt('Mapiraj odredište','Pješke na stvarnom odredištu; nova ruta neaktivna.',function()
  local d=settings()
  if d and confirm('Mapiranje','Sačuvati trenutnu lokaciju?')then d.action='new';write(d)else admin()end
 end)}
 for _,z in ipairs(r.rows or {})do
  rows[#rows+1]=opt(z.label,('%s · Novac %d%% · $%d–%d'):format(tonumber(z.enabled)==1 and 'Aktivna' or 'Neaktivna',tonumber(z.cash_chance),tonumber(z.min_value),tonumber(z.max_value)),function()
   local a={opt('GPS do odredišta',nil,function()gps(z)end)}
   if tonumber(z.enabled)==0 then
    a[#a+1]=opt('Uredi teret i učestalost',nil,function()
     local d=settings(z);if d then d.action='settings';d.id=tonumber(z.id);d.revision=tonumber(z.revision);write(d)else admin()end
    end)
    a[#a+1]=opt('Premjesti odredište',nil,function()if confirm('Mapiranje','Sačuvati trenutnu lokaciju?')then write({action='map',id=tonumber(z.id),revision=tonumber(z.revision)})end end)
   end
   a[#a+1]=opt(tonumber(z.enabled)==1 and 'Deaktiviraj' or 'Aktiviraj','Samo bez aktivne pošiljke; provjeri lokaciju u igri.',function()
    if confirm('Potvrda','Potvrdi promjenu statusa?')then write({action='enabled',id=tonumber(z.id),revision=tonumber(z.revision),enabled=tonumber(z.enabled)==1 and 0 or 1})end
   end)
   a[#a+1]=opt('Nazad',nil,admin);menu('ub_armored_route','Ruta · '..z.label,a)
  end)
 end
 menu('ub_armored_map','Mapiranje blindiranog transporta',rows)
end
RegisterCommand('transportkonfig',admin,false)
