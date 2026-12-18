-- G6.6: UnitedBalkan shared NUI, server revision required for every case change.
local U,C=UBUI,UBPolice.investigations
local busy,lastCall=false,nil
local function notify(r)lib.notify({title='UnitedBalkan | Kriminalistička policija',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})end
local function call(n,d)
 if busy then return nil end
 busy=true
 if lastCall then local remain=C.requestCooldownMs+50-(GetGameTimer()-lastCall);if remain>0 then Wait(remain)end end
 lastCall=GetGameTimer()
 local ok,r=pcall(lib.callback.await,'ub_police:server:'..n,false,d);busy=false
 if not ok or not r or not r.ok then notify(ok and r or nil);return nil end
 return r
end
local function opt(t,d,f)return {title=t,description=d,onSelect=f}end
local function show(id,title,rows)
 U.registerContext({id='ub_inv_'..id,title='UnitedBalkan | '..title,options=rows});U.showContext('ub_inv_'..id)
end
local function options(map)
 local out={};for k,v in pairs(map)do out[#out+1]={value=k,label=v}end;table.sort(out,function(a,b)return a.label<b.label end);return out
end
local status={open='Otvoren',review='Na pregledu',closed='Zaključen'}
local evidenceStatus={secured='Evidentiran / osiguran',archived='Arhiviran',disposal_recorded='Raspolaganje evidentirano'}
local sectionLabels={notes='Službene bilješke',subjects='Povezana lica',links='Povezani zapisi',evidence='Dokazni registar',history='Historija predmeta'}
local actionLabels={create='Otvoren predmet',note='Dodata bilješka',subject='Povezano lice',withdraw_subject='Povučena uloga',link='Povezan zapis',evidence_attach='Dokaz evidentiran',evidence_state='Promijenjen status dokaza',assign='Dodijeljen istražitelj',submit='Predato na pregled',close='Zaključen predmet',reopen='Ponovo otvoren'}
local openCase,list,section
local function reason(title,label)
 local f=U.inputDialog(title,{{type='input',label=label or 'RP razlog / napomena',required=true,min=5,max=240}})
 return f and f[1]
end
local function write(c,action,d)
 d=d or {};d.id=tonumber(c.id);d.revision=tonumber(c.revision);d.action=action
 local r=call('invWrite',d)
 if r then notify(r);openCase(tonumber(c.id))end
end
local function addNote(c)
 local f=U.inputDialog('Nova bilješka',{{type='select',label='Vrsta',options=options(C.noteKinds),required=true},{type='input',label='RP zapažanje / sadržaj',required=true,min=5,max=240}})
 if not f then return end
 if f[1]=='interview' and U.alertDialog({header='Bilješka o razgovoru',content='Ovo je tvoja službena bilješka, nije ovjerena izjava drugog igrača.',cancel=true})~='confirm' then return end
 write(c,'note',{kind=f[1],note=f[2]})
end
local function addSubject(c)
 local f=U.inputDialog('Poveži lice s predmetom',{{type='number',label='Broj potvrđene provjere identiteta',required=true,min=1},{type='select',label='RP uloga',options=options(C.roles),required=true},{type='input',label='Razlog povezivanja',required=true,min=5,max=240}})
 if f and U.alertDialog({header='Potvrdi ulogu',content='Povezivanje nije presuda, potjernica ili automatsko hapšenje.',cancel=true})=='confirm' then write(c,'subject',{ref=f[1],kind=f[2],note=f[3]})end
end
local function addLink(c)
 local f=U.inputDialog('Poveži serverski zapis',{{type='select',label='Vrsta zapisa',options=options(C.linkKinds),required=true},{type='number',label='Broj zapisa',required=true,min=1},{type='input',label='Razlog povezivanja',required=true,min=5,max=240}})
 if f then write(c,'link',{kind=f[1],ref=f[2],note=f[3]})end
end
local function addEvidence(c)
 local f=U.inputDialog('Zaplijenjeni predmeti',{{type='number',label='Broj potvrđenog hapšenja',required=true,min=1}})
 if not f then return end
 local r=call('invEvidenceCandidates',{id=tonumber(c.id),custody=f[1]});if not r then return end
 local current=r.case;local rows={}
 for _,v in ipairs(r.rows or {})do
  local eid=tonumber(v.id)
  rows[#rows+1]=opt(('#%s | %s'):format(eid,v.kind=='cash' and '$'..v.quantity..' zaplijenjeno' or v.item_name..' ×'..v.quantity),'Potvrđena G6.2 zapljena',function()
   local why=reason('Evidentiraj dokaz');if why then write(current,'evidence_attach',{ref=eid,note=why})end
  end)
 end
 if #rows==0 then rows[1]=opt('Nema slobodnih potvrđenih dokaza.','Dokazi na provjeri nisu dostupni; već evidentirani ne mogu se duplirati.',nil)end
 rows[#rows+1]=opt('Nazad',nil,function()openCase(tonumber(c.id))end)
 show('evidence_candidates','Zapljene iz hapšenja #'..f[1],rows)
end
local function changeEvidence(c,v)
 local opts={}
 if v.status=='secured' then opts[#opts+1]={value='archived',label='Arhiviraj evidentirani dokaz'}end
 if v.status=='archived' and c.status=='open' then opts[#opts+1]={value='secured',label='Vrati u aktivni dokazni registar'}end
 if v.status=='archived' and v.kind=='item' and c.canManage then opts[#opts+1]={value='disposal_recorded',label='Evidentiraj konačno raspolaganje'}end
 if #opts==0 then return end
 local f=U.inputDialog('Promjena statusa dokaza #'..v.evidence_id,{{type='select',label='Status',options=opts,required=true},{type='input',label='Obavezan RP razlog',min=5,max=240,required=true}})
 if f and U.alertDialog({header='Potvrdi evidenciju',content='Mijenja se samo dokazni zapis. Nema stvaranja ili vraćanja predmeta/novca.',cancel=true})=='confirm' then write(c,'evidence_state',{ref=tonumber(v.evidence_id),kind=f[1],note=f[2]})end
end
section=function(c,name,before)
 local r=call('invSection',{id=tonumber(c.id),section=name,before=before or 0});if not r then return end
 c=r.case;local rows={}
 for _,v in ipairs(r.rows or {})do
  if name=='notes' then
   local desc=v.body..(v.authorName and (' | '..v.authorName) or '')
   rows[#rows+1]=opt(C.noteKinds[v.kind] or v.kind,desc,v.kind=='scene' and tonumber(v.x) and tonumber(v.y) and function()SetNewWaypoint(tonumber(v.x),tonumber(v.y));notify({ok=true,message='GPS lokacija zapisnika.'})end or nil)
  elseif name=='subjects' then
   local active=tonumber(v.active_slot)==1
   rows[#rows+1]=opt(v.subject_name..' | '..(C.roles[v.role] or v.role)..(active and '' or ' (povučeno)'),('Provjera #%s | %s%s'):format(v.check_id,v.reason,v.withdraw_reason and (' | Povlačenje: '..v.withdraw_reason) or ''),active and c.canWrite and c.status=='open' and function()
    local why=reason('Povuci povezivanje lica','Razlog ispravke');if why then write(c,'withdraw_subject',{ref=tonumber(v.id),note=why})end
   end or nil)
  elseif name=='links' then
   rows[#rows+1]=opt(('%s #%s'):format(C.linkKinds[v.source_kind] or v.source_kind,v.source_id),v.summary..' | '..v.reason,nil)
  elseif name=='evidence' then
   rows[#rows+1]=opt(('#%s | %s | %s'):format(v.evidence_id,v.kind=='cash' and ('$'..v.quantity) or (v.item_name..' ×'..v.quantity),evidenceStatus[v.status] or v.status),v.last_reason..(v.authorName and (' | '..v.authorName) or ''),c.canEvidence and c.canWrite and c.status~='closed' and v.status~='disposal_recorded' and function()changeEvidence(c,v)end or nil)
  elseif name=='history' then
   rows[#rows+1]=opt(('Rev. %s | %s'):format(v.revision,actionLabels[v.action] or v.action),v.detail..(v.authorName and (' | '..v.authorName) or '')..(v.reference_id and (' | Zapis #'..v.reference_id) or ''),nil)
  end
 end
 if #rows==0 then rows[1]=opt('Nema zapisa.',nil,nil)end
 if r.next then rows[#rows+1]=opt('Stariji zapisi',nil,function()section(c,name,tonumber(r.next))end)end
 rows[#rows+1]=opt('Nazad na predmet',nil,function()openCase(tonumber(c.id))end)
 show('section_'..name,sectionLabels[name]..' #'..c.id,rows)
end
openCase=function(id)
 local r=call('invDetail',id);if not r then return end
 local c=r.case
 local rows={opt(c.title..' | '..(status[c.status] or c.status),c.offenseLabel..' | Prioritet '..c.priority..' | Rev. '..c.revision,nil),
  opt('Zadužen: '..c.assignedName,c.description,nil)}
 if c.outcome then rows[#rows+1]=opt(C.outcomes[c.outcome] or c.outcome,c.closeReason,nil)end
 for _,k in ipairs({'notes','subjects','links','evidence','history'})do local name=k;rows[#rows+1]=opt(sectionLabels[name],nil,function()section(c,name)end)end
 if c.canWrite and c.status=='open' then
  rows[#rows+1]=opt('Nova bilješka','Zapažanje, razgovor, lokacija ili trag.',function()addNote(c)end)
  rows[#rows+1]=opt('Poveži lice','Isključivo potvrđena provjera identiteta.',function()addSubject(c)end)
  rows[#rows+1]=opt('Poveži policijski zapis','Hapšenje, dosje, potjernica, dojava, radar ili šlep.',function()addLink(c)end)
  if c.canEvidence then rows[#rows+1]=opt('Evidentiraj zaplijenjeni predmet','Iz potvrđenog hapšenja, bez ponovne zapljene.',function()addEvidence(c)end)end
  rows[#rows+1]=opt('Predaj na pregled','Ne predstavlja osudu.',function()local f=reason('Predaj predmet na pregled');if f then write(c,'submit',{note=f})end end)
 end
 if c.canManage then
  if c.status~='closed' then rows[#rows+1]=opt('Dodijeli istražitelja','Istražitelj na dužnosti u istoj organizaciji.',function()
   local f=U.inputDialog('Dodjela istražitelja',{{type='number',label='Server ID istražitelja',min=1,max=65535,required=true},{type='input',label='Razlog dodjele',min=5,max=240,required=true}})
   if f then write(c,'assign',{target=f[1],note=f[2]})end
  end)end
  if c.status=='review' then rows[#rows+1]=opt('Zaključi predmet','Dokazi moraju biti arhivirani.',function()
   local f=U.inputDialog('Zaključenje predmeta',{{type='select',label='Ishod',options=options(C.outcomes),required=true},{type='input',label='Obrazloženje',min=5,max=240,required=true}})
   if f and U.alertDialog({header='Zaključi predmet',content='Zaključenje istrage ne izdaje kaznu ni presudu.',cancel=true})=='confirm' then write(c,'close',{kind=f[1],note=f[2]})end
  end)end
  if c.status~='open' then rows[#rows+1]=opt(c.status=='closed' and 'Ponovo otvori predmet' or 'Vrati na istragu',nil,function()local f=reason('Ponovno otvaranje');if f then write(c,'reopen',{note=f})end end)end
 end
 rows[#rows+1]=opt('Nazad na predmete',nil,function()list('all')end)
 show('case','Predmet #'..c.id,rows)
end
local function create()
 local choices={};for k,v in pairs(UBPolice.justice.crimes)do choices[#choices+1]={value=k,label=v.label}end
 table.sort(choices,function(a,b)return a.label<b.label end)
 local f=U.inputDialog('Novi kriminalistički predmet',{{type='input',label='Naslov predmeta',min=5,max=90,required=true},{type='select',label='RP kategorija istrage',options=choices,required=true},{type='select',label='Prioritet',options=C.priorities,required=true},{type='input',label='Opis i okolnosti',min=5,max=240,required=true}})
 if not f then return end
 local r=call('invCreate',{title=f[1],code=f[2],priority=tonumber(f[3]),description=f[4]})
 if r then notify(r);openCase(tonumber(r.id))end
end
list=function(state,before)
 local r=call('invList',{status=state or 'all',before=before or 0});if not r then return end
 local rows={}
 if r.canCreate then rows[#rows+1]=opt('Otvori novi predmet',nil,create)end
 if not before then rows[#rows+1]=opt('Filtriraj predmete',nil,function()
  local f=U.inputDialog('Prikaži predmete',{{type='select',label='Status',options={{value='all',label='Svi'},{value='open',label='Otvoreni'},{value='review',label='Na pregledu'},{value='closed',label='Zaključeni'}},required=true}})
  if f then list(f[1])end
 end)end
 for _,c in ipairs(r.rows or {})do local id=tonumber(c.id);rows[#rows+1]=opt(('#%s | %s'):format(id,c.title),(status[c.status] or c.status)..' | Prioritet '..c.priority..' | '..c.assignedName,function()openCase(id)end)end
 if #r.rows==0 then rows[#rows+1]=opt('Nema predmeta.',nil,nil)end
 if r.next then rows[#rows+1]=opt('Stariji predmeti',nil,function()list(state,tonumber(r.next))end)end
 show('list','Kriminalistički predmeti',rows)
end
function UBPoliceInvestigationMenu()list('all')end
RegisterCommand('istrage',UBPoliceInvestigationMenu,false)
RegisterCommand('predmet',function(_,args)local id=tonumber(args and args[1]);if id then openCase(id)else list('all')end end,false)
RegisterCommand('novipredmet',create,false)
RegisterCommand('dokazi',function(_,args)local id=tonumber(args and args[1]);if not id then return list('all')end
 local r=call('invDetail',id);if r then section(r.case,'evidence')end
end,false)
