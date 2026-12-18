-- K3: central layout menu uses the common UnitedBalkan NUI and canonical route editors.
local U=UBUI
local function say(msg,kind)lib.notify({title='UnitedBalkan | Mapa poslova',description=msg,type=kind or 'inform'})end
local function opt(t,d,f)return {title=t,description=d,onSelect=f,disabled=f==nil}end
local function menu(t,a)U.registerContext({id='ub_job_map_K3',title='UNITEDBALKAN | '..t,options=a});U.showContext('ub_job_map_K3')end
local function confirm(t,d)return U.alertDialog({header=t,content=d,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'end
local function gps(p)SetNewWaypoint(p.x,p.y);say('GPS postavljen.')end
local function coord(p)return ('%.1f, %.1f, %.1f'):format(p.x,p.y,p.z)end
local home,job,freight,terrains
local function fetch()
 local r=lib.callback.await('ub_jobs:server:jobMapAdminView',false)
 if not r or not r.ok then say(r and r.message or 'Nema pristupa.','error');return end
 return r.rows
end
local function point(z)
 local function save(mode)
  local d=U.inputDialog('Razlog promjene',{{type='input',label='Obrazloženje',min=3,max=180,required=true}})
  if not d or not confirm(z.label,mode=='mapped' and 'Stani pješke na novu lokaciju. Promjena se aktivira nakon potpunog restarta servera.' or 'Vrati fabričku lokaciju nakon potpunog restarta servera?')then return end
  local r=lib.callback.await('ub_jobs:server:jobMapAdminSave',false,{job=z.job,kind=z.kind,slot=z.slot,revision=z.revision,mode=mode,reason=d[1]})
  say(r and r.message or 'Spremanje nije potvrđeno.',r and r.ok and 'success' or 'error');job(z.job)
 end
 local rows={opt('GPS do aktivne tačke',coord(z.active),function()gps(z.active)end),opt('GPS do sačuvane tačke',coord(z.saved),function()gps(z.saved)end),
 opt('Mapiraj ovdje',z.kind=='base' and 'Ne premješta parkinge ni zasebne radne rute.' or 'Server snima tvoju stvarnu poziciju i smjer.',function()save('mapped')end),opt('Vrati originalnu lokaciju',nil,function()save('default')end),
 opt('Nazad',nil,function()job(z.job)end)}
 menu(z.label,rows)
end
freight=function()
 local r=lib.callback.await('ub_jobs:server:jobMapFreight',false)
 if not r then return say('Rute nisu dostupne.','error')end
 local a={}
 for _,z in ipairs(r)do if type(z.route_key)=='string' and z.route_key:match('^[a-z0-9_]+$') then a[#a+1]=opt(z.label or z.route_key,(tonumber(z.enabled)==1 and 'Aktivna' or 'Neaktivna')..' | '..z.route_key,function()
  local rows={}
  local function change(action,value)if confirm('Teretna ruta','Potvrdi promjenu na ruti '..z.route_key..'?')then ExecuteCommand(action..' '..z.route_key..' '..value);say('Provjeri obavijest servera, zatim Osvježi rute.')end end
  if z.px and z.py then rows[#rows+1]=opt('GPS preuzimanje',nil,function()gps({x=z.px,y=z.py})end)end
  if z.dx and z.dy then rows[#rows+1]=opt('GPS isporuka',nil,function()gps({x=z.dx,y=z.dy})end)end
  if tonumber(z.enabled)==0 then
   rows[#rows+1]=opt('Mapiraj preuzimanje ovdje','Pješice, slobodan prostor za prikolicu.',function()change('teretpunkt','pickup')end)
   rows[#rows+1]=opt('Mapiraj isporuku ovdje',nil,function()change('teretpunkt','drop')end)
  end
  rows[#rows+1]=opt(tonumber(z.enabled)==1 and 'Deaktiviraj' or 'Aktiviraj','Prvo fizički provjeri lokacije.',function()change('teretaktiv',tonumber(z.enabled)==1 and '0' or '1')end)
  rows[#rows+1]=opt('Osvježi rute',nil,freight);menu(z.label or z.route_key,rows)
 end)end end
 a[#a+1]=opt('Nazad',nil,function()job('kamiondzija')end);menu('Teretne rute',a)
end
terrains=function()
 local r=lib.callback.await('ub_jobs:server:getTerrains',false);if not r then return end
 local a={opt('Dodaj teren ovdje','Postojeći sistem košenja; tlo provjeri u igri.',function()
  local d=U.inputDialog('Novi teren',{{type='input',label='Naziv',min=3,max=100,required=true},{type='number',label='Radijus (10–150 m)',min=10,max=150,required=true}})
  if d and type(d[1])=='string' and not d[1]:find('[<>%c;"]') and tonumber(d[2]) and confirm('Novi teren','Sačuvaj ovu lokaciju?')then ExecuteCommand(('vrtlar_dodaj %s %d'):format(d[1],math.floor(d[2])));say('Provjeri obavijest servera, zatim osvježi terene.')end
 end)}
 for _,z in ipairs(r)do a[#a+1]=opt(z.name,('ID %d | %d m'):format(z.id,math.floor(z.radius)),function()
  menu(z.name,{opt('GPS do terena',nil,function()gps(z)end),opt('Ukloni teren','Samo ako trenutno nije u radu.',function()if confirm(z.name,'Ukloni teren?')then ExecuteCommand('vrtlar_ukloni '..z.id);say('Provjeri obavijest servera.')end end),opt('Osvježi terene',nil,terrains)})
 end)end
 a[#a+1]=opt('Osvježi terene',nil,terrains);a[#a+1]=opt('Nazad',nil,function()job('vrtlar')end);menu('Tereni za košenje',a)
end
job=function(j)
 local r=fetch();if not r then return end
 local a={};local label=JobsConfig.List[j].label
 for _,z in ipairs(r)do if z.job==j then local status=z.pending and 'Čeka restart' or z.mode=='mapped' and 'Mapirano' or 'Originalna lokacija'
  a[#a+1]=opt(z.label,status..' | '..coord(z.saved),function()point(z)end)
 end end
 if (JobsConfig.HJobs or {})[j] then a[#a+1]=opt('Radne rute A/B/C','Postojeći sistem radnih ruta.',function()UBOpenCivilRouteAdmin(j)end)end
 if j=='bankar_transport' then a[#a+1]=opt('Rute blindiranog transporta',nil,function()ExecuteCommand('transportkonfig')end)end
 if j=='kamiondzija' then a[#a+1]=opt('Preuzimanje i isporuke tereta',nil,freight)end
 if j=='vrtlar' then a[#a+1]=opt('Tereni za košenje',nil,terrains)end
 if JobsConfig.List[j].vehicle then a[#a+1]=opt('Parkinzi službenih vozila','Lokacije vozila se ne premještaju s bazom.',function()ExecuteCommand('flotaposlovi')end)end
 a[#a+1]=opt('Nazad',nil,home);menu(label,a)
end
home=function()
 local r=fetch();if not r then return end
 local keys,pending={},{};for _,z in ipairs(r)do if z.kind=='base' then keys[#keys+1]=z.job end;if z.pending then pending[z.job]=(pending[z.job]or 0)+1 end end
 table.sort(keys,function(a,b)return JobsConfig.List[a].label<JobsConfig.List[b].label end)
 local a={};for _,j in ipairs(keys)do a[#a+1]=opt(JobsConfig.List[j].label,pending[j] and pending[j]..' promjena čeka restart' or nil,function()job(j)end)end
 a[#a+1]=opt('Ilegalne radne lokacije',nil,function()ExecuteCommand('ilegalnomap')end);menu('Mapiranje poslova',a)
end
RegisterCommand('mapaposlova',home,false)
