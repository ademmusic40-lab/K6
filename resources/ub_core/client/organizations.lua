-- G3.1 uses the shared F8 NUI; every mutation is validated by the server.
local C=UBOrgConfig
local U=UBUI
local root,view,memberMenu,rankMenu,vehicleMenu,itemMenu,my,financeMenu
local managedOnly=false
local createHead=false
local function say(r)
 lib.notify({title='UnitedBalkan | Organizacije',type=r and r.ok and 'success' or 'error',description=r and r.message or 'Registar nije dostupan.'})
end
local function menu(id,title,options)
 U.registerContext({id='ub_org_'..id,title='UnitedBalkan | '..title,options=options})
 U.showContext('ub_org_'..id)
end
local function opt(title,description,fn)return {title=title,description=description,onSelect=fn}end
local function confirm(title,body)
 return U.alertDialog({header=title,content=body,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'
end
local function field(kind,label,default,min,max,options)
 return {type=kind,label=label,default=default,min=min,max=max,options=options,required=true}
end
local types={}
for k,v in pairs(C.types) do types[#types+1]={value=k,label=v} end
table.sort(types,function(a,b)return a.label<b.label end)
local enabled={{value=0,label='Neaktivna'},{value=1,label='Aktivna'}}
local function flags(v)return tonumber(v) or 0 end
local function doAction(v,a,back)
 if v then a.id=tonumber(v.org.id);a.revision=tonumber(v.org.revision) end
 local r=lib.callback.await('ub_core:server:orgAdminAction',false,a);say(r)
 if back then back() elseif v then view(a.id) else root() end
end
local function config(v)
 local o=v and v.org or {}
 local fields={}
 if not v then fields[#fields+1]=field('input','Jedinstveni kod (npr. unitedmc)',nil,1,32) end
 fields[#fields+1]=field('input','Naziv',o.label,3,80)
 fields[#fields+1]=field('select','Tip organizacije',o.kind or 'legal',nil,nil,v and not v.head and {{value=o.kind,label=C.types[o.kind] or o.kind}} or types)
 local canLimit=(v and v.head==true) or (not v and createHead)
 local limit=tonumber(o.member_limit) or C.defaultMemberLimit
 fields[#fields+1]=field('number',canLimit and 'Maksimalan broj članova' or 'Limit članova (samo glavni admin)',limit,canLimit and 1 or limit,canLimit and C.maxMemberLimit or limit)
 fields[#fields+1]=field('number','Minimalni level',tonumber(o.min_level) or 0,0,100)
 fields[#fields+1]=field('number','Ukupan limit plata po paydayu',tonumber(o.payroll_cap) or 0,0,100000)
 if v then fields[#fields+1]=field('select','Status',tonumber(o.enabled),nil,nil,enabled) end
 local a=U.inputDialog(v and 'Uredi organizaciju' or 'Kreiraj neaktivnu organizaciju',fields)
 if not a then if v then view(o.id) else root() end;return end
 local i=v and 0 or 1
 doAction(v,{action=v and 'configure' or 'create',code=not v and a[1] or nil,label=a[1+i],kind=a[2+i],limit=canLimit and a[3+i] or limit,level=a[4+i],cap=a[5+i],enabled=v and a[6] or 0})
end
local function rankOptions(v,includeLeader)
 local a={}
 for _,r in ipairs(v.ranks) do if includeLeader or tonumber(r.rank_no)~=10 then a[#a+1]={value=tonumber(r.rank_no),label=('%s • %s'):format(r.rank_no,r.label)} end end
 return a
end
local function editRank(v,r)
 local n=r and tonumber(r.rank_no)
 local f={field('number','Broj čina (1–10)',n or 2,n or 2,n or 9),field('input','Naziv čina',r and r.label,1,60),field('number','Plata po paydayu (na bankovni račun)',r and tonumber(r.salary) or 0,0,5000)}
 local rights={{'Pozivanje članova',1},{'Upravljanje članovima',2},{'Vozila',4},{'Oprema',8},{'Finansije',16}}
 for _,p in ipairs(rights) do f[#f+1]={type='checkbox',label=p[1],default=(flags(r and r.permissions)&p[2])~=0} end
 local a=U.inputDialog('Čin i interna prava',f)
 if not a then rankMenu(v);return end
 local bits=0;for i,p in ipairs(rights) do if a[i+3] then bits=bits|p[2] end end
 doAction(v,{action='rank',rank=a[1],label=a[2],salary=a[3],flags=bits})
end
rankMenu=function(v)
 local o={opt('Novi čin','Činovi 2–9; upis postojećeg broja uređuje taj čin.',function()editRank(v)end)}
 for _,r in ipairs(v.ranks) do
  o[#o+1]=opt(('%s • %s'):format(r.rank_no,r.label),('Plata $%s | Prava %s'):format(r.salary,r.permissions),function()
   local a={opt('Uredi',nil,function()editRank(v,r)end)}
   if tonumber(r.rank_no)~=1 and tonumber(r.rank_no)~=10 and not (v.org.kind=='police' and tonumber(r.rank_no)>=2 and tonumber(r.rank_no)<=5) then a[#a+1]=opt('Ukloni čin','Samo ako ga članovi i konfiguracija ne koriste.',function()if confirm('Ukloni čin',r.label) then doAction(v,{action='rank_remove',rank=tonumber(r.rank_no)}) else rankMenu(v) end end) end
   a[#a+1]=opt('Nazad',nil,function()rankMenu(v)end);menu('rank_edit',r.label,a)
  end)
 end
 o[#o+1]=opt('Nazad',nil,function()view(v.org.id)end);menu('ranks','Činovi',o)
end
local targetModes={{value='online',label='ID online igrača'},{value='cid',label='CitizenID karaktera (može offline)'}}
local function membership(v,action,m)
 local f={}
 if not m then f={field('select','Način odabira','online',nil,nil,targetModes),field('input','ID / CitizenID',nil,1,50)} end
 if action=='member_add' or action=='member_rank' then f[#f+1]=field('select','Čin',m and tonumber(m.rank_no) or 1,nil,nil,rankOptions(v,false)) end
 local a={}
 if #f>0 then a=U.inputDialog('Članstvo organizacije',f) end
 if not a then memberMenu(v);return end
 local d={action=action,targetMode=m and 'cid' or a[1],target=m and m.citizenid or a[2],rank=a[m and 1 or 3]}
 if action=='leader' and not confirm('Postavi lidera','Bivši lider će biti vraćen na čin 1. Nastaviti?') then memberMenu(v);return end
 if action=='leader_remove' and not confirm('Smijeni lidera','Lider će ostati član čina 1. Nastaviti?') then memberMenu(v);return end
 if action=='member_remove' and not confirm('Ukloni člana',m.citizenid) then memberMenu(v);return end
 doAction(v,d)
end
memberMenu=function(v)
 local o={opt('Dodaj člana','Direktan upis nadležne osobe.',function()membership(v,'member_add')end)}
 if v.canLeader then o[#o+1]=opt('Postavi lidera','Odredi karakter, zamijeni postojećeg lidera.',function()membership(v,'leader')end) end
 for _,m in ipairs(v.members) do o[#o+1]=opt(m.citizenid,m.rank_label,function()
   local a={}
   if tonumber(m.rank_no)~=10 then
    a[#a+1]=opt('Promijeni čin',nil,function()membership(v,'member_rank',m)end)
    if v.canLeader then a[#a+1]=opt('Postavi za lidera',nil,function()membership(v,'leader',m)end) end
    a[#a+1]=opt('Ukloni člana',nil,function()membership(v,'member_remove',m)end)
   elseif v.canLeader then a[#a+1]=opt('Smijeni lidera','Vraća člana na čin 1.',function()membership(v,'leader_remove',m)end) end
   a[#a+1]=opt('Nazad',nil,function()memberMenu(v)end);menu('member_edit',m.citizenid,a)
  end) end
 o[#o+1]=opt('Nazad',nil,function()view(v.org.id)end);menu('members','Članovi',o)
end
local function editAsset(v,r,isVehicle)
 local key=isVehicle and 'model' or 'item_name'
 local action=isVehicle and 'vehicle' or 'equipment'
 local a=U.inputDialog(isVehicle and 'Predložak vozila' or 'Predložak opreme',{
  field('input',isVehicle and 'Spawn model vozila' or 'Naziv ox_inventory predmeta',r and r[key],1,isVehicle and 32 or 64),
  field('number','Količina',r and tonumber(r.quantity) or 1,1,isVehicle and 20 or 1000),
  field('select','Minimalni čin',r and tonumber(r.min_rank) or 1,nil,nil,rankOptions(v,true))
 })
 if not a then (isVehicle and vehicleMenu or itemMenu)(v);return end
 if r and a[1]~=r[key] then say({message='Za novi naziv koristi dodavanje novog predloška.'});(isVehicle and vehicleMenu or itemMenu)(v);return end
 doAction(v,{action=action,model=isVehicle and a[1] or nil,item=not isVehicle and a[1] or nil,quantity=a[2],rank=a[3]})
end
local function assets(v,isVehicle)
 local back=isVehicle and vehicleMenu or itemMenu
 local o={opt('Dodaj predložak','Samo konfiguracija, bez dodjele ili stvaranja.',function()editAsset(v,nil,isVehicle)end)}
 for _,r in ipairs(isVehicle and v.vehicles or v.items) do
  local name=isVehicle and r.model or r.item_name
  o[#o+1]=opt(name,('Količina %s | Min. čin %s%s'):format(r.quantity,r.min_rank,isVehicle and (r.spawn_x and ' | Mapirano' or ' | Nije mapirano') or ''),function()
   local a={opt('Uredi količinu i pristup',nil,function()editAsset(v,r,isVehicle)end)}
   if isVehicle then a[#a+1]=opt('Parking mjesta','Mapiraj konkretno mjesto svakog vozila.',function()UBOrgAssetsAdminMenu(v.org.id,function()view(v.org.id)end)end) end
   a[#a+1]=opt('Ukloni predložak',nil,function()if confirm('Ukloni predložak',name) then doAction(v,{action=isVehicle and 'vehicle_remove' or 'equipment_remove',model=isVehicle and name or nil,item=not isVehicle and name or nil}) else back(v) end end)
   a[#a+1]=opt('Nazad',nil,function()back(v)end);menu('asset_edit',name,a)
  end)
 end
 if isVehicle then o[#o+1]=opt('Pristup po činovima','Odredi koji činovi mogu voziti svaki model.',function()UBOrgVehicleAccessMenu(v.org.id,function()vehicleMenu(v)end)end) end
 o[#o+1]=opt('Nazad',nil,function()view(v.org.id)end);menu(isVehicle and 'vehicles' or 'items',isVehicle and 'Vozni park (predlošci)' or 'Oprema (predlošci)',o)
end
vehicleMenu=function(v)assets(v,true)end
itemMenu=function(v)assets(v,false)end
-- G3 finance uses the same shared dialogs. Quote is server-bound and confirmation one-use.
local financeNames={deposit='Uplata u kasu',withdraw='Isplata iz kase',salary='Plata',state_grant='Državna dotacija',state_return='Povrat državi'}
local financeStatus={pending='Na čekanju',completed='Završeno',review='Potrebna provjera'}
local function financeAction(v,kind,back)
 local state=kind=='state_grant' or kind=='state_return'
 local max=state and C.finance.maxStateTransfer or C.finance.maxMemberTransfer
 local fields={field('number','Iznos ($)',nil,1,max)}
 if not state and not C.legal[v.kind] then
  fields[#fields+1]=field('select','Izvor novca','legal',nil,nil,{{value='legal',label='Legalno • bankovni račun'},{value='illegal',label='Ilegalno • klasifikovani keš'}})
 end
 local a=U.inputDialog(financeNames[kind],fields)
 if not a then back();return end
 local bucket=a[2] or 'legal'
 local q=lib.callback.await('ub_core:server:orgFinanceQuote',false,{id=v.id,revision=v.revision,mode=v.mode,kind=kind,bucket=bucket,amount=a[1]})
 if not q or not q.ok then say(q);back();return end
 local source=state and 'Transfer između državnog budžeta i organizacije, bez lične isplate.' or (q.bucket=='illegal' and 'Ilegalna kasa ↔ klasifikovani ilegalni keš.' or 'Legalna kasa ↔ lični bankovni račun.')
 if confirm(financeNames[q.kind],('$%s • %s\n%s\nPonuda važi %s sekundi.'):format(q.amount,v.label,source,q.expires)) then
  say(lib.callback.await('ub_core:server:orgFinanceConfirm',false,q.token))
 end
 back()
end
financeMenu=function(mode,id,back)
 local r=lib.callback.await('ub_core:server:orgFinanceView',false,{mode=mode,id=tonumber(id)})
 if not r or not r.ok then say(r);return end
 local v=r.data;local rows={}
 local function refresh()financeMenu(mode,id,back)end
 if v.balance~=nil then rows[#rows+1]=opt('Legalna kasa: $'..v.balance,nil,nil) end
 if v.illegalBalance~=nil then rows[#rows+1]=opt('Ilegalna kasa: $'..v.illegalBalance,'Odvojeno; ne pretvara se u legalan novac.',nil) end
 if v.state then rows[#rows+1]=opt('Državni budžet: $'..v.state.balance,'Ukupno rezervno finansiranje $'..v.state.reserve_total,nil) end
 if v.salary~=nil then rows[#rows+1]=opt('Tvoja plata: $'..v.salary,'Isplata na bankovni račun na primljenom paydayu, prema raspoloživim sredstvima i limitu.',nil) end
 if v.paid~=nil then rows[#rows+1]=opt(('Plate u ovom satu: $%d / $%d'):format(v.paid,v.cap),'Uključuje rezervisane plate.',nil) end
 if v.reviewCount and v.reviewCount>0 then rows[#rows+1]=opt('Neriješene transakcije: '..v.reviewCount,'Zadržane su rezerve; pregledaj evidenciju.',nil) end
 if v.blocked then
  rows[#rows+1]=opt('Tvoje finansije privremeno blokirane','Postoji neriješena transakcija. Pregledaj evidenciju i obrati se administratoru.',nil)
 else
  if v.canDeposit then rows[#rows+1]=opt('Uplati u kasu',nil,function()financeAction(v,'deposit',refresh)end) end
  if v.canWithdraw then rows[#rows+1]=opt('Isplati iz kase','Samo uz pravo finansija; limit $20.000 po organizaciji u satu.',function()financeAction(v,'withdraw',refresh)end) end
  if v.canGrant then rows[#rows+1]=opt('Dotacija iz državnog budžeta','Samo javne službe; bez rezervnog finansiranja.',function()financeAction(v,'state_grant',refresh)end) end
  if v.canReturn then rows[#rows+1]=opt('Vrati sredstva državi',nil,function()financeAction(v,'state_return',refresh)end) end
 end
 rows[#rows+1]=opt('Evidencija transakcija',nil,function()
  local a={}
  for _,tx in ipairs(v.rows or {}) do
   a[#a+1]=opt(('#%s • %s • $%s'):format(tx.id,financeNames[tx.kind] or tx.kind,tx.amount),('%s | %s | %s | %s'):format(tx.citizenid,tx.bucket=='legal' and 'Legalno' or 'Ilegalno',financeStatus[tx.status] or tx.status,tostring(tx.created_at)),nil)
  end
  if #a==0 then a[#a+1]=opt('Nema transakcija',nil,nil) end
  a[#a+1]=opt('Nazad',nil,refresh);menu('finance_history','Evidencija finansija',a)
 end)
 rows[#rows+1]=opt('Osvježi',nil,refresh)
 rows[#rows+1]=opt('Nazad',nil,back)
 menu('finance',v.label..' | Finansije',rows)
end
view=function(id)
 local v=lib.callback.await('ub_core:server:orgAdminView',false,tonumber(id))
 if not v or not v.ok then say(v);return end
 local org=v.org
 local o={
  opt('Uredi organizaciju',('%s | %s | Level %s'):format(C.types[org.kind] or org.kind,tonumber(org.enabled)==1 and 'Aktivna' or 'Neaktivna',org.min_level),function()config(v)end),
  opt('Mapiraj sjedište',org.hq_x and ('%.1f, %.1f, %.1f'):format(org.hq_x,org.hq_y,org.hq_z) or 'Nije mapirano',function()if confirm('Sjedište','Sačuvaj trenutnu lokaciju administratora?') then doAction(v,{action='hq'}) else view(id) end end),
  opt('Članovi',('%s / %s'):format(#v.members,org.member_limit),function()memberMenu(v)end),
  opt('Činovi i prava',nil,function()rankMenu(v)end),
  opt('Vozni park',nil,function()vehicleMenu(v)end),
  opt('Oprema',nil,function()itemMenu(v)end),
  opt('Finansije i budžet','Legalna kasa $'..org.balance..' | Limit plata $'..org.payroll_cap,function()financeMenu(v.financeMode or 'admin',org.id,function()view(id)end)end),
  opt('Evidencija izmjena','Posljednjih 40 zapisa.',function()
   local a={}
   for _,r in ipairs(v.audit) do a[#a+1]=opt(r.action,('%s • %s • %s'):format(r.actor,r.detail,tostring(r.created_at)),nil) end
   a[#a+1]=opt('Nazad',nil,function()view(id)end);menu('audit','Evidencija',a)
  end),
  opt('Nazad',nil,root)
 }
 if v.head then
  table.insert(o,#o,opt('Nadležnost i vlasništvo',org.authority_cid and ((org.authority_mode=='private' and 'Privatni vlasnik: ' or 'Delegirana nadležnost: ')..org.authority_cid) or 'Nadležnost glavnog admina',function()
   local options={opt('Dodijeli ili zamijeni nadležnost','Nadležnost ne mijenja članstvo niti automatski dodjeljuje čin lidera.',function()
    local modes={{value='delegate',label='Delegirana nadležnost'}}
    if not C.public[org.kind] then modes[#modes+1]={value='private',label='Privatni vlasnik (ručni upis)'} end
    local a=U.inputDialog('Nadležnost organizacije',{field('select','Vrsta','delegate',nil,nil,modes),field('select','Način odabira','online',nil,nil,targetModes),field('input','ID / CitizenID',nil,1,50)})
    if a and confirm('Dodjela nadležnosti','Ovim se postojeća nadležnost zamjenjuje. Članstvo i liderstvo ostaju kakvi jesu.') then
     doAction(v,{action='authority_set',authorityMode=a[1],targetMode=a[2],target=a[3]})
    else view(id) end
   end)}
   if org.authority_cid then options[#options+1]=opt('Oduzmi nadležnost','Vraća upravljanje glavnom adminu; ne mijenja članstvo ili liderstvo.',function()
    if confirm('Oduzmi nadležnost','Potvrdi povrat nadležnosti glavnom adminu.') then doAction(v,{action='authority_revoke'}) else view(id) end
   end) end
   options[#options+1]=opt('Nazad',nil,function()view(id)end)
   menu('authority',org.label..' | Nadležnost',options)
  end))
 end
 table.insert(o,#o,opt('Operativne dozvole i boja chata','Dužnost, radio, GPS, panic i interna obavještenja.',function()UBOrgOpsConfigMenu(org.id,function()view(id)end)end))
 table.insert(o,#o,opt('Službena imovina','Parking mjesta, skladište, garderoba i evidencija.',function()UBOrgAssetsAdminMenu(org.id,function()view(id)end)end))
 menu('view',org.label,o)
end
root=function(mode)
 if type(mode)=='boolean' then managedOnly=mode end
 local r=lib.callback.await('ub_core:server:orgAdminList',false,managedOnly)
 if not r or not r.ok then say(r);return end
 local o={}
 createHead=r.head==true
 if not managedOnly and r.canCreate then o[#o+1]=opt('Kreiraj organizaciju',nil,function()config()end) end
 if not managedOnly and r.head then o[#o+1]=opt('Teritorije kriminalnih organizacija','Mapiranje i neutralizacija.',function()UBOrgCrimeAdminMenu(function()root(false)end)end) end
 if not managedOnly and r.head then
  o[#o+1]=opt('Mapiranje kriminalnih RP poslova','NPC zadaci, banke i dobavljači.',function()
   menu('crime_maps','Mapiranje RP poslova',{
    opt('NPC ilegalni poslovi',nil,function()ExecuteCommand('ilegalnomap')end),
    opt('Banke',nil,function()ExecuteCommand('bankamap')end),
    opt('Blindirani transport',nil,function()ExecuteCommand('transportkonfig')end),
    opt('Dobavljači',nil,function()ExecuteCommand('dilerkonfig')end),
    opt('Nazad',nil,function()root(false)end)})
  end)
 end
 for _,org in ipairs(r.rows) do o[#o+1]=opt(org.label,('ID %s | %s | %s | %s/%s članova'):format(org.id,C.types[org.kind] or org.kind,tonumber(org.enabled)==1 and 'Aktivna' or 'Neaktivna',org.members,org.member_limit),function()view(org.id)end) end
 if #o==0 then o[1]=opt('Nema organizacija pod tvojom nadležnošću',nil,nil) end
 menu('admin',managedOnly and 'Moje organizacije' or 'Administracija organizacija',o)
end
-- G2 member panel. Admin options above remain distinct and ACE-protected.
local roster
local function manage(v,d)
 d.id=tonumber(v.org.id);d.revision=tonumber(v.org.revision)
 say(lib.callback.await('ub_core:server:orgManageAction',false,d))
 if d.action=='leave' then my() else roster() end
end
local function rightsText(n)
 local f=flags(n);local a={}
 for _,r in ipairs({{'Pozivanje',1},{'Članstvo',2},{'Vozila',4},{'Oprema',8},{'Finansije',16}}) do
  if (f&r[2])~=0 then a[#a+1]=r[1] end
 end
 return #a>0 and table.concat(a,' • ') or 'Bez posebnih prava'
end
local auditNames={member_add='Administratorski upis',member_invite='Prihvaćen poziv',member_setrank='Admin promjena čina',member_rank='Promjena čina',member_remove='Uklanjanje člana',member_leader='Admin postavio lidera',member_leave='Dobrovoljni izlazak',member_transfer='Prijenos liderstva'}
local function memberDetails(v,m)
 local rows={opt(m.name,('%s | %s | %s'):format(m.rank_label,m.online and 'Online' or 'Offline',m.citizenid),nil),opt('Prava',rightsText(m.permissions),nil)}
 if m.citizenid~=v.self and C.canManage(v.org,m) then
  local choices={}
  for _,r in ipairs(v.ranks) do
   if tonumber(r.rank_no)~=tonumber(m.rank_no) and C.canManage(v.org,r) then choices[#choices+1]={label=('%s • %s'):format(r.rank_no,r.label),value=tonumber(r.rank_no)} end
  end
  if #choices>0 then rows[#rows+1]=opt('Promijeni čin','Dostupni samo niži činovi s dozvoljenim pravima.',function()
   local a=U.inputDialog('Čin člana',{field('select','Novi čin',choices[1].value,nil,nil,choices)})
   if a and confirm('Promijeni čin',m.name..' – potvrdi novi čin.') then manage(v,{action='rank',target=m.citizenid,rank=a[1]}) else roster() end
  end) end
  rows[#rows+1]=opt('Ukloni člana','Vrijedi i ako je offline.',function()
   if confirm('Ukloni člana','Ukloniti '..m.name..' iz organizacije?') then manage(v,{action='remove',target=m.citizenid}) else roster() end
  end)
 end
 rows[#rows+1]=opt('Nazad',nil,roster)
 menu('member_detail',m.name,rows)
end
roster=function()
 local v=lib.callback.await('ub_core:server:orgMemberView',false)
 if not v or not v.ok then say(v);return end
 local rows={}
 local members=v.members or {};local on=0
 for _,m in ipairs(members) do if m.online then on=on+1 end end
 rows[#rows+1]=opt(('Članovi %s/%s | Online %s'):format(#members,v.org.member_limit,on),nil,nil)
 rows[#rows+1]=opt('Činovi i prava','Pregled činova koje je administrator definisao.',function()
  local list={}
  for _,r in ipairs(v.ranks) do list[#list+1]=opt(('%s • %s'):format(r.rank_no,r.label),rightsText(r.permissions),nil) end
  list[#list+1]=opt('Nazad',nil,roster);menu('member_ranks','Činovi i prava',list)
 end)
 if (flags(v.org.permissions)&C.permissions.members)~=0 then rows[#rows+1]=opt('Historija članstva','Posljednjih 40 promjena.',function()
  local list={}
  for _,r in ipairs(v.history or {}) do list[#list+1]=opt(auditNames[r.action] or r.action,('%s | %s | %s'):format(r.actor,r.detail,tostring(r.created_at)),nil) end
  if #list==0 then list[#list+1]=opt('Nema zapisa',nil,nil) end
  list[#list+1]=opt('Nazad',nil,roster);menu('member_history','Historija članstva',list)
 end) end
 for _,m in ipairs(members) do rows[#rows+1]=opt(m.name..(m.citizenid==v.self and ' (ti)' or ''),('%s | %s'):format(m.rank_label,m.online and 'Online' or 'Offline'),function()memberDetails(v,m)end) end
 rows[#rows+1]=opt('Osvježi',nil,roster)
 rows[#rows+1]=opt('Nazad',nil,my)
 menu('member_roster',v.org.label..' | Članovi',rows)
end
local function offerMenu(q)
 local function answer(accept)
  if confirm(accept and 'Potvrdi prihvat' or 'Odbij ponudu',accept and ('Pristupaš organizaciji '..q.label..'.') or 'Želiš odbiti ovu ponudu?') then
   say(lib.callback.await('ub_core:server:orgInviteAnswer',false,{token=q.token,accept=accept}))
  end
  my()
 end
 menu('offer','Poziv u organizaciju',{
  opt(q.label,('Preostalo %s s'):format(q.expires),nil),
  opt('Prihvati',nil,function()answer(true)end),
  opt('Odbij',nil,function()answer(false)end),
  opt('Nazad',nil,my)
 })
end
my=function()
 local r=lib.callback.await('ub_core:server:orgMy',false)
 if not r or not r.ok then say(r);return end
 local o={};local org=r.org
 if org then
  o[#o+1]=opt(org.label,('%s | %s | %s'):format(org.rank_label,C.types[org.kind] or org.kind,tonumber(org.enabled)==1 and 'Aktivna' or 'Neaktivna'),nil)
  if tonumber(org.enabled)==1 then
   o[#o+1]=opt('Članovi i upravljanje',rightsText(org.permissions),roster)
   o[#o+1]=opt('Dužnost i komunikacije','Online članovi, radio, obavijesti i evidencija.',function()UBOrgOpsMenu(my)end)
   if UBOrgCrime and UBOrgCrime.kinds[org.kind] then o[#o+1]=opt('Teritorije i kriminalna organizacija','RP kontrola, izazovi i kasa.',function()UBOrgCrimeMenu(my)end) end
   if UBIllegalSpecializations and UBIllegalSpecializations.criminalKinds[org.kind] then
    o[#o+1]=opt('Ilegalne specijalizacije','Haker, provalnik, kradljivac vozila i ostale uloge.',function()UBIllegalSpecializationsMenu(my)end)
    o[#o+1]=opt('Pljačka banke','RP banka, priprema i trezor.',function()ExecuteCommand('pljackabanke')end)
    o[#o+1]=opt('Blindirani transport','RP pljačka aktivne pošiljke novca.',function()ExecuteCommand('opljackajtransport')end)
    o[#o+1]=opt('Otkup vozila','Aktivne ponude i zadaci.',function()ExecuteCommand('otkupvozila')end)
    if (flags(org.permissions)&C.permissions.equipment)~=0 then o[#o+1]=opt('Zajedničko skladište','Oružje i dozvoljeni predmeti; pristup kod mapiranog skladišta na dužnosti.',UBOrgSharedStashOpen)end
   end
   if org.hq_x then o[#o+1]=opt('GPS do sjedišta',nil,function()SetNewWaypoint(tonumber(org.hq_x),tonumber(org.hq_y))end) end
   if (flags(org.permissions)&C.permissions.invite)~=0 then o[#o+1]=opt('Pozovi člana','Igrač mora prihvatiti poziv.',function()
     local a=U.inputDialog('Poziv',{field('number','ID igrača',nil,1,65535)})
     if a then say(lib.callback.await('ub_core:server:orgInvite',false,a[1])) end;my()
   end) end
  end
  if tonumber(org.rank_no)==10 and tonumber(org.enabled)==1 then o[#o+1]=opt('Pristup vozilima po činovima','Upravljaj dozvolama voznog parka.',function()UBOrgVehicleAccessMenu(org.id,my)end) end
  o[#o+1]=opt('Finansije organizacije','Plata, uplate i evidencija prema ovlaštenjima.',function()financeMenu('member',org.id,my)end)
  if tonumber(org.rank_no)~=10 then
   o[#o+1]=opt('Napusti organizaciju','Civilni posao ostaje nepromijenjen.',function()
    if confirm('Napusti organizaciju','Želiš napustiti '..org.label..'? Izgubit ćeš organizacijski čin i prava.') then manage({org=org},{action='leave'}) else my() end
   end)
  else
   o[#o+1]=opt('Liderstvo','Za smjenu se obrati glavnom adminu ili nadležnoj osobi.',nil)
  end
 else o[#o+1]=opt('Nemaš organizaciju',nil,nil) end
 o[#o+1]=opt('Službena imovina i zaduženja','Vozila, skladište i garderoba prema članskom činu.',function()UBOrgAssetsMemberMenu(my)end)
 o[#o+1]=opt('Organizacije kojima upravljaš','Vlasnička ili delegirana nadležnost, nezavisno od članstva.',function()root(true)end)
 if r.invite and r.invite.kind=='join' then
  local q=r.invite
  o[#o+1]=opt('Poziv: '..q.label,('Preostalo %s s'):format(q.expires),function()offerMenu(q)end)
 end
 menu('my','Moja organizacija',o)
end
RegisterCommand('orgadmin',function()root(false)end,false)
RegisterCommand('adminorg',function()root(false)end,false)
RegisterCommand('mojaorg',function()root(true)end,false)
local function leaderCommand(remove,args)
 local id=tonumber(args and args[1])
 if not C.int(id,1,2147483647) then
  say({message='Upotreba: /'..(remove and 'skinilider' or 'postavilider')..' [ID organizacije]'});return
 end
 local v=lib.callback.await('ub_core:server:orgAdminView',false,id)
 if not v or not v.ok or not v.canLeader then say({message='Nemaš ovlaštenje za ovu organizaciju.'});return end
 managedOnly=v.authority==true
 if remove then
  for _,m in ipairs(v.members) do
   if tonumber(m.rank_no)==10 then membership(v,'leader_remove',m);return end
  end
  say({message='Organizacija nema lidera.'})
 else membership(v,'leader') end
end
RegisterCommand('postavilider',function(_,args)leaderCommand(false,args)end,false)
RegisterCommand('skinilider',function(_,args)leaderCommand(true,args)end,false)
RegisterCommand('organizacija',my,false)
