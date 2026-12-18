-- All menus use the existing UBUI bridge and shared visual theme.
local C,O,U=UBOrgConfig,UBOrgOps,UBUI
local function say(r)
 lib.notify({title='UnitedBalkan | Služba',description=r and r.message or 'Služba nije dostupna.',type=r and r.ok and 'success' or 'error'})
end
local function opt(title,description,fn)return {title=title,description=description,onSelect=fn}end
local function menu(id,title,rows)
 U.registerContext({id='ub_org_ops_'..id,title='UnitedBalkan | '..title,options=rows});U.showContext('ub_org_ops_'..id)
end
local function duration(s)
 s=math.max(0,math.floor(tonumber(s) or 0));return ('%dh %02dm'):format(s//3600,(s%3600)//60)
end
local function confirm(head,body)return U.alertDialog({header=head,content=body,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'end
local function toggle(mode)
 say(lib.callback.await('ub_core:server:orgOpsDuty',false,mode))
end
local function radio(kind)
 say(lib.callback.await('ub_core:server:orgOpsRadio',false,kind))
end
local function panic()
 say(lib.callback.await('ub_core:server:orgOpsPanic',false))
end
function UBOrgOpsMenu(back)
 local r=lib.callback.await('ub_core:server:orgOpsView',false)
 if not r or not r.ok then say(r);return end
 local function refresh()UBOrgOpsMenu(back)end
 local rows={}
 rows[#rows+1]=opt(r.onDuty and ('Na dužnosti | '..duration(r.seconds)) or 'Van dužnosti',r.onDuty and (r.mode=='service' and (O.services[r.service] or 'Civilna služba') or r.org and r.org.label) or nil,nil)
 if r.onDuty then rows[#rows+1]=opt('Završi dužnost','Zaustavi evidenciju i napusti službeni radio.',function()toggle(r.mode);refresh()end)
 else
  if r.org and r.canDuty then rows[#rows+1]=opt('Započni dužnost organizacije',r.org.label,function()toggle('org');refresh()end) end
  if r.service then rows[#rows+1]=opt('Započni dužnost: '..O.services[r.service],'Civilni posao i isplata ostaju nepromijenjeni.',function()toggle('service');refresh()end) end
 end
 if r.voice then
  if r.onDuty and r.canRadio then rows[#rows+1]=opt('Interni radio',r.radio=='org' and 'Povezan' or 'Samo za ovlaštene članove na dužnosti.',function()radio('org');refresh()end) end
  if r.onDuty and r.canShared then rows[#rows+1]=opt('Radio državnih službi',r.radio=='shared' and 'Povezan' or 'Zajednički kanal MUP-a, pravosuđa, vlade, hitne i vatrogasaca.',function()radio('shared');refresh()end) end
  if r.radio then rows[#rows+1]=opt('Napusti radio',nil,function()radio('leave');refresh()end) end
 else rows[#rows+1]=opt('Glasovni radio nije dostupan','Potreban je pma-voice. /f nastavlja raditi.',nil) end
 if r.onDuty and r.mode=='org' and r.org and r.org.kind=='police' and GetResourceState('ub_police')=='started' then
  rows[#rows+1]=opt('Policijske provjere','Legitimisanje, dokumenti, pretres i hapšenje.',function()ExecuteCommand('mup')end)
 end
 if r.canPanic then rows[#rows+1]=opt('PANIC – pošalji lokaciju','Obavijesti MUP jedinice na dužnosti.',function()panic();refresh()end) end
 if r.org then
  local active=0;for _,m in ipairs(r.online or {})do if m.onDuty then active=active+1 end end
  rows[#rows+1]=opt('Online članovi',('%d online | %d na dužnosti'):format(#(r.online or {}),active),function()
   local a={};for _,m in ipairs(r.online or {})do a[#a+1]=opt(m.name,('%s | %s'):format(m.rank,m.onDuty and ('Na dužnosti '..duration(m.seconds)) or 'Van dužnosti'),nil) end
   if #a==0 then a[#a+1]=opt('Nema online članova',nil,nil) end
   a[#a+1]=opt('Nazad',nil,refresh);menu('online','Online članovi',a)
  end)
  rows[#rows+1]=opt('Interne obavijesti','Posljednjih 20 obavijesti.',function()
   local a={}
   if r.canNotice then a[#a+1]=opt('Objavi obavijest',nil,function()
    local v=U.inputDialog('Interna obavijest',{{type='input',label='Poruka',required=true,min=1,max=O.maxNotice}})
    if v and confirm('Objavi obavijest','Poslat će se online članovima i ostati u evidenciji.') then say(lib.callback.await('ub_core:server:orgOpsNotice',false,v[1])) end
    refresh()
   end) end
   for _,n in ipairs(r.notices or {})do a[#a+1]=opt(n.author_name..' | '..tostring(n.created_at),n.body,nil) end
   if #a==0 then a[#a+1]=opt('Nema obavijesti',nil,nil) end
   a[#a+1]=opt('Nazad',nil,refresh);menu('notices','Obavijesti',a)
  end)
  if r.canHistory then
   rows[#rows+1]=opt('Evidencija dužnosti','Posljednjih 40 smjena u organizaciji.',function()
    local a={};for _,s in ipairs(r.shifts or {})do a[#a+1]=opt(s.citizenid,('%s | %s | %s'):format(s.started_label or tostring(s.started_at),duration((tonumber(s.last_seen_at) or 0)-(tonumber(s.started_at) or 0)),s.ended_at and (s.end_reason or 'Završena') or 'Aktivna'),nil) end
    if #a==0 then a[#a+1]=opt('Nema smjena',nil,nil) end;a[#a+1]=opt('Nazad',nil,refresh);menu('shifts','Evidencija dužnosti',a)
   end)
   rows[#rows+1]=opt('Operativna historija','Objave, panic i izmjene prava.',function()
    local a={};for _,h in ipairs(r.history or {})do a[#a+1]=opt(h.action..' | '..h.actor,h.detail..' | '..tostring(h.created_at),nil) end
    if #a==0 then a[#a+1]=opt('Nema zapisa',nil,nil) end;a[#a+1]=opt('Nazad',nil,refresh);menu('history','Operativna historija',a)
   end)
  end
  if r.org.rank==10 then rows[#rows+1]=opt('Operativne dozvole i boja chata',nil,function()UBOrgOpsConfigMenu(r.org.id,refresh)end) end
 end
 if not r.org and not r.service and not r.onDuty then rows[#rows+1]=opt('Nemaš organizaciju ili posao hitne/vatrogasaca',nil,nil) end
 rows[#rows+1]=opt('Osvježi',nil,refresh)
 if back then rows[#rows+1]=opt('Nazad',nil,back) end
 menu('main','Dužnost i komunikacije',rows)
end
function UBOrgOpsConfigMenu(id,back)
 local r=lib.callback.await('ub_core:server:orgOpsConfigView',false,id)
 if not r or not r.ok then say(r);return end
 local function refresh()UBOrgOpsConfigMenu(id,back)end
 local function save(feature,val)
  say(lib.callback.await('ub_core:server:orgOpsConfigSet',false,{id=id,revision=r.org.revision,feature=feature,value=val}))
  refresh()
 end
 local rows={}
 rows[#rows+1]=opt('Boja /f chata',(O.colors[tonumber(r.settings.chat_color)+1] or O.colors[1]).label,function()
  local choices={};for i,c in ipairs(O.colors)do choices[#choices+1]={label=c.label,value=i-1} end
  local values=U.inputDialog('Boja organizacije',{{type='select',label='Boja',options=choices,default=tonumber(r.settings.chat_color),required=true}})
  if values and values[1]~=nil then save('color',values[1]) else refresh() end
 end)
 for _,f in ipairs(O.features)do
  if (not O.policeOnly(f) or r.org.kind=='police') and (f~='shared' or C.public[r.org.kind]) then
   local feature=f;local mask=tonumber(r.settings[f..'_mask']) or O.defaults[f]
   local names={}
   for _,rank in ipairs(r.ranks)do if (mask & (1 << (tonumber(rank.rank_no)-1)))~=0 then names[#names+1]=rank.label end end
   rows[#rows+1]=opt(O.labels[f],#names>0 and table.concat(names,', ') or 'Nijedan čin',function()
    local fields={}
    for _,rank in ipairs(r.ranks)do local n=tonumber(rank.rank_no);fields[#fields+1]={type='checkbox',label=n..' • '..rank.label,default=(mask & (1 << (n-1)))~=0} end
    local a=U.inputDialog(O.labels[feature],fields)
    if a and confirm('Sačuvaj dozvole','Samo označeni činovi će imati ovu dozvolu.') then
     local m=0;for i,rank in ipairs(r.ranks)do if a[i]==true then m=m | (1 << (tonumber(rank.rank_no)-1)) end end;save(feature,m)
    else refresh() end
   end)
  end
 end
 if back then rows[#rows+1]=opt('Nazad',nil,back) end
 menu('config',r.org.label..' | Operativne dozvole',rows)
end
RegisterCommand('sluzba',function()UBOrgOpsMenu()end,false)
RegisterCommand('duznost',function(_,args)
 local mode=args and args[1]
 if mode=='org' or mode=='service' then toggle(mode)
 else
  local r=lib.callback.await('ub_core:server:orgOpsView',false)
  if not r or not r.ok then say(r);return end
  if r.onDuty then toggle(r.mode)
  elseif r.org and r.canDuty and not r.service then toggle('org')
  elseif r.service and not r.canDuty then toggle('service')
  else UBOrgOpsMenu() end
 end
end,false)
RegisterCommand('orgradio',function(_,args)
 local mode=args and args[1]
 if mode=='org' or mode=='shared' or mode=='leave' then radio(mode) else UBOrgOpsMenu() end
end,false)
RegisterCommand('panic',panic,false)

-- Private, targeted server snapshots only. No broadcast/state bag containing unit positions.
local units,alerts={},{}
local lastUpdate=0
local gpsEnabled=false
local function remove(b)if b and DoesBlipExist(b) then RemoveBlip(b) end end
local function clear()
 for _,b in pairs(units)do remove(b) end;units={}
 for _,a in pairs(alerts)do remove(a.blip) end;alerts={}
 gpsEnabled=false
end
local function blipName(b,s)
 BeginTextCommandSetBlipName('STRING');AddTextComponentString(s);EndTextCommandSetBlipName(b)
end
RegisterNetEvent('ub_core:client:orgOpsGPS',function(packet)
 if type(packet)~='table' or packet.enabled~=true or type(packet.units)~='table' then clear();return end
 gpsEnabled=true;lastUpdate=GetGameTimer()
 local seen={}
 for _,v in ipairs(packet.units)do
  if type(v.id)=='number' and type(v.x)=='number' and type(v.y)=='number' and type(v.z)=='number' then
   seen[v.id]=true
   local b=units[v.id]
   if not b or not DoesBlipExist(b) then
    b=AddBlipForCoord(v.x,v.y,v.z);units[v.id]=b;SetBlipSprite(b,1);SetBlipColour(b,3);SetBlipScale(b,0.8);SetBlipAsShortRange(b,false)
   else SetBlipCoords(b,v.x,v.y,v.z) end
   SetBlipRotation(b,math.floor(tonumber(v.heading) or 0));blipName(b,('MUP | %s | %s'):format(v.rank or 'Član',v.name or 'Jedinica'))
  end
 end
 for id,b in pairs(units)do if not seen[id] then remove(b);units[id]=nil end end
end)
RegisterNetEvent('ub_core:client:orgOpsPanic',function(v)
 if type(v)~='table' or type(v.id)~='number' or type(v.x)~='number' or type(v.y)~='number' or type(v.z)~='number' then return end
 -- Server sends only to authorized MUP recipients; initial panic can precede first GPS tick.
 if alerts[v.id] then remove(alerts[v.id].blip) end
 local b=AddBlipForCoord(v.x,v.y,v.z)
 SetBlipSprite(b,161);SetBlipColour(b,1);SetBlipScale(b,1.25);SetBlipFlashes(b,true);SetBlipAsShortRange(b,false);blipName(b,'PANIC | '..(v.name or 'Jedinica'))
 alerts[v.id]={blip=b,untilTime=GetGameTimer()+60000}
 lib.notify({title='MUP | PANIC',description=(v.name or 'Jedinica')..' traži pojačanje!',type='error',duration=8000})
end)
RegisterNetEvent('ub_core:client:orgOpsReset',clear)
AddEventHandler('QBCore:Client:OnPlayerUnload',clear)
CreateThread(function()
 while true do Wait(1000)
  if gpsEnabled and GetGameTimer()-lastUpdate>15000 then clear() end
  for id,a in pairs(alerts)do if GetGameTimer()>=a.untilTime then remove(a.blip);alerts[id]=nil end end
 end
end)
AddEventHandler('onResourceStop',function(r)if r==GetCurrentResourceName() then clear() end end)
