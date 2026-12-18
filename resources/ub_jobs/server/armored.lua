-- G9: fictional cargo task only. The original job vehicle custody is never transferred.
local A=UBArmored
local tasks,attacks,orgAttacks,busy,rates,epochs={},{},{},{},{},{}
local queues,crewBySrc={},{}
local ready=false
local mapBusy=false
local function enabled()return ready and GetConvarInt('ub_armored_enabled',0)==1 end
local function player(s)local p=exports.qbx_core:GetPlayer(s);return p and p.PlayerData end
local function cid(s)local p=player(s);return p and p.citizenid end
local function same(s,id,ep)return id~=nil and cid(s)==id and (epochs[s] or 0)==ep end
local function int(v,l,h)return type(v)=='number' and v%1==0 and v>=l and v<=h end
local function name(v)return type(v)=='string' and #v>=3 and #v<=80 and not v:find('%c') and v:match('%S')~=nil end
local function bad(m)return {ok=false,message=m or 'Radnja nije potvrđena.'}end
local function good(m,r)r=r or {};r.ok=true;r.message=m;return r end
local function pos(s)
 local p=player(s);local m=p and p.metadata or {};local ped=GetPlayerPed(s)
 if not p or not ped or ped==0 or GetEntityHealth(ped)<=0 or m.isdead or m.inlaststand or GetPlayerRoutingBucket(s)~=0 then return nil end
 return GetEntityCoords(ped),ped
end
local function dist(a,b)
 if not a or not b then return math.huge end
 return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)
end
local function point(r)return {x=tonumber(r.x),y=tonumber(r.y),z=tonumber(r.z)}end
local function base()return JobsConfig.List[A.job].base end
local function notify(s,id,ep,m,kind)
 if same(s,id,ep) then TriggerClientEvent('ox_lib:notify',s,{title='UnitedBalkan | Blindirani transport',description=m,type=kind or 'inform'})end
end
local function free(s)
 return GetResourceState('ub_police')=='started' and exports.ub_police:IsPoliceJailed(s)==false and exports.ub_police:IsPoliceDetainee(s)==false
end
local function live(c)
 return tasks[c.src]==c and same(c.src,c.cid,c.epoch) and IsCurrentJobSession(c.src,A.job) and not IsServerPolice(c.src)
 and pos(c.src)~=nil and DoesEntityExist(c.vehicle) and NetworkGetNetworkIdFromEntity(c.vehicle)==c.net
 and GetEntityRoutingBucket(c.vehicle)==0 and IsPlayersJobVehicle(c.src,c.vehicle)
end
local function seated(c)
 local p,ped=pos(c.src)
 return p and live(c) and GetVehiclePedIsIn(ped,false)==c.vehicle and GetPedInVehicleSeat(c.vehicle,-1)==ped
end
local function at(c,p,r)return seated(c) and dist(GetEntityCoords(c.vehicle),p)<=r and GetEntitySpeed(c.vehicle)<1 end
local function travel(c)return c.driven>=A.minTravel and GetGameTimer()-c.travelStart>=A.minDriveSeconds*1000 end
local function licensed(c)
 return live(c) and CheckJobLicense(c.src,A.job)==true and free(c.src) and live(c)
end
local function criminal(s,id,ep)
 local p,ped=pos(s)
 if not p or GetVehiclePedIsIn(ped,false)~=0 or not same(s,id,ep) or not free(s) or exports.ub_core:CanTakeIllegalJob(s,false)~=true then return nil end
 local o,read=exports.ub_core:GetOrganizationByCid(id)
 if not read or not o or (o.kind~='gang' and o.kind~='mafia' and o.kind~='mc') or tonumber(o.enabled)~=1 then return nil end
 if (tonumber(exports.ub_core:GetPlayerLevelByCid(id)) or -1)<5 or exports.ub_core:IsOrganizationOnDuty(s,tonumber(o.id),'duty')~=true or not same(s,id,ep) then return nil end
 return tonumber(o.id)
end
local function taskView(c)
 local size=1+#(c.crew or {})
 return {stage=c.stage,label=c.route.label,cargo=c.cargo,value=c.value,coords=point(c.route),key=c.key,crewSize=size,payRate=A.payByCrew[size]}
end
local function memberLive(c,m,mustSit)
 if not m.eligible or not same(m.src,m.cid,m.epoch) or not IsCurrentJobSession(m.src,A.job) or IsServerPolice(m.src) then return false end
 local p,ped=pos(m.src);if not p then return false end
 if GetVehiclePedIsIn(ped,false)==c.vehicle and GetPedInVehicleSeat(c.vehicle,-1)~=ped then return true end
 return not mustSit and GetEntitySpeed(c.vehicle)<1 and GetVehiclePedIsIn(ped,false)==0 and dist(p,GetEntityCoords(c.vehicle))<=A.driverRange
end
local function memberPermit(c,m)
 return memberLive(c,m,true) and CheckJobLicense(m.src,A.job)==true and free(m.src) and memberLive(c,m,true)
end
local function queueValid(q)
 if not q or not same(q.driver,q.driverCid,q.driverEpoch) or not IsCurrentJobSession(q.driver,A.job) or not same(q.src,q.cid,q.epoch) or not IsCurrentJobSession(q.src,A.job) or GetGameTimer()>=q.expires or tasks[q.driver] or crewBySrc[q.driver] or crewBySrc[q.src] then return false end
 local p,ped=pos(q.src);local dp,dped=pos(q.driver)
 return p and dp and DoesEntityExist(q.vehicle) and IsPlayersJobVehicle(q.driver,q.vehicle) and GetPedInVehicleSeat(q.vehicle,-1)==dped and GetVehiclePedIsIn(ped,false)==q.vehicle and ped~=dped and GetEntitySpeed(q.vehicle)<1 and dist(GetEntityCoords(q.vehicle),base())<=A.baseRadius
end
local function queueList(s)
 local a={}
 for id,q in pairs(queues)do
  if not queueValid(q) then queues[id]=nil
  elseif q.driver==s then a[#a+1]=q end
 end
 table.sort(a,function(x,y)return x.src<y.src end)
 return a
end
local function loseMember(c,m,reason)
 if m.eligible then
  m.eligible=false
  notify(m.src,m.cid,m.epoch,reason or 'Nisi više aktivni član posade; nema naknade za ovu rutu.','error')
  notify(c.src,c.cid,c.epoch,'Član posade je napustio rutu; ugovorena tarifa se ne mijenja.','warning')
 end
end
local function crewPermits(c,all)
 local valid={}
 for i,m in ipairs(c.crew or {})do
  if memberPermit(c,m) then valid[i]=m.cid
  elseif all then return nil else loseMember(c,m)end
 end
 return valid
end
local function readReceipt(c)return MySQL.single.await('SELECT * FROM ub_armored_shipments WHERE request_key=? AND driver_cid=?',{c.key,c.cid})end
local function clearAttack(c,reason)
 local a=c.attack
 if not a then return end
 if attacks[a.src]==c then attacks[a.src]=nil end
 if orgAttacks[a.org]==c then orgAttacks[a.org]=nil end
 c.attack=nil
 if reason then notify(a.src,a.cid,a.epoch,reason,'error')end
end
local function clear(c,m)
 clearAttack(c)
 if tasks[c.src]==c then tasks[c.src]=nil end
 for _,member in ipairs(c.crew or {})do
  if crewBySrc[member.src]==c then crewBySrc[member.src]=nil end
  if same(member.src,member.cid,member.epoch) then
   TriggerClientEvent('ub_jobs:client:armoredEnded',member.src,c.key)
   if m then notify(member.src,member.cid,member.epoch,m)end
  end
 end
 if same(c.src,c.cid,c.epoch) then
  TriggerClientEvent('ub_jobs:client:armoredEnded',c.src,c.key)
  if m then notify(c.src,c.cid,c.epoch,m)end
 end
end
local function ended(c,r,crewRows)
 if r and r.status=='delivered' then notify(c.src,c.cid,c.epoch,('Dostavljeno. +$%d za payday (limit $%d).'):format(tonumber(r.driver_pay),(JobsConfig.List.bankar_transport.cap or 1900)),'success')
 elseif r and r.status=='robbed' then
  notify(c.src,c.cid,c.epoch,'Pošiljka je opljačkana. Za ovu rutu nema zarade.','error')
  local a=c.attack
  if a and a.cid==r.robber_cid and a.org==tonumber(r.robber_org) then notify(a.src,a.cid,a.epoch,('$%d u ilegalnoj kasi organizacije.'):format(tonumber(r.value_amount)),'success')end
 else notify(c.src,c.cid,c.epoch,'Ruta prekinuta. Nema zarade.','error')end
 for _,m in ipairs(c.crew or {})do
  local own
  for _,row in ipairs(crewRows or {})do if row.citizenid==m.cid then own=row;break end end
  if r and r.status=='delivered' and own and tonumber(own.qualified)==1 then notify(m.src,m.cid,m.epoch,('Dostavljeno. +$%d za payday (limit $%d).'):format(tonumber(own.pay_amount),(JobsConfig.List.bankar_transport.cap or 1900)),'success')
  elseif r and r.status=='robbed' then notify(m.src,m.cid,m.epoch,'Pošiljka je opljačkana. Nema zarade za posadu.','error')
  else notify(m.src,m.cid,m.epoch,'Nema potvrđene zarade za ovu rutu.','error')end
 end
 clear(c)
end
-- On uncertain SQL outcome do not replay settlement. Reconcile receipt, cancel only if still open.
local function reconcile(c)
 if tasks[c.src]~=c then return nil end
 local ok,r=pcall(readReceipt,c)
 if not ok then c.stage='review';return nil end
 if r and r.status=='in_transit' and c.reviewKind=='rob' and enabled() and live(c) and GetGameTimer()<c.expiry then
  clearAttack(c,'RP pljačka nije potvrđena.');c.stage='transit';c.reviewKind=nil
  notify(c.src,c.cid,c.epoch,'Pošiljka nije opljačkana. Nastavi rutu.');return r
 end
 if r and r.status=='in_transit' then
  local yes=pcall(MySQL.update.await,"UPDATE ub_armored_shipments s JOIN ub_armored_crew c ON c.request_key=s.request_key SET s.status='cancelled',s.finished_at=UNIX_TIMESTAMP(),c.active_slot=NULL WHERE s.request_key=? AND s.driver_cid=? AND s.status='in_transit'",{c.key,c.cid})
  if not yes then c.stage='review';return nil end
  ok,r=pcall(readReceipt,c)
  if not ok or r and r.status=='in_transit' then c.stage='review';return nil end
 end
 local rows
 if r and r.status=='delivered' then
  local yes;yes,rows=pcall(MySQL.query.await,'SELECT citizenid,qualified,pay_amount FROM ub_armored_crew WHERE request_key=?',{c.key})
  if not yes or type(rows)~='table' or #rows~=tonumber(r.crew_size) then c.stage='review';return nil end
 end
 ended(c,r,rows)
 return r or false
end
local function cancel(c)
 if tasks[c.src]~=c or c.stage=='settling' or c.stage=='review' or c.stage=='starting' then return false end
 if c.stage=='loading' then clear(c,'Utovar prekinut.');return true end
 c.stage='settling';reconcile(c);return true
end
function HasActiveArmored(s)return tasks[s]~=nil or crewBySrc[s]~=nil end
local function interrupt(s)
 queues[s]=nil
 for id,q in pairs(queues)do if q.driver==s then queues[id]=nil end end
 local held=crewBySrc[s]
 if held then
  if held.stage=='loading' then cancel(held)
  elseif held.stage~='settling' and held.stage~='review' then for _,m in ipairs(held.crew)do if m.src==s then loseMember(held,m)end end end
  if crewBySrc[s]==held then crewBySrc[s]=nil end
 end
 local c=tasks[s]
 if c then cancel(c)end
 c=attacks[s]
 if c and (c.stage=='robbery' or c.stage=='rob_check') then clearAttack(c,'RP radnja prekinuta.');c.stage='transit' end
end
local function guard(k,f,admin)
 lib.callback.register('ub_jobs:server:'..k,function(s,d)
  local id,ep=cid(s),epochs[s] or 0;local now=GetGameTimer();rates[s]=rates[s] or {}
  if not ready or not id or (not admin and not enabled()) or busy[id] or (rates[s][k] and now-rates[s][k]<600) then return bad('Sačekaj ili provjeri konfiguraciju.')end
  busy[id]=true;rates[s][k]=now
  local yes,r=pcall(f,s,id,ep,d)
  busy[id]=nil
  if not yes then
   print('[UB G9] '..tostring(r))
   local c=tasks[s] or attacks[s]
   if c and (c.stage=='settling' or c.stage=='starting') then c.stage='review' elseif c and (c.stage=='robbery' or c.stage=='rob_check') then clearAttack(c,'RP radnja prekinuta.');c.stage='transit' end
   return bad('Radnja nije potvrđena; provjeri stanje.')
  end
  return same(s,id,ep) and r or bad('Sesija promijenjena.')
 end)
end
local function progress(c,seconds,stage)
 local now=GetGameTimer();c.stage=stage;c.finish=now+seconds*1000;c.last=now;c.deadline=c.finish+A.progressGrace*1000
 return {duration=seconds*1000}
end
local function completed(c)
 local t=GetGameTimer()
 return t>=c.finish and t<=c.deadline and t-c.last<=2500
end
local function activeRoutes()
 return MySQL.query.await([[SELECT r.* FROM ub_armored_routes r WHERE r.enabled=1
 AND NOT EXISTS(SELECT 1 FROM ub_armored_shipments s WHERE s.route_id=r.id AND (s.status='in_transit' OR s.created_at+r.cooldown>UNIX_TIMESTAMP()))
 ORDER BY RAND() LIMIT 20]]) or {}
end
guard('armoredView',function(s,id,ep)
 if not IsCurrentJobSession(s,A.job) then return bad('Nisi zaposlen u blindiranom transportu.')end
 local c=tasks[s]
 local crew=crewBySrc[s];local q=queues[s]
 if crew then
  for _,m in ipairs(crew.crew)do if m.src==s and m.cid==id and m.epoch==ep then return good(nil,{role='crew',eligible=m.eligible,task=taskView(crew)})end end
  return bad('Prethodna sesija čeka provjeru.')
 end
 if q and queueValid(q) then return good(nil,{role='queued',driver=q.driver})end
 if c and (c.cid~=id or c.epoch~=ep) then return bad('Prethodna sesija čeka provjeru.')end
 if c then return good(nil,{role='driver',task=taskView(c)})end
 local p,ped=pos(s);local v=ped and GetVehiclePedIsIn(ped,false) or 0
 if v~=0 and GetPedInVehicleSeat(v,-1)~=ped then return good(nil,{role='passenger'})end
 local count=1+#queueList(s)
 return good(nil,{role='driver',crewSize=count,payRate=A.payByCrew[count]})
end)
guard('armoredJoin',function(s,id,ep)
 if tasks[s] or attacks[s] or crewBySrc[s] or not IsCurrentJobSession(s,A.job) or not free(s) or CheckJobLicense(s,A.job)~=true then return bad('Potreban je isti posao i važeća dozvola.')end
 local p,ped=pos(s);local v=ped and GetVehiclePedIsIn(ped,false) or 0
 if not p or v==0 or GetPedInVehicleSeat(v,-1)==ped or dist(GetEntityCoords(v),base())>A.baseRadius or GetEntitySpeed(v)>=1 then return bad('Sjedni kao putnik u službeni kamion u bazi.')end
 local d
 for _,x in ipairs(GetPlayers())do local src=tonumber(x);if src~=s and GetPlayerPed(src)==GetPedInVehicleSeat(v,-1) and IsCurrentJobSession(src,A.job) and IsPlayersJobVehicle(src,v) then d=src;break end end
 if not d or tasks[d] or queues[d] or crewBySrc[d] or not same(s,id,ep) then return bad('Vozač mora biti spreman za novu rutu.')end
 local prev=queues[s];if prev and queueValid(prev) then return bad('Već si u posadi.')end
 local q={src=s,cid=id,epoch=ep,driver=d,driverCid=cid(d),driverEpoch=epochs[d] or 0,vehicle=v,expires=GetGameTimer()+A.queueSeconds*1000}
 local count=MySQL.scalar.await("SELECT COUNT(*) FROM ub_armored_crew c JOIN ub_armored_shipments s ON s.request_key=c.request_key WHERE c.citizenid=? AND (c.active_slot=1 OR s.created_at+60>UNIX_TIMESTAMP())",{id})
 if tonumber(count)~=0 or not queueValid(q) or #queueList(d)>=A.maxCrew-1 then return bad('Posada je puna ili vozilo nije dostupno.')end
 queues[s]=q;notify(d,q.driverCid,q.driverEpoch,'Član posade je pristupio. Otvori /bankar za novi broj članova.')
 return good('Pridružio si se posadi. Sačekaj da vozač započne rutu.')
end)
guard('armoredLeave',function(s,id,ep)
 if queues[s] then queues[s]=nil;return good('Napustio si posadu.')end
 local c=crewBySrc[s]
 if not c or c.stage=='settling' or c.stage=='review' or c.stage=='starting' then return bad()end
 for _,m in ipairs(c.crew)do
  if m.src==s and m.cid==id and m.epoch==ep and m.eligible then
   if c.stage=='loading' then cancel(c)else loseMember(c,m);crewBySrc[s]=nil end
   return good('Napustio si rutu bez naknade.')
  end
 end
 return bad()
end)
guard('armoredLoadStart',function(s,id,ep)
 if tasks[s] or attacks[s] or crewBySrc[s] or queues[s] or not IsCurrentJobSession(s,A.job) or not free(s) or CheckJobLicense(s,A.job)~=true or not same(s,id,ep) then return bad('Provjeri posao, dozvolu i aktivne zadatke.')end
 local p,ped=pos(s);local v=ped and GetVehiclePedIsIn(ped,false) or 0
 if not p or v==0 or not IsPlayersJobVehicle(s,v) or GetPedInVehicleSeat(v,-1)~=ped or GetEntitySpeed(v)>=1 or dist(GetEntityCoords(v),base())>A.baseRadius then return bad('Zaustavi svoj službeni kamion u bazi posla.')end
 local count=MySQL.scalar.await("SELECT COUNT(*) FROM ub_armored_crew c JOIN ub_armored_shipments s ON s.request_key=c.request_key WHERE c.citizenid=? AND (c.active_slot=1 OR s.created_at+60>UNIX_TIMESTAMP())",{id})
 if tonumber(count)~=0 then return bad('Sačekaj prije nove pošiljke.')end
 local rows=activeRoutes();local r=rows[1]
 if not r then return bad('Nema slobodne aktivne rute. Pokušaj kasnije.')end
 local key=MySQL.scalar.await('SELECT UUID()')
 if type(key)~='string' or #key~=36 or not same(s,id,ep) or tasks[s] then return bad()end
 local crew=queueList(s)
 if #crew>A.maxCrew-1 then return bad('Posada je puna.')end
 local c={src=s,cid=id,epoch=ep,vehicle=v,net=NetworkGetNetworkIdFromEntity(v),route=r,key=key,driven=0,crew=crew}
 tasks[s]=c
 for _,m in ipairs(crew)do m.eligible=true;queues[m.src]=nil;crewBySrc[m.src]=c end
 if not at(c,base(),A.baseRadius) then clear(c);return bad()end
 for _,m in ipairs(crew)do if not memberLive(c,m,true) then clear(c);return bad('Posada nije spremna.')end end
 local a=progress(c,A.loadSeconds,'loading');a.task=taskView(c)
 return good('RP utovar započet.',a)
end)
guard('armoredLoadFinish',function(s,id,ep)
 local c=tasks[s]
 if not c or c.stage~='loading' or not completed(c) then return bad('Utovar još nije potvrđen.')end
 if not at(c,base(),A.baseRadius) or not licensed(c) or c.stage~='loading' or not at(c,base(),A.baseRadius) or not completed(c) then cancel(c);return bad('Utovar prekinut.')end
 local crew=crewPermits(c,true)
 if not crew or c.stage~='loading' or not at(c,base(),A.baseRadius) or not completed(c) then cancel(c);return bad('Posada nije spremna.')end
 for _,m in ipairs(c.crew)do if not memberLive(c,m,true) then cancel(c);return bad('Posada nije spremna.')end end
 c.stage='starting'
 pcall(MySQL.query.await,'CALL ub_armored_start(?,?,?,?,?,?)',{c.key,c.cid,c.route.id,c.route.revision,crew[1] or '',crew[2] or ''})
 local ok,r=pcall(readReceipt,c)
 if not ok then c.stage='review';return bad('Upis nije potvrđen.')end
 if not r or r.status~='in_transit' then ended(c,r);return bad('Ruta nije dostupna.')end
 if not enabled() or not at(c,base(),A.baseRadius) then c.stage='settling';reconcile(c);return bad('Sesija vozila promijenjena.')end
 if tonumber(r.crew_size)~=1+#c.crew or tonumber(r.pay_rate)~=A.payByCrew[1+#c.crew] then c.stage='settling';reconcile(c);return bad('Posada nije potvrđena.')end
 for _,m in ipairs(c.crew)do if not memberLive(c,m,true) then c.stage='settling';reconcile(c);return bad('Posada nije spremna.')end end
 c.cargo=r.cargo;c.value=tonumber(r.value_amount);c.stage='transit'
 c.travelStart=GetGameTimer();c.expiry=c.travelStart+A.missionSeconds*1000;c.prev=GetEntityCoords(c.vehicle)
 for _,m in ipairs(c.crew)do notify(m.src,m.cid,m.epoch,('Pošiljka započeta · tarifa $%d po članu.'):format(A.payByCrew[1+#c.crew]));TriggerClientEvent('ub_jobs:client:armoredCrewTask',m.src,taskView(c))end
 return good('Utovar završen. Prati GPS do odredišta.',{task=taskView(c)})
end)
guard('armoredUnloadStart',function(s)
 local c=tasks[s]
 if not c or c.stage~='transit' or not travel(c) or not at(c,point(c.route),A.destRadius) or not licensed(c) or c.stage~='transit' or not at(c,point(c.route),A.destRadius) then return bad('Dovezi pošiljku i zaustavi kamion na odredištu.')end
 return good('RP istovar započet.',progress(c,A.unloadSeconds,'unloading'))
end)
guard('armoredUnloadFinish',function(s)
 local c=tasks[s]
 if not c or c.stage~='unloading' or not completed(c) then return bad('Istovar još nije potvrđen.')end
 if not at(c,point(c.route),A.destRadius) or not licensed(c) or c.stage~='unloading' or not at(c,point(c.route),A.destRadius) or not completed(c) then cancel(c);return bad('Istovar prekinut.')end
 local crew=crewPermits(c,false)
 if c.stage~='unloading' or not at(c,point(c.route),A.destRadius) or not completed(c) then cancel(c);return bad('Istovar prekinut.')end
 -- Recheck after async licence/police reads before accepting the immutable crew payout.
 for i,m in ipairs(c.crew)do if crew[i] and not memberLive(c,m,true) then crew[i]=nil;loseMember(c,m)end end
 c.stage='settling'
 pcall(MySQL.query.await,'CALL ub_armored_deliver(?,?,?,?)',{c.key,c.cid,crew[1] or '',crew[2] or ''})
 local r=reconcile(c)
 return r and r.status=='delivered' and good(('+$%d za payday.'):format(tonumber(r.driver_pay))) or bad('Nema potvrđene isplate.')
end)
guard('armoredCancel',function(s)
 local c=tasks[s]
 if not c or c.stage=='robbery' or c.stage=='rob_check' then return bad('Ne možeš prekinuti aktivnu RP pljačku.')end
 return cancel(c) and good('Ruta prekinuta.') or bad()
end)
local function robberyAt(c,a)
 if not live(c) or c.cargo~='cash' or not travel(c) then return false end
 local p,ped=pos(a.src);local d=pos(c.src)
 local v=GetEntityCoords(c.vehicle)
 return p and same(a.src,a.cid,a.epoch) and GetVehiclePedIsIn(ped,false)==0 and GetEntitySpeed(c.vehicle)<1
 and dist(p,v)<=A.robRange and dist(d,v)<=A.driverRange and dist(v,base())>A.minTravel
end
guard('armoredRobStart',function(s,id,ep)
 if tasks[s] or attacks[s] or crewBySrc[s] or queues[s] then return bad('Već imaš aktivan zadatak.')end
 local o=criminal(s,id,ep);if not o or orgAttacks[o] then return bad('Potreban je level 5 i kriminalna organizacija na dužnosti.')end
 local a={src=s,cid=id,epoch=ep,org=o};local c,nearest
 for _,v in pairs(tasks)do
  if v.stage=='transit' and not v.attempted and v.cid~=id and robberyAt(v,a) then
   local n=dist(pos(s),GetEntityCoords(v.vehicle));if not nearest or n<nearest then c,nearest=v,n end
  end
 end
 if not c then return bad('Nema dostupne novčane pošiljke u blizini.')end
 local victim,read=exports.ub_core:GetOrganizationByCid(c.cid)
 if not read or victim and tonumber(victim.id)==o then return bad('Pošiljka tvoje organizacije nije meta.')end
 for _,m in ipairs(c.crew or {})do
  local org,ok=exports.ub_core:GetOrganizationByCid(m.cid)
  if m.cid==id or not ok or org and tonumber(org.id)==o then return bad('Pošiljka tvoje organizacije nije meta.')end
 end
 local count=MySQL.scalar.await('SELECT COUNT(*) FROM ub_armored_shipments WHERE robber_org=? AND finished_at>UNIX_TIMESTAMP()-3600',{o})
 if not read or victim and tonumber(victim.id)==o or tonumber(count)~=0 or orgAttacks[o] or c.stage~='transit' or c.attempted or not robberyAt(c,a) or criminal(s,id,ep)~=o then return bad('Pošiljka nije dostupna ili je organizacija na čekanju.')end
 if not robberyAt(c,a) or c.stage~='transit' or c.attempted or orgAttacks[o] then return bad()end
 c.stage='rob_check';c.attack=a;attacks[s]=c;orgAttacks[o]=c
 local yes,dispatched=pcall(function()return exports.ub_police:CreateCrimeDispatch(s,'armored_robbery',c.key)end)
 if tasks[c.src]~=c or c.stage~='rob_check' then return bad()end
 if not yes or dispatched~=true then clearAttack(c);c.stage='transit';return bad('Dojava MUP-u nije potvrđena.')end
 c.attempted=true
 if not robberyAt(c,a) then clearAttack(c);c.stage='transit';return bad('RP radnja prekinuta.')end
 notify(c.src,c.cid,c.epoch,'Tvoja novčana pošiljka je meta RP pljačke!','warning')
 return good('RP radnja započeta. MUP je obaviješten.',progress(c,A.robSeconds,'robbery'))
end)
guard('armoredRobFinish',function(s,id,ep)
 local c=attacks[s];local a=c and c.attack
 if not c or c.stage~='robbery' or not a or a.cid~=id or a.epoch~=ep or not completed(c) then return bad('RP radnja još nije potvrđena.')end
 if not robberyAt(c,a) or criminal(s,id,ep)~=a.org or not licensed(c) or c.stage~='robbery' or not robberyAt(c,a) or not completed(c) then
  if c.stage=='robbery' then clearAttack(c);c.stage='transit' end
  return bad('RP radnja prekinuta.')
 end
 c.stage='settling';c.reviewKind='rob'
 pcall(MySQL.query.await,'CALL ub_armored_rob(?,?,?)',{c.key,a.org,a.cid})
 local r=reconcile(c)
 return r and r.status=='robbed' and good(('$%d u ilegalnoj kasi organizacije.'):format(tonumber(r.value_amount))) or bad('Nema potvrđene isplate.')
end)
guard('armoredRobCancel',function(s)
 local c=attacks[s]
 if not c or c.stage~='robbery' then return bad()end
 clearAttack(c);c.stage='transit';return good('RP radnja prekinuta.')
end)
local function head(s,id,ep)return same(s,id,ep) and (IsPlayerAceAllowed(s,'ub.org.head') or IsPlayerAceAllowed(s,'ub.admin.head'))end
local function params(d)
 return name(d.label) and int(d.cashChance,0,100) and int(d.minValue,1000,15000) and int(d.maxValue,d.minValue,15000) and int(d.cooldown,60,3600)
end
local function mapPos(s)
 local p,ped=pos(s)
 if p and dist(p,base())<20000 and GetVehiclePedIsIn(ped,false)==0 and dist(p,base())>=A.minDistance then return p end
end
guard('armoredMapList',function(s,id,ep)
 if not head(s,id,ep) then return bad('Samo glavni admin.')end
 return good(nil,{rows=MySQL.query.await('SELECT * FROM ub_armored_routes ORDER BY id LIMIT 20') or {}})
end,true)
local function mapWrite(s,id,ep,d)
 if not head(s,id,ep) or type(d)~='table' then return bad()end
 if d.action=='new' then
  local p=mapPos(s)
  if not p or not params(d) or tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM ub_armored_routes'))>=A.maxRoutes or not head(s,id,ep) then return bad('Provjeri postavke i lokaciju udaljenu najmanje 250 m od baze.')end
  local rid=MySQL.insert.await('INSERT INTO ub_armored_routes(label,x,y,z,cash_chance,min_value,max_value,cooldown) VALUES(?,?,?,?,?,?,?,?)',{d.label,p.x,p.y,p.z,d.cashChance,d.minValue,d.maxValue,d.cooldown})
  return rid and good('Ruta mapirana, još neaktivna.') or bad()
 end
 if not int(d.id,1,2147483647) or not int(d.revision,1,9007199254740991) then return bad()end
 local suffix=' WHERE id=? AND revision=? AND NOT EXISTS(SELECT 1 FROM ub_armored_shipments WHERE active_route=?)'
 local n
 if d.action=='enabled' and int(d.enabled,0,1) then
  n=MySQL.update.await('UPDATE ub_armored_routes SET enabled=?,revision=revision+1'..suffix,{d.enabled,d.id,d.revision,d.id})
 elseif d.action=='settings' and params(d) then
  n=MySQL.update.await('UPDATE ub_armored_routes SET label=?,cash_chance=?,min_value=?,max_value=?,cooldown=?,revision=revision+1'..suffix..' AND enabled=0',{d.label,d.cashChance,d.minValue,d.maxValue,d.cooldown,d.id,d.revision,d.id})
 elseif d.action=='map' then
  local p=mapPos(s);if not p then return bad('Mapiraj pješke najmanje 250 m od baze.')end
  n=MySQL.update.await('UPDATE ub_armored_routes SET x=?,y=?,z=?,revision=revision+1'..suffix..' AND enabled=0',{p.x,p.y,p.z,d.id,d.revision,d.id})
 end
 return n==1 and good('Ruta ažurirana.') or bad('Ruta je aktivna, zauzeta ili je revizija promijenjena.')
end
guard('armoredMapWrite',function(s,id,ep,d)
 if mapBusy then return bad('Druga izmjena je u toku.')end
 mapBusy=true;local ok,r=pcall(mapWrite,s,id,ep,d);mapBusy=false
 return ok and r or bad()
end,true)
CreateThread(function()
 while not ready do
  local ok,n=pcall(MySQL.scalar.await,"SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME IN('ub_armored_start','ub_armored_deliver','ub_armored_rob')")
  if ok and tonumber(n)==3 then ready=pcall(MySQL.update.await,"UPDATE ub_armored_shipments s JOIN ub_armored_crew c ON c.request_key=s.request_key SET s.status='cancelled',s.finished_at=UNIX_TIMESTAMP(),c.active_slot=NULL WHERE s.status='in_transit'")end
  if not ready then Wait(5000)end
 end
 while true do
  Wait(750)
  local now=GetGameTimer()
  for id,q in pairs(queues)do if not queueValid(q) then queues[id]=nil end end
  for _,c in pairs(tasks)do
   if c.stage=='review' then c.stage='settling';reconcile(c)
   elseif c.stage~='settling' and c.stage~='starting' then
    local crewLost=false
    for _,m in ipairs(c.crew or {})do
     if m.eligible and not memberLive(c,m,c.stage=='loading') then
      if c.stage=='loading' then crewLost=true else loseMember(c,m)end
     end
    end
    if crewLost or not enabled() or not live(c) or c.expiry and now>=c.expiry then cancel(c)
    elseif c.stage=='loading' or c.stage=='unloading' then
     local p,r=c.stage=='loading' and base() or point(c.route),c.stage=='loading' and A.baseRadius or A.destRadius
     if now>c.deadline or now-c.last>2500 or not at(c,p,r) then cancel(c)else c.last=now end
    elseif c.stage=='robbery' then
     if now>c.deadline or now-c.last>2500 or not c.attack or not robberyAt(c,c.attack) then clearAttack(c,'RP radnja prekinuta.');c.stage='transit' else c.last=now end
    elseif c.stage=='transit' then
     local p=GetEntityCoords(c.vehicle);local delta=dist(p,c.prev)
     if seated(c) and GetEntitySpeed(c.vehicle)>0.5 and delta<=100 then c.driven=c.driven+delta end
     c.prev=p
    end
   end
  end
 end
end)
AddEventHandler('ub_jobs:server:jobEnded',interrupt)
AddEventHandler('playerDropped',function()local s=source;epochs[s]=(epochs[s] or 0)+1;rates[s]=nil;interrupt(s)end)
