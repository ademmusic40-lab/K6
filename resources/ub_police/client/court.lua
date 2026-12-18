-- I: existing shared UBUI dialog/context style, no separate interface stack.
local U,C=UBUI,UBPolice.court
local busy=false
local states={police='Policijska odluka',pending='Sudski pregled',upheld='Potvrđeno',reduced='Ublaženo',dismissed='Poništeno',conditional='Uslovna kazna'}
local bonds={none='Nema kaucije',offered='Odobrena',debiting='Obrada uplate',debited='Uplata potvrđena, obrada puštanja',held='Položena',refundable='Dostupna za povrat',refunding='Obrada povrata',refunded='Vraćena',forfeited='Zadržana',review_debit='Provjera uplate',review_refund='Provjera povrata'}
local roles={subject='Stranka',judge='Sudija',lawyer='Advokat',invited='Poziv advokatu',officer='Službenik',queue='Red čekanja',admin='Glavni admin'}
local function say(r)lib.notify({title='UnitedBalkan | Pravosuđe',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})end
local function api(k,d)
 if busy then return nil end;busy=true
 local ok,r=pcall(function()return lib.callback.await('ub_police:server:'..k,false,d)end);busy=false
 if not ok or not r or not r.ok then say(ok and r or nil);return nil end;return r
end
local function opt(t,d,f)return {title=t,description=d,onSelect=f}end
local function menu(id,t,rows)U.registerContext({id='ub_court_'..id,title='UnitedBalkan | '..t,options=rows});U.showContext('ub_court_'..id)end
local function confirm(t,d)return U.alertDialog({header=t,content=d,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'end
local function reason(t)
 local a=U.inputDialog(t,{{type='input',label='RP obrazloženje',required=true,min=5,max=240}});return a and a[1]
end
local function number(t,l)
 local a=U.inputDialog(t,{{type='number',label=l,min=1,required=true}});return a and tonumber(a[1])
end
local home,detail,admin
local function openCase(n,back)
 local why=reason('Zahtjev za sudski pregled')
 if why and confirm('Otvori predmet','Plaćanje neplaćene kazne bit će pauzirano; zatvorsko vrijeme se i dalje računa.') then
  local r=api('courtOpen',{id=n,reason=why});if r then say(r);detail(n)end
 end
end
detail=function(n)
 local r=api('courtDetail',n);if not r then return end
 local c=r.case;local role=c.role;local rows={}
 local function action(a,d)
  d=d or {};d.id=n;d.revision=c.revision;d.action=a
  local q=api('courtAction',d);if q then say(q);detail(n)end
 end
 rows[#rows+1]=opt(('#%d · %s'):format(n,c.label),('%s | $%d | %ds preostalo | %s'):format(states[c.court] or c.court,c.fine,c.jail,roles[role] or role),nil)
 if c.policeReason then rows[#rows+1]=opt('Policijsko obrazloženje',c.policeReason,nil)end
 if c.judgeName then rows[#rows+1]=opt('Sudija',c.judgeName,nil)end
 if c.lawyerName then rows[#rows+1]=opt('Odbrana',c.lawyerName,nil)end
 if c.appeal then rows[#rows+1]=opt('Zahtjev za pregled',c.appeal,nil)end
 if c.decisionReason then rows[#rows+1]=opt('Sudska odluka',c.decisionReason,nil)end
 if c.bond and c.bond~='none' then rows[#rows+1]=opt(('Kaucija $%d'):format(c.bondAmount),(bonds[c.bond] or c.bond)..((tonumber(c.bondSuspended) or 0)>0 and (' | %ds odgođenog zatvora'):format(c.bondSuspended) or ''),nil)end
 if not c.status and role=='subject' and c.court=='police' and (c.fineState=='unpaid' or c.fineState=='none')then
  rows[#rows+1]=opt('Podnesi žalbu','U roku sedam dana od policijske odluke, prije plaćanja.',function()openCase(n)end)
 end
 if c.status and c.status~='final' then
  if role=='queue'then rows[#rows+1]=opt('Preuzmi predmet','Samo imenovani sudija na dužnosti.',function()action('claim')end)
  elseif role=='invited'then
   rows[#rows+1]=opt('Prihvati odbranu',nil,function()action('acceptLawyer')end)
   rows[#rows+1]=opt('Odbij poziv',nil,function()action('declineLawyer')end)
  elseif role=='subject'then
   if not c.hasLawyer then rows[#rows+1]=opt(c.lawyerRequested and 'Promijeni poziv advokatu' or 'Pozovi advokata','Imenovani advokat mora biti online i na dužnosti.',function()local id=number('Poziv advokatu','ID igrača');if id then action('requestLawyer',{target=id})end end)end
   if c.hasLawyer or c.lawyerRequested then rows[#rows+1]=opt('Ukloni zastupnika/poziv',nil,function()if confirm('Odbrana','Prekini zastupanje?')then action('removeLawyer')end end)end
   if c.bond=='none' or c.bond=='offered' or c.bond=='refunded' then rows[#rows+1]=opt('Povuci žalbu','Policijska odluka ostaje na snazi i nije moguće ponovo žaliti na isti predmet.',function()local why=reason('Povlačenje žalbe');if why and confirm('Povuci','Odustani od sudskog pregleda?')then action('withdraw',{note=why})end end)end
   if c.hearing and not c.attended then rows[#rows+1]=opt('Pristupi ročištu','Sudija mora biti na dužnosti; možeš pristupiti i iz zatvora.',function()action('attend')end)end
  elseif role=='lawyer'then rows[#rows+1]=opt('Odustani od zastupanja',nil,function()if confirm('Odbrana','Prekini zastupanje?')then action('removeLawyer')end end)
  elseif role=='judge' then
   rows[#rows+1]=opt('Izuzeće / vrati u red','Drugi sudija može preuzeti predmet.',function()local why=reason('Izuzeće');if why then action('recuse',{note=why})end end)
   if not c.hearing then rows[#rows+1]=opt('Otvori ročište','Stranka i zastupnik dobijaju obavještenje.',function()action('hearing')end)end
   if c.jail>0 and c.bond=='none'then rows[#rows+1]=opt('Odobri povratnu kauciju','Iznos izračunava server iz kazne.',function()if confirm('Kaucija','Odobriti uslovno puštanje nakon potvrđene bankovne uplate?')then action('offerBond')end end)end
   if c.bond=='offered'then rows[#rows+1]=opt('Povuci neplaćenu ponudu kaucije',nil,function()action('withdrawBond')end)end
   if c.attended and c.hearing then
    rows[#rows+1]=opt('Donesi presudu','Uvid u iskaze prije odluke; nema povećanja izvorne kazne.',function()
     local opts={{value='upheld',label='Potvrdi kaznu'},{value='reduced',label='Ublaži kaznu'}}
     if c.points=='none'then opts[#opts+1]={value='dismissed',label='Poništi kaznu'}end
     if (c.jail>0 or c.bond=='held' and (tonumber(c.bondSuspended) or 0)>0) and c.kind=='criminal'then opts[#opts+1]={value='conditional',label='Uslovna kazna (3 primljena paydaya)'}end
     local d=U.inputDialog('Sudska presuda',{{type='select',label='Odluka',options=opts,required=true},{type='input',label='Obrazloženje',required=true,min=5,max=240}})
     if not d then return end;local pct=0
     if d[1]=='reduced'then
      local z=U.inputDialog('Ublažavanje',{{type='select',label='Umanjenje novčane i preostale ili odgođene zatvorske kazne',required=true,options={{value='25',label='25%'},{value='50',label='50%'},{value='75',label='75%'}}}})
      if not z then return end;pct=tonumber(z[1])
     end
     if confirm('Presuda','Ova odluka ostaje u sudskom dosjeu. Potvrdi?')then action('decide',{decision=d[1],percent=pct,note=d[2]})end
    end)
   elseif c.hearing and c.bond=='held' and c.missed>=180 then
    rows[#rows+1]=opt('Zabilježi izostanak i zadrži kauciju','Potvrđeno 180 sekundi online izostanka uz sudiju na dužnosti.',function()local why=reason('Obrazloženje izostanka');if why and confirm('Zadržavanje','Potvrdi izostanak i uplatu kaucije u državni budžet?')then action('decide',{decision='defaulted',note=why})end end)
   end
  end
  if role=='subject' or role=='lawyer' or role=='judge' or role=='officer' then rows[#rows+1]=opt('Dodaj RP iskaz','Trajna evidencija; bez skrivenih inventarskih podataka.',function()local why=reason('Iskaz');if why then action('note',{note=why})end end)end
 end
 if role=='subject' and (c.bond=='offered' or c.bond=='debited' or c.bond=='refundable')then
  local refund=c.bond=='refundable'
  rows[#rows+1]=opt(refund and 'Preuzmi povrat kaucije' or 'Položi / dovrši kauciju',('$%d · bankovni račun'):format(c.bondAmount),function()
   if confirm('Kaucija',refund and 'Vrati potvrđeni depozit na vlastitu banku?' or 'Položi odobreni depozit za puštanje; povrat nakon ročišta. Izostanak može dovesti do zadržavanja.')then
    local q=api('courtBond',{id=n,action=refund and 'refund' or 'deposit'});if q then say(q);detail(n)end
   end
  end)
 end
 if c.notes and #c.notes>0 then rows[#rows+1]=opt('Iskazi',('%d zapisa'):format(#c.notes),function()
  local a={};for _,v in ipairs(c.notes)do a[#a+1]=opt(roles[v.role] or v.role,v.body,nil)end;a[#a+1]=opt('Nazad',nil,function()detail(n)end);menu('notes','Iskazi',a)
 end)end
 if c.links and #c.links>0 then rows[#rows+1]=opt('Povezani policijski dokazi','Sažeci postojećih povezanih istraga.',function()
  local a={};for _,v in ipairs(c.links)do a[#a+1]=opt('Istraga #'..v.investigation_id..' · '..v.source_kind,v.summary..' | '..v.reason,nil)end;a[#a+1]=opt('Nazad',nil,function()detail(n)end);menu('links','Dokazi',a)
 end)end
 rows[#rows+1]=opt('Nazad',nil,home);menu('case','Sudski predmet',rows)
end
local function caseRows(list)
 local rows={};for _,c in ipairs(list or {})do rows[#rows+1]=opt(('#%d · %s'):format(c.id,c.label),(states[c.court] or c.court)..' | $'..c.fine..' | '..(roles[c.role] or ''),function()detail(c.id)end)end
 if #rows==0 then rows[1]=opt('Nema predmeta.',nil,nil)end
 rows[#rows+1]=opt('Nazad',nil,home);return rows
end
admin=function()
 local r=api('courtAdminList');if not r then return end
 local rows={opt('Imenuj sudiju ili advokata','Igrač mora biti član aktivnog pravosuđa.',function()
  local d=U.inputDialog('Imenovanje',{{type='number',label='ID online igrača',min=1,max=65535,required=true},{type='select',label='Uloga',options={{value='judge',label='Sudija'},{value='lawyer',label='Advokat'}},required=true}})
  if d and confirm('Imenovanje','Dodijeli sudsku ulogu?')then local q=api('courtAdmin',{action='appoint',target=tonumber(d[1]),role=d[2]});if q then say(q);admin()end end
 end),opt('Vrati dodijeljen predmet u red','Koristi ako je sudija nedostupan ili mu je ovlaštenje ukinuto.',function()
  local n=number('Ponovna dodjela','Broj predmeta');local why=n and reason('Razlog ponovne dodjele');if why then local q=api('courtAdmin',{action='requeue',id=n,note=why});if q then say(q);admin()end end
 end),opt('Mapiranje zatvorskog rada',nil,function()ExecuteCommand('zatvorkonfig')end)}
 for _,v in ipairs(r.rows or {})do rows[#rows+1]=opt(v.citizenid..' · '..(roles[v.role] or v.role),v.organization..' | '..(tonumber(v.enabled)==1 and 'Aktivan' or 'Opozvan'),tonumber(v.enabled)==1 and function()
  if confirm('Opoziv','Ukinuti ovlaštenje za ovu ulogu?')then local q=api('courtAdmin',{action='disable',cid=v.citizenid});if q then say(q);admin()end end
 end or nil)end
 menu('admin','Administracija pravosuđa',rows)
end
home=function()
 local r=api('courtList');if not r then return end
 local rows={opt('Moji predmeti i kaucije',nil,function()menu('mine','Moji predmeti',caseRows(r.mine))end),opt('Otvori predmet po broju','Vlastiti predmet ili dodijeljena ovlaštena uloga.',function()local n=number('Predmet','Broj predmeta');if n then detail(n)end end),opt('GPS sudnice','Predložena lokacija; ročište može biti i kroz NUI.',function()SetNewWaypoint(C.courthouse.x,C.courthouse.y)end)}
 if r.staff then rows[#rows+1]=opt('Radni predmeti · '..(roles[r.staff] or r.staff),nil,function()menu('tasks','Radni predmeti',caseRows(r.tasks))end)end
 if r.staff=='judge'then
  rows[#rows+1]=opt('Pokreni sudski pregled policijske kazne','Broj još neplaćenog policijskog predmeta.',function()local n=number('Sudski pregled','Broj kazne');if n then openCase(n)end end)
  rows[#rows+1]=opt('Uslovne kazne za pregled',nil,function()
   local a={};for _,v in ipairs(r.breach or {})do local n=tonumber(v.case_id);a[#a+1]=opt('#'..n..' · '..v.offense_label,'Novi krivični predmet tokom uslovne kazne.',function()
    local d=U.inputDialog('Pregled uslovne kazne',{{type='select',label='Odluka',options={{value='waive',label='Zaključi bez povratka u zatvor'},{value='revoke',label='Opozovi uslovnu kaznu (potrebna sudski potvrđena nova krivica)'}},required=true},{type='input',label='Obrazloženje',min=5,max=240,required=true}})
    if d and confirm('Uslovna kazna','Potvrdi odluku?')then local q=api('courtProbation',{id=n,action=d[1],note=d[2]});if q then say(q);home()end end
   end)end
   if #a==0 then a[1]=opt('Nema zahtjeva za pregled.',nil,nil)end;menu('breach','Uslovne kazne',a)
  end)
 end
 for _,v in ipairs(r.probation or {})do rows[#rows+1]=opt('Uslovna kazna #'..v.case_id,('%s | %d/%d paydaya | %ds uslovno'):format(({active='Aktivna',review='Sudski pregled',completed='Završena',revoked='Opozvana',waived='Zaključena'})[v.status] or v.status,math.min(tonumber(v.received) or 0,tonumber(v.required_paydays)),tonumber(v.required_paydays),tonumber(v.suspended_seconds)),nil)end
 rows[#rows+1]=opt('Zatvorski rad',nil,function()ExecuteCommand('zatvorskirad')end)
 if r.admin then rows[#rows+1]=opt('Administracija pravosuđa',nil,admin)end
 menu('home','Pravosuđe',rows)
end
RegisterCommand('sud',home,false)
RegisterCommand('advokat',home,false)
RegisterCommand('kaucija',home,false)
RegisterCommand('pravosudjekonfig',admin,false)
RegisterCommand('sudpredmet',function(_,d)local n=tonumber(d and d[1]);if n then detail(n)else home()end end,false)
