local U=UBUI
local function api(n,d)return lib.callback.await('ub_jobs:server:'..n,false,d)end
local function say(r)lib.notify({title='UnitedBalkan | Privatna pratnja',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})end
local function opt(t,d,f)return {title=t,description=d,onSelect=f}end
local function confirm(t,d)return U.alertDialog({header=t,content=d,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'end
local function open()
 local r=api('securityView');if not r or not r.ok then say(r);return end
 local rows={};local c=r.contract
 if c then
  rows[#rows+1]=opt(('Igrač #%d · $%d'):format(c.other,c.fee),c.stage=='active' and ('Pratnja %ds · %dm'):format(c.elapsed,c.distance) or 'Ponuda čeka potvrdu',nil)
  if c.role=='customer' and c.stage=='offered' then rows[#rows+1]=opt('Prihvati ponudu','Plaćanje potvrđuješ po završetku.',function()if confirm('Pratnja',('Prihvati pratnju za $%d?'):format(c.fee))then say(api('securityAccept'))end end)
  elseif c.role=='customer' and c.stage=='active' then rows[#rows+1]=opt('Potvrdi završetak i plati','Iz tvog bankovnog računa.',function()if confirm('Plaćanje',('Plati $%d zaštitaru?'):format(c.fee))then say(api('securityFinish'))end end)end
  rows[#rows+1]=opt('Otkaži ugovor',nil,function()say(api('securityCancel'))end)
 elseif r.canOffer then
  rows[#rows+1]=opt('Ponudi pratnju igraču','Nema NPC limita; dogovorena bankovna naknada.',function()
   local a=U.inputDialog('Privatna pratnja',{{type='number',label='ID igrača',min=1,max=65535,required=true},{type='number',label='Dogovorena naknada ($)',min=1,max=5000,required=true}})
   if a then say(api('securityOffer',{target=tonumber(a[1]),fee=tonumber(a[2])}))end
  end)
 else rows[1]=opt('Nema aktivne ponude',nil,nil)end
 U.registerContext({id='ub_private_security',title='UnitedBalkan | Privatna pratnja',options=rows});U.showContext('ub_private_security')
end
RegisterCommand('pratnjaigraca',open,false)
