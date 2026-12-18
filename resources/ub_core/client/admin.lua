-- J: uses the same shared UnitedBalkan NUI as the other resources.
local UI=UBUI
local C=UBAdmin
local home,players,inspect,reports,reportDetail,sanctions,auditMenu,economy,roster
local function notify(s,kind)lib.notify({title='UnitedBalkan | Administracija',description=s,type=kind or 'inform'})end
local function api(k,d)
 local r=lib.callback.await('ub_core:server:'..k,false,d)
 if not r or not r.ok then notify(r and r.message or 'Servis nije dostupan.','error');return nil end
 if r.message then notify(r.message,'success')end;return r
end
local function menu(title,opts,back)
 if back then opts[#opts+1]={title='Nazad',onSelect=back}end
 if #opts==0 then opts[1]={title='Nema zapisa.',disabled=true}end
 UI.registerContext({id='ub_admin_J',title='UNITEDBALKAN | '..title,options=opts});UI.showContext('ub_admin_J')
end
local function row(t,d,fn)return {title=t,description=d,onSelect=fn,disabled=fn==nil}end
local function confirm(t,d)return UI.alertDialog({header=t,content=d,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'end
local function input(title,extra)
 local fields={{type='input',label='Obrazloženje',required=true,min=5,max=240}};if extra then fields[#fields+1]=extra end
 return UI.inputDialog(title,fields)
end
local labels={warn='Opomena',kick='Kick',gotoPlayer='Idi do igrača',bring='Dovedi igrača',freeze='Zamrzni (60s)',unfreeze='Odmah odmrzni',spectate='Spectate (120s)',ban='Ban računa',bankAdjust='Bankovna korekcija'}
local function doAction(k,p,h)
 local extra=k=='ban' and {type='number',label=h.rank==5 and 'Dani (0 = trajni ban)'or 'Dani',required=true,min=h.rank==5 and 0 or 1,max=C.maxBanDays[h.rank],step=1}or k=='bankAdjust' and {type='number',label='Promjena banke ($)',required=true,min=-C.maxBankCorrection,max=C.maxBankCorrection,step=1}or nil
 local v=input(labels[k],extra);if not v then return end
 if not confirm(labels[k],p.name..' (#'..p.id..')\n'..v[1]..(extra and '\nVrijednost: '..tostring(v[2])or ''))then return end
 local r=api('staffAction',{action=k,target=p.id,token=p.token,reason=v[1],days=k=='ban' and v[2]or nil,delta=k=='bankAdjust' and v[2]or nil})
 if r and k~='spectate' then home()end
end
inspect=function(p,h)
 local r=api('staffInspect',{target=p.id,token=p.token});if not r then return end
 p=r.player;local opts={row(p.name..' (#'..p.id..')',p.rank)}
 if p.protected then opts[#opts+1]=row('Zaštićen rang','Nema ovlaštenja za radnje.');return menu('Igrač',opts,function()players(h)end)end
 opts[#opts+1]=row('Profil',('Level %s | respekt %s | aktivne opomene %s'):format(p.level or '-',p.respect or '-',p.warns or 0))
 opts[#opts+1]=row('Posao / organizacija',(p.job and p.job.job or 'Nezaposlen')..' | '..(p.org and p.org.label or 'Bez organizacije'))
 if p.vehicles then opts[#opts+1]=row('Vozila ('..#p.vehicles..')',nil,function()local a={};for _,v in ipairs(p.vehicles)do a[#a+1]=row(v.vehicle,v.plate)end;menu('Vozila igrača',a,function()inspect(p,h)end)end)end
 if p.properties then opts[#opts+1]=row('Nekretnine ('..#p.properties..')',nil,function()local a={};for _,v in ipairs(p.properties)do a[#a+1]=row('#'..v.id..' '..v.label,v.slot_cmd)end;menu('Nekretnine igrača',a,function()inspect(p,h)end)end)end
 if p.cases then opts[#opts+1]=row('Policijska evidencija ('..#p.cases..')',nil,function()local a={};for _,v in ipairs(p.cases)do a[#a+1]=row('#'..v.id..' '..v.offense_label,('Sud: %s | novčana kazna $%s (%s) | zatvor %ss'):format(v.court_state,v.fine_amount,v.fine_state,v.jail_remaining))end;menu('Policijska evidencija',a,function()inspect(p,h)end)end)end
 if p.money then opts[#opts+1]=row('Finansije',('Banka $%s | gotovina $%s'):format(p.bank or '-',p.cash or '-'),function()local a={};for _,v in ipairs(p.money)do a[#a+1]=row(v.account..' $'..v.amount,v.reason..' | '..tostring(v.created_at))end;menu('Finansijska evidencija',a,function()inspect(p,h)end)end)end
 for _,k in ipairs({'warn','kick','gotoPlayer','bring','freeze','unfreeze','spectate','ban','bankAdjust'})do if h.rank>=C.actions[k]then opts[#opts+1]=row(labels[k],nil,function()doAction(k,p,h)end)end end
 if h.rank==5 then opts[#opts+1]=row('Postavi rang osoblja',nil,function()
  local choices={};for i=1,4 do choices[#choices+1]={label=C.ranks[i],value=i}end
  local v=input('Dodjela uloge',{type='select',label='Rang',required=true,options=choices});if v and confirm('Dodijeli ulogu',p.name..' → '..C.ranks[v[2]])then if api('staffSet',{target=p.id,token=p.token,rank=v[2],reason=v[1]})then home()end end
 end)end
 menu('Upravljanje igračem',opts,function()players(h)end)
end
players=function(h)
 local r=api('staffPlayers');if not r then return end;local a={}
 for _,p in ipairs(r.rows)do a[#a+1]=row('#'..p.id..' '..p.name,nil,function()inspect(p,h)end)end;menu('Igrači online',a,home)
end
sanctions=function(kind,h)
 local r=api('staffSanctions',{kind=kind});if not r then return end;local a={}
 for _,v in ipairs(r.rows)do
  local k=kind=='ban' and 'unban'or 'voidWarn'
  a[#a+1]=row('#'..v.id..' '..v.target_name,v.reason..' | '..(v.expiresLabel or '-'),h.rank>=C.actions[k]and function()
   local x=input('Opozovi sankciju');if x and confirm('Opoziv sankcije','#'..v.id..' | '..v.target_name)then api('staffAction',{action=k,sanction=v.id,reason=x[1]});sanctions(kind,h)end
  end or nil)
 end;menu(kind=='ban'and 'Aktivni banovi'or 'Aktivne opomene',a,home)
end
auditMenu=function()
 local r=api('staffAudit');if not r then return end;local a={}
 for _,v in ipairs(r.rows)do a[#a+1]=row(('#%s %s • %s'):format(v.id,v.action,v.status),v.actor_name..' → '..(v.target_name or '-')..' | '..v.reason..' | '..(v.details or '')..' '..(v.review_note or ''))end
 a[#a+1]=row('Historija dužnosti',nil,function()local b={};for _,v in ipairs(r.shifts)do b[#b+1]=row(C.ranks[tonumber(v.rank_no)]or '?',tostring(v.started_at)..' → '..tostring(v.ended_at or 'Aktivna')..' | '..(v.end_reason or ''))end;menu('Dužnosti',b,auditMenu)end)
 menu('Audit radnji',a,home)
end
economy=function()
 local r=api('staffEconomy');if not r then return end;local a={}
 if r.budget then a[#a+1]=row('Državni budžet',('Stanje $%s | rezerva $%s'):format(r.budget.balance,r.budget.reserve_total))end
 for _,v in ipairs(r.pending)do a[#a+1]=row(v.label..' • nepotvrđeno',tostring(v.count))end
 for _,v in ipairs(r.ledger)do a[#a+1]=row(v.category..' $'..v.amount,'Rezerva '..v.reserve_amount..' | '..tostring(v.created_at))end
 menu('Ekonomija',a,home)
end
roster=function()
 local r=api('staffRoster');if not r then return end;local a={}
 for _,v in ipairs(r.rows)do a[#a+1]=row(v.display_name,(C.ranks[tonumber(v.rank_no)]or '?')..' | '..(tonumber(v.enabled)==1 and 'Aktivan'or 'Ukinut'),tonumber(v.enabled)==1 and function()
  local x=input('Ukini ulogu');if x and confirm('Ukini ulogu',v.display_name)then api('staffSet',{staffId=v.id,rank=0,reason=x[1]});roster()end
 end or nil)end;menu('Administratorski tim',a,home)
end
reportDetail=function(n,staff)
 local r=api('reportDetail',n);if not r then return end;local p=r.report
 local a={row('#'..p.id..' '..(C.categories[p.category]or p.category),p.status..' | '..p.reporter..' | '..(p.assigned or 'Nepreuzeta')),row('Sadržaj',p.body)}
 if p.subject then a[#a+1]=row('Prijavljeni igrač',p.subject)end
 for _,e in ipairs(r.events)do a[#a+1]=row(e.actor_name..' | '..e.action,e.body)end
 local function change(k,requiresText)
  local body=''
  if requiresText then local v=UI.inputDialog('Poruka prijave',{{type='input',label='Tekst',min=2,max=500,required=true}});if not v then return end;body=v[1]end
  if k=='close'or k=='requeue'then if not confirm('Ažuriraj prijavu','#'..p.id..' | '..k)then return end end
  api('reportAction',{id=p.id,revision=p.revision,action=k,body=body});reportDetail(n,staff)
 end
 if p.status~='closed'then
  if r.role=='staff'and p.status=='open'then a[#a+1]=row('Preuzmi prijavu',nil,function()change('claim',false)end)
  elseif r.role=='player'or r.assigned or r.rank>=4 then
   a[#a+1]=row('Pošalji poruku',nil,function()change('message',true)end)
   a[#a+1]=row('Zatvori prijavu',nil,function()change('close',true)end)
   if r.role=='staff'then a[#a+1]=row('Vrati u red čekanja',nil,function()change('requeue',false)end)end
  end
 end
 menu('Prijava',a,function()reports(staff)end)
end
reports=function(staff)
 local r=api('reportList',staff==true);if not r then return end;local a={}
 if not staff then a[#a+1]=row('Nova prijava',nil,function()
  local choices={};for _,k in ipairs({'question','rule','bug','other'})do choices[#choices+1]={label=C.categories[k],value=k}end
  local v=UI.inputDialog('Nova prijava',{{type='select',label='Kategorija',options=choices,required=true},{type='input',label='Opis',min=5,max=500,required=true},{type='number',label='ID prijavljenog (samo kršenje RP, opcionalno)',min=1,max=65535}})
  if v then api('reportCreate',{category=v[1],body=v[2],target=v[3]});reports(false)end
 end)end
 for _,p in ipairs(r.rows)do a[#a+1]=row('#'..p.id..' '..(C.categories[p.category]or p.category),p.status..' | '..p.reporter..' | '..(p.assigned or 'Nepreuzeta'),function()reportDetail(p.id,staff)end)end
 menu(staff and 'Red prijava'or 'Moje prijave',a,staff and home or nil)
end
home=function()
 local h=api('staffHome');if not h then return end
 local a={row(h.label,h.duty and 'Na dužnosti'or 'Izvan dužnosti'),row(h.duty and 'Završi dužnost'or 'Započni dužnost',nil,function()if api('staffDuty',not h.duty)then home()end end)}
 if h.spectating then a[#a+1]=row('Zaustavi spectate',nil,function()api('staffSpectateStop');home()end)end
 if h.duty then
  a[#a+1]=row('Igrači online',nil,function()players(h)end);a[#a+1]=row('Prijave igrača',nil,function()reports(true)end)
  if h.rank>=3 then a[#a+1]=row('Aktivni banovi',nil,function()sanctions('ban',h)end);a[#a+1]=row('Aktivne opomene',nil,function()sanctions('warn',h)end)end
  if h.rank>=4 then a[#a+1]=row('Audit i dužnosti',nil,auditMenu);a[#a+1]=row('Ekonomija i nepotvrđene operacije',nil,economy)end
  if h.rank==5 then
   a[#a+1]=row('Administratorski tim',nil,roster)
   a[#a+1]=row('Konfiguracijski meniji','Odvojene ACE dozvole i validacije modula.',function()
    local b={};for _,v in ipairs({{'Centralna konfiguracija','serverkonfig'},{'Vozni park','flotaadmin'},{'Organizacije','orgadmin'},{'Pravosuđe','pravosudjekonfig'},{'Firme','firmakonfig'},{'Mapiranje poslova','mapaposlova'},{'Civilni poslovi','radnekonfig'},{'Blindirani transport','transportkonfig'},{'Zatvorski rad','zatvorkonfig'},{'Banke','bankamap'}})do b[#b+1]=row(v[1],'/'..v[2],function()ExecuteCommand(v[2])end)end;menu('Konfiguracija',b,home)
   end)
  end
 end
 a[#a+1]=row('Moje prijave',nil,function()reports(false)end);menu('Administracija',a)
end
RegisterCommand('admin',home,false)
RegisterCommand('aduty',function()local h=api('staffHome');if h then api('staffDuty',not h.duty)end end,false)
RegisterCommand('report',function()reports(false)end,false)
RegisterCommand('reporti',function()reports(true)end,false)
local function waypoint()
 local h=api('staffHome');if not h or h.rank<3 or not h.duty then return notify('Potrebna je administratorska dužnost.','error')end
 local b=GetFirstBlipInfoId(8);if not DoesBlipExist(b)then return notify('Postavi marker.','error')end
 local p=GetBlipInfoIdCoord(b);local ok,z=GetGroundZFor_3dCoord(p.x,p.y,1000.0,false)
 if not ok then return notify('Teren nije učitan; koristi teleport do igrača.','error')end
 local v=input('Teleport do markera');if v and confirm('Teleport','Teleportuj se do markera?')then api('staffAction',{action='waypoint',point={x=p.x,y=p.y,z=z+0.8},reason=v[1]})end
end
RegisterCommand('tpm',waypoint,false);RegisterCommand('portajmarker',waypoint,false)
local spec
local function clear()
 if not spec then return end
 NetworkSetInSpectatorMode(false,spec.targetPed or PlayerPedId())
 if DoesEntityExist(spec.ped)then SetEntityVisible(spec.ped,spec.visible,false);SetEntityCollision(spec.ped,true,true)end
 spec=nil
end
RegisterNetEvent('ub_core:client:staffDuty',function(v)if source~=65535 then return end;if not v then clear();notify('Administratorska dužnost završena.')else notify('Na dužnosti: '..v.rank)end end)
RegisterNetEvent('ub_core:client:staffSpectate',function(d)
 if source~=65535 or type(d)~='table'then return end
 if not d.active then if spec and spec.key==d.key then clear()end;return end
 clear();local ped=PlayerPedId();local s={key=d.key,ped=ped,visible=IsEntityVisible(ped)};spec=s
 SetEntityVisible(ped,false,false);SetEntityCollision(ped,false,false)
 CreateThread(function()
  local untilAt=GetGameTimer()+3000
  while spec==s and GetGameTimer()<untilAt do
   local i=GetPlayerFromServerId(d.target);if i~=-1 then local p=GetPlayerPed(i);if p~=0 and DoesEntityExist(p)then s.targetPed=p;break end end;Wait(100)
  end
  if spec~=s then return end
  if not s.targetPed then clear();api('staffSpectateStop');return end
  NetworkSetInSpectatorMode(true,s.targetPed);notify('Spectate aktivan • /specoff')
  local expiry=GetGameTimer()+math.min(120,tonumber(d.seconds)or 120)*1000
  while spec==s and GetGameTimer()<expiry and DoesEntityExist(s.targetPed) and PlayerPedId()==ped do Wait(250)end
  if spec==s then clear();api('staffSpectateStop')end
 end)
end)
AddEventHandler('onResourceStop',function(r)if r==GetCurrentResourceName()then clear()end end)
