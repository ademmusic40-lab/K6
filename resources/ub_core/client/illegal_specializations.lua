local U,S=UBUI,UBIllegalSpecializations
local function say(r)lib.notify({title='UnitedBalkan | Specijalizacije',description=r and r.message or 'Sistem nije dostupan.',type=r and r.ok and 'success' or 'error'})end
local function opt(title,description,fn)return {title=title,description=description,onSelect=fn}end
local function menu(id,title,rows)U.registerContext({id='ub_illegal_'..id,title='UnitedBalkan | '..title,options=rows});U.showContext('ub_illegal_'..id)end
local function confirm(title,body)return U.alertDialog({header=title,content=body,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'end
function UBIllegalSpecializationsMenu(back)
 local r=lib.callback.await('ub_core:server:illegalRoleView',false)
 if not r or not r.ok then say(r);return end
 local function again()Wait(550);UBIllegalSpecializationsMenu(back)end
 local rows={}
 if r.role then rows[#rows+1]=opt('Izabrana specijalizacija: '..(S.roles[r.role] and S.roles[r.role].label or r.role),'NPC zadaci na aktivnim lokacijama i odgovarajuće organizacijske misije.',nil)end
 if not r.allowed then rows[#rows+1]=opt('Nemaš pravo na ilegalnu specijalizaciju','Članovi legalnih organizacija ne mogu koristiti ove poslove.',nil)end
 if r.remaining>0 then rows[#rows+1]=opt('Promjena za '..math.ceil(r.remaining/60)..' min','Ista specijalizacija ostaje dostupna.',nil)end
 for _,d in ipairs(r.rows)do
  local desc=('Level %d | Limit $%d | %s'):format(d.level,d.cap,d.desc)
  if d.count then desc=desc..' | '..d.count..' ATM zadatka' end
  rows[#rows+1]=opt(d.label,desc,d.allowed and d.id~=r.role and r.remaining==0 and function()
   if confirm('Izaberi '..d.label,'Ovo je RP specijalizacija, ne mijenja civilni posao. NPC zarada samo nakon potvrđenog zadatka.')then
    say(lib.callback.await('ub_core:server:illegalRoleChoose',false,{role=d.id,revision=r.revision}))
   end;again()
  end or nil)
 end
 if r.role=='provalnik' then rows[#rows+1]=opt('Provala baze','Kod mapiranog rivalnog skladišta.',function()
  local a=U.inputDialog('Provala baze',{{type='number',label='ID suparničke organizacije',min=1,max=2147483647,required=true}})
  if a then ExecuteCommand('provalibazu '..tostring(a[1]))end
 end)elseif r.role=='obijac_auta' then rows[#rows+1]=opt('Otkup vozila','Ponude i zadaci.',function()ExecuteCommand('otkupvozila')end)
 elseif r.role=='haker' then rows[#rows+1]=opt('Pljačka banke','Priprema RP panela ili trezor.',function()ExecuteCommand('pljackabanke')end)
 elseif r.role=='diler_droge' then rows[#rows+1]=opt('Nabavka RP robe','Dobavljači na vlastitoj teritoriji.',function()ExecuteCommand('nabavidrogu')end)end
 if r.role then rows[#rows+1]=opt('Napusti specijalizaciju','Ne mijenja civilni posao.',function()
  if confirm('Napusti specijalizaciju?','Potrebno je pričekati do završetka aktivnog intervala prije novog izbora.')then say(lib.callback.await('ub_core:server:illegalRoleChoose',false,{role='',revision=r.revision}))end;again()
 end)end
 if back then rows[#rows+1]=opt('Nazad',nil,back)end
 menu('main','Ilegalne specijalizacije',rows)
end
function UBOrgSharedStashOpen()
 local r=lib.callback.await('ub_core:server:orgStashOpen',false)
 if not r or not r.ok then say(r)end
end
RegisterCommand('ilegalniposlovi',function()UBIllegalSpecializationsMenu()end,false)
RegisterCommand('orgskladiste',UBOrgSharedStashOpen,false)

-- G8.2 single-character fictional raid at mapped rival storage, shared progress interface.
local raidBusy=false
RegisterCommand('provalibazu',function(_,args)
 if raidBusy then return end
 local id=tonumber(args[1]);if not id or id%1~=0 or id<1 then lib.notify({description='Koristi /provalibazu [ID organizacije] kod mapiranog skladišta.',type='error'});return end
 raidBusy=true
 local r=lib.callback.await('ub_core:server:raidStart',false,id)
 if r and r.ok then
  local done=lib.progressBar({duration=r.duration,label='RP provala baze',canCancel=true,useWhileDead=false,disable={move=true,car=true,combat=true}})
  r=lib.callback.await(done and 'ub_core:server:raidFinish' or 'ub_core:server:raidCancel',false)
 end
 lib.notify({title='UnitedBalkan | Provala baze',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})
 raidBusy=false
end,false)
