local U=UBUI
local function say(r)lib.notify({title='UnitedBalkan | Vozni park',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})end
local function show(t,rows)U.registerContext({id='ub_owned_admin_K52',title='UNITEDBALKAN | '..t,options=rows});U.showContext('ub_owned_admin_K52')end
local function row(t,d,f)return {title=t,description=d,onSelect=f,disabled=not f}end
local function reason(t,plate)
 local fields={{type='input',label='Razlog',min=3,max=180,required=true}}
 if plate then fields[2]={type='input',label='Upiši tablicu '..plate..' za potvrdu trajnog brisanja',required=true}end
 return U.inputDialog(t,fields)
end
local home,list
list=function(search,after)
 local r=lib.callback.await('ub_vehicles:server:fleetAdminList',false,{search=search,after=after or 0})
 if not r or not r.ok then return say(r)end
 local a={}
 for _,v in ipairs(r.rows)do
  local label=('#%d | %s | %s'):format(v.id,v.model,v.plate)
  a[#a+1]=row(label,(v.cid or '?')..' • '..(v.impound and 'Depo' or v.stored and 'Garaža' or v.occupied and 'Zauzeto' or v.spawned and 'Na mapi' or 'Nije spawnovano'),function()
   local function action(kind)
    local inputs=reason(kind=='delete' and 'Trajno obriši vozilo' or kind=='park' and 'Sačuvaj parking' or 'Privremeni pristup',kind=='delete' and v.plate or nil)
    if not inputs then return end
    if kind=='delete' and inputs[2]~=v.plate then return say({message='Tablica nije potvrđena.'})end
    if kind=='delete' and U.alertDialog({header='Trajno brisanje vlasništva',content='Bez isplate i bez automatskog vraćanja. Nastaviti?',cancel=true})~='confirm' then return end
    say(lib.callback.await('ub_vehicles:server:fleetAdminAction',false,{id=v.id,plate=v.plate,cid=v.cid,action=kind,reason=inputs[1],confirm=inputs[2]}))
   end
   local b={row('Sjedni / vozi','Privremeni pristup bez promjene vlasnika.',function()action('drive')end),row('Preparkiraj','Sačuvaj trenutnu lokaciju (pješke ili u odabranom vozilu).',function()action('park')end),row('Obriši vozilo','Trajno uklanja vlasništvo, bez isplate.',function()action('delete')end)}
   if v.park then b[#b+1]=row('GPS do parkinga',nil,function()SetNewWaypoint(v.park.x,v.park.y)end)end
   b[#b+1]=row('Nazad',nil,function()list(search,after)end);show(label,b)
  end)
 end
 if #a==0 then a[1]=row('Nema rezultata.')end
 if r.nextId then a[#a+1]=row('Sljedeća stranica',nil,function()list(search,r.nextId)end)end
 a[#a+1]=row('Nazad',nil,home);show('Privatna vozila',a)
end
home=function()
 show('Privatna vozila', {
  row('Sva vozila','Stranice po trajnom ID-u.',function()list('',0)end),
  row('Pronađi vozilo','ID vozila, tablica ili CID vlasnika.',function()
   local a=U.inputDialog('Pretraga',{{type='input',label='ID / tablica / CID',required=true,max=50}})
   if a then list(a[1],0)end
  end),
  row('Dodaj novo vozilo','Stani pješke na parking. Igrač mora biti online.',function()
   local a=U.inputDialog('Dodijeli vozilo',{{type='number',label='Server ID vlasnika',min=1,required=true},{type='input',label='Model iz kataloga (npr. sultan)',min=1,max=32,required=true},{type='input',label='Razlog',min=3,max=180,required=true}})
   if a then say(lib.callback.await('ub_vehicles:server:fleetAdminAdd',false,{owner=tonumber(a[1]),model=a[2],reason=a[3]}))end
  end),
  row('Nazad',nil,function()ExecuteCommand('flotaadmin')end)
 })
end
RegisterCommand('flotaprivatna',function()
 local r=lib.callback.await('ub_core:server:staffHome',false)
 if not r or not r.ok or r.rank~=5 then return say({message='Samo glavni admin.'})end
 home()
end,false)
