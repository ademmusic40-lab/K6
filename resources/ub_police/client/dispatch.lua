-- G6.4 shared UB NUI; the server owns all states and locations.
local U,C=UBUI,UBPolice.dispatch
local busy=false
local function notify(r)lib.notify({title='UnitedBalkan | MUP',description=r and r.message or 'Evidencija nije dostupna.',type=r and r.ok and 'success' or 'error'})end
local function call(n,d)
 if busy then return nil end
 busy=true;local ok,r=pcall(lib.callback.await,'ub_police:server:'..n,false,d);busy=false
 if not ok or not r or not r.ok then notify(ok and r or nil);return nil end
 return r
end
local function opt(t,d,f)return {title=t,description=d,onSelect=f}end
local function show(id,title,rows)
 U.registerContext({id='ub_police_'..id,title='UnitedBalkan | '..title,options=rows});U.showContext('ub_police_'..id)
end
local function gps(r)
 local p=r and r.position
 if p and tonumber(p.x) and tonumber(p.y) then SetNewWaypoint(tonumber(p.x),tonumber(p.y))end
 if r then notify(r)end
end
local function issue(checkId)
 local options={};for i,s in ipairs(C.warrantSeconds)do options[#options+1]={value=tostring(i),label=('Prioritet %d | %d min'):format(i,s/60)}end
 local f=U.inputDialog('Izdavanje potjernice',{{type='number',label='Broj potvrđene policijske provjere',default=tonumber(checkId),required=true,min=1},{type='select',label='Prioritet / trajanje',options=options,required=true},{type='input',label='RP razlog potjernice',required=true,min=5,max=120}})
 if not f then return end
 if U.alertDialog({header='Potvrdi potjernicu',content='Traženo lice bit će vidljivo MUP-u. Ovo nije presuda.',cancel=true,labels={confirm='Izdaj',cancel='Odustani'}})~='confirm' then return end
 local r=call('warrantIssue',{checkId=f[1],severity=tonumber(f[2]),reason=f[3]});if r then notify(r)end
end
local function warrants()
 local r=call('warrantList');if not r then return end
 local rows={}
 for _,x in ipairs(r.rows or {})do
  local id=tonumber(x.id)
  rows[#rows+1]=opt(('#%s | %s | Prioritet %s'):format(x.id,x.subject_name,x.severity),(x.reason or '')..(' | Preostalo %d min'):format(math.ceil((x.remaining or 0)/60)),x.canCancel and function()
   local f=U.inputDialog('Povuci potjernicu #'..id,{{type='input',label='Razlog povlačenja',required=true,min=5,max=120}})
   if not f then return end
   local q=call('warrantCancel',{id=id,reason=f[1]});if q then notify(q)end
  end or nil)
 end
 if #rows==0 then rows[1]=opt('Nema aktivnih potjernica.',nil,nil)end
 show('warrants','Tražena lica',rows)
end
local function dispatch()
 local r=call('dispatchList');if not r then return end
 local rows={}
 for _,x in ipairs(r.rows or {})do
  local id=tonumber(x.id)
  rows[#rows+1]=opt(('#%s | %s'):format(id,x.status=='open' and 'Slobodna dojava' or x.mine and 'Moja dojava' or 'Druga patrola'),(x.message or '')..(' | Preostalo %d min'):format(math.ceil((x.remaining or 0)/60)),
   x.status=='open' and function()
    if U.alertDialog({header='Preuzmi dojavu #'..id,content=x.message,cancel=true,labels={confirm='Preuzmi i postavi GPS',cancel='Odustani'}})=='confirm' then gps(call('dispatchClaim',id))end
   end or x.mine and function()
    show('dispatch_action','Dojava #'..id,{
     opt('GPS lokacija',nil,function()gps(call('dispatchGPS',id))end),
     opt('Završi dojavu','Potrebno je biti u blizini lokacije.',function()
      local f=U.inputDialog('Ishod dojave',{{type='input',label='RP ishod / bilješka',required=true,min=5,max=120}})
      if f then local q=call('dispatchResolve',{id=id,reason=f[1]});if q then notify(q)end end
     end),
     opt('Vrati slobodnoj patroli',nil,function()local q=call('dispatchRelease',id);if q then notify(q)end end),
     opt('Nazad',nil,dispatch)
    })
   end or nil)
 end
 if #rows==0 then rows[1]=opt('Trenutno nema otvorenih dojava.',nil,nil)end
 show('dispatch','Policijske dojave',rows)
end
local function civilian()
 local r=call('dispatchOwn');if not r then return end
 if r.row then
  local id=tonumber(r.row.id)
  local rows={opt('Dojava #'..id,r.row.message,nil),opt(r.row.status=='open' and 'Čeka patrolu' or 'Patrola preuzela dojavu',nil,nil)}
  if r.row.status=='open' then rows[#rows+1]=opt('Otkaži dojavu',nil,function()local q=call('dispatchCancel',id);if q then notify(q)end end)end
  show('civilian_dispatch','Moja policijska dojava',rows)
 else
  local f=U.inputDialog('Pozovi policiju',{{type='input',label='Šta se dogodilo?',required=true,min=5,max=160}})
  if f then local q=call('dispatchCall',f[1]);if q then notify(q)end end
 end
end
function UBPoliceDispatchMenu(permissions)
 local rows={}
 for _,v in ipairs(permissions or {})do
  if v=='dispatch' then rows[#rows+1]=opt('Policijske dojave','Preuzimanje poziva, GPS i ishod.',dispatch)end
  if v=='warrant' then rows[#rows+1]=opt('Izdaj potjernicu','Broj prethodno potvrđene provjere identiteta.',function()issue()end)end
 end
 rows[#rows+1]=opt('Tražena lica','Aktivne potjernice',warrants);show('dispatch_menu','Potjernice i dojave',rows)
end
function UBPoliceWantedRow(w)
 if type(w)~='table' or w.status=='unavailable' then return opt('Potjernica: provjera nije dostupna',nil,nil)end
 if w.status=='wanted' then return opt(('TRAŽENO LICE • #%s • Prioritet %s'):format(w.id,w.severity),w.reason,nil)end
 return opt('Nema aktivne potjernice',nil,nil)
end
RegisterCommand('pozovipoliciju',function(_,args)
 if args and #args>0 then local q=call('dispatchCall',table.concat(args,' '));if q then notify(q)end else civilian()end
end,false)
RegisterCommand('mojadojava',civilian,false)
RegisterCommand('dojave',dispatch,false)
RegisterCommand('potjernice',warrants,false)
RegisterCommand('potjernica',function(_,args)issue(args and args[1])end,false)
