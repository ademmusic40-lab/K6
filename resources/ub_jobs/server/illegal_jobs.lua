-- G8 server-authoritative NPC contracts; never touch other players' property or organization fleets.
local C=UBIllegalJobs
local active,byActor,bySite,busy,rate,retired,lastSite,epochs={},{},{},{},{},{},{},{}
local ready=false
local playerTasks,playerVictims={},{}
local lastRequest={}
local function int(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
local function ident(src)local p=exports.qbx_core:GetPlayer(src);return p and p.PlayerData end
local function cid(src)local p=ident(src);return p and p.citizenid end
local function same(s,a,e)return a and cid(s)==a and (epochs[s] or 0)==e end
local function enabled()return ready and GetConvarInt('ub_illegal_jobs_enabled',0)==1 end
local function fail(m)return {ok=false,message=m or 'Zadatak nije potvrđen.'}end
local function ok(m,r)r=r or {};r.ok=true;r.message=m;return r end
local function notify(s,m,t)TriggerClientEvent('ox_lib:notify',s,{title='UnitedBalkan | Ilegalni posao',description=m,type=t or 'inform'})end
local function point(r,drop)return drop and {x=tonumber(r.drop_x),y=tonumber(r.drop_y),z=tonumber(r.drop_z)} or {x=tonumber(r.x),y=tonumber(r.y),z=tonumber(r.z)}end
local function dist(a,b)if not a or not b or not a.x or not b.x or not a.y or not b.y or not a.z or not b.z then return math.huge end;return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)end
local function ped(src,foot)
 local d=ident(src);local m=d and d.metadata or {};local p=GetPlayerPed(src)
 if not d or not p or p==0 or m.isdead or m.inlaststand or GetEntityHealth(p)<=0 or GetPlayerRoutingBucket(src)~=0 or foot and GetVehiclePedIsIn(p,false)~=0 then return nil end
 return p
end
local function localPos(src,foot)local p=ped(src,foot);if p then return GetEntityCoords(p)end end
local function free(src)
 if not ped(src,false) or GetResourceState('ub_police')~='started' then return false end
 return exports.ub_police:IsPoliceJailed(src)==false and exports.ub_police:IsPoliceDetainee(src)==false
end
local function role(src,a,e,job)
 if not same(src,a,e) or not enabled() or not free(src) or not C.jobs[job] then return nil end
 return exports.ub_core:GetIllegalSpecialization(src,job,false)
end
local function nearSite(src,c,foot)
 local pos=localPos(src,foot)
 if dist(pos,point(c.site))>C.range then return false end
 if c.entity then
  if not DoesEntityExist(c.entity) or GetEntityHealth(c.entity)<=0 or dist(GetEntityCoords(c.entity),point(c.site))>4 or dist(pos,GetEntityCoords(c.entity))>C.range+1 then return false end
 end
 return true
end
local function site(id)return MySQL.single.await('SELECT * FROM ub_illegal_sites WHERE id=?',{id})end
local function siteValid(c)
 local v=site(c.site.id);return v and tonumber(v.enabled)==1 and v.role==c.job and tonumber(v.revision)==tonumber(c.site.revision)
end
local function usage(a,j)
 return MySQL.single.await([[SELECT COUNT(r.id) AS used_count,COALESCE(SUM(r.amount),0)+
 IF(k.role='dzeparos',(SELECT COALESCE(SUM(p.amount),0) FROM ub_player_pickpockets p WHERE p.attacker=k.actor AND p.payday_key=k.period AND p.status<>'rejected'),0) AS used_amount
 FROM (SELECT ? AS actor,? AS role,COALESCE((SELECT MAX(hour_id) FROM ub_payday_runs WHERE citizenid=? AND status='completed'),-1) AS period) k
 LEFT JOIN ub_illegal_job_receipts r ON r.citizenid=k.actor AND r.role=k.role AND r.payday_key=k.period GROUP BY k.actor,k.role,k.period]],{a,j,a})
end
local function hasPending(a)
 return tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM ub_illegal_job_receipts WHERE citizenid=? AND status IN('pending','crediting','review')",{a}))~=0
end
local function hasBudget(a,j)
 local d=JobsConfig.IllegalLimits[j];local u=usage(a,j)
 if not d or not u or tonumber(u.used_amount)>=d.cap or d.count and tonumber(u.used_count)>=d.count or j=='haker' and d.cap-tonumber(u.used_amount)<1200 or hasPending(a) then return false end
 return true
end
local function inOwnTerritory(src)
 local t=exports.ub_core:GetCriminalTerritoryAt(src);return type(t)=='table' and t.isOwn==true
end
local function vehicleOccupied(v)
 if not DoesEntityExist(v) then return false end
 for i=-1,7 do local s=GetPedInVehicleSeat(v,i);if s and s~=0 then return true end end
 return false
end
local function lockVehicle(v,driver)
 if DoesEntityExist(v) then
  Entity(v).state:set('ubServiceVehicle',true,true);Entity(v).state:set('ubServiceDriver',driver or 0,true)
  if type(SetVehicleDoorsLocked)=='function' then pcall(SetVehicleDoorsLocked,v,driver and driver>0 and 1 or 2)end
 end
end
local function cleanup(c,msg,t)
 if active[c.src]~=c then return end
 active[c.src]=nil;if byActor[c.actor]==c then byActor[c.actor]=nil end;if bySite[c.site.id]==c then bySite[c.site.id]=nil end
 lastSite[c.site.id]=os.time()+30
 if c.entity and DoesEntityExist(c.entity) then
  if c.job=='obijac_auta' then
   if same(c.src,c.actor,c.epoch) then pcall(function()exports.qbx_vehiclekeys:RemoveKeys(c.src,c.entity)end)end
   lockVehicle(c.entity,0)
   if vehicleOccupied(c.entity) then retired[c.entity]=true else DeleteEntity(c.entity)end
  else DeleteEntity(c.entity)end
 end
 if same(c.src,c.actor,c.epoch) then TriggerClientEvent('ub_jobs:client:illegalEnd',c.src);if msg then notify(c.src,msg,t)end end
end
local function spawn(c)
 local d=C.jobs[c.job];if not d.entity then return true end
 local p=point(c.site);local v
 if d.entity=='vehicle' then
  for _,x in ipairs(GetAllVehicles())do if dist(GetEntityCoords(x),p)<4 then return false end end
  v=CreateVehicleServerSetter(joaat(d.model),'automobile',p.x,p.y,p.z,tonumber(c.site.w))
 else
  v=CreatePed(4,joaat(d.model),p.x,p.y,p.z,tonumber(c.site.w),true,true)
 end
 if not v or v==0 or not DoesEntityExist(v) then if v and v~=0 then pcall(DeleteEntity,v)end;return false end
 c.entity=v;SetEntityOrphanMode(v,2)
 if d.entity=='vehicle' then lockVehicle(v,0)else if type(FreezeEntityPosition)=='function' then FreezeEntityPosition(v,true)end end
 local net=NetworkGetNetworkIdFromEntity(v);if not net or net==0 then DeleteEntity(v);c.entity=nil;return false end
 c.net=net;return true
end
local function drugs(src)
 local rows=exports.ox_inventory:GetInventoryItems(src)
 if type(rows)~='table' then return nil end
 for k,r in pairs(rows)do
  if type(r)=='table' and C.drugs[r.name] and int(tonumber(r.count),1,1000000) and int(tonumber(r.slot or k),1,1000000) and (not r.metadata or not r.metadata.ubOrgLoan) then
   local meta=json.encode(r.metadata or {});if type(meta)=='string' and #meta<=16000 then return {name=r.name,slot=tonumber(r.slot or k),count=tonumber(r.count),meta=meta}end
  end
 end
end
local function equal(a,b)
 if type(a)~=type(b)then return false end;if type(a)~='table'then return a==b end
 for k,v in pairs(a)do if not equal(v,b[k])then return false end end
 for k in pairs(b)do if a[k]==nil then return false end end;return true
end
local function exactDrug(src,i)
 local r=exports.ox_inventory:GetSlot(src,i.slot);local m=json.decode(i.meta)
 return r and r.name==i.name and tonumber(r.count)==i.count and equal(r.metadata or {},m)
end
local function guarded(n,fn,admin)
 lib.callback.register('ub_jobs:server:'..n,function(src,d)
  local a,e=cid(src),epochs[src] or 0;local t=GetGameTimer()
  if not a or not ready or (not admin and not enabled()) or busy[a] or rate[src] and t-rate[src]<C.requestMs then return fail('Sačekaj ili provjeri konfiguraciju modula.')end
  busy[a]=true;rate[src]=t;local success,r=pcall(fn,src,a,e,d);busy[a]=nil
  if not success then
   local c=active[src];if c and c.stage=='paying' then pcall(MySQL.update.await,"UPDATE ub_illegal_job_receipts SET status='review' WHERE task_key=? AND citizenid=? AND status IN('pending','crediting')",{c.key,c.actor});cleanup(c)end
   print('[UB G8] '..tostring(r));return fail('Radnja nije potvrđena.')
  end
  return same(src,a,e) and r or fail('Sesija prekinuta.')
 end)
end
local function live(c)return active[c.src]==c and role(c.src,c.actor,c.epoch,c.job) and GetGameTimer()<c.expires and siteValid(c) and active[c.src]==c and same(c.src,c.actor,c.epoch) and free(c.src) and enabled()end
local function public(c)return {job=c.job,label=C.jobs[c.job].label,site=c.site.label,id=c.site.id,coords=c.stage=='drive' and point(c.site,true) or point(c.site),stage=c.stage,net=c.net,seconds=c.finish and math.max(0,math.ceil((c.finish-GetGameTimer())/1000)) or nil}end
guarded('illegalJobRequest',function(src,a,e,j)
 local d=C.jobs[j];if not d then return fail()end
 if playerTasks[src] then return fail('Već imaš aktivno džeparenje igrača.')end
 if active[src] then
  local previous=active[src]
  if previous.actor==a and previous.epoch==e then return ok('Imaš aktivan zadatak.',{task=public(previous)})end
  if previous.stage=='paying' or busy[previous.actor] then return fail('Prethodna sesija još završava zadatak.')end
  cleanup(previous)
 end
 local r=role(src,a,e,j);if not r or not hasBudget(a,j) then return fail('Ne ispunjavaš uslove ili je dostignut limit/neriješena isplata. /ilegalniposlovi')end
 if byActor[a] then return fail('Zadatak već aktivan.')end
 if lastRequest[a] and os.time()-lastRequest[a]<15 then return fail('Sačekaj prije novog NPC zadatka.')end
 local count=0;for _ in pairs(active)do count=count+1 end;if count>=32 then return fail('Previše aktivnih NPC zadataka.')end
 if j=='diler_droge' and not drugs(src) then return fail('Nemaš dozvoljeni RP paket u inventaru.')end
 local rows
 if j=='diler_droge' then
  rows=MySQL.query.await([[SELECT DISTINCT s.* FROM ub_illegal_sites s JOIN ub_crime_zones z ON z.enabled=1 AND z.owner_org=? AND POW(s.x-z.x,2)+POW(s.y-z.y,2)<=POW(z.radius,2) AND ABS(s.z-z.z)<=12 WHERE s.role=? AND s.enabled=1 ORDER BY s.id LIMIT 100]],{r.org,j})
 else rows=MySQL.query.await('SELECT * FROM ub_illegal_sites WHERE role=? AND enabled=1 ORDER BY id LIMIT 100',{j})end
 local candidates={}
 for _,v in ipairs(rows or {})do if not bySite[v.id] and (lastSite[v.id] or 0)<=os.time() then candidates[#candidates+1]=v end end
 if #candidates==0 then return fail('Nema slobodne aktivne lokacije; provjeri mapiranje/teritoriju.')end
 local v=candidates[math.random(#candidates)];local key=MySQL.scalar.await('SELECT UUID()')
 if type(key)~='string' or #key>50 or not role(src,a,e,j) or active[src] or bySite[v.id] then return fail('Stanje promijenjeno.')end
 local c={src=src,actor=a,epoch=e,job=j,site=v,key=key,stage='travel',expires=GetGameTimer()+C.timeout*1000}
 active[src]=c;byActor[a]=c;bySite[v.id]=c;lastRequest[a]=os.time()
 local success,result=pcall(spawn,c);if not success or not result then cleanup(c);return fail('NPC/vozilo nije kreirano. Provjeri lokaciju.')end
 return ok('Prati GPS i dođi pješke na mjesto zadatka.',{task=public(c)})
end)
guarded('illegalJobStatus',function(src,a,e)
 local c=active[src];if not c or c.actor~=a or c.epoch~=e then return fail('Nema aktivnog zadatka.')end
 return ok(nil,{task=public(c)})
end)
guarded('illegalJobBegin',function(src,a,e)
 local c=active[src];if not c or c.actor~=a or c.epoch~=e or c.stage~='travel' or not live(c) or not nearSite(src,c,true) then return fail('Dođi pješke do stvarne dodijeljene lokacije/entiteta.')end
 if c.job=='diler_droge' and (not inOwnTerritory(src) or not drugs(src))then return fail('Potreban paket i vlastita teritorija.')end
 local d=C.jobs[c.job]
 if math.random(100)<=d.alert then
  local success,reported=pcall(function()return exports.ub_police:CreateCrimeDispatch(src,d.crime,c.key)end)
  if not success or reported~=true then cleanup(c);return fail('Policijska dojava nije spremna; zadatak otkazan.')end
 end
 if active[src]~=c or not same(src,a,e) or not nearSite(src,c,true) then cleanup(c);return fail()end
 c.stage='work';c.finish=GetGameTimer()+d.seconds*1000;c.lastSample=GetGameTimer()
 return ok('RP radnja započeta. Ostani na lokaciji.',{task=public(c),duration=d.seconds*1000,scenario=d.scenario})
end)
local function driveValid(src,c)
 local p=ped(src,false);return p and c.entity and DoesEntityExist(c.entity) and GetEntityHealth(c.entity)>0 and GetPedInVehicleSeat(c.entity,-1)==p and GetVehiclePedIsIn(p,false)==c.entity
end
local function finishCash(c)
 local src=c.src
 if not live(c) or not hasBudget(c.actor,c.job) then cleanup(c);return fail('Uslovi ili limit promijenjeni.')end
 if c.job=='obijac_auta' then
  if not driveValid(src,c) or dist(localPos(src,false),point(c.site,true))>C.vehicleDropRange or GetEntitySpeed(c.entity)>1.5 or (c.driveDistance or 0)<100 or GetGameTimer()-c.driveStarted<12000 then return fail('Dovezi upravo preuzeto vozilo u depo i zaustavi ga.')end
 elseif not nearSite(src,c,true) then cleanup(c);return fail('Lokacija promijenjena.')end
 local item
 if c.job=='diler_droge' then item=drugs(src);if not item or not inOwnTerritory(src) then cleanup(c);return fail('Paket ili teritorija nisu potvrđeni.')end end
 c.stage='paying'
 local result=MySQL.query.await('CALL ub_illegal_job_prepare(?,?,?,?,?,?,?,?)',{c.key,c.actor,c.job,c.site.id,c.site.revision,item and item.name or '',item and item.slot or 0,item and item.meta or ''})
 local row=result and MySQL.single.await('SELECT id,amount,status FROM ub_illegal_job_receipts WHERE task_key=? AND citizenid=?',{c.key,c.actor})
 if not row or row.status~='pending' then cleanup(c);return fail('Isplata nije rezervisana.')end
 local id=tonumber(row.id)
 local function review()pcall(MySQL.update.await,"UPDATE ub_illegal_job_receipts SET status='review' WHERE id=? AND status IN('pending','crediting')",{id});cleanup(c);return fail('Isplata zahtijeva provjeru. Nemoj ponavljati zahtjev.')end
 if not same(src,c.actor,c.epoch) or not free(src) or (c.job=='obijac_auta' and (not driveValid(src,c) or dist(localPos(src,false),point(c.site,true))>C.vehicleDropRange or GetEntitySpeed(c.entity)>1.5)) or (c.job~='obijac_auta' and not nearSite(src,c,true)) then return review()end
 if item then
  if not exactDrug(src,item) or not inOwnTerritory(src) or not nearSite(src,c,true) then return review()end
  if MySQL.update.await("UPDATE ub_illegal_job_receipts SET item_state='removing' WHERE id=? AND status='pending' AND item_state='required'",{id})~=1 then return review()end
  if not same(src,c.actor,c.epoch) or not free(src) or not exactDrug(src,item) then return review()end
  local removed=exports.ox_inventory:RemoveItem(src,item.name,1,json.decode(item.meta),item.slot,false,true)
  local after=exports.ox_inventory:GetSlot(src,item.slot)
  if removed~=true or not same(src,c.actor,c.epoch) or item.count==1 and after or item.count>1 and (not after or after.name~=item.name or tonumber(after.count)~=item.count-1 or not equal(after.metadata or {},json.decode(item.meta))) then return review()end
  if MySQL.update.await("UPDATE ub_illegal_job_receipts SET item_state='removed' WHERE id=? AND status='pending' AND item_state='removing'",{id})~=1 then return review()end
 end
 local good,paid=pcall(function()return exports.ub_core:CreditIllegalJobReward(src,c.actor,id)end)
 if not good or tonumber(paid)~=tonumber(row.amount) then return review()end
 cleanup(c);return ok(('Zadatak izvršen. Dobio si $%d ilegalnog keša.'):format(paid),{amount=paid})
end
guarded('illegalJobFinish',function(src,a,e)
 local c=active[src];if not c or c.actor~=a or c.epoch~=e then return fail('Nemaš aktivan zadatak.')end
 if c.stage=='work' then
  local t=GetGameTimer()
  if not c.finish or t<c.finish or t-c.lastSample>2500 or not live(c) or not nearSite(src,c,true) then return fail('Radnja nije završena ili uslovi nisu potvrđeni.')end
  if c.job=='obijac_auta' then
   if vehicleOccupied(c.entity) then cleanup(c);return fail('Vozilo zauzeto.')end
   local good,keys=pcall(function()return exports.qbx_vehiclekeys:GiveKeys(src,c.entity)end)
   if not good or keys==false then cleanup(c);return fail('Ključ RP vozila nije potvrđen.')end
   if not live(c) or not nearSite(src,c,true) then cleanup(c);return fail()end
   lockVehicle(c.entity,src);c.stage='drive';c.driveStarted=t;c.driveDistance=0;c.lastDrivePos=GetEntityCoords(c.entity);c.lastDrive=t
   return ok('Odvezi dodijeljeno NPC vozilo u označeni depo.',{task=public(c)})
  end
  return finishCash(c)
 elseif c.stage=='drive' then return finishCash(c)end
 return fail('Zadatak nije u fazi završetka.')
end)
guarded('illegalJobCancel',function(src,a,e)
 local c=active[src];if not c or c.actor~=a or c.epoch~=e or c.stage=='paying' then return fail()end
 cleanup(c);return ok('Zadatak otkazan.')
end)
-- Server validates actual presence at each sample; no client progress completion alone pays.
CreateThread(function()
 while true do
  Wait(C.sampleMs)
  for _,c in pairs(active)do
   if c.stage~='paying' and not busy[c.actor] then
    local success,err=pcall(function()
     if not same(c.src,c.actor,c.epoch) or not enabled() or not free(c.src) or GetGameTimer()>c.expires then cleanup(c,'Zadatak prekinut.','error');return end
     if c.entity and not DoesEntityExist(c.entity) then cleanup(c,'NPC/vozilo više ne postoji.','error');return end
     if c.stage=='work' then
      local t=GetGameTimer()
      if t-c.lastSample>2500 or not nearSite(c.src,c,true) then cleanup(c,'Napustio si mjesto radnje.','error');return end
      c.lastSample=t
     elseif c.stage=='drive' then
      local t=GetGameTimer();local pos=GetEntityCoords(c.entity);local delta=dist(pos,c.lastDrivePos);local elapsed=(t-c.lastDrive)/1000
      if elapsed<=0 or elapsed>4 or delta>100*elapsed+10 then cleanup(c,'Kretanje vozila nije potvrđeno.','error');return end
      if driveValid(c.src,c) then c.driveDistance=c.driveDistance+delta end
      local driver=GetPedInVehicleSeat(c.entity,-1)
      if driver~=0 and driver~=GetPlayerPed(c.src) then cleanup(c,'Drugi igrač koristi dodijeljeno vozilo.','error');return end
      c.lastDrivePos=pos;c.lastDrive=t
     end
    end)
    if not success then print('[UB G8 sample] '..tostring(err));cleanup(c,'Zadatak prekinut.','error')end
   end
  end
  for v in pairs(retired)do if not DoesEntityExist(v) then retired[v]=nil elseif not vehicleOccupied(v) then DeleteEntity(v);retired[v]=nil end end
 end
end)
exports('IsIllegalNpcVehicle',function(v)
 if retired[v] then return true end
 for _,c in pairs(active)do if c.job=='obijac_auta' and c.entity==v and DoesEntityExist(v) then return true end end
 return false
end)
-- Admin mapping (head ACE only). No client coordinates or random draft targets.
local function head(src,a,e)return same(src,a,e) and (IsPlayerAceAllowed(src,'ub.org.head') or IsPlayerAceAllowed(src,'ub.admin.head'))end
guarded('illegalSiteList',function(src,a,e)
 if not head(src,a,e) then return fail('Samo glavni admin.')end
 local rows=MySQL.query.await('SELECT * FROM ub_illegal_sites ORDER BY id LIMIT 100')
 return head(src,a,e) and type(rows)=='table' and ok(nil,{rows=rows}) or fail()
end,true)
guarded('illegalSiteWrite',function(src,a,e,d)
 if not head(src,a,e) or type(d)~='table' then return fail('Samo glavni admin.')end
 if d.action=='create' then
  if type(d.role)~='string' or not C.jobs[d.role] or type(d.label)~='string' or #d.label<3 or #d.label>80 or d.label:find('[<>^%c]') or not d.label:match('%S') then return fail('Provjeri naziv i posao.')end
  local p=localPos(src,true)
  if not p or math.abs(p.x)>=10000 or math.abs(p.y)>=10000 or math.abs(p.z)>=3000 or tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM ub_illegal_sites'))>=C.maxSites or not head(src,a,e) then return fail('Mapiraj pješke; limit lokacija.')end
  local id=MySQL.insert.await('INSERT INTO ub_illegal_sites(role,label,x,y,z,w) VALUES(?,?,?,?,?,?)',{d.role,d.label,p.x,p.y,p.z,GetEntityHeading(GetPlayerPed(src))})
  return tonumber(id) and ok('Lokacija kreirana neaktivna.') or fail()
 end
 if not int(d.id,1,2147483647) or not int(d.revision,1,9007199254740991) or bySite[d.id] then return fail('Osvježi; aktivni zadatak blokira izmjenu.')end
 local row=site(d.id)
 if not row or tonumber(row.revision)~=d.revision or not head(src,a,e) then return fail()end
 local n
 if d.action=='drop' and row.role=='obijac_auta' and tonumber(row.enabled)==0 then
  local p=localPos(src,true);if not p or dist(p,point(row))<150 or math.abs(p.x)>=10000 or math.abs(p.y)>=10000 or math.abs(p.z)>=3000 then return fail('Mapiraj depo najmanje 150m od preuzimanja, pješke.')end
  n=MySQL.update.await('UPDATE ub_illegal_sites SET drop_x=?,drop_y=?,drop_z=?,revision=revision+1 WHERE id=? AND revision=? AND enabled=0',{p.x,p.y,p.z,d.id,d.revision})
 elseif d.action=='enabled' and int(d.enabled,0,1) then
  if d.enabled==1 and row.role=='obijac_auta' and not row.drop_x then return fail('Prvo mapiraj depo.')end
  n=MySQL.update.await('UPDATE ub_illegal_sites SET enabled=?,revision=revision+1 WHERE id=? AND revision=?',{d.enabled,d.id,d.revision})
 else return fail()end
 return n==1 and ok('Lokacija ažurirana.') or fail()
end,true)
AddEventHandler('playerDropped',function()
 local src=source;epochs[src]=(epochs[src] or 0)+1;rate[src]=nil
 local c=active[src];if c and c.stage~='paying' then cleanup(c)end
end)
AddEventHandler('onResourceStop',function(n)
 if n~=GetCurrentResourceName() then return end
 for _,c in pairs(active)do if c.entity and DoesEntityExist(c.entity) then if c.job=='obijac_auta' then lockVehicle(c.entity,0)end;DeleteEntity(c.entity)end end
 for v in pairs(retired)do if DoesEntityExist(v) then DeleteEntity(v)end end
end)
CreateThread(function()
 local success,n=pcall(MySQL.scalar.await,"SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_illegal_job_prepare'")
 local ok2,n2=pcall(MySQL.scalar.await,"SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_player_pickpocket_prepare'")
 ready=success and tonumber(n)==1 and ok2 and tonumber(n2)==1
 if not ready then print('[UB G8] Migracija 54 ili 55 nedostaje; zadaci zaključani.')end
 while true do
  Wait(30000)
  if ready then
   local good,err=pcall(function()
    local rows=MySQL.query.await([[SELECT c.id FROM ub_police_custody c JOIN ub_police_evidence e ON e.custody_id=c.id AND e.evidence_key='cash' AND e.status='completed' AND e.kind='cash' LEFT JOIN ub_illegal_restitution_batches b ON b.custody_id=c.id WHERE c.arrest_state='completed' AND b.custody_id IS NULL AND e.quantity>0 ORDER BY c.id LIMIT 20]])
    for _,r in ipairs(rows or {})do MySQL.query.await('CALL ub_illegal_npc_restitution(?)',{r.id})end
   end)
   if not good then print('[UB G8 restitution] '..tostring(err))end
  end
 end
end)

-- Player targets: no NPC spawn or client-controlled amounts. Existing economy protection applies.
local function endPlayer(c)
 if playerTasks[c.src]==c then playerTasks[c.src]=nil end
 if playerVictims[c.victim]==c then playerVictims[c.victim]=nil end
end
local function playerNear(c)
 return same(c.src,c.actor,c.epoch) and same(c.target,c.victim,c.targetEpoch)
  and free(c.src) and free(c.target) and dist(localPos(c.src,true),localPos(c.target,true))<=2
end
guarded('pickpocketStart',function(src,a,e,target)
 if not int(target,1,65535) or target==src or active[src] or playerTasks[src] or playerVictims[a] then return fail('Cilj ili zadatak nije dostupan.')end
 local b=cid(target);if not b or b==a or playerVictims[b] or playerTasks[target] then return fail('Cilj nije dostupan.')end
 local spec=role(src,a,e,'dzeparos')
 if not spec or (tonumber(spec.level) or 0)<5 or not hasBudget(a,'dzeparos') then return fail('Za džeparenje igrača potreban je level 5, specijalizacija i slobodan limit.')end
 local vlevel=tonumber(MySQL.scalar.await('SELECT level FROM ub_players_meta WHERE citizenid=?',{b}))
 if not vlevel or vlevel<3 then return fail('Ovaj igrač je zaštićen.')end
 local c={src=src,actor=a,epoch=e,target=target,victim=b,targetEpoch=epochs[target] or 0}
 if not playerNear(c) or playerVictims[b] or playerTasks[src] or active[src] then return fail('Oba igrača moraju biti blizu i pješke.')end
 local blocked=tonumber(MySQL.scalar.await([[SELECT COUNT(*) FROM ub_player_pickpockets WHERE
 ((attacker IN(?,?) OR victim IN(?,?)) AND status IN('reserved','debiting','debited','crediting','review'))
 OR (victim=? AND status='completed' AND completed_at>UNIX_TIMESTAMP()-3600)]],{a,b,a,b,b}))
 if blocked~=0 then return fail('Cilj je privremeno zaštićen ili postoji neriješena transakcija.')end
 c.key=MySQL.scalar.await('SELECT UUID()')
 if type(c.key)~='string' or not playerNear(c) or playerVictims[b] or playerTasks[src] or playerTasks[target] or playerVictims[a] or active[src] then return fail('Stanje promijenjeno.')end
 playerTasks[src]=c;playerVictims[b]=c
 if math.random(100)<=C.jobs.dzeparos.alert then
  local yes,r=pcall(function()return exports.ub_police:CreateCrimeDispatch(src,'theft',c.key)end)
  if not yes or r~=true then endPlayer(c);return fail('Policijska dojava nije spremna.')end
 end
 if playerTasks[src]~=c or not playerNear(c) then endPlayer(c);return fail('Cilj se udaljio.')end
 c.finish=GetGameTimer()+15000;c.lastSample=GetGameTimer()
 return ok('Ostani blizu igrača 15 sekundi.',{duration=15000})
end)
guarded('pickpocketFinish',function(src,a,e)
 local c=playerTasks[src];if not c or c.actor~=a or c.epoch~=e or not c.finish or c.paying then return fail()end
 local t=GetGameTimer()
 if t<c.finish then return fail('Radnja još traje.')end
 if t-c.finish>5000 or t-c.lastSample>2500 or not playerNear(c) or not role(src,a,e,'dzeparos') then endPlayer(c);return fail('Radnja prekinuta.')end
 c.paying=true
 local yes,r=pcall(function()return exports.ub_core:TransferPickpocketCash(src,c.target,a,c.victim,c.key)end)
 endPlayer(c)
 if not yes or type(r)~='table' or not r.ok then return fail(type(r)=='table' and r.message or 'Krađa nije potvrđena. Provjeri limit ili zatraži provjeru transakcije.')end
 if same(c.target,c.victim,c.targetEpoch) then notify(c.target,('Nedostaje ti $%d gotovine.'):format(r.amount),'error')end
 return ok(('Džeparenjem si dobio $%d ilegalnog keša.'):format(r.amount),{amount=r.amount})
end)
guarded('pickpocketCancel',function(src,a,e)
 local c=playerTasks[src];if not c or c.actor~=a or c.epoch~=e or c.paying then return fail()end
 endPlayer(c);return ok('Džeparenje otkazano.')
end)
CreateThread(function()
 while true do
  Wait(C.sampleMs)
  for _,c in pairs(playerTasks)do
   if c.finish and not c.paying then
    local good,valid=pcall(playerNear,c)
    local t=GetGameTimer()
    if not good or not valid or not enabled() or t-c.lastSample>2500 or t>c.finish+5000 then endPlayer(c)
    else c.lastSample=t end
   end
  end
 end
end)
