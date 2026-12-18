-- G4: same shared UB context/dialog UI; user sends only IDs, configuration, or cosmetic layouts.
local C,A,U=UBOrgConfig,UBOrgAssets,UBUI
local function say(r)
 lib.notify({title='UnitedBalkan | Imovina organizacije',type=r and r.ok and 'success' or 'error',description=r and r.message or 'Radnja nije potvrđena.'})
end
local function opt(t,d,f)return {title=t,description=d,onSelect=f}end
local function menu(id,t,rows)
 U.registerContext({id='ub_org_assets_'..id,title='UnitedBalkan | '..t,options=rows});U.showContext('ub_org_assets_'..id)
end
local function confirm(t,d)return U.alertDialog({header=t,content=d,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'end
local function field(t,l,v,min,max,opts)return {type=t,label=l,default=v,min=min,max=max,options=opts,required=true}end
local function model()
 local m=GetEntityModel(PlayerPedId())
 if m==joaat('mp_m_freemode_01') then return 'male' elseif m==joaat('mp_f_freemode_01') then return 'female' end
end
local function capture()
 local p=PlayerPedId();local c,pr={},{}
 for _,slot in ipairs(A.components) do c[#c+1]={slot=slot,drawable=GetPedDrawableVariation(p,slot),texture=GetPedTextureVariation(p,slot)} end
 for _,slot in ipairs(A.props) do local d=GetPedPropIndex(p,slot);pr[#pr+1]={slot=slot,drawable=d,texture=d<0 and 0 or GetPedPropTextureIndex(p,slot)} end
 return {components=c,props=pr}
end
local function apply(data)
 local p=PlayerPedId();local d=A.uniformData(data)
 if not d then return false end
 for _,r in ipairs(d.components) do
  if r.drawable>=GetNumberOfPedDrawableVariations(p,r.slot) or r.texture>=GetNumberOfPedTextureVariations(p,r.slot,r.drawable) then return false end
 end
 for _,r in ipairs(d.props) do
  if r.drawable>=0 and (r.drawable>=GetNumberOfPedPropDrawableVariations(p,r.slot) or r.texture>=GetNumberOfPedPropTextureVariations(p,r.slot,r.drawable)) then return false end
 end
 for _,r in ipairs(d.components) do SetPedComponentVariation(p,r.slot,r.drawable,r.texture,0) end
 for _,r in ipairs(d.props) do if r.drawable<0 then ClearPedProp(p,r.slot) else SetPedPropIndex(p,r.slot,r.drawable,r.texture,true) end end
 return true
end
local worn
local function restore(token)
 if not worn or token and token~=worn.token then return end
 local old=worn;worn=nil
 if model()==old.model and PlayerPedId()==old.ped then apply(old.original) end
end
RegisterNetEvent('ub_core:client:orgUniformRestore',function(token)restore(token)end)
AddEventHandler('QBCore:Client:OnPlayerUnload',function()restore()end)
AddEventHandler('onResourceStop',function(n)if n==GetCurrentResourceName() then restore() end end)
RegisterNetEvent('ub_core:client:orgVehicleDenied',function(netId)
 local v=NetToVeh(netId);local p=PlayerPedId()
 if v~=0 and GetPedInVehicleSeat(v,-1)==p then TaskLeaveVehicle(p,v,0) end
end)
local function wear(id)
 local r=lib.callback.await('ub_core:server:orgUniformWear',false,id)
 if not r or not r.ok then say(r);return end
 local m=model()
 if m~=r.model then lib.callback.await('ub_core:server:orgUniformRemove',false,r.token);return say({message='Model karaktera promijenjen.'}) end
 if not worn or worn.model~=m or worn.ped~=PlayerPedId() then worn={model=m,ped=PlayerPedId(),original=capture()} end
 worn.token=r.token
 if not apply(r.appearance) then
  restore(r.token);lib.callback.await('ub_core:server:orgUniformRemove',false,r.token);return say({message='Odjeća nije kompatibilna s ovim modelom.'})
 end
 say({ok=true,message='Uniforma obučena. Ne sprema se kao civilni izgled.'})
end
local function unwear()
 if not worn then return say({message='Nema aktivne uniforme.'}) end
 local token=worn.token
 local r=lib.callback.await('ub_core:server:orgUniformRemove',false,token)
 restore(token);say(r)
end
RegisterCommand('uniformaskini',unwear,false)
local function route(p)if p and p.x and p.y then SetNewWaypoint(tonumber(p.x),tonumber(p.y));say({ok=true,message='GPS postavljen.'}) else say({message='Lokacija nije mapirana.'}) end end
local function query(name,arg)return lib.callback.await(name,false,arg)end
function UBOrgAssetsMemberMenu(back)
 local r=query('ub_core:server:orgAssetsView')
 if not r or not r.ok then say(r);return end
 local function refresh()UBOrgAssetsMemberMenu(back)end
 local rows={}
 for _,p in ipairs(r.points or {}) do rows[#rows+1]=opt(p.kind=='equipment' and 'GPS do skladišta' or 'GPS do garderobe',nil,function()route(p)end) end
 rows[#rows+1]=opt('Službena vozila',nil,function()
  local a={}
  for _,v in ipairs(r.vehicles or {}) do
   a[#a+1]=opt(v.model..' | '..v.plate,v.own and 'Zaduženo tebi' or v.available and 'Dostupno' or 'Zauzeto / nije na raspolaganju',function()
    local b={opt('GPS do parkinga',nil,function()route(v.pos)end)}
    if v.own then b[#b+1]=opt('Razduži vozilo','Parkiraj na mjesto, izađi i potvrdi.',function()say(query('ub_core:server:orgVehicleReturn',v.id));refresh()end)
    elseif v.available then b[#b+1]=opt('Zaduži vozilo','Budi pješke kod vozila s važećom vozačkom.',function()if confirm('Zaduži vozilo',v.plate) then say(query('ub_core:server:orgVehicleClaim',v.id)) end;refresh()end) end
    b[#b+1]=opt('Nazad',nil,refresh);menu('vehicle',v.plate,b)
   end)
  end
  if #a==0 then a[1]=opt('Nema dostupnih vozila za tvoj čin',nil,nil) end
  a[#a+1]=opt('Nazad',nil,refresh);menu('vehicles','Vozni park',a)
 end)
 rows[#rows+1]=opt('Skladište opreme',nil,function()
  local a={}
  for _,g in ipairs(r.gear or {}) do
   local n=tonumber(g.quantity)-tonumber(g.used)
   a[#a+1]=opt(g.item_name,('Slobodno %d/%d'):format(n,g.quantity),n>0 and function()
    if confirm('Zaduži opremu',g.item_name..' | Predmet ostaje imovina organizacije.') then say(query('ub_core:server:orgEquipmentIssue',g.item_name)) end;refresh()
   end or nil)
  end
  for _,l in ipairs(r.loans or {}) do
   a[#a+1]=opt('Zaduženje #'..l.id..' | '..l.item_name,l.label..' | '..l.status,function()
    local b={opt('GPS do skladišta',nil,function()route(l)end)}
    if l.status=='issued' then b[#b+1]=opt('Vrati predmet',nil,function()if confirm('Razduženje',l.item_name) then say(query('ub_core:server:orgEquipmentReturn',tonumber(l.id))) end;refresh()end) end
    b[#b+1]=opt('Nazad',nil,refresh);menu('loan','Zaduženje',b)
   end)
  end
  if #a==0 then a[1]=opt('Nema opreme ni zaduženja',nil,nil) end
  a[#a+1]=opt('Nazad',nil,refresh);menu('gear','Skladište',a)
 end)
 rows[#rows+1]=opt('Garderoba',nil,function()
  local a={}
  for _,u in ipairs(r.uniforms or {}) do a[#a+1]=opt(u.label,'Čin '..u.min_rank,function()wear(tonumber(u.id));refresh()end) end
  if worn then a[#a+1]=opt('Skini uniformu',nil,function()unwear();refresh()end) end
  if #a==0 then a[1]=opt('Nema definisanih uniformi za tvoj čin i model',nil,nil) end
  a[#a+1]=opt('Nazad',nil,refresh);menu('uniforms','Garderoba',a)
 end)
 rows[#rows+1]=opt('Osvježi',nil,refresh)
 if back then rows[#rows+1]=opt('Nazad',nil,back) end
 menu('member',r.label or 'Moja zaduženja',rows)
end
RegisterCommand('orgoprema',function()UBOrgAssetsMemberMenu()end,false)
function UBOrgAssetsAdminMenu(id,back)
 local r=query('ub_core:server:orgAssetAdminView',tonumber(id))
 if not r or not r.ok then say(r);return end
 local org=r.org
 local function refresh()UBOrgAssetsAdminMenu(id,back)end
 local function action(d)
  d.id=org.id;d.revision=org.revision;say(query('ub_core:server:orgAssetAdminAction',d));refresh()
 end
 local rows={}
 for _,kind in ipairs({'equipment','uniform'}) do
  local p;for _,v in ipairs(r.points) do if v.kind==kind then p=v end end
  local label=kind=='equipment' and 'Skladište' or 'Garderoba'
  rows[#rows+1]=opt('Mapiraj '..label,p and 'Mapirano' or 'Nije mapirano',function()if confirm(label,'Sačuvaj trenutnu lokaciju na kojoj stojiš?') then action({action='map',kind=kind}) end end)
 end
 rows[#rows+1]=opt('Parking mjesta','Mapiraj posebno svako vozilo iz predloška.',function()
  local a={opt('Dodaj / proširi flotu','Izaberi odobreni model i čin, povećaj količinu pa mapiraj novi slot.',function()
   local models={};for model in pairs(A.models)do if A.modelAllowed(org.kind,model) then models[#models+1]={value=model,label=model}end end
   table.sort(models,function(a,b)return a.label<b.label end)
   local ranks={};for _,rank in ipairs(r.ranks)do ranks[#ranks+1]={value=tonumber(rank.rank_no),label=rank.rank_no..' | '..rank.label}end
   local input=U.inputDialog('Dodaj vozila organizacije',{field('select','Model',nil,nil,nil,models),field('number','Nova ukupna količina',1,1,20),field('select','Minimalni čin',nil,nil,nil,ranks)})
   if not input then return end
   for _,t in ipairs(r.templates)do if t.model==input[1] and tonumber(t.quantity)>=input[2] then return say({message='Za dodavanje povećaj ukupnu količinu iznad postojeće.'})end end
   if not confirm('Dodaj vozilo','Sačuvaj predložak, zatim mapiraj novi slobodan slot.')then return end
   say(query('ub_core:server:orgAdminAction',{id=org.id,revision=org.revision,action='vehicle',model=input[1],quantity=input[2],rank=input[3]}));refresh()
  end)}
  for _,t in ipairs(r.templates) do
   local model=t.model
   for n=1,tonumber(t.quantity) do
    local mapped;for _,s in ipairs(r.slots) do if s.model==model and tonumber(s.slot_no)==n then mapped=s;break end end
    local slotNo=n
    a[#a+1]=opt(model..' #'..slotNo,mapped and ('ID '..mapped.id..' | Mapirano') or 'Nije mapirano',function()
     local b={opt('Mapiraj mjesto','Stani na slobodno parking mjesto, pješke.',function()if confirm('Mapiranje',model..' #'..slotNo) then action({action='map',kind='vehicle',model=model,slot=slotNo}) end end)}
     if mapped then
      b[#b+1]=opt('Sjedni / testiraj vozilo','Samo glavni admin; vozilo mora biti slobodno.',function()say(query('ub_core:server:orgFleetAdminDrive',tonumber(mapped.id)))end)
      b[#b+1]=opt('GPS',nil,function()route(mapped)end)
      b[#b+1]=opt('Ukloni mjesto','Vozilo se povlači tek kad je prazno i razduženo.',function()if confirm('Ukloni parking',model..' #'..slotNo) then action({action='slot_remove',slotId=tonumber(mapped.id)}) end end)
     end
     b[#b+1]=opt('Nazad',nil,refresh);menu('slot','Parking',b)
    end)
   end
  end
  if #a==0 then a[1]=opt('Prvo dodaj odobreni model u Vozni park',nil,nil) end
  a[#a+1]=opt('Nazad',nil,refresh);menu('slots','Parking mjesta',a)
 end)
 local function save(u)
  local m=model()
  if not m or u and u.model~=m then return say({message='Obuci željenu odjeću na odgovarajućem MP freemode modelu.'}) end
  local ranks={}
  for _,rank in ipairs(r.ranks) do ranks[#ranks+1]={value=tonumber(rank.rank_no),label=rank.rank_no..' | '..rank.label} end
  local arg=U.inputDialog('Sačuvaj trenutnu uniformu',{field('input','Naziv',u and u.label,1,60),field('select','Minimalni čin',u and tonumber(u.min_rank) or 1,nil,nil,ranks)})
  if arg and confirm('Sačuvaj uniformu','Trenutna odjeća i props na tvojem '..m..' modelu?') then action({action='uniform_save',uniformId=u and tonumber(u.id) or 0,label=arg[1],rank=arg[2],model=m,appearance=capture()}) end
 end
 rows[#rows+1]=opt('Uniforme','Sačuvaj odjeću koju trenutno nosiš; muški i ženski model odvojeno.',function()
  local a={opt('Dodaj uniformu',nil,function()save(nil)end)}
  for _,u in ipairs(r.uniforms) do
   a[#a+1]=opt(u.label,u.model..' | Min. čin '..u.min_rank,function()
    menu('uniform_edit',u.label,{opt('Prepiši trenutnom odjećom',nil,function()save(u)end),opt('Ukloni',nil,function()if confirm('Ukloni uniformu',u.label) then action({action='uniform_remove',uniformId=tonumber(u.id)}) end end),opt('Nazad',nil,refresh)})
   end)
  end
  a[#a+1]=opt('Nazad',nil,refresh);menu('uniform_admin','Uniforme',a)
 end)
 rows[#rows+1]=opt('Evidencija zaduženja','Posljednjih 50 zapisa; neriješene transakcije ne ponavljati.',function()
  local a={}
  for _,l in ipairs(r.loans) do a[#a+1]=opt('#'..l.id..' | '..l.item_name,l.citizenid..' | '..l.status,nil) end
  if #a==0 then a[1]=opt('Nema zaduženja',nil,nil) end
  a[#a+1]=opt('Nazad',nil,refresh);menu('audit','Evidencija opreme',a)
 end)
 rows[#rows+1]=opt('Nazad',nil,back)
 menu('admin',org.label..' | Imovina',rows)
end

function UBOrgVehicleAccessMenu(id,back)
 local r=query('ub_core:server:orgVehicleAccessView',id)
 if not r or not r.ok then say(r);return end
 local function refresh()UBOrgVehicleAccessMenu(r.org.id,back)end
 local rows={}
 if r.org.kind=='police' then
  rows[#rows+1]=opt('Automatski pristup MUP-a','Patrola 2, saobraćaj 3, kriminalistička 4, specijalna 5; svi viši činovi nasljeđuju pristup.',nil)
 end
 for _,v in ipairs(r.models) do
  local function activeRank(rank)
   local n=tonumber(rank.rank_no);return A.vehicleRankAllowed(r.org.kind,v.model,n,tonumber(rank.permissions) or 0,v.min_rank,v.rank_mask)
  end
  local names={};for _,rank in ipairs(r.ranks) do if activeRank(rank) then names[#names+1]=rank.label end end
  local summary=#names>0 and table.concat(names,', ') or 'Nema dozvoljenih činova'
  rows[#rows+1]=opt(v.model,summary,r.org.kind~='police' and function()
   local options={}
   options[#options+1]=opt('Uredi dozvoljene činove','Odaberi tačno koji činovi smiju zadužiti ovaj model.',function()
    local fields={}
    for _,rank in ipairs(r.ranks) do
     local n=tonumber(rank.rank_no)
     fields[#fields+1]={type='checkbox',label=n..' • '..rank.label,default=activeRank(rank)}
    end
    local a=U.inputDialog('Pristup: '..v.model,fields)
    if a and confirm('Sačuvaj pristup','Odabrani činovi jedini mogu koristiti model.') then
     local mask=0;for i,rank in ipairs(r.ranks) do if a[i]==true then mask=mask | (1 << (tonumber(rank.rank_no)-1)) end end
     say(query('ub_core:server:orgVehicleAccessSet',{id=r.org.id,revision=r.org.revision,model=v.model,mask=mask,reset=false}))
    end
    refresh()
   end)
   options[#options+1]=opt('Vrati minimalni čin','Ponovo koristi pravilo minimalnog čina iz predloška.',function()
    if confirm('Vrati zadano',v.model) then say(query('ub_core:server:orgVehicleAccessSet',{id=r.org.id,revision=r.org.revision,model=v.model,mask=0,reset=true})) end;refresh()
   end)
   options[#options+1]=opt('Nazad',nil,refresh);menu('access_model',v.model,options)
  end or nil)
 end
 if #r.models==0 then rows[#rows+1]=opt('Nema konfigurisanih modela',nil,nil) end
 rows[#rows+1]=opt('Osvježi',nil,refresh)
 if back then rows[#rows+1]=opt('Nazad',nil,back) end
 menu('access',r.org.label..' | Pristup vozilima',rows)
end
RegisterCommand('orgvozila',function(_,args)
 local id=args and args[1] and tonumber(args[1]) or nil
 UBOrgVehicleAccessMenu(id)
end,false)

-- G8.1: shared UBUI context, same authorization and payment amount displayed by server.
local ransomBusy=false
local function ransomQuery(n,d)return lib.callback.await('ub_core:server:'..n,false,d)end
local function ransomTask(r)
 if not r or not r.ok then say(r);return end
 say(r)
 local t=r.task
 if t and t.stage=='drive' then SetNewWaypoint(t.drop.x,t.drop.y);TriggerEvent('ub_hud:client:setTask',{title='Otkup vozila',sub='Dovezi vozilo do parkinga · /otkupvozila potvrdi'})
 elseif t and t.stage=='park' then TriggerEvent('ub_hud:client:setTask',{title='Otkup vozila',sub='Izađi iz vozila · /otkupvozila potvrdi'})
 else TriggerEvent('ub_hud:client:setTask',nil) end
end
RegisterNetEvent('ub_core:client:ransomEnd',function()TriggerEvent('ub_hud:client:setTask',nil)end)
RegisterCommand('ukradivozilo',function()
 if ransomBusy then return end;ransomBusy=true
 local r=ransomQuery('ransomStart')
 if r and r.ok then
  local done=lib.progressBar({duration=r.task.duration,label='RP preuzimanje vozila',canCancel=true,useWhileDead=false,disable={move=true,car=true,combat=true}})
  ransomTask(ransomQuery(done and 'ransomTake' or 'ransomCancel'))
 else say(r)end
 ransomBusy=false
end,false)
local function ransomMenu()
 local r=ransomQuery('ransomList');if not r or not r.ok then say(r);return end
 local opts={}
 if r.task then
  local t=r.task
  if t.stage=='drive' then opts[#opts+1]=opt('Predaj vozilo',t.plate,function()ransomTask(ransomQuery('ransomOffer'))end)
  elseif t.stage=='park' then opts[#opts+1]=opt('Potvrdi otkup',t.plate,function()ransomTask(ransomQuery('ransomSecure'))end)
  elseif t.stage=='offered' then opts[#opts+1]=opt('Čeka odgovor suparnika',('$%d u kasu organizacije'):format(t.price),nil) end
  if t.stage~='offered' then opts[#opts+1]=opt('Otkaži zadatak',nil,function()ransomTask(ransomQuery('ransomCancel'))end)end
 end
 for _,o in ipairs(r.offers or {})do
  opts[#opts+1]=opt(o.plate..' | '..o.model,('$%d iz ilegalne kase · %ds'):format(o.amount,o.remaining),function()
   menu('ransom_response','Otkup '..o.plate,{
    opt('Plati otkup',('$%d iz ilegalne kase'):format(o.amount),function()if confirm('Potvrdi otkup','Vozilo se vraća na službeni parking.')then say(ransomQuery('ransomAnswer',{id=o.id,pay=true}))end;ransomMenu()end),
    opt('Odbij otkup','Vozilo se vraća bez isplate.',function()if confirm('Odbij otkup','Odbiti ponudu?')then say(ransomQuery('ransomAnswer',{id=o.id,pay=false}))end;ransomMenu()end),
    opt('Nazad',nil,ransomMenu)})
  end)
 end
 if #opts==0 then opts[1]=opt('Nema aktivnih ponuda',nil,nil)end
 menu('ransom','Otkup vozila',opts)
end
RegisterCommand('otkupvozila',function(_,args)
 if args[1]=='potvrdi' then
  local r=ransomQuery('ransomList')
  if r and r.ok and r.task then ransomTask(ransomQuery(r.task.stage=='drive' and 'ransomOffer' or 'ransomSecure'))else say(r or {})end
 else ransomMenu()end
end,false)
