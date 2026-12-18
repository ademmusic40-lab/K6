-- G8.3 shared UBUI navigation and RP progress, no security-system instructions.
local U,B=UBUI,UBBankHeists
local function typeInfo(t)
 local b=B.bankTypes[t]
 return b and (('%s · $%d – $%d'):format(b.label,b.minReward,b.maxReward)) or 'Nepoznata kategorija'
end
local function typeField(default)
 return {type='select',label='Kategorija banke',default=default,required=true,options={{label=typeInfo('rural'),value='rural'},{label=typeInfo('urban'),value='urban'}}}
end
local busy=false
local function say(r)lib.notify({title='UnitedBalkan | Banka',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})end
local function api(n,d)return lib.callback.await('ub_core:server:'..n,false,d)end
local function opt(t,d,f)return {title=t,description=d,onSelect=f}end
local function menu(id,t,o)U.registerContext({id=id,title='UnitedBalkan | '..t,options=o});U.showContext(id)end
local function confirm(t,d)return U.alertDialog({header=t,content=d,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'end
local function gps(p)if p and p.x and p.y then SetNewWaypoint(tonumber(p.x),tonumber(p.y))end end
local function apply(r)
 say(r)
 if r and r.ok then
  if r.task then gps(r.task.coords);TriggerEvent('ub_hud:client:setTask',{title='Banka',sub=r.task.stage=='prepared' and 'GPS do ulaza' or 'GPS do trezora'})
  else TriggerEvent('ub_hud:client:setTask',nil)end
 end
end
local function action(n,id,finish)
 if busy then return end;busy=true
 local r=api(n,id)
 if r and r.ok and finish then
  local done=lib.progressBar({duration=r.duration,label=n=='bankHackStart' and 'RP panel' or 'RP preuzimanje plijena',canCancel=true,useWhileDead=false,disable={move=true,car=true,combat=true}})
  r=api(done and finish or 'bankCancel')
 end
 apply(r);busy=false
end
local function bankMenu()
 local r=api('bankView');if not r or not r.ok then say(r);return end
 local a={}
 if r.task then
  local c=r.task;a[#a+1]=opt('GPS · '..c.label,c.stage,function()gps(c.coords)end)
  if c.stage=='prepared'then a[#a+1]=opt('Započni pljačku na ulazu',nil,function()action('bankEnter',c.site)end)
  elseif c.stage=='vault'then a[#a+1]=opt('Preuzmi plijen u trezoru',nil,function()action('bankVaultStart',nil,'bankVaultFinish')end)end
  a[#a+1]=opt('Prekini pljačku',nil,function()action('bankCancel')end)
 else
  for _,z in ipairs(r.sites or {})do a[#a+1]=opt(z.label,typeInfo(z.bank_type),function()
   menu('ub_bank_details',z.label,{
    opt('GPS do RP panela',nil,function()gps({x=z.panel_x,y=z.panel_y})end),
    opt('Haker · započni RP pripremu','Samo na mapiranom panelu.',function()action('bankHackStart',z.id,'bankHackFinish')end),
    opt('GPS do ulaza',nil,function()gps({x=z.entry_x,y=z.entry_y})end),
    opt('Započni pljačku na ulazu',nil,function()action('bankEnter',z.id)end),
    opt('Nazad',nil,bankMenu)})
  end)end
 end
 if #a==0 then a[1]=opt('Nema aktivnih bankovnih lokacija',nil,nil)end
 menu('ub_bank_rp','Pljačke banaka',a)
end
RegisterCommand('pljackabanke',bankMenu,false)
local function admin()
 local r=api('bankMapList');if not r or not r.ok then say(r);return end
 local function write(d)say(api('bankMapWrite',d));admin()end
 local a={opt('Mapiraj ulaz','Trenutna lokacija. Nova banka neaktivna.',function()
  local d=U.inputDialog('Nova RP banka',{{type='input',label='Naziv',min=3,max=80,required=true},typeField('rural')})
  if d and confirm('Mapiranje','Sačuvaj trenutnu lokaciju?')then write({action='new',label=d[1],bankType=d[2]})else admin()end
 end)}
 for _,z in ipairs(r.sites or {})do a[#a+1]=opt(z.label,typeInfo(z.bank_type)..' · '..(tonumber(z.enabled)==1 and 'Aktivna' or 'Neaktivna'),function()
  local function map(k)if confirm('Mapiranje','Sačuvaj trenutnu lokaciju?')then write({action=k,id=z.id,revision=z.revision})end end
  local b={opt('GPS ulaz',nil,function()gps({x=z.entry_x,y=z.entry_y})end)}
  if tonumber(z.enabled)==0 then
   b[#b+1]=opt('Promijeni kategoriju',typeInfo(z.bank_type),function()
    local d=U.inputDialog('Kategorija banke',{typeField(z.bank_type)})
    if d then write({action='type',id=z.id,revision=z.revision,bankType=d[1]})else admin()end
   end)
   b[#b+1]=opt('Mapiraj RP panel',nil,function()map('panel')end);b[#b+1]=opt('Mapiraj trezor',nil,function()map('vault')end)end
  b[#b+1]=opt(tonumber(z.enabled)==1 and 'Deaktiviraj' or 'Aktiviraj','Tek nakon stvarne provjere u igri.',function()if confirm('Potvrda','Lokacije su provjerene?')then write({action='enabled',id=z.id,revision=z.revision,enabled=tonumber(z.enabled)==1 and 0 or 1})end end)
  b[#b+1]=opt('Nazad',nil,admin);menu('ub_bank_map_detail',z.label,b)
 end)end
 menu('ub_bank_map','Mapiranje banaka',a)
end
RegisterCommand('bankamap',admin,false)
