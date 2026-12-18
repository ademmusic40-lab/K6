-- H: server-owned multi-stage civil job sessions; clients animate, never choose money or entities.
local H=UBCivilWork
local sessions,reserved,epochs,busy,rates,retired={},{},{},{},{},{}
local ready=false
local function enabled()return ready and GetConvarInt('ub_civil_work_enabled',0)==1 end
local function player(s)local p=exports.qbx_core:GetPlayer(s);return p and p.PlayerData end
local function cid(s)local p=player(s);return p and p.citizenid end
local function same(s,a,e)return a and cid(s)==a and (epochs[s] or 0)==e end
local function bad(m)return {ok=false,message=m or 'Radnja nije potvrđena.'}end
local function good(m,r)r=r or {};r.ok=true;r.message=m;return r end
local function int(n,l,h)return type(n)=='number' and n%1==0 and n>=l and n<=h end
local function clean(s)return type(s)=='string' and #s>=3 and #s<=80 and not s:find('%c') and s:match('%S')~=nil end
local function pos(s)
 local p=player(s);local m=p and p.metadata or {};local ped=GetPlayerPed(s)
 if not p or ped==0 or GetEntityHealth(ped)<=0 or m.isdead or m.inlaststand or GetPlayerRoutingBucket(s)~=0 then return nil end
 return GetEntityCoords(ped),ped
end
local function dist(p,q)if not p or not q then return math.huge end;return math.sqrt((p.x-q.x)^2+(p.y-q.y)^2+(p.z-q.z)^2)end
local function point(r,k)
 local x,y,z,w=tonumber(r[k..'x']),tonumber(r[k..'y']),tonumber(r[k..'z']),tonumber(r[k..'w'])
 if not x or not y or not z or not w then return nil end
 return {x=x,y=y,z=z,w=w}
end
local function free(s)return GetResourceState('ub_police')=='started' and exports.ub_police:IsPoliceJailed(s)==false and exports.ub_police:IsPoliceDetainee(s)==false end
local function baseValid(c)
 return sessions[c.src]==c and same(c.src,c.cid,c.epoch) and IsCurrentJobSession(c.src,c.job) and not IsServerPolice(c.src) and pos(c.src)~=nil
 and (not c.vehicle or DoesEntityExist(c.vehicle) and NetworkGetNetworkIdFromEntity(c.vehicle)==c.net and GetEntityRoutingBucket(c.vehicle)==0 and IsPlayersJobVehicle(c.src,c.vehicle))
end
local function licensed(c)return baseValid(c) and CheckJobLicense(c.src,c.job)==true and free(c.src) and baseValid(c)end
local function driver(c)
 local p,ped=pos(c.src);return p and c.vehicle and GetVehiclePedIsIn(ped,false)==c.vehicle and GetPedInVehicleSeat(c.vehicle,-1)==ped
end
local function targetExists(t)return t and DoesEntityExist(t.entity) and NetworkGetNetworkIdFromEntity(t.entity)==t.net and GetEntityModel(t.entity)==t.hash and GetEntityRoutingBucket(t.entity)==0 end
local function removeTarget(c)
 local t=c.target
 if t and targetExists(t) then
  if t.kind=='vehicle' and FleetOccupied(t.entity) then retired[t.entity]=t
  else DeleteEntity(t.entity)end
 end
 c.target=nil
end
function IsCivilNpcVehicle(v)
 if retired[v] and targetExists(retired[v]) then return true end
 for _,c in pairs(sessions)do if c.target and c.target.kind=='vehicle' and c.target.entity==v and targetExists(c.target) then return true end end
 return false
end
local function cargo(c,n)
 c.cargo=n
 if c.vehicle and DoesEntityExist(c.vehicle) and NetworkGetNetworkIdFromEntity(c.vehicle)==c.net then
  Entity(c.vehicle).state:set('ubCivilCargo',n>0 and c.def.cargo and {kind=c.def.cargo,count=math.min(n,4),key=c.key} or false,true)
 end
end
local function tell(c,msg,kind)
 if same(c.src,c.cid,c.epoch) then TriggerClientEvent('ox_lib:notify',c.src,{title=JobsConfig.List[c.job].label,description=msg,type=kind or 'inform'})end
end
local function close(c,msg)
 if sessions[c.src]~=c then return end
 sessions[c.src]=nil
 if reserved[c.route.id]==c then reserved[c.route.id]=nil end
 removeTarget(c);cargo(c,0)
 if same(c.src,c.cid,c.epoch) then TriggerClientEvent('ub_jobs:client:civilEnded',c.src,c.key);if msg then tell(c,msg,'error')end end
end
function HasCivilWork(s)return sessions[s]~=nil end
local function view(c)
 local st=c.def.steps[c.index];local p=point(c.route,st.point)
 return {key=c.key,job=c.job,route=c.route.label,step=c.index,total=#c.def.steps,label=st.label,coords=p,fish=c.fish or 0,rare=c.bonus or 0,
  duration=st.seconds*1000,op=st.op,vehicle=c.net,mode=st.mode,active=c.started~=nil,scenario=st.scenario}
end
local function stepAt(c,st)
 if not baseValid(c) then return false end
 local p,ped=pos(c.src);local q=point(c.route,st.point)
 if not p or not q then return false end
 if st.mode=='park' then
  local r=c.def.aircraft and 14 or 9
  if not driver(c) or GetEntitySpeed(c.vehicle)>1.0 or dist(GetEntityCoords(c.vehicle),q)>r or math.abs(GetEntityCoords(c.vehicle).z-q.z)>(c.def.aircraft and 6 or 5) then return false end
 else
  if GetVehiclePedIsIn(ped,false)~=0 or dist(p,q)>6 then return false end
  if c.vehicle and (GetEntitySpeed(c.vehicle)>1 or dist(GetEntityCoords(c.vehicle),q)>18) then return false end
 end
 return true
end
local function distanceReady(c,st)
 if not c.vehicle then return true end
 local d=dist(c.lastPoint,point(c.route,st.point))
 if d<50 then return true end
 return c.driven>=math.min(100,d*0.4) and GetGameTimer()-c.lastDone>=4000
end
local function spawn(c,st)
 if not st.kind then return true end
 if c.target then return false end
 local q=point(c.route,st.point);if not q then return false end
 local model=joaat(st.model);local ent
 if st.kind=='object' then
  ent=CreateObjectNoOffset(model,q.x,q.y,q.z,true,true,false)
 elseif st.kind=='ped' then
  ent=CreatePed(st.model=='a_c_deer' and 28 or 4,model,q.x+2,q.y,q.z,q.w,true,true)
 elseif st.kind=='vehicle' then
  for _,v in ipairs(GetAllVehicles())do if dist(GetEntityCoords(v),q)<4 then return false end end
  ent=CreateVehicleServerSetter(model,'automobile',q.x,q.y,q.z,q.w)
 end
 if not ent or ent==0 then return false end
 for _=1,20 do if DoesEntityExist(ent) and NetworkGetNetworkIdFromEntity(ent)~=0 then break end;Wait(100)end
 if sessions[c.src]~=c or not DoesEntityExist(ent) or NetworkGetNetworkIdFromEntity(ent)==0 or GetEntityModel(ent)~=model then
  if DoesEntityExist(ent) then DeleteEntity(ent)end;return false
 end
 SetEntityOrphanMode(ent,2)
 c.target={entity=ent,net=NetworkGetNetworkIdFromEntity(ent),kind=st.kind,hash=model,point=q}
 if st.kind=='vehicle' then
  pcall(SetVehicleDoorsLocked,ent,2);pcall(SetVehicleEngineOn,ent,false,true,true)
  Entity(ent).state:set('ubServiceVehicle',true,true);Entity(ent).state:set('ubServiceDriver',0,true);Entity(ent).state:set('ubNpcMechanic',true,true)
 else pcall(FreezeEntityPosition,ent,true);pcall(SetEntityHeading,ent,q.w)end
 return targetExists(c.target)
end
local function passenger(c)
 local t=c.target
 return targetExists(t) and t.kind=='ped' and GetEntityHealth(t.entity)>0 and GetVehiclePedIsIn(t.entity,false)==c.vehicle and GetPedInVehicleSeat(c.vehicle,-1)~=t.entity
end
local function targetAt(c,st,finish)
 local t=c.target
 if not t then return not st.kind and st.op~='board' and st.op~='alight' and st.op~='tow' and st.op~='towDrop' and st.op~='hunt' end
 if not targetExists(t) then return false end
 local ep=GetEntityCoords(t.entity)
 if t.kind=='ped' and GetEntityHealth(t.entity)<=0 then return false end
 if st.op=='board' then return finish and passenger(c) or (not finish and dist(ep,GetEntityCoords(c.vehicle))<=18)
 elseif st.op=='alight' then
  return not finish and dist(ep,GetEntityCoords(c.vehicle))<=18 or finish and GetVehiclePedIsIn(t.entity,false)==0 and dist(ep,point(c.route,st.point))<=20
 elseif st.op=='tow' or st.op=='towDrop' then
  if FleetOccupied(t.entity) then return false end
  if st.op=='tow' and not finish then return dist(ep,GetEntityCoords(c.vehicle))<=18 end
  if dist(ep,GetEntityCoords(c.vehicle))>8 then return false end
  if st.op=='tow' and finish and type(GetEntityAttachedTo)=='function' then local ok,v=pcall(GetEntityAttachedTo,t.entity);if ok and v~=c.vehicle then return false end end
  return true
 end
 if t.kind=='vehicle' and FleetOccupied(t.entity) then return false end
 return dist(ep,t.point)<=5
end
local function complete(c)
 if sessions[c.src]~=c or c.settling then return bad()end
 c.settling=true
 local units=c.def.fishing and c.fish or 1
 if not int(units,1,7) then close(c);return bad()end
 pcall(MySQL.query.await,'CALL ub_civil_work_finish(?,?,?,?,?,?,?)',{c.key,c.cid,c.job,c.route.id,c.route.revision,units,c.bonus or 0})
 local yes,r=pcall(MySQL.single.await,'SELECT normal_pay,bonus_pay FROM ub_civil_work_receipts WHERE request_key=? AND citizenid=?',{c.key,c.cid})
 if not yes or not r then close(c);return bad('Isplata nije potvrđena. Provjeri evidenciju; zadatak se ne ponavlja.')end
 local n,b=tonumber(r.normal_pay),tonumber(r.bonus_pay)
 if n>0 and c.def.customer and same(c.src,c.cid,c.epoch) and math.random(100)<=JobsConfig.List[c.job].tipChance then
  local tip=math.random(2,20)
  local ok,result=pcall(function()return exports.ub_core:CreditClassifiedCash(c.src,tip,'ub-h-npc-tip','legal',c.cid)end)
  if ok and result==true then tell(c,'Napojnica +$'..tip..' u gotovini.','success')end
 end
 close(c)
 return good(('$%d za payday%s (limit $%d bez bonusa).'):format(n,b>0 and (' + rijetki ulov $'..b) or '',JobsConfig.List[c.job].cap),{paid=n,bonus=b,done=true})
end
local function guard(k,f,admin)
 lib.callback.register('ub_jobs:server:'..k,function(s,d)
  local a,e=cid(s),epochs[s] or 0;local now=GetGameTimer()
  rates[s]=rates[s] or {}
  if not ready or not a or (not admin and not enabled()) or busy[a] or rates[s][k] and now-rates[s][k]<500 then return bad('Sačekaj ili provjeri konfiguraciju.')end
  rates[s][k]=now;busy[a]=true
  local ok,r=pcall(f,s,a,e,d);busy[a]=nil
  if not ok then
   print('[UB H] '..tostring(r));local c=sessions[s];if c then close(c)end
   return bad('Radnja nije potvrđena.')
  end
  return same(s,a,e) and r or bad('Sesija promijenjena.')
 end)
end
guard('civilView',function(s,a,e)
 local j=ActiveCivilJobs[s];if not H.jobs[j] or not IsCurrentJobSession(s,j) then return bad('Nisi zaposlen na ovom poslu.')end
 local c=sessions[s];if c and not baseValid(c) then close(c);c=nil end
 return good(nil,{job=j,task=c and view(c) or nil})
end)
guard('civilStart',function(s,a,e)
 local j=ActiveCivilJobs[s];local def=H.jobs[j];local cfg=JobsConfig.List[j]
 if not def or not cfg or sessions[s] or not IsCurrentJobSession(s,j) or not free(s) or CheckJobLicense(s,j)~=true or not same(s,a,e) then return bad('Provjeri posao i dozvolu.')end
 if j=='zastitar' and HasSecurityContract and HasSecurityContract(s) then return bad('Aktivna privatna pratnja.')end
 local row=MySQL.single.await('SELECT job,earnings FROM ub_job_work WHERE citizenid=?',{a})
 if not row or row.job~=j or tonumber(row.earnings)>=cfg.cap then return bad('Dostignut limit zarade ili posao nije potvrđen.')end
 if j=='slepa' and tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM ub_police_tows WHERE worker_cid=? AND status IN('assigned','loaded','review')",{a}))~=0 then return bad('Prvo završi policijsku šlep rutu.')end
 local p,ped=pos(s);local v=cfg.vehicle and CivilAssignedVehicle(s,j) or nil
 if not p or cfg.vehicle and (not v or GetVehiclePedIsIn(ped,false)~=v or GetPedInVehicleSeat(v,-1)~=ped or GetEntitySpeed(v)>1) or not cfg.vehicle and GetVehiclePedIsIn(ped,false)~=0 then return bad('Zaustavi dodijeljeno službeno vozilo ili priđi pješke.')end
 local rows=MySQL.query.await('SELECT * FROM ub_civil_routes WHERE job=? AND enabled=1 ORDER BY RAND() LIMIT 25',{j}) or {}
 local r
 for _,q in ipairs(rows)do if not reserved[q.id] and point(q,'a') and point(q,'b') and point(q,'c') then r=q;break end end
 if not r then return bad('Nema slobodne aktivne rute. Glavni admin provjerava /radnekonfig.')end
 local key=MySQL.scalar.await('SELECT UUID()')
 if type(key)~='string' or #key~=36 or reserved[r.id] or sessions[s] or not same(s,a,e) or j=='zastitar' and HasSecurityContract and HasSecurityContract(s) then return bad()end
 local now=GetGameTimer()
 local c={src=s,cid=a,epoch=e,job=j,def=def,route=r,key=key,index=1,vehicle=v,net=v and NetworkGetNetworkIdFromEntity(v),expiry=now+H.maxSeconds*1000,lastPoint=v and GetEntityCoords(v) or p,lastDone=now,driven=0,prev=v and GetEntityCoords(v),fish=0,bonus=0,cargo=0}
 sessions[s]=c;reserved[r.id]=c
 if not baseValid(c) or v and not driver(c) then close(c);return bad()end
 return good('Prati GPS do prve radnje.',{task=view(c)})
end)
guard('civilStepStart',function(s,a,e,d)
 local c=sessions[s];if not c or c.settling or c.started or not baseValid(c) or type(d)~='table' or d.key~=c.key or d.step~=c.index then return bad()end
 local st=c.def.steps[c.index]
 if not stepAt(c,st) or not distanceReady(c,st) or not licensed(c) or not stepAt(c,st) then return bad('Dođi na lokaciju u odgovarajućem vozilu ili pješke, stvarno pređi rutu.')end
 if st.op=='alight' and not passenger(c) then close(c);return bad('Putnik nije u dodijeljenom vozilu.')end
 if not spawn(c,st) or not stepAt(c,st) or not targetAt(c,st,false) then close(c);return bad('Stvarna meta nije dostupna; zadatak prekinut.')end
 if (st.op=='board' or st.op=='alight') and c.target then pcall(FreezeEntityPosition,c.target.entity,false)end
 if st.op=='tow' and c.target then pcall(FreezeEntityPosition,c.target.entity,false)end
 c.started=GetGameTimer();c.last=c.started;c.finish=c.started+st.seconds*1000
 local t=view(c);t.entity=c.target and c.target.net;t.kind=c.target and c.target.kind
 return good('Radnja započeta.',{task=t})
end)
guard('civilStepFinish',function(s,a,e,d)
 local c=sessions[s];if not c or not c.started or c.settling or type(d)~='table' or d.key~=c.key or d.step~=c.index then return bad()end
 local st=c.def.steps[c.index];local now=GetGameTimer()
 if now<c.finish then return bad('Radnja nije trajala dovoljno dugo.')end
 if now>c.finish+H.progressGrace*1000 or now-c.last>2500 or not stepAt(c,st) or not targetAt(c,st,true) or not licensed(c) or not stepAt(c,st) or not targetAt(c,st,true) or sessions[s]~=c or not c.started then close(c);return bad('Radnja prekinuta ili stvarna meta nije potvrđena.')end
 if st.op=='take' then cargo(c,(c.cargo or 0)+1)
 elseif st.op=='drop' then cargo(c,0)
 elseif st.op=='board' then c.passenger=true
 elseif st.op=='alight' then c.passenger=false
 elseif st.op=='tow' then c.towing=true;c.towStart=GetEntityCoords(c.target.entity)
 elseif st.op=='towDrop' then
  if not c.towing or dist(c.towStart,GetEntityCoords(c.target.entity))<50 then close(c);return bad('NPC vozilo nije stvarno prevezeno.')end
  c.towing=false
 elseif st.op=='hunt' then cargo(c,1);if math.random(100)<=H.rareHuntChance then c.bonus=math.random(250,300);tell(c,'Rijedak virtualni ulov! Bonus $'..c.bonus,'success')end
 elseif st.op=='fish' then
  if c.fish>=7 then close(c);return bad('Čamac ima najviše 7 riba.')end
  c.fish=c.fish+1;if c.bonus==0 and math.random(100)<=H.rareFishChance then c.bonus=math.random(150,200);tell(c,'Rijetka riba! Bonus $'..c.bonus,'success')end
 elseif st.op=='sellFish' and c.fish==0 then close(c);return bad('Nema ribe u čamcu.')end
 if not st.keep then removeTarget(c)end
 c.started=nil;c.lastPoint=point(c.route,st.point);c.lastDone=GetGameTimer();c.driven=0;c.prev=c.vehicle and GetEntityCoords(c.vehicle)
 if st.op~='fish' or c.fish>=7 then c.index=c.index+1 end
 if c.index>#c.def.steps then return complete(c)end
 return good(st.op=='fish' and ('U čamcu %d/7 riba.'):format(c.fish) or 'Radnja potvrđena. Prati GPS.',{task=view(c)})
end)
guard('civilFishReturn',function(s)
 local c=sessions[s]
 if not c or not c.def.fishing or c.index~=2 or c.started or c.fish<1 or c.settling or not baseValid(c) then return bad('Prvo ulovi najmanje jednu ribu.')end
 c.index=3;return good('Vrati se na pristanište.',{task=view(c)})
end)
guard('civilCancel',function(s)local c=sessions[s];if not c or c.settling then return bad()end;close(c);return good('Ruta otkazana. Bez zarade.')end)
local function head(s,a,e)return same(s,a,e) and (IsPlayerAceAllowed(s,'ub.org.head') or IsPlayerAceAllowed(s,'ub.admin.head'))end
guard('civilMapList',function(s,a,e,d)
 if not head(s,a,e) or not H.jobs[d] then return bad('Samo glavni admin.')end
 return good(nil,{rows=MySQL.query.await('SELECT * FROM ub_civil_routes WHERE job=? ORDER BY id LIMIT 25',{d}) or {}})
end,true)
local mapBusy=false
local function mapWrite(s,a,e,d)
 if not head(s,a,e) or type(d)~='table' or not H.jobs[d.job] then return bad()end
 if d.action=='new' then
  local p,ped=pos(s)
  if not p or not clean(d.label) or tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM ub_civil_routes WHERE job=?',{d.job}))>=H.maxRoutes or not head(s,a,e) then return bad()end
  local id=MySQL.insert.await('INSERT INTO ub_civil_routes(job,label,ax,ay,az,aw) VALUES(?,?,?,?,?,?)',{d.job,d.label,p.x,p.y,p.z,GetEntityHeading(ped)})
  return id and good('Tačka A mapirana; ruta neaktivna.') or bad()
 end
 if not int(d.id,1,2147483647) or not int(d.revision,1,9007199254740991) or reserved[d.id] then return bad('Ruta zauzeta ili neispravna.')end
 local n
 if d.action=='map' and (d.point=='a' or d.point=='b' or d.point=='c') then
  local p,ped=pos(s);if not p then return bad()end
  local k=d.point
  n=MySQL.update.await(('UPDATE ub_civil_routes SET %sx=?,%sy=?,%sz=?,%sw=?,revision=revision+1 WHERE id=? AND job=? AND revision=? AND enabled=0'):format(k,k,k,k),{p.x,p.y,p.z,GetEntityHeading(ped),d.id,d.job,d.revision})
 elseif d.action=='enabled' and int(d.enabled,0,1) then
  n=MySQL.update.await('UPDATE ub_civil_routes SET enabled=?,revision=revision+1 WHERE id=? AND job=? AND revision=? AND bx IS NOT NULL AND by IS NOT NULL AND bz IS NOT NULL AND bw IS NOT NULL AND cx IS NOT NULL AND cy IS NOT NULL AND cz IS NOT NULL AND cw IS NOT NULL',{d.enabled,d.id,d.job,d.revision})
 end
 return n==1 and good('Ruta ažurirana.') or bad('Ruta aktivna, zauzeta ili nepotpuno mapirana; osvježi.')
end
guard('civilMapWrite',function(s,a,e,d)
 if mapBusy then return bad()end;mapBusy=true;local ok,r=pcall(mapWrite,s,a,e,d);mapBusy=false;return ok and r or bad()
end,true)
CreateThread(function()
 while not ready do
  local ok,n=pcall(MySQL.scalar.await,"SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_civil_work_finish'")
  ready=ok and tonumber(n)==1;if not ready then Wait(5000)end
 end
 while true do
  Wait(750)
  local now=GetGameTimer()
  for _,c in pairs(sessions)do
   if not c.settling then
    local st=c.def.steps[c.index]
    if not enabled() or not baseValid(c) or now>=c.expiry or c.target and not targetExists(c.target) or c.passenger and (st.op~='alight' or not c.started) and not passenger(c) or c.towing and (FleetOccupied(c.target.entity) or dist(GetEntityCoords(c.target.entity),GetEntityCoords(c.vehicle))>10) then close(c,'Zadatak prekinut.')
    elseif c.started then
     if now>c.finish+H.progressGrace*1000 or now-c.last>2500 or not stepAt(c,st) or not targetAt(c,st,false) then close(c,'Radnja prekinuta.')else c.last=now end
    elseif c.vehicle then
     local v=GetEntityCoords(c.vehicle);local delta=dist(v,c.prev)
     if driver(c) and GetEntitySpeed(c.vehicle)>0.5 and delta<=100 then c.driven=c.driven+delta end;c.prev=v
    end
   end
  end
  for v,t in pairs(retired)do if not targetExists(t) then retired[v]=nil elseif not FleetOccupied(v) then DeleteEntity(v);retired[v]=nil end end
 end
end)
local function endJob(s)local c=sessions[s];if c and not c.settling then close(c)end end
AddEventHandler('ub_jobs:server:jobEnded',endJob)
AddEventHandler('playerDropped',function()local s=source;epochs[s]=(epochs[s] or 0)+1;rates[s]=nil;endJob(s)end)
AddEventHandler('onResourceStop',function(r)if r==GetCurrentResourceName() then for _,c in pairs(sessions)do close(c)end end end)
