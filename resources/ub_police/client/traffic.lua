-- G6.5 shared NUI. Only a network identifier/selected RP reason leave the client.
local U,C=UBUI,UBPolice.traffic
local busy=false
local function notify(r)lib.notify({title='UnitedBalkan | MUP',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})end
local function call(n,d)
 if busy then return nil end
 busy=true;local ok,r=pcall(lib.callback.await,'ub_police:server:'..n,false,d);busy=false
 if not ok or not r or not r.ok then notify(ok and r or nil);return nil end
 return r
end
local function opt(t,d,f)return {title=t,description=d,onSelect=f}end
local function show(id,title,rows)U.registerContext({id='ub_police_'..id,title='UnitedBalkan | '..title,options=rows});U.showContext('ub_police_'..id)end
local function net(range)
 -- Select the vehicle in front of the player (radar aim), then nearest within range.
 local p=PlayerPedId();local pos=GetEntityCoords(p);local target=GetOffsetFromEntityInWorldCoords(p,0.0,range,0.0)
 local ray=StartShapeTestLosProbe(pos.x,pos.y,pos.z+0.6,target.x,target.y,target.z+0.6,2,p,7)
 local entity
 for i=1,20 do local state,hit,_,_,v=GetShapeTestResult(ray);if state==2 then if (hit==1 or hit==true) and v~=0 and IsEntityAVehicle(v) then entity=v end;break end;Wait(0)end
 if not entity and range<=C.range then entity=lib.getClosestVehicle(pos,range,false)end
 return entity and NetworkGetEntityIsNetworked(entity) and NetworkGetNetworkIdFromEntity(entity) or nil
end
local function why(title)
 return U.inputDialog(title,{{type='input',label='RP razlog',required=true,min=5,max=120}})
end
local function plate()
 local n=net(C.range);if not n then return notify({message='Nema zaustavljenog vozila u blizini.'})end
 local f=why('Provjera tablica');if not f then return end
 local r=call('trafficPlate',{net=n,reason=f[1]});if not r then return end
 local v=r.vehicle
 local rows={opt('Tablice: '..v.plate,v.verified and 'Potvrđeno privatno vozilo' or v.service and 'Službeno vozilo' or 'Nije potvrđeno u privatnom registru',nil)}
 if v.verified then
  rows[#rows+1]=opt('Vlasnik: '..v.ownerName,v.model,nil)
  rows[#rows+1]=opt(v.registered and 'Registracija važeća' or 'Registracija nije važeća',nil,nil)
  rows[#rows+1]=opt(v.insured and 'Osiguranje važeće' or 'Nema važećeg osiguranja',nil,nil)
  rows[#rows+1]=opt(v.stolenId and ('PRIJAVLJENA KRAĐA #'..v.stolenId) or 'Nema aktivne prijave krađe','Prijava nije automatska presuda.',nil)
 end
 show('traffic_plate','Provjera vozila',rows)
end
local function search(kind)
 local n=net(C.range);if not n then return notify({message='Nema vozila u blizini.'})end
 local f=why(kind=='trunk' and 'Pretres gepeka' or 'Pretres pretinca');if not f then return end
 local q=call('trafficSearchStart',{net=n,reason=f[1],kind=kind});if not q then return end
 local done=lib.progressCircle({duration=q.duration,label='Policijski pregled vozila',position='bottom',canCancel=true,disable={move=true,car=true,combat=true}})
 if not done then Wait(C.requestCooldownMs);call('trafficSearchCancel');return end
 local r=call('trafficSearchFinish');if not r then return end
 local rows={}
 for _,x in ipairs(r.items or {})do rows[#rows+1]=opt(x.label..' ×'..x.count,x.flagged and 'Za dodatnu provjeru' or x.accessory and 'Dodatak u pretincu' or nil,nil)end
 if #rows==0 then rows[1]=opt('Nema evidentiranih predmeta.',nil,nil)end
 show('traffic_search','Rezultat pretresa #'..r.id,rows)
end
local function radar()
 local opts={};for _,l in ipairs(C.speedLimits)do opts[#opts+1]={label=l..' km/h',value=tostring(l)}end
 local f=U.inputDialog('Radar',{{type='select',label='Ograničenje na RP znaku',options=opts,required=true}});if not f then return end
 local n=net(C.radarRange);if not n then return notify({message='Usmjeri se prema vozilu u dometu radara.'})end
 local r=call('trafficRadar',{net=n,limit=tonumber(f[1])});if not r then return end
 local code=({minor_speed='Manje prekoračenje',major_speed='Veliko prekoračenje',none='Unutar tolerancije'})[r.suggested]
 show('traffic_radar','Radar #'..r.id,{opt(r.plate..' | '..r.speed..' km/h','Ograničenje: '..r.limit..' km/h | Prekoračenje: '..r.excess..' km/h',nil),opt(code,'Kazna se izdaje posebno nakon kontrole identiteta.',nil)})
end
local function stolen()
 local r=call('vehicleTheftList');if not r then return end
 local rows={};for _,x in ipairs(r.rows or {})do rows[#rows+1]=opt('#'..x.id..' | '..x.plate,x.reason,nil)end
 if #rows==0 then rows[1]=opt('Nema aktivnih prijava.',nil,nil)end
 show('traffic_stolen','Prijavljena ukradena vozila',rows)
end
local function report()
 local f=U.inputDialog('Prijavi krađu vozila',{{type='input',label='Tvoje registarske tablice',min=1,max=32,required=true},{type='input',label='RP razlog',min=5,max=120,required=true}})
 if not f then return end;local r=call('vehicleTheftReport',{plate=f[1],reason=f[2]});if r then notify(r)end
end
local function myReports()
 local r=call('vehicleTheftMine');if not r then return end
 local rows={opt('Nova prijava',nil,report)}
 for _,x in ipairs(r.rows or {})do rows[#rows+1]=opt(x.plate..' | Povuci prijavu',x.reason,function()
  if U.alertDialog({header='Povuci prijavu',content=x.plate,cancel=true})=='confirm' then local q=call('vehicleTheftWithdraw',tonumber(x.id));if q then notify(q)end end
 end)end
 show('traffic_owner_reports','Moja vozila – prijave krađe',rows)
end
local function tow()
 local n=net(C.range);if not n then return notify({message='Zaustavi vozilo i priđi mu.'})end
 local f=why('Pozovi šlep službu');if not f then return end
 if U.alertDialog({header='Potvrdi zahtjev',content='Prazno privatno vozilo bit će ponuđeno ovlaštenoj šlep službi.',cancel=true})~='confirm' then return end
 local ok,r=pcall(lib.callback.await,'ub_vehicles:server:policeTowRequest',false,n,f[1]);notify(ok and r or nil)
end
local function myTows()
 local r=lib.callback.await('ub_vehicles:server:policeTowMine',false);if not r or not r.ok then return notify(r)end
 local rows={}
 for _,q in ipairs(r.rows or {})do
  local id=tonumber(q.id);rows[#rows+1]=opt(('#%s | %s | %s'):format(id,q.plate,q.status),q.reason,(q.status=='open' or q.status=='assigned') and function()
   if U.alertDialog({header='Otkaži zahtjev',content=q.plate,cancel=true})=='confirm' then notify(lib.callback.await('ub_vehicles:server:policeTowCancel',false,id))end
  end or nil)
 end
 if #rows==0 then rows[1]=opt('Nema aktivnih zahtjeva.',nil,nil)end
 show('traffic_tows','Moji šlep zahtjevi',rows)
end
function UBPoliceTrafficMenu(permissions)
 local rows={};for _,f in ipairs(permissions or {})do
  if f=='traffic' then rows[#rows+1]=opt('Provjera tablica',nil,plate);rows[#rows+1]=opt('Prijavljena ukradena vozila',nil,stolen)
  elseif f=='vehicle_search' then rows[#rows+1]=opt('Pretres gepeka',nil,function()search('trunk')end);rows[#rows+1]=opt('Pretres pretinca',nil,function()search('glovebox')end)
  elseif f=='radar' then rows[#rows+1]=opt('Radar','Usmjeri se prema vozilu.',radar)
  elseif f=='impound' then rows[#rows+1]=opt('Pozovi šlep',nil,tow);rows[#rows+1]=opt('Moji šlep zahtjevi',nil,myTows);rows[#rows+1]=opt('Direktna zapljena',nil,function()ExecuteCommand('zaplijeni')end)end
 end;show('traffic','Saobraćajna policija',rows)
end
RegisterCommand('tablice',plate,false)
RegisterCommand('pretresgepeka',function()search('trunk')end,false)
RegisterCommand('pretrespretinca',function()search('glovebox')end,false)
RegisterCommand('radar',radar,false)
RegisterCommand('ukradenavozila',stolen,false)
RegisterCommand('prijavikradju',report,false)
RegisterCommand('mojeprijave',myReports,false)
RegisterCommand('pozovislep',tow,false)
