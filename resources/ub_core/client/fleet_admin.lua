-- K: centralized entry into existing authoritative organization parking + civil fleet.
local UI=UBUI
local function say(m)lib.notify({title='UnitedBalkan | Vozni park',description=m,type='error'})end
local function show(t,rows)UI.registerContext({id='ub_fleet_root_K',title='UNITEDBALKAN | '..t,options=rows});UI.showContext('ub_fleet_root_K')end
local function root()
 local staff=lib.callback.await('ub_core:server:staffHome',false)
 if not staff or not staff.ok or staff.rank~=5 then return say('Samo glavni admin.')end
 local function orgs()
  local r=lib.callback.await('ub_core:server:orgAdminList',false,false)
  if not r or not r.ok or not r.head then return say('Za organizacije je potrebna ub.org.head dozvola.')end
  local opts={}
  for _,o in ipairs(r.rows)do opts[#opts+1]={title=o.label,description=o.kind,onSelect=function()UBOrgAssetsAdminMenu(tonumber(o.id),orgs)end}end
  opts[#opts+1]={title='Nazad',onSelect=root};show('Flote organizacija',opts)
 end
 show('Upravljanje flotama',{
  {title='Vozila poslova',description='Pojedinačni slotovi i spawn lokacije',onSelect=function()ExecuteCommand('flotaposlovi')end},
  {title='Vozila organizacija',description='Parking mjesta i postojeći pristup po činovima',onSelect=orgs},
  {title='Privatna vozila igrača',description='Pretraga po trajnom ID-u ili tablici; dodaj, parkiraj, sjedni, obriši.',onSelect=function()ExecuteCommand('flotaprivatna')end},
  {title='Dodaj vozilo organizacije',description='Predložak modela / količina / čin, zatim mapiraj parking.',onSelect=function()ExecuteCommand('orgadmin')end},
  {title='Spawn Admin vozilo',description='Privremeni model, samo glavni admin može voziti.',onSelect=function()local a=UI.inputDialog('Spawn Admin vozilo',{{type='input',label='Model (npr. adder)',required=true,min=1,max=64}});if a and type(a[1])=='string' and a[1]:match('^[%w_%-]+$') then ExecuteCommand('aveh '..a[1])end end},
  {title='Ukloni moje Admin vozilo',description='Svi putnici moraju izaći.',onSelect=function()ExecuteCommand('adveh')end},
  {title='RAC • respawn svih vozila',description='Ne dira zauzeta vozila; privatna se ne popravljaju.',onSelect=function()if UI.alertDialog({header='Respawn svih vozila?',content='Vraća slobodna vozila na parking.',cancel=true})=='confirm' then ExecuteCommand('rac')end end},
  {title='RTC • trenutno vozilo',onSelect=function()ExecuteCommand('rtc')end},
  {title='VR • popravi trenutno vozilo',onSelect=function()ExecuteCommand('vr')end},
  {title='Nazad',onSelect=function()ExecuteCommand('admin')end}
 })
end
RegisterCommand('flotaadmin',root,false)
