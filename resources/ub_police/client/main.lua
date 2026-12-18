-- G6.1 uses the shared UB NUI bridge. All target IDs, rights and timing are rechecked on the server.
local P,U=UBPolice,UBUI
local working,activeToken=false,nil
local lastCancelled=nil
local function say(r)
 lib.notify({title='UnitedBalkan | MUP',description=r and r.message or 'Policijska provjera nije dostupna.',type=r and r.ok and 'success' or 'error'})
end
local function opt(title,description,fn)return {title=title,description=description,onSelect=fn}end
local function menu(id,title,rows)
 U.registerContext({id='ub_police_'..id,title='UnitedBalkan | '..title,options=rows})
 U.showContext('ub_police_'..id)
end
local function nearestId()
 local id=lib.getClosestPlayer(GetEntityCoords(PlayerPedId()),P.distance,false)
 if id and id~=-1 then return GetPlayerServerId(id) end
end
local function showResult(r)
 local d=r.data or {};local rows={}
 rows[#rows+1]=opt(('Provjera #%s | Igrač ID %s'):format(r.caseId,r.target),r.reason,nil)
 if r.action=='search' then
  rows[#rows+1]=opt(('Gotovina: $%d'):format(d.cash or 0),'Bez uvida u banku ili porijeklo gotovine.',nil)
  rows[#rows+1]=opt(('Predmeti: %d | Oružje: %d'):format(#(d.items or {}),d.weapons or 0),('Označeni predmeti za provjeru: %d'):format(d.flagged or 0),nil)
  rows[#rows+1]=opt('Inventar','Samo fizički predmeti u neposrednom inventaru; pregled bez oduzimanja.',function()
   local a={}
   for _,i in ipairs(d.items or {})do
    local mark=i.flagged and ' | Za dodatnu provjeru' or i.weapon and ' | Oružje' or ''
    a[#a+1]=opt(('%s ×%d'):format(i.label,i.count),('Slot %d%s'):format(i.slot,mark),nil)
   end
   if #a==0 then a[#a+1]=opt('Nema predmeta za prikaz.',nil,nil) end
   a[#a+1]=opt('Nazad',nil,function()showResult(r)end);menu('items','Popis predmeta',a)
  end)
  rows[#rows+1]=opt('Unutrašnji rever',('%d popunjenih slotova'):format(#(d.rever or {})),function()
   local a={}
   for _,i in ipairs(d.rever or {})do a[#a+1]=opt(('Slot %d | %s'):format(i.slot,i.name),nil,nil) end
   if #a==0 then a[#a+1]=opt('Rever je prazan.',nil,nil) end
   a[#a+1]=opt('Nazad',nil,function()showResult(r)end);menu('rever','Pretres revera',a)
  end)
 else
  rows[#rows+1]=opt(d.identityVerified and 'Identitet potvrđen' or 'Identitet nije potvrđen',d.identityVerified and (d.name..' | Datum rođenja: '..d.birth) or 'Nema potvrđene lične karte ili pasoša.',nil)
  if d.identityVerified and UBPoliceWantedRow then rows[#rows+1]=UBPoliceWantedRow(d.warrant) end
  for _,doc in ipairs(d.documents or {})do
   local state=({valid='Važeći',invalid='Nevažeći',unverified='Nije moguće potvrditi'})[doc.state] or 'Nepoznato'
   local description=('%s | %s | %s'):format(state,doc.serial,doc.detail or '')
   if doc.categories and #doc.categories>0 then
    rows[#rows+1]=opt(doc.label,description,function()
     local a={}
     for _,cat in ipairs(doc.categories)do
      local s=({valid='Važeća',suspended='Suspendovana',retake='Potrebno praktično polaganje'})[cat.state] or 'Neprovjereno'
      local more=cat.state=='suspended' and (' | Preostalo paydaya: '..tostring(cat.remaining)) or ''
      a[#a+1]=opt(cat.category,s..more..' | Aktivni bodovi: '..tostring(cat.points or 0),nil)
     end
     a[#a+1]=opt('Nazad',nil,function()showResult(r)end);menu('licenses','Kategorije vozačke dozvole',a)
    end)
   else rows[#rows+1]=opt(doc.label,description,nil) end
  end
  if #(d.missing or {})>0 then rows[#rows+1]=opt('Dokumenti nisu pronađeni',table.concat(d.missing,', '),nil) end
  if (d.unverified or 0)>0 then rows[#rows+1]=opt('Nepotvrđeni dokumenti',tostring(d.unverified)..' bez provjerljivog odgovarajućeg zapisa.',nil) end
 end
 rows[#rows+1]=opt('Zatvori',nil,function()end)
 menu('result','MUP | Rezultat provjere',rows)
end
local function begin(action,target)
 if working then return say({message='Provjera je već u toku.'}) end
 local a=P.actions[action];if not a then return end
 local picked=tonumber(target) or nearestId()
 local fields={{type='number',label='ID igrača',default=picked,min=1,max=65535,required=true},{type='input',label='RP razlog provjere',placeholder='Npr. redovna saobraćajna kontrola',min=P.minReason,max=P.maxReason,required=true}}
 local v=U.inputDialog(a.label,fields)
 if not v then return end
 if U.alertDialog({header=a.label,content=('Potvrdi provjeru igrača ID %s. Radnja će biti evidentirana; nema zapljene.'):format(v[1]),cancel=true,labels={confirm='Započni',cancel='Odustani'}})~='confirm' then return end
 working=true
 local ok,result=pcall(function()
  local r=lib.callback.await('ub_police:server:beginCheck',false,{action=action,target=v[1],reason=v[2]})
  if not r or not r.ok then return r end
  if lastCancelled==r.token then return {ok=false,message='Provjera je već prekinuta.'} end
  activeToken=r.token
  local done=lib.progressCircle({duration=r.duration,label=r.label,position='bottom',canCancel=true,useWhileDead=false,disable={move=true,car=true,combat=true},anim={scenario=action=='search' and 'WORLD_HUMAN_COP_IDLES' or 'WORLD_HUMAN_CLIPBOARD'}})
  if activeToken~=r.token then return {ok=false,message='Provjera je prekinuta.'} end
  if not done then return lib.callback.await('ub_police:server:cancelCheck',false,r.token) end
  return lib.callback.await('ub_police:server:finishCheck',false,r.token)
 end)
 local token=activeToken;activeToken=nil;working=false
 if not ok then
  if token then pcall(function()lib.callback.await('ub_police:server:cancelCheck',false,token)end) end
  return say({message='Policijska provjera nije potvrđena.'})
 end
 say(result)
 if result and result.ok and result.data then showResult(result) end
end
RegisterNetEvent('ub_police:client:cancelled',function(token)
 lastCancelled=token
 if activeToken~=token then return end
 activeToken=nil
 if type(lib.progressActive)=='function' and lib.progressActive() and type(lib.cancelProgress)=='function' then pcall(lib.cancelProgress) end
end)
local function policeMenu()
 local r=lib.callback.await('ub_police:server:menu',false)
 if not r or not r.ok then return say(r) end
 local rows={}
 for _,action in ipairs(r.actions or {})do
  local a=P.actions[action]
  if a then rows[#rows+1]=opt(a.label,('Trajanje: %d s'):format(a.duration//1000),function()begin(action,nil)end) end
 end
 if r.custody and #r.custody>0 and UBPoliceCustodyMenu then rows[#rows+1]=opt('Privođenje i hapšenje','Lisice, sprovođenje, vozilo, zapljena i evidencija.',UBPoliceCustodyMenu) end
 if r.justice and #r.justice>0 and UBPoliceJusticeMenu then rows[#rows+1]=opt('Kazne i dosje','Novčane kazne, zatvorski prijem i evidencija.',UBPoliceJusticeMenu) end
 if r.investigations and #r.investigations>0 and UBPoliceInvestigationMenu then rows[#rows+1]=opt('Kriminalistička policija','Predmeti, lica, dokazi i istrage.',UBPoliceInvestigationMenu) end
 if r.traffic and #r.traffic>0 and UBPoliceTrafficMenu then rows[#rows+1]=opt('Saobraćajna policija','Tablice, vozila, radar i depo.',function()UBPoliceTrafficMenu(r.traffic)end) end
 if r.dispatch and #r.dispatch>0 and UBPoliceDispatchMenu then rows[#rows+1]=opt('Potjernice i dojave','Tražena lica i policijske intervencije.',function()UBPoliceDispatchMenu(r.dispatch)end) end
 rows[#rows+1]=opt('Moje policijske provjere','Posljednjih 30 evidencija, samo vlastite.',function()
  local q=lib.callback.await('ub_police:server:history',false)
  if not q or not q.ok then return say(q) end
  local a={}
  for _,v in ipairs(q.rows or {})do
   a[#a+1]=opt(('#%s | %s | %s'):format(v.id,P.actions[v.action] and P.actions[v.action].label or v.action,({completed='Završena',pending='U toku',cancelled='Prekinuta'})[v.status] or v.status),('%s | %s'):format(v.started_label or '',v.reason),nil)
  end
  if #a==0 then a[#a+1]=opt('Nema evidencija.',nil,nil) end
  a[#a+1]=opt('Nazad',nil,policeMenu);menu('history','Moje provjere',a)
 end)
 menu('main','MUP | Policijske provjere',rows)
end
RegisterCommand('mup',policeMenu,false)
RegisterCommand('legitimisi',function(_,args)begin('identify',args and args[1])end,false)
RegisterCommand('provjeridokumente',function(_,args)begin('documents',args and args[1])end,false)
RegisterCommand('pretres',function(_,args)begin('search',args and args[1])end,false)
RegisterCommand('pretresirever',function(_,args)begin('search',args and args[1])end,false)
