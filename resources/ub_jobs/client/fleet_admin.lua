-- K1/K2: same UnitedBalkan NUI, server derives coordinates and validates canonical slot.
local UI=UBUI
local function say(text,kind)lib.notify({title='UnitedBalkan | Vozni park',description=text,type=kind or 'inform'})end
local function show(title,rows)UI.registerContext({id='ub_job_fleet_K',title='UNITEDBALKAN | '..title,options=rows});UI.showContext('ub_job_fleet_K')end
local function row(t,d,f)return {title=t,description=d,onSelect=f,disabled=f==nil}end
local labels={pending='Čeka razduženje / povlačenje',disabled='Isključeno',unmapped='Nije mapirano',reserved='Zaduženo',occupied='Zauzeto',available='Dostupno',away='Van parkinga',waiting='Čeka spawn / slobodno mjesto'}
local modes={mapped='Potvrđena lokacija',draft='Probne koordinate',disabled='Isključeno'}
local function gps(p)if p then SetNewWaypoint(p.x,p.y);say('GPS postavljen.')end end
local function confirm(title,content)return UI.alertDialog({header=title,content=content,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'end
local adminHome,adminJob,workerHome
local function adminList()
 local r=lib.callback.await('ub_jobs:server:jobFleetAdminView',false)
 if not r or not r.ok then say(r and r.message or 'Nema pristupa.','error');return end
 return r.rows
end
adminJob=function(key)
 local all=adminList();if not all then return end
 local opts={};local label
 for _,s in ipairs(all)do if s.job==key then
  label=s.label
  opts[#opts+1]=row(('#%d | %s | %s'):format(s.slot,s.model,s.plate),(modes[s.mode]or s.mode)..' • '..(labels[s.status]or s.status),function()
   local function change(mode)
    local description=mode=='mapped' and 'Stani pješke na željeno mjesto i okreni se u smjeru vozila. Lokaciju snima server.' or mode=='disabled' and 'Isključi slot; postojeće vozilo se povlači tek kada je razduženo i prazno.' or 'Vrati probnu lokaciju iz konfiguracije.'
    local v=UI.inputDialog('Razlog promjene',{{type='input',label='Obrazloženje',min=3,max=180,required=true}});if not v then return end
    if not confirm('Potvrdi '..s.plate,description)then return end
    local r=lib.callback.await('ub_jobs:server:jobFleetAdminSet',false,{job=s.job,slot=s.slot,revision=s.revision,mode=mode,reason=v[1]})
    say(r and r.message or 'Radnja nije potvrđena.',r and r.ok and 'success' or 'error');adminJob(key)
   end
   local a={row('Sjedni / testiraj vozilo','Privremeni administratorski pristup.',function()
    local r=lib.callback.await('ub_jobs:server:jobFleetAdminDrive',false,{job=s.job,slot=s.slot,revision=s.revision});say(r and r.message or 'Nema pristupa.',r and r.ok and 'success' or 'error')
   end),row('Mapiraj na trenutnoj poziciji','Spremi x/y/z i smjer karaktera.',function()change('mapped')end),row('Obriši vozilo / isključi slot',nil,function()change('disabled')end)}
   if s.hasDraft then a[#a+1]=row('Vrati probnu lokaciju',nil,function()change('draft')end)end
   if s.pos then a[#a+1]=row('GPS do parkinga',('%.1f, %.1f, %.1f | %.1f°'):format(s.pos.x,s.pos.y,s.pos.z,s.pos.w),function()gps(s.pos)end)end
   a[#a+1]=row('Nazad',nil,function()adminJob(key)end);show(s.plate,a)
  end)
 end end
 opts[#opts+1]=row('Dodaj novo vozilo', 'Stani pješke na novi parking; izaberi slobodni ID slota 1–20.',function()
  local input=UI.inputDialog('Dodaj vozilo posla',{{type='number',label='ID slota (1–20)',min=1,max=20,required=true},{type='input',label='Razlog',min=3,max=180,required=true}})
  if not input then return end
  local n=tonumber(input[1]);local rev=0
  for _,s in ipairs(all)do if s.job==key and s.slot==n then if s.mode~='disabled' then say('Slot već postoji.','error');return end;rev=s.revision end end
  if not confirm('Dodaj vozilo','Koristi odobreni model ovog posla i trenutnu lokaciju.')then return end
  local r=lib.callback.await('ub_jobs:server:jobFleetAdminSet',false,{job=key,slot=n,revision=rev,mode='mapped',reason=input[2],add=true})
  say(r and r.message or 'Radnja nije potvrđena.',r and r.ok and 'success' or 'error');adminJob(key)
 end)
 opts[#opts+1]=row('Nazad',nil,adminHome);show(label or 'Posao',opts)
end
adminHome=function()
 local all=adminList();if not all then return end
 local jobs,order={},{}
 for _,s in ipairs(all)do
  if not jobs[s.job]then jobs[s.job]={label=s.label,count=0,mapped=0};order[#order+1]=s.job end
  local j=jobs[s.job];j.count=j.count+1;if s.mode=='mapped'then j.mapped=j.mapped+1 end
 end
 table.sort(order,function(a,b)return jobs[a].label<jobs[b].label end)
 local opts={}
 for _,k in ipairs(order)do local j=jobs[k];opts[#opts+1]=row(j.label,('%d/%d potvrđeno mapirano'):format(j.mapped,j.count),function()adminJob(k)end)end
 opts[#opts+1]=row('Nazad na flote',nil,function()ExecuteCommand('flotaadmin')end);show('Flote poslova',opts)
end
RegisterCommand('flotaposlovi',adminHome,false)
workerHome=function()
 local r=lib.callback.await('ub_jobs:server:jobFleetView',false)
 if not r or not r.ok then say(r and r.message or 'Flota nije dostupna.','error');return end
 local a={}
 for _,s in ipairs(r.rows or {})do
  a[#a+1]=row(s.model..' | '..s.plate,s.own and 'Tvoje zaduženje' or labels[s.status]or s.status,function()
   local b={}
   if s.pos then b[#b+1]=row(s.own and 'GPS za razduženje' or 'GPS do vozila',nil,function()gps(s.pos)end)end
   if not s.lockedJob and (s.available or s.own)then b[#b+1]=row(s.own and 'Ponovo preuzmi ključeve' or 'Zaduži vozilo','Budi pješke najviše 8 m od vozila.',function()
    local net=lib.callback.await('ub_jobs:server:spawnJobVehicle',false,s.slot)
    if net then say('Ključevi izdani. Uđi u službeno vozilo.','success')else say('Vozilo nije dostupno ili nisi u blizini, nemaš dozvolu ili već imaš zaduženje.','error')end
   end)end
   if s.own then b[#b+1]=row('Razduži vozilo','Parkiraj kod njegovog mjesta, izađi iz vozila, završi zadatak.',function()ExecuteCommand('vrativozilo')end)end
   b[#b+1]=row('Nazad',nil,workerHome);show(s.plate,b)
  end)
 end
 if #a==0 then a[1]=row('Ovaj posao nema službenih vozila.')end
 show('Službena vozila',a)
end
RegisterCommand('sluzbenovozilo',workerHome,false)
