-- G7 menus use existing UBUI shared context/dialog NUI.
local U,G=UBUI,UBOrgCrime
local function say(r)lib.notify({title='UnitedBalkan | Organizacije',description=r and r.message or 'Registar nije dostupan.',type=r and r.ok and 'success' or 'error'})end
local lastRequest
local function api(name,d)
 local t=GetGameTimer();if lastRequest and t>=lastRequest and t-lastRequest<G.requestMs then Wait(G.requestMs-(t-lastRequest)+50)end
 lastRequest=GetGameTimer();return lib.callback.await('ub_core:server:'..name,false,d)
end
local function opt(title,description,fn)return {title=title,description=description,onSelect=fn}end
local function menu(id,title,rows)U.registerContext({id='ub_crime_'..id,title='UnitedBalkan | '..title,options=rows});U.showContext('ub_crime_'..id)end
local function confirm(title,body)return U.alertDialog({header=title,content=body,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'end
local function refresh(fn)Wait(G.requestMs+100);fn()end
local function time(s)s=math.max(0,tonumber(s) or 0);return ('%dm %02ds'):format(math.floor(s/60),math.floor(s%60))end
local function reason()return {type='input',label='RP razlog / napomena',min=5,max=160,required=true}end
local function label(v)return {type='input',label='Naziv teritorije',default=v,min=3,max=80,required=true}end
local function radius(v)return {type='number',label='Radijus (m)',default=v or 40,min=G.minRadius,max=G.maxRadius,required=true}end
local function state(z)return z.ownerLabel and (z.ownerLabel..(z.ownerEnabled and '' or ' (neaktivna)')) or 'Neutralna'end
local function gps(z)SetNewWaypoint(z.x,z.y);say({ok=true,message='GPS postavljen: '..z.label})end
function UBOrgCrimeWashMenu(back)
 local r=api('crimeWashView');if not r or not r.ok then say(r);if back then refresh(back)end;return end
 local function again()UBOrgCrimeWashMenu(back)end
 local rows={opt('Ilegalna kasa: $'..r.illegal,'Legalna kasa: $'..r.legal,nil),opt('Preostalo u ovom satu: $'..r.remaining,('Naknada %d%%; iznos ide u legalnu kasu, ne na lični račun.'):format(r.fee),nil)}
 local maximum=math.min(r.remaining,r.illegal,r.maximum)
 if maximum>=r.minimum then rows[#rows+1]=opt('Pranje novca (RP)','Potvrdi iznos i naknadu.',function()
  local a=U.inputDialog('RP prijenos iz ilegalne kase',{{type='number',label='Iznos ($)',min=r.minimum,max=maximum,required=true}})
  if not a then again();return end
  local q=api('crimeWashQuote',{revision=r.revision,amount=a[1]})
  if q and q.ok then
   if confirm('Potvrdi RP prijenos',('$%d iz ilegalne kase, $%d naknada, $%d u legalnu kasu.'):format(q.amount,q.fee,q.net)) then
    Wait(G.requestMs+100);say(api('crimeWashConfirm',q.token))
   end
  else say(q)end
  refresh(again)
 end)end
 rows[#rows+1]=opt('Evidencija prijenosa',nil,function()
  local a={};for _,v in ipairs(r.rows)do a[#a+1]=opt(('#%d | $%d → $%d'):format(v.id,v.amount,v.net),'Naknada $'..v.fee,nil)end
  if #a==0 then a[1]=opt('Nema prijenosa',nil,nil)end
  a[#a+1]=opt('Nazad',nil,again);menu('wash_history','Evidencija prijenosa',a)
 end)
 rows[#rows+1]=opt('Osvježi',nil,again)
 if back then rows[#rows+1]=opt('Nazad',nil,back)end
 menu('wash','Organizacijska kasa',rows)
end
function UBOrgCrimeMenu(back)
 local r=api('crimeView');if not r or not r.ok then say(r);return end
 local function again()UBOrgCrimeMenu(back)end
 local rows={}
 if r.challenge then
  rows[#rows+1]=opt('Izazov u toku',('Teritorija #%d | %s preostalo'):format(r.challenge.zone,time(r.challenge.seconds)),nil)
  if r.challenge.mine then rows[#rows+1]=opt('Odustani od izazova',nil,function()if confirm('Odustani?','Napredak izazova se gubi.')then say(api('crimeCancel'))end;refresh(again)end)end
 end
 for _,z in ipairs(r.rows)do
  local info=state(z)..' | '..z.radius..' m'..(z.cooldown>0 and (' | Zaštita '..time(z.cooldown)) or '')..(z.owner==r.org and z.nextIncome and (' | Prihod za '..time(z.nextIncome)) or '')
  rows[#rows+1]=opt(z.label,info,function()
   local a={opt('Kontrola: '..state(z),z.owner==r.org and 'Tvoja organizacija' or nil,nil),opt('GPS do teritorije',nil,function()gps(z);again()end)}
   if r.canStart and not r.challenge and not z.challenged and z.owner~=r.org and z.cooldown==0 and (not z.owner or z.ownerEnabled) then
    a[#a+1]=opt('Započni izazov',('Ostani pješke %d sekundi; suparnička prisutnost prekida izazov.'):format(z.owner and G.rivalSeconds or G.neutralSeconds),function()
     if confirm('Preuzimanje teritorije','Osvojena teritorija donosi organizaciji $200–300 po satu dok je prihod uključen. Izlazak iz zone, hapšenje ili gubitak članstva prekida izazov.')then say(api('crimeStart',{id=z.id,revision=z.revision}))end
     refresh(again)
    end)
   end
   a[#a+1]=opt('Nazad',nil,again);menu('zone','Teritorija #'..z.id,a)
  end)
 end
 if #r.rows==0 then rows[#rows+1]=opt('Nema aktivnih mapiranih teritorija',nil,nil)end
 rows[#rows+1]=opt('Prihod teritorija','$200–300 po aktivnoj teritoriji na sat, u ilegalnu kasu.',function()
  local income=api('crimeIncome');if not income or not income.ok then say(income);refresh(again);return end
  local a={}
  a[#a+1]=opt(income.enabled and 'Isplata uključena' or 'Isplata pauzirana',nil,nil)
  for _,v in ipairs(income.rows)do a[#a+1]=opt(v.zone_label..' | $'..v.amount,v.status=='paid' and 'Isplaćeno organizaciji' or v.status=='capacity' and 'Kasa nema prostora' or 'Organizacija neaktivna',nil)end
  if #income.rows==0 then a[#a+1]=opt('Još nema isplate',nil,nil)end
  a[#a+1]=opt('Nazad',nil,again);menu('income','Prihod teritorija',a)
 end)
 if not r.onDuty then rows[#rows+1]=opt('Započni dužnost kroz /sluzba','Preuzimanje i RP prijenos zahtijevaju aktivnu dužnost.',nil)end
 if r.canWash then rows[#rows+1]=opt('Pranje novca (RP)','Level 8+, finansijsko ovlaštenje, dužnost i sjedište.',function()UBOrgCrimeWashMenu(again)end)end
 rows[#rows+1]=opt('Osvježi',nil,again)
 if back then rows[#rows+1]=opt('Nazad',nil,back)end
 menu('main',r.label..' | Teritorije',rows)
end
function UBOrgCrimeAdminMenu(back)
 local r=api('crimeAdminView');if not r or not r.ok then say(r);return end
 local function again()UBOrgCrimeAdminMenu(back)end
 local function save(d)
  say(api('crimeAdminWrite',d));refresh(again)
 end
 local rows={opt('Mapiraj novu teritoriju','Na trenutnoj lokaciji; nova zona je neaktivna.',function()
  local a=U.inputDialog('Nova teritorija',{label(),radius(),reason()})
  if a and confirm('Mapiranje','Koristi se trenutna serverska lokacija. Zona neće odmah biti aktivna.')then save({action='create',label=a[1],radius=a[2],reason=a[3]})else again()end
 end)}
 for _,z in ipairs(r.rows)do
  rows[#rows+1]=opt(('#%d | %s'):format(z.id,z.label),state(z)..' | '..(z.enabled and 'Aktivna' or 'Neaktivna')..' | '..z.radius..' m',function()
   local function action(t,d)d=d or {};d.id=z.id;d.revision=z.revision;d.action=t;save(d)end
   local a={opt('GPS',nil,function()gps(z);again()end),opt('Uredi naziv i status',nil,function()
    local v=U.inputDialog('Postavke teritorije',{label(z.label),{type='select',label='Status',default=z.enabled and 1 or 0,options={{label='Aktivna',value=1},{label='Neaktivna',value=0}},required=true},reason()})
    if v and confirm('Sačuvaj','Izmjena ne mijenja vlasnika teritorije.')then action('configure',{label=v[1],enabled=v[2],reason=v[3]})else again()end
   end)}
   if not z.enabled and not z.owner then a[#a+1]=opt('Premjesti centar/radijus','Samo neaktivna neutralna zona.',function()
    local v=U.inputDialog('Mapiranje',{radius(z.radius),reason()})
    if v and confirm('Premještanje','Sačuvaj trenutni položaj administratora?')then action('map',{radius=v[1],reason=v[2]})else again()end
   end)end
   if z.owner then a[#a+1]=opt('Neutralizuj teritoriju','Uklanja kontrolu bez naknade.',function()
    local v=U.inputDialog('Neutralizacija',{reason()})
    if v and confirm('Neutralizuj','Organizacija gubi kontrolu. Radnja ostaje evidentirana.')then action('neutralize',{reason=v[1]})else again()end
   end)end
   a[#a+1]=opt('Nazad',nil,again);menu('admin_zone',z.label,a)
  end)
 end
 if back then rows[#rows+1]=opt('Nazad',nil,back)end;menu('admin','Administracija teritorija',rows)
end
RegisterCommand('teritorije',function()UBOrgCrimeMenu()end,false)
RegisterCommand('teritorijeadmin',function()UBOrgCrimeAdminMenu()end,false)
RegisterCommand('pranjenovca',function()UBOrgCrimeWashMenu()end,false)
