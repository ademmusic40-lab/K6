-- K4: shared UB NUI bridge (no separate visual theme).
local U=UBUI or lib
local function notify(m,ok)lib.notify({title='UnitedBalkan | Konfiguracija',description=m,type=ok and 'success' or 'error'})end
local function request(endpoint,data)
 local ok,r=pcall(lib.callback.await,'ub_core:server:'..endpoint,false,data)
 if not ok or not r or not r.ok then notify(ok and r and r.message or 'Konfiguracija nije dostupna.',false);return end
 return r
end
local function row(t,d,f)return {title=t,description=d,onSelect=f}end
local function show(title,rows)
 U.registerContext({id='ub_k4_menu',title='UnitedBalkan | '..title,options=rows})
 U.showContext('ub_k4_menu')
end
local function fmt(r,n)
 if r.unit=='bp' then return ('%.2f%% (%d bp)'):format(n/100,n)end
 return tostring(n)
end
local home,groups,group,edit
edit=function(r)
 local v=U.inputDialog(r.label,{
  {type='number',label=r.unit=='bp' and 'Bazni poeni (100 = 1%)' or 'Nova vrijednost',default=r.desired,min=r.min,max=r.max,required=true},
  {type='input',label='Razlog izmjene',required=true,min=3,max=180}
 })
 if not v then return group(r.group)end
 local n=v[1]
 if U.alertDialog({header='Potvrdi izmjenu',content=('%s: %s → %s. Aktivno nakon potpunog restarta.'):format(r.label,fmt(r,r.desired),fmt(r,n)),cancel=true,labels={confirm='Sačuvaj',cancel='Odustani'}})=='confirm' then
  local result=request('k4Save',{key=r.key,revision=r.revision,value=n,reason=v[2]})
  if result then notify(result.message,true)end
 end
 group(r.group)
end
local labels={economy='Ekonomija i banke',vehicle='Katalog vozila',fine='Kazne i krivična djela'}
group=function(g)
 local p=request('k4View');if not p then return end
 local rows={}
 for _,r in ipairs(p.rows)do if r.group==g then
  rows[#rows+1]=row(r.label,('Aktivno: %s | Sačuvano: %s | Zadano: %s%s'):format(fmt(r,r.active),fmt(r,r.desired),fmt(r,r.default),r.active~=r.desired and ' | ČEKA RESTART' or ''),function()
   show(r.label,{
    row('Promijeni vrijednost',('Raspon: %s do %s'):format(fmt(r,r.min),fmt(r,r.max)),function()edit(r)end),
    row('Vrati zadanu vrijednost',fmt(r,r.default),function()
     local v=U.inputDialog('Vrati zadano',{{type='input',label='Razlog',required=true,min=3,max=180}})
     if v then local result=request('k4Save',{key=r.key,revision=r.revision,value=r.default,reason=v[1]});if result then notify(result.message,true)end end
     group(g)
    end),
    row('Nazad',nil,function()group(g)end)
   })
  end)
 end end
 rows[#rows+1]=row('Nazad',nil,g:match('^job%.') and groups or home)
 show(labels[g] or g:gsub('^job%.',''),rows)
end
groups=function()
 local p=request('k4View');if not p then return end
 local rows,seen={},{}
 for _,r in ipairs(p.rows)do if r.group:match('^job%.') and not seen[r.group] then
  local g=r.group;seen[g]=true;rows[#rows+1]=row(g:gsub('^job%.',''),nil,function()group(g)end)
 end end
 rows[#rows+1]=row('Nazad',nil,home);show('Poslovi',rows)
end
local function history()
 local p=request('k4History');if not p then return end
 local rows={}
 for _,r in ipairs(p.rows)do
  rows[#rows+1]=row(r.config_key..' / rev '..r.revision,('%s → %s | %s | %s'):format(r.old_value,r.new_value,r.actor,r.reason))
 end
 rows[#rows+1]=row('Nazad',nil,home);show('Zadnjih 50 izmjena',rows)
end
local function assetPrices()
 local v=U.inputDialog('Državna nekretnina',{{type='select',label='Vrsta',options={{label='Nekretnina / firma',value='property'},{label='Samostalna garaža',value='garage'}},required=true},{type='number',label='ID nekretnine',min=1,required=true}})
 if not v then return home()end
 local ok,r=pcall(lib.callback.await,'ub_vehicles:server:k4AssetView',false,v[1],v[2])
 if not ok or not r or not r.ok then notify(ok and r and r.message or 'Nedostupno.',false);return home()end
 local a=r.asset
 local q=U.inputDialog(a.label..' | $'..a.price,{{type='number',label='Nova državna cijena ($)',default=a.price,min=1,max=750000,required=true},{type='input',label='Razlog',min=3,max=180,required=true}})
 if q and U.alertDialog({header='Potvrdi državnu cijenu',content='Izmjena vrijedi odmah. Samo državna imovina bez neriješenih transakcija.',cancel=true})=='confirm' then
  local worked,x=pcall(lib.callback.await,'ub_vehicles:server:k4AssetSave',false,{kind=a.kind,id=a.id,price=q[1],expected=a.price,revision=a.revision,reason=q[2]})
  notify(worked and x and x.message or 'Spremanje nije potvrđeno.',worked and x and x.ok)
 end
 home()
end
local function modules()
 local rows={}
 for _,x in ipairs({
  {'Firme vezane za poslove','firmakonfig'},{'Organizacije, članovi i činovi','orgadmin'},
  {'Flota i parking mjesta','flotaadmin'},{'Mapiranje poslova','mapaposlova'},
  {'Civilne rute','radnekonfig'},{'Blindirani transport','transportkonfig'},
  {'Autosalon: dodavanje modela','salondodaj'},{'Pravosuđe','pravosudjekonfig'},
  {'Zatvorski rad','zatvorkonfig'},{'Banke – mape','bankamap'}
 })do local cmd=x[2];rows[#rows+1]=row(x[1],'/'..cmd,function()ExecuteCommand(cmd)end)end
 rows[#rows+1]=row('Nazad',nil,home);show('Postojeći konfiguracijski meniji',rows)
end
home=function()
 local p=request('k4View');if not p then return end
 local pending=0
 for _,r in ipairs(p.rows)do if r.active~=r.desired then pending=pending+1 end end
 show('Server konfiguracija',{
  row('Izmjene čekaju restart',('%d od %d postavki'):format(pending,#p.rows)),
  row('Poslovi','Level, osnovica, limit, naknade, staž i vozila',groups),
  row('Ekonomija i banke','Porez, štednja, transfer, kredit',function()group('economy')end),
  row('Katalog vozila','Osnovne cijene modela',function()group('vehicle')end),
  row('Cijene državnih nekretnina','Slobodne nekretnine i samostalne garaže po ID-u',assetPrices),
  row('Kazne','Tarife novih kazni i krivičnih djela',function()group('fine')end),
  row('Ostali sistemi','Otvori odgovarajući postojeći admin meni',modules),
  row('Historija promjena','Zadnjih 50 zabilježenih izmjena',history),
  row('Nazad',nil,function()ExecuteCommand('admin')end)
 })
end
RegisterCommand('serverkonfig',home,false)
