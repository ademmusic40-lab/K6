-- ub_jobs / server / main.lua
-- Sva isplata ide SERVERSKI: klijent samo javlja "gotov sam", a server provjerava
-- da li je zadatak stvarno zadan, da li je igrač na mjestu i da li je prošlo dovoljno vremena.

ActiveCivilJobs = {}   -- [src] = jobKey
ActiveTask = {}        -- [src] = { job, coords, started, duration, radius }
local Fleet = {}
local employmentIdentity = {}
local JobVehicles = {} -- [src] = entity
local fleetBusy=false
local resetPending=false
local layoutReady=false
local spawnCursor=0
local jobOrdinals={}
local function adminDriver(v)
 local ok,n=pcall(function()return exports.ub_core:FleetAdminDriver(v)end);return ok and tonumber(n) or 0
end
local adminRates={}
local restoreRate={}
local function distance(a,b) if not a or not b then return math.huge end;return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
local function integer(n,l,h)return type(n)=='number' and n%1==0 and n>=l and n<=h end
local function pointPos(p) return p and type(p.x)=='number' and type(p.y)=='number' and type(p.z)=='number' and type(p.w)=='number' and math.abs(p.x)<=10000 and math.abs(p.y)<=10000 and math.abs(p.z)<=3000 and p.w>=0 and p.w<360 end
local function samePos(a,b) return not a and not b or a and b and distance(a,b)<0.01 and math.abs(a.w-b.w)<0.01 end
local function jobSlot(job,no) for _,s in ipairs(Fleet)do if s.job==job and s.no==no then return s end end end
local function nearSlot(src,s,r) local p=GetPlayerPed(src);return p~=0 and GetPlayerRoutingBucket(src)==0 and GetEntityHealth(p)>0 and s.pos and distance(GetEntityCoords(p),s.pos)<=r end
local function ownsSlot(s)
 return s.entity and DoesEntityExist(s.entity) and NetworkGetNetworkIdFromEntity(s.entity)==s.netId and GetEntityModel(s.entity)==joaat(s.model)
end
local function findSlot(v)
 for _,s in ipairs(Fleet) do if s.entity==v and ownsSlot(s) then return s end end
end
local function publish(s,keepLocks)
 if not ownsSlot(s) then return end
 local driver=adminDriver(s.entity);if driver==0 then driver=s.borrower and s.borrower.src or 0 end
 local state=Entity(s.entity).state
 if state.ubServiceVehicle~=true then state:set('ubServiceVehicle',true,true) end
 if state.ubFleetJob~=s.job then state:set('ubFleetJob',s.job,true) end
 if state.ubServiceDriver~=driver then state:set('ubServiceDriver',driver,true) end
 if driver==0 or not keepLocks then pcall(SetVehicleDoorsLocked,s.entity,driver==0 and 2 or 1) end
end
local function permit(s,src,allowed)
 if s.netId then TriggerClientEvent('ub_core:client:serviceVehiclePermit',src,s.netId,allowed) end
end
local function releaseSlot(s)
 local b=s.borrower; s.borrower=nil
 if b then
  if JobVehicles[b.src]==s.entity then JobVehicles[b.src]=nil end
  local p=exports.qbx_core:GetPlayer(b.src)
  if p and p.PlayerData.citizenid==b.cid then
   if ownsSlot(s) then pcall(function() exports.qbx_vehiclekeys:RemoveKeys(b.src,s.entity) end) end
   permit(s,b.src,false)
  end
 end
 if ownsSlot(s) then
  Entity(s.entity).state:set('ubWoodOwner',nil,true)
  if ClearWoodCargo then ClearWoodCargo(s.entity) end
  publish(s)
 end
end
exports('IsJobServiceVehicle',function(v)return findSlot(v)~=nil end)


-- Koristi se i u posebnim poslovima: ne prihvatamo privatni ili tudje vozilo.
local function HasEmploymentSession(src,job)
 if UBJobMapReady and not UBJobMapReady() then return false end
 local p=exports.qbx_core:GetPlayer(src)
 return p and type(job)=='string' and JobsConfig.List[job] and employmentIdentity[src]==p.PlayerData.citizenid and ActiveCivilJobs[src]==job
end
function IsCurrentJobSession(src,job)
 return HasEmploymentSession(src,job) and not JobsConfig.List[job].k4Disabled
end
-- Server-derived employment scope for chat suggestions; never grants job access.
exports('GetJobSuggestionScope',function(src)
 local j=ActiveCivilJobs[src];local c=j and JobsConfig.List[j]
 if not c or not HasEmploymentSession(src,j) then return nil end
 return {job=j,cmd=c.cmd,vehicle=c.vehicle~=nil,work=IsCurrentJobSession(src,j) and not JobsConfig.LockedSpecialJobs[j]}
end)
function IsPlayersJobVehicle(src, vehicle)
    local slot=findSlot(vehicle)
    local b=slot and slot.borrower
    return b~=nil and b.src==src and JobVehicles[src]==vehicle and b.cid==employmentIdentity[src] and IsCurrentJobSession(src,slot.job) and not IsServerPolice(src)
end
local LastPay = {}     -- [src] = os.time()

function IsServerPolice(src)
    local p = exports.qbx_core:GetPlayer(src)
    if not p or not p.PlayerData.job then return false end
    return JobsConfig.PoliceJobNames[p.PlayerData.job.name] == true
end
exports('IsServerPolice', IsServerPolice)

local function notify(src, title, desc, kind)
    TriggerClientEvent('ox_lib:notify', src, { title = title, description = desc, type = kind or 'inform' })
end

-- 2D provjera udaljenosti (Z je tolerantan jer su koordinate okvirne)
function IsNear2D(src, coords, radius)
    local ped=GetPlayerPed(src); if ped==0 or GetEntityHealth(ped)<=0 or GetPlayerRoutingBucket(src)~=0 then return false end
    local pc = GetEntityCoords(ped)
    local dx, dy = pc.x - coords.x, pc.y - coords.y
    return (dx * dx + dy * dy) <= (radius * radius)
end

local function nearHiringBase(src,job,cfg)
 if UBJobMapBaseMapped and UBJobMapBaseMapped(job) then
  local ped=GetPlayerPed(src)
  return ped~=0 and GetEntityHealth(ped)>0 and GetPlayerRoutingBucket(src)==0 and distance(GetEntityCoords(ped),cfg.base)<=5
 end
 return IsNear2D(src,cfg.base,5)
end

-- Centralna isplata: svi poslovi prolaze kroz ovu funkciju
function PayJobServer(src, jobKey, amount, reason, physicalUnits)
    local p = exports.qbx_core:GetPlayer(src)
    if not p or jobKey=='bankar_transport' then return false end
    local now = os.time()
    if LastPay[src] and (now - LastPay[src]) < 3 then return false end
    LastPay[src] = now
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 or amount > 5000 then return false end
    local cfg = JobsConfig.List[jobKey]
    if not cfg or JobsConfig.LockedSpecialJobs[jobKey] or not IsCurrentJobSession(src,jobKey) then return false end
    if not CheckJobLicense(src,jobKey) then return false end
    local cid = p.PlayerData.citizenid
    local row = MySQL.single.await('SELECT earnings FROM ub_job_work WHERE citizenid=? AND job=?', {cid,jobKey})
    local worker=exports.qbx_core:GetPlayer(src)
    if not row or not worker or worker.PlayerData.citizenid~=cid or not IsCurrentJobSession(src,jobKey) then return false end
    local paid = math.min(amount, math.max(0,cfg.cap-row.earnings))
    if paid > 0 then
        local units=0
        if jobKey=='drvosjeca' and reason=='wood' then units=math.min(6,math.max(0,math.floor(tonumber(physicalUnits) or 0)))
        elseif reason=='task' and (jobKey=='farmer' or jobKey=='rudar' or jobKey=='skladistar') then units=1 end
        local changed = MySQL.update.await('UPDATE ub_job_work SET earnings=earnings+?,freight_units=freight_units+? WHERE citizenid=? AND job=? AND earnings+?<=?', {paid,units,cid,jobKey,paid,cfg.cap})
        if changed ~= 1 then return false end
    end
    local current=exports.qbx_core:GetPlayer(src)
    if not current or current.PlayerData.citizenid~=cid then return true end -- earnings already belong to original CID
    notify(src,'Zarada',('+$%d za payday (limit $%d)'):format(paid,cfg.cap),'success')
    if paid>0 and (reason=='task' or reason=='npc' or reason=='tow' or reason=='mow') then
        if math.random(100) <= cfg.tipChance then
            local tip=math.random(2,20)
            if exports.ub_core:CreditClassifiedCash(src,tip,'ub-npc-tip','legal',cid) then
                notify(src,'Napojnica','+$'..tip..' u gotovini','success')
            end
        end
    end
    return true
end

local function RollPay(jobKey)
    return JobsConfig.List[jobKey].taskPay
end

local function DeleteJobVehicle(src)
    for _,s in ipairs(Fleet) do if s.borrower and s.borrower.src==src then releaseSlot(s) end end
    JobVehicles[src]=nil
end

RegisterNetEvent('ub_jobs:server:selectCivilJob', function(jobKey)
    local src = source
    if UBJobMapReady and not UBJobMapReady() then return notify(src,'Posao','Mape poslova još nisu dostupne.','error') end
    local p = exports.qbx_core:GetPlayer(src)
    local cfg = JobsConfig.List[jobKey]
    if not p or not cfg then return end
    if cfg.k4Disabled or JobsConfig.LockedSpecialJobs[jobKey] then return notify(src,'Posao','Posao privremeno zaključan do integracije posebne rute.','error') end
    if IsServerPolice(src) then
        return notify(src, 'MUP', 'Pripadnici MUP-a ne mogu raditi civilne poslove.', 'error')
    end

    local cid = p.PlayerData.citizenid
    local lvl = tonumber(exports.ub_core:GetPlayerLevelByCid(cid))
    if not lvl then return end
    if lvl < cfg.minLevel then
        return notify(src, 'Nedovoljan Level', 'Za ovaj posao potreban je Level ' .. cfg.minLevel .. '!', 'error')
    end

    if not nearHiringBase(src,jobKey,cfg) then return end
    if ActiveCivilJobs[src] or MySQL.single.await('SELECT job FROM ub_job_work WHERE citizenid=?',{cid}) then return notify(src,'Posao','Prvo daj otkaz.','error') end
    local allowed,why=CheckJobLicense(src,jobKey)
    if not allowed then return notify(src,'Dozvola',why,'error') end
    local current=exports.qbx_core:GetPlayer(src); if not current or current.PlayerData.citizenid~=cid or not nearHiringBase(src,jobKey,cfg) then return end
    local inserted=MySQL.update.await('INSERT IGNORE INTO ub_job_work (citizenid,job) VALUES (?,?)',{cid,jobKey})
    if inserted~=1 then return end
    current=exports.qbx_core:GetPlayer(src); if not current or current.PlayerData.citizenid~=cid then return end
    TriggerEvent('ub_jobs:server:jobEnded', src)
    DeleteJobVehicle(src)
    ActiveTask[src] = nil
    ActiveCivilJobs[src] = jobKey; employmentIdentity[src]=cid
    pcall(function() exports.ub_core:RecordEmployment(cid,'hire',{job=jobKey}) end)
    TriggerClientEvent('ub_jobs:client:setCurrentJob', src, jobKey, cfg)
    TriggerClientEvent('ub_hud:client:updateCivilJob', src, cfg.label)
    notify(src, 'Zaposlen si!', 'Posao: ' .. cfg.label .. ' | GPS je postavljen do baze posla.', 'success')
end)

RegisterNetEvent('ub_jobs:server:quitCivilJob', function()
    local src=source
    local p=exports.qbx_core:GetPlayer(src)
    local job=ActiveCivilJobs[src];local cfg=JobsConfig.List[job]
    -- Disabled jobs cannot work or claim vehicles, but can still resign.
    if not p or not cfg or not HasEmploymentSession(src,job) then return end
    local cid=p.PlayerData.citizenid
    local changed=MySQL.update.await('DELETE FROM ub_job_work WHERE citizenid=? AND paydays>=? AND earnings=0 AND bonus_earnings=0 AND job=?',{cid,cfg.quitPaydays,job})
    if changed~=1 then
        if HasEmploymentSession(src,job) and employmentIdentity[src]==cid then notify(src,'Otkaz','Potreban staž i isplaćena zarada.','error')end
        return
    end
    pcall(function() exports.ub_core:RecordEmployment(cid,'quit',{job=job}) end)
    if not HasEmploymentSession(src,job) or employmentIdentity[src]~=cid then return end
    TriggerEvent('ub_jobs:server:jobEnded', src)
    ActiveCivilJobs[src]=nil; employmentIdentity[src]=nil
    ActiveTask[src]=nil
    DeleteJobVehicle(src)
    TriggerClientEvent('ub_jobs:client:setCurrentJob',src,nil,nil)
    TriggerClientEvent('ub_hud:client:updateCivilJob',src,'Nezaposlen')
end)

AddEventHandler('playerDropped', function()
    local src = source
    adminRates[src]=nil;restoreRate[src]=nil
    DeleteJobVehicle(src)
    ActiveCivilJobs[src], ActiveTask[src], LastPay[src],employmentIdentity[src] = nil, nil, nil,nil
end)

-- Službeno vozilo se spawnuje na serveru (ključevi + gorivo + brisanje pri otkazu)
local function claimJobVehicle(src,requested)
    local jobKey=ActiveCivilJobs[src]
    local cfg=jobKey and JobsConfig.List[jobKey]
    if not JobsConfig.FleetEnabled or JobsConfig.PersistentFleet and not layoutReady or requested~=nil and not integer(requested,1,20) or not cfg or not IsCurrentJobSession(src,jobKey) or IsServerPolice(src) or not cfg.vehicle or not cfg.vehSpawn or JobsConfig.LockedSpecialJobs[jobKey] then return nil end
    local ped=GetPlayerPed(src);if ped==0 or GetEntityHealth(ped)<=0 or GetPlayerRoutingBucket(src)~=0 or GetVehiclePedIsIn(ped,false)~=0 then return nil end
    local id=employmentIdentity[src]
    local allowed,why=CheckJobLicense(src,jobKey)
    if not allowed then notify(src,'Dozvola',why,'error');return nil end
    local row=MySQL.single.await('SELECT job FROM ub_job_work WHERE citizenid=?',{id})
    if not row or row.job~=jobKey or employmentIdentity[src]~=id or not IsCurrentJobSession(src,jobKey) or IsServerPolice(src) or GetPlayerPed(src)~=ped or GetPlayerRoutingBucket(src)~=0 or GetEntityHealth(ped)<=0 or GetVehiclePedIsIn(ped,false)~=0 then return nil end
    local old=JobVehicles[src]
    if old then
     local slot=findSlot(old)
     if not slot or not IsPlayersJobVehicle(src,old) then DeleteJobVehicle(src)
     else
      if jobKey=='drvosjeca' and (GetWoodCargo and GetWoodCargo(old) or 0)>0 then notify(src,'Drvosječa','Prvo istovari drva.','error');return nil end
      if requested and requested~=slot.no or FleetOccupied(old) or distance(GetEntityCoords(old),GetEntityCoords(ped))>8 then return nil end
      local good,keys=pcall(function()return exports.qbx_vehiclekeys:GiveKeys(src,old)end)
      if not good or keys==false then return nil end
      publish(slot);permit(slot,src,true);return slot.netId
     end
    end
    local best,bestDistance
    for _,slot in ipairs(Fleet) do
     if slot.job==jobKey and (not requested or requested==slot.no) and not slot.retiring and nearSlot(src,slot,8) and ownsSlot(slot) and not slot.borrower and adminDriver(slot.entity)==0 and not FleetOccupied(slot.entity) and distance(GetEntityCoords(slot.entity),slot.pos)<8 and distance(GetEntityCoords(slot.entity),GetEntityCoords(ped))<=8 then
      local d=distance(GetEntityCoords(slot.entity),GetEntityCoords(ped));if not bestDistance or d<bestDistance then best,bestDistance=slot,d end
     end
    end
    local slot=best
    if slot then
      slot.borrower={src=src,cid=id};JobVehicles[src]=slot.entity
      local good,keys=pcall(function()return exports.qbx_vehiclekeys:GiveKeys(src,slot.entity)end)
      if not good or keys==false or not IsPlayersJobVehicle(src,slot.entity) then releaseSlot(slot);return nil end
      if jobKey=='drvosjeca' then Entity(slot.entity).state:set('ubWoodOwner',src,true) end
      publish(slot);permit(slot,src,true);return slot.netId
    end
end
lib.callback.register('ub_jobs:server:spawnJobVehicle',function(src,requested)
 if fleetBusy then return nil end
 fleetBusy=true
 local ok,result=pcall(claimJobVehicle,src,requested)
 fleetBusy=false
 if not ok then print('[UB G4.1 fleet] '..tostring(result));return nil end
 return result
end)

-- Zadatak: klijent traži tačku, server je pamti
lib.callback.register('ub_jobs:server:requestTask', function(src, jobKey)
    if not IsCurrentJobSession(src,jobKey) then return nil, 'Nisi zaposlen na ovom poslu! Kucaj /poslovi.' end
    local cfg = JobsConfig.List[jobKey]
    if jobKey=='bankar_transport' or JobsConfig.HJobs and JobsConfig.HJobs[jobKey] then return nil,'Koristi komandu tog posla za posebnu rutu.' end
    local allowed,why=CheckJobLicense(src,jobKey)
    if not allowed then return nil,why end
    if JobsConfig.LockedSpecialJobs[jobKey] then return nil,'Poseban posao nije aktivan.' end
    local task = cfg and cfg.task
    if not task then return nil, 'Ovaj posao nema rute.' end
    if ActiveTask[src] then return nil, 'Već imaš aktivan zadatak! (/otkazizadatak)' end
    if task.needsVehicle then
        local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
        if not IsPlayersJobVehicle(src,veh) or GetPedInVehicleSeat(veh,-1)~=GetPlayerPed(src) then return nil, 'Za ovaj posao moraš biti u službenom vozilu!' end
    end

    local pt = task.points[math.random(#task.points)]
    ActiveTask[src] = { job = jobKey, coords = pt, requested = os.time(), duration = task.duration, radius = task.radius or 5.0 }
    return { coords = pt, label = task.label, duration = task.duration, scenario = task.scenario, radius = task.radius or 5.0 }
end)

RegisterNetEvent('ub_jobs:server:cancelTask', function()
    ActiveTask[source] = nil
end)

local function taskAt(src,t)
 local cfg=JobsConfig.List[t.job]; if not cfg or not IsCurrentJobSession(src,t.job) or not IsNear2D(src,t.coords,t.radius+2) then return false end
 if cfg.task.needsVehicle then
  local ped=GetPlayerPed(src); local v=GetVehiclePedIsIn(ped,false)
  return IsPlayersJobVehicle(src,v) and GetPedInVehicleSeat(v,-1)==ped and GetEntitySpeed(v)<1
 end
 return true
end
lib.callback.register('ub_jobs:server:beginTask',function(src)
 local t=ActiveTask[src]
 if not t or t.started or not taskAt(src,t) or not CheckJobLicense(src,t.job) or ActiveTask[src]~=t then return false end
 t.started=GetGameTimer(); return true
end)
lib.callback.register('ub_jobs:server:completeTask2',function(src)
 local t=ActiveTask[src]
 if not t or not t.started or GetGameTimer()-t.started<(t.duration or 4000) or not taskAt(src,t) then return false end
 ActiveTask[src]=nil
 if not CheckJobLicense(src,t.job) then return false end
 return PayJobServer(src,t.job,RollPay(t.job),'task')
end)
CreateThread(function()
 while true do
  Wait(500)
  for src,t in pairs(ActiveTask) do
   if (t.started and not taskAt(src,t)) or os.time()-(t.requested or os.time())>900 then
    ActiveTask[src]=nil; TriggerClientEvent('ub_jobs:client:taskExpired',src)
   end
  end
 end
end)
local function resetEmployment(src)
 TriggerEvent('ub_jobs:server:jobEnded',src)
 DeleteJobVehicle(src); ActiveTask[src]=nil; ActiveCivilJobs[src]=nil; employmentIdentity[src]=nil; LastPay[src]=nil
end
RegisterNetEvent('ub_jobs:server:restoreEmployment',function()
 local src=source; if UBJobMapReady and not UBJobMapReady() then return end
 local now=GetGameTimer();if restoreRate[src] and now>=restoreRate[src] and now-restoreRate[src]<1000 then return end;restoreRate[src]=now
 local p=exports.qbx_core:GetPlayer(src); if not p then return end
 local cid=p.PlayerData.citizenid
 if employmentIdentity[src] and employmentIdentity[src]~=cid then resetEmployment(src) end
 local row=MySQL.single.await('SELECT job FROM ub_job_work WHERE citizenid=?',{cid})
 local current=exports.qbx_core:GetPlayer(src)
 if not current or current.PlayerData.citizenid~=cid then return end
 if row and JobsConfig.List[row.job] and not IsServerPolice(src) then
  if ActiveCivilJobs[src]~=row.job or employmentIdentity[src]~=cid then
   resetEmployment(src); ActiveCivilJobs[src]=row.job; employmentIdentity[src]=cid
  end
  TriggerClientEvent('ub_jobs:client:setCurrentJob',src,row.job,JobsConfig.List[row.job])
  TriggerClientEvent('ub_hud:client:updateCivilJob',src,JobsConfig.List[row.job].label)
 else
  resetEmployment(src); TriggerClientEvent('ub_jobs:client:setCurrentJob',src,nil,nil)
  TriggerClientEvent('ub_hud:client:updateCivilJob',src,'Nezaposlen')
 end
end)
exports('JobPayday',function(src,hour,expectedCid)
 if UBJobMapReady and not UBJobMapReady() then return false end
 if GetInvokingResource()~='ub_core' or type(hour)~='number' then return false end
 local p=exports.qbx_core:GetPlayer(src); if not p then return false end
 local cid=p.PlayerData.citizenid
 if expectedCid~=cid then return false end
 local row=MySQL.single.await('SELECT * FROM ub_job_work WHERE citizenid=?',{cid})
 if not row then
  local job=p.PlayerData.job and p.PlayerData.job.name
  return {unemployed=not job or job=='unemployed'}
 end
 local cfg=JobsConfig.List[row.job]; if not cfg then return false end
 -- Snapshot and reset in one SQL statement. Use constants and CAS since
 -- multi-table UPDATE assignment order is not guaranteed.
 local changed=0
 for attempt=1,3 do
  local current=exports.qbx_core:GetPlayer(src)
  if not current or current.PlayerData.citizenid~=cid then return false end
  changed=MySQL.update.await([[UPDATE ub_job_work w JOIN ub_payday_runs r ON r.citizenid=w.citizenid
   SET r.job_key=?,r.base_pay=?,r.task_pay=?,w.earnings=0,w.bonus_earnings=0,w.paydays=w.paydays+1
   WHERE w.citizenid=? AND w.job=? AND w.earnings=? AND w.bonus_earnings=? AND w.paydays=? AND r.hour_id=? AND r.status='pending' AND r.stage='job_started' AND r.job_key IS NULL]],
   {row.job,cfg.salary,row.earnings+(row.bonus_earnings or 0),cid,row.job,row.earnings,row.bonus_earnings or 0,row.paydays,hour})
  if changed and changed>0 then break end
  local fresh=MySQL.single.await('SELECT * FROM ub_job_work WHERE citizenid=?',{cid})
  if not fresh or fresh.job~=row.job then return false end
  row=fresh
 end
 if not changed or changed<1 then return false end
 local snap=MySQL.single.await("SELECT job_key,base_pay,task_pay FROM ub_payday_runs WHERE citizenid=? AND hour_id=? AND status='pending'",{cid,hour})
 if not snap or snap.job_key~=row.job or snap.base_pay~=cfg.salary or snap.task_pay==nil then return false end
 local total=snap.base_pay+snap.task_pay
 local current=exports.qbx_core:GetPlayer(src)
 if not current or current.PlayerData.citizenid~=cid then return false end
 if not exports.ub_core:CreditClassifiedCash(src,total,'ub-job-payday','legal',cid) then return false end
 local category=({hitna='medical_pay',vatrogasac='fire_pay'})[row.job]
 if category and not exports.ub_core:RecordStateExpense(category,total,'payday:'..cid..':'..hour) then return false end
 notify(src,'Payday',('Osnovica $%d + rad $%d'):format(snap.base_pay,snap.task_pay),'success')
 return {unemployed=false,total=total}
end)

function FleetOccupied(veh)
 if not veh or not DoesEntityExist(veh) then return false end
 for seat=-1,15 do local ok,ped=pcall(GetPedInVehicleSeat,veh,seat); if ok and ped and ped~=0 then return true end end
 for _,id in ipairs(GetPlayers()) do
  if GetVehiclePedIsIn(GetPlayerPed(tonumber(id)),false)==veh then return true end
 end
 return false
end
local function spawnSlot(slot)
 local p=slot.pos;if not p or slot.retiring then return end
 for _,v in ipairs(GetAllVehicles()) do
  if DoesEntityExist(v) and (type(GetVehicleNumberPlateText)=='function' and tostring(GetVehicleNumberPlateText(v)):gsub('%s+',''):upper()==slot.plate or (type(GetEntityRoutingBucket)~='function' or GetEntityRoutingBucket(v)==0) and distance(GetEntityCoords(v),p)<4) then return end
 end
 local veh=CreateVehicleServerSetter(joaat(slot.model),slot.kind,p.x,p.y,p.z,p.w)
 if not veh or veh==0 then return end
 for _=1,40 do if DoesEntityExist(veh) and NetworkGetNetworkIdFromEntity(veh)~=0 then break end;Wait(50) end
 if not DoesEntityExist(veh) or NetworkGetNetworkIdFromEntity(veh)==0 then if DoesEntityExist(veh) then DeleteEntity(veh) end;return end
 slot.entity=veh;slot.netId=NetworkGetNetworkIdFromEntity(veh)
 if type(SetEntityRoutingBucket)=='function' then SetEntityRoutingBucket(veh,0)end
 SetEntityOrphanMode(veh,2)
 SetVehicleNumberPlateText(veh,slot.plate)
 Entity(veh).state:set('fuel',100.0,true)
 Entity(veh).state:set('ubWoodLogs',0,true)
 publish(slot)
end
-- Read the complete layout before publishing it; database failures block new reservations.
local function makeExtra(job,no,temporary)
 local cfg=JobsConfig.List[job];local n=jobOrdinals[job]
 if not cfg or not cfg.vehicle or not n or not integer(no,1,20) then return end
 local s={job=job,no=no,mode='draft',revision=0,model=(job=='pilot' and no>3) and 'mammatus' or cfg.vehicle,kind=cfg.vtype or 'automobile',plate=('UX%03d%03d'):format(n,no)}
 if not temporary then Fleet[#Fleet+1]=s end;return s
end
local function readLayout()
 if not JobsConfig.PersistentFleet then layoutReady=true;return true end
 local rows=MySQL.query.await('SELECT job,slot_no,mode,x,y,z,w,revision FROM ub_job_fleet_layout')
 if type(rows)~='table' then layoutReady=false;return false end
 local by={}
 for _,r in ipairs(rows)do
  local n,rev=tonumber(r.slot_no),tonumber(r.revision)
  local slot=jobSlot(r.job,n)
  if not slot and jobOrdinals[r.job] and integer(n,1,20) then slot=makeExtra(r.job,n) end
  if slot then
   local mode=r.mode;local p=mode=='mapped' and {x=tonumber(r.x),y=tonumber(r.y),z=tonumber(r.z),w=tonumber(r.w)} or nil
   if not integer(rev,1,9007199254740991) or mode~='mapped' and mode~='disabled' and mode~='draft' or mode=='mapped' and not pointPos(p) or by[slot] then layoutReady=false;return false end
   by[slot]={mode=mode,pos=p,revision=rev}
  end
 end
 for _,s in ipairs(Fleet)do
  local r=by[s];s.mode=r and r.mode or 'draft';s.revision=r and r.revision or 0
  s.desired=s.mode=='mapped' and r.pos or s.mode=='draft' and s.defaultPos or nil
 end
 layoutReady=true;return true
end
local function activeWork(src)
 return ActiveTask[src] or (HasActiveFreight and HasActiveFreight(src)) or (HasActiveArmored and HasActiveArmored(src)) or (HasCivilWork and HasCivilWork(src)) or (HasSecurityContract and HasSecurityContract(src)) or (HasMechanicCall and HasMechanicCall(src)) or (HasWoodWork and HasWoodWork(src)) or (HasMowWork and HasMowWork(src))
end
local function maintainFleet(reset)
 if not readLayout()then return false end
 for _,slot in ipairs(Fleet) do
  if not ownsSlot(slot) then releaseSlot(slot);slot.entity=nil;slot.netId=nil
  elseif slot.borrower and not IsPlayersJobVehicle(slot.borrower.src,slot.entity) then releaseSlot(slot) end
  slot.retiring=not samePos(slot.pos,slot.desired)
  if reset and slot.job~='slepa' and not slot.retiring and ownsSlot(slot) and slot.borrower and not FleetOccupied(slot.entity) and adminDriver(slot.entity)==0 and not activeWork(slot.borrower.src) and (not GetWoodCargo or GetWoodCargo(slot.entity)==0) then
   releaseSlot(slot)
  end
  if (reset or slot.retiring) and ownsSlot(slot) and not slot.borrower and not FleetOccupied(slot.entity) and adminDriver(slot.entity)==0 then
   if ClearWoodCargo then ClearWoodCargo(slot.entity) end
   DeleteEntity(slot.entity)
   if not ownsSlot(slot) then slot.entity=nil;slot.netId=nil end
  end
  if not slot.entity then slot.pos=slot.desired;slot.retiring=false end
 end
 -- Bounded round-robin attempts: a blocked first parking row cannot starve later jobs.
 local attempts=0;local budget=JobsConfig.PersistentFleet and 16 or #Fleet
 for _=1,#Fleet do
  spawnCursor=spawnCursor%#Fleet+1;local slot=Fleet[spawnCursor]
  if not slot.entity and slot.pos then spawnSlot(slot);attempts=attempts+1;if attempts>=budget then break end end
 end
 return true
end
local function refreshFleet(reset)
 if not JobsConfig.FleetEnabled then return false end
 if reset~=false then resetPending=true end
 if fleetBusy then return false end
 fleetBusy=true
 local resetNow=resetPending;resetPending=false
 local ok,confirmed=pcall(maintainFleet,resetNow)
 if not ok or not confirmed then if resetNow then resetPending=true end;layoutReady=false end
 fleetBusy=false
 if not ok then print('[UB K fleet] '..tostring(confirmed)) end
 return ok and confirmed==true
end
exports('RefreshFleet',refreshFleet)
CreateThread(function()
 if not JobsConfig.FleetEnabled then return end
 if GetConvarInt and GetConvarInt('ub_k4_enabled',0)==1 then
  while UBJobMapReady and not UBJobMapReady() do Wait(250)end
 end
 local keys={}; for k in pairs(JobsConfig.List) do keys[#keys+1]=k end; table.sort(keys)
 for ordinal,k in ipairs(keys) do
  jobOrdinals[k]=ordinal
  local cfg=JobsConfig.List[k]
  local positions=JobsConfig.FleetSlots[k] or {}
  if cfg.vehicle then for i=1,math.min(cfg.fleetCount or 0,20) do
   local default=positions[i]
   Fleet[#Fleet+1]={job=k,no=i,defaultPos=default,desired=default,pos=default,mode='draft',revision=0,model=(k=='pilot' and i>3) and 'mammatus' or cfg.vehicle,kind=cfg.vtype or 'automobile',plate=('UBJ%05d'):format(#Fleet+1)}
  end end
 end
 refreshFleet()
 while true do Wait(JobsConfig.PersistentFleet and 15000 or 60000);refreshFleet(false) end
end)
-- Enforce custody using registered entities, not a client-controlled state bag or plate.
CreateThread(function()
 if not JobsConfig.FleetEnabled then return end
 while true do
  Wait(500)
  for _,slot in ipairs(Fleet) do if ownsSlot(slot) then
    local b=slot.borrower
    if b and not IsPlayersJobVehicle(b.src,slot.entity) then releaseSlot(slot);b=nil end
    publish(slot,true)
    local ped=GetPedInVehicleSeat(slot.entity,-1)
    if ped and ped~=0 and (not b or GetPlayerPed(b.src)~=ped) and (adminDriver(slot.entity)==0 or GetPlayerPed(adminDriver(slot.entity))~=ped) then
     pcall(SetVehicleEngineOn,slot.entity,false,true,true)
     pcall(TaskLeaveVehicle,ped,slot.entity,0)
     for _,id in ipairs(GetPlayers()) do local src=tonumber(id);if GetPlayerPed(src)==ped then TriggerClientEvent('ub_core:client:serviceVehicleDenied',src,slot.netId) end end
    end
  end end
 end
end)
CreateThread(function()
 if not JobsConfig.FleetEnabled then return end
 while true do
  Wait(10000)
  for _,slot in ipairs(Fleet) do
   local b=slot.borrower
   if b and not fleetBusy then
    local ok,valid=pcall(function()
     local row=MySQL.single.await('SELECT job FROM ub_job_work WHERE citizenid=?',{b.cid})
     return row~=nil and row.job==slot.job and CheckJobLicense(b.src,slot.job)==true
    end)
    if slot.borrower==b and (not ok or not valid or not IsPlayersJobVehicle(b.src,slot.entity)) then releaseSlot(slot) end
   end
  end
 end
end)
RegisterCommand('vrativozilo',function(src)
 local v=JobVehicles[src]; local cfg=JobsConfig.List[ActiveCivilJobs[src]]
 local slot=v and findSlot(v)
 if not v or not cfg or not slot or not IsPlayersJobVehicle(src,v) or not nearSlot(src,slot,12) or distance(GetEntityCoords(v),slot.pos)>12 or distance(GetEntityCoords(v),GetEntityCoords(GetPlayerPed(src)))>8 or FleetOccupied(v) or ActiveTask[src] or (HasActiveFreight and HasActiveFreight(src)) or (HasActiveArmored and HasActiveArmored(src)) or (HasCivilWork and HasCivilWork(src)) then return end
 if (GetWoodCargo and GetWoodCargo(v) or 0)>0 then return end
 DeleteJobVehicle(src)
end,false)
AddEventHandler('onResourceStop',function(name)
 if name~=GetCurrentResourceName() then return end
 for _,slot in ipairs(Fleet) do releaseSlot(slot);if ownsSlot(slot) and not FleetOccupied(slot.entity) then DeleteEntity(slot.entity) end end
end)

-- E6: only employment identity, actual licence and current session authorise work.
function CanPerformMechanicWork(src)
 return IsCurrentJobSession(src,'mehanicar') and not IsServerPolice(src) and CheckJobLicense(src,'mehanicar')==true
end
exports('CanPerformMechanicWork',CanPerformMechanicWork)
function MechanicServiceVan(src)
 local v=JobVehicles[src]
 if CanPerformMechanicWork(src) and v and DoesEntityExist(v) and IsPlayersJobVehicle(src,v) then return v end
end

-- G5: civil emergency jobs remain jobs; expose only current server employment/licence eligibility.
exports('IsEmergencyServiceWorker',function(src,job,expectedCid)
 if job~='hitna' and job~='vatrogasac' then return false end
 if employmentIdentity[src]~=expectedCid or not IsCurrentJobSession(src,job) or IsServerPolice(src) then return false end
 return CheckJobLicense(src,job)==true and employmentIdentity[src]==expectedCid and IsCurrentJobSession(src,job)
end)

-- G6.5: only the verified, currently employed tow operator driving their own server fleet flatbed.
exports('GetPoliceTowWorker',function(src,net)
 if GetInvokingResource()~='ub_vehicles' or (HasCivilWork and HasCivilWork(src)) or GetConvarInt('ub_police_tow_enabled',0)~=1 or JobsConfig.LockedSpecialJobs.slepa or not JobsConfig.FleetEnabled or not IsCurrentJobSession(src,'slepa') or type(net)~='number' or net%1~=0 or net<1 or net>65535 then return nil end
 local p=exports.qbx_core:GetPlayer(src);local cid=p and p.PlayerData.citizenid
 local ped=GetPlayerPed(src);local v=NetworkGetEntityFromNetworkId(net)
 if not cid or ped==0 or GetEntityHealth(ped)<=0 or GetPlayerRoutingBucket(src)~=0 or v==0 or not DoesEntityExist(v) or GetEntityRoutingBucket(v)~=0 or GetPedInVehicleSeat(v,-1)~=ped or not IsPlayersJobVehicle(src,v) then return nil end
 if not CheckJobLicense(src,'slepa') then return nil end
 local row=MySQL.single.await("SELECT job FROM ub_job_work WHERE citizenid=? AND job='slepa'",{cid})
 if not row or not IsCurrentJobSession(src,'slepa') or not IsPlayersJobVehicle(src,v) or GetPedInVehicleSeat(v,-1)~=ped then return nil end
 return {cid=cid,entity=v,cap=JobsConfig.List.slepa.cap,pay=JobsConfig.List.slepa.taskPay}
end)

function CivilAssignedVehicle(src,job)
 local v=JobVehicles[src]
 if IsCurrentJobSession(src,job) and v and DoesEntityExist(v) and IsPlayersJobVehicle(src,v) then return v end
end

-- K1/K2: server-side mapping of canonical slots, not arbitrary spawned models or entity IDs.
local function fleetAnswer(ok,msg,rows)return {ok=ok,message=msg,rows=rows}end
local function headIdentity(src)
 if not integer(src,1,65535) or not exports.ub_core:IsUBHeadAdmin(src) then return nil end
 local p=exports.qbx_core:GetPlayer(src);local d=p and p.PlayerData
 return d and type(d.citizenid)=='string' and #d.citizenid>=1 and #d.citizenid<=50 and d.citizenid or nil
end
local function fleetRow(s,src,admin)
 local exists=ownsSlot(s)
 local occupied=exists and (FleetOccupied(s.entity) or adminDriver(s.entity)>0) or false
 local own=s.borrower and s.borrower.src==src and IsPlayersJobVehicle(src,s.entity) or false
 local status=s.retiring and 'pending' or not s.pos and (s.mode=='disabled' and 'disabled' or 'unmapped') or s.borrower and 'reserved' or occupied and 'occupied' or exists and distance(GetEntityCoords(s.entity),s.pos)<8 and 'available' or exists and 'away' or 'waiting'
 local p=admin and (s.desired or s.pos) or own and s.pos or not s.retiring and s.pos or nil
 return {job=s.job,slot=s.no,model=s.model,plate=s.plate,label=JobsConfig.List[s.job].label,mode=s.mode,revision=s.revision,
         pos=p and {x=p.x,y=p.y,z=p.z,w=p.w} or nil,status=status,own=own==true,
         available=status=='available' and layoutReady,hasDraft=s.defaultPos~=nil,lockedJob=JobsConfig.LockedSpecialJobs[s.job]==true}
end
lib.callback.register('ub_jobs:server:jobFleetView',function(src)
 local job=ActiveCivilJobs[src]
 if not JobsConfig.FleetEnabled or not layoutReady or not job or not IsCurrentJobSession(src,job) or IsServerPolice(src) then return fleetAnswer(false,'Nema dostupne flote za tvoj posao.')end
 local rows={}
 for _,s in ipairs(Fleet)do if s.job==job then rows[#rows+1]=fleetRow(s,src,false)end end
 return fleetAnswer(true,nil,rows)
end)
lib.callback.register('ub_jobs:server:jobFleetAdminView',function(src)
 local actor=headIdentity(src)
 if not actor or not JobsConfig.PersistentFleet or not JobsConfig.FleetEnabled or not layoutReady then return fleetAnswer(false,'Glavni admin ili konfiguracija flote nisu dostupni.')end
 local rows={}
 for _,s in ipairs(Fleet)do rows[#rows+1]=fleetRow(s,src,true)end
 return fleetAnswer(true,nil,rows)
end)
local function mapPoint(src,actor)
 if headIdentity(src)~=actor then return end
 local p=exports.qbx_core:GetPlayer(src);local m=p and p.PlayerData.metadata or {}
 local ped=GetPlayerPed(src)
 if ped==0 or GetPlayerRoutingBucket(src)~=0 or GetEntityHealth(ped)<=0 or GetVehiclePedIsIn(ped,false)~=0 or m.isdead or m.inlaststand then return end
 if GetResourceState('ub_police')~='started' or exports.ub_police:IsPoliceJailed(src)~=false or exports.ub_police:IsPoliceDetainee(src)~=false then return end
 local c=GetEntityCoords(ped)
 local pos={x=c.x,y=c.y,z=c.z,w=GetEntityHeading(ped)%360}
 if pointPos(pos) then return pos end
end
lib.callback.register('ub_jobs:server:jobFleetAdminSet',function(src,d)
 local actor=headIdentity(src)
 if not actor or not JobsConfig.PersistentFleet or not JobsConfig.FleetEnabled or fleetBusy or not layoutReady or type(d)~='table' or type(d.job)~='string' or not integer(d.slot,1,20) or not integer(d.revision,0,9007199254740990) or not ({mapped=true,disabled=true,draft=true})[d.mode] or type(d.reason)~='string' or #d.reason<3 or #d.reason>180 or d.reason:find('[<>^%c]') or not d.reason:match('%S') then return fleetAnswer(false,'Radnja nije dozvoljena ili obrazloženje nije ispravno.')end
 local now=GetGameTimer();if adminRates[src] and now-adminRates[src]<1000 then return fleetAnswer(false,'Sačekaj.')end;adminRates[src]=now
 fleetBusy=true
 local ok,result=pcall(function()
  if not readLayout()then return fleetAnswer(false,'Baza flote nije dostupna.')end
  local s=jobSlot(d.job,d.slot);if not s and d.add==true and d.mode=='mapped' and d.revision==0 then
   s=makeExtra(d.job,d.slot,true)
  end
  if not s or s.revision~=d.revision then return fleetAnswer(false,'Nepostojeći slot ili zastario prikaz; osvježi meni.')end
  local p=mapPoint(src,actor)
  if not p then return fleetAnswer(false,'Mapiranje zahtijeva glavnog admina, pješice u glavnom svijetu.')end
  local destination=d.mode=='mapped' and p or d.mode=='draft' and s.defaultPos or nil
  if d.mode=='draft' and not destination then return fleetAnswer(false,'Probna lokacija nije omogućena.')end
  if destination then
   for _,other in ipairs(Fleet)do if other~=s and (distance(other.desired,destination)<4 or other.retiring and distance(other.pos,destination)<4)then return fleetAnswer(false,'Preblizu drugom parking mjestu.')end end
   local collision=MySQL.scalar.await('SELECT COUNT(*) FROM ub_org_vehicle_slots WHERE POW(x-?,2)+POW(y-?,2)+POW(z-?,2)<16',{destination.x,destination.y,destination.z})
   if tonumber(collision)~=0 then return fleetAnswer(false,'Preblizu parkingu organizacije ili baza nedostupna.')end
  end
  local latest=mapPoint(src,actor);if not latest or distance(latest,p)>1.5 or math.abs(latest.w-p.w)>10 then return fleetAnswer(false,'Lokacija ili ovlaštenje se promijenilo; potvrdi ponovo.')end
  local q=d.mode=='mapped' and p or {x=0,y=0,z=0,w=0}
  local wrote=MySQL.query.await('CALL ub_job_fleet_map(?,?,?,?,?,?,?,?,?,?,?)',{s.job,s.no,d.revision,d.mode,q.x,q.y,q.z,q.w,actor,d.reason,os.time()})
  if wrote==nil or wrote==false then return fleetAnswer(false,'SQL nije potvrdio izmjenu; osvježi stanje.')end
  local loaded=readLayout();s=jobSlot(d.job,d.slot)
  if not loaded or not s or s.revision~=d.revision+1 or s.mode~=d.mode then return fleetAnswer(false,'Ishod nije potvrđen; osvježi, ne ponavljaj naslijepo.')end
  -- Runtime transition preserves reservations, passengers, active missions and keys until return.
  local maintained=maintainFleet(false)
  return fleetAnswer(true,maintained and (s.retiring and 'Lokacija sačuvana. Vozilo ostaje na staroj do razduženja i praznih sjedala.' or 'Lokacija sačuvana; spawn se izvršava kad je parking slobodan.') or 'Lokacija sačuvana, ali osvježavanje flote čeka provjeru.')
 end)
 fleetBusy=false
 if not ok then layoutReady=false;print('[UB K fleet map] '..tostring(result));return fleetAnswer(false,'Radnja nije potvrđena; osvježi nakon provjere baze.')end
 return headIdentity(src)==actor and result or fleetAnswer(false,'Sesija promijenjena.')
end)

-- Existing slot registry is authoritative, including after a mapping change.
lib.callback.register('ub_jobs:server:jobFleetAdminDrive',function(src,d)
 if not headIdentity(src) or type(d)~='table' or fleetBusy then return fleetAnswer(false,'Nedozvoljeno.')end
 local s=jobSlot(d.job,d.slot)
 if not s or s.revision~=d.revision or s.borrower or s.retiring or not ownsSlot(s) or FleetOccupied(s.entity) then return fleetAnswer(false,'Vozilo je zauzeto, zaduženo ili nije na mapi.')end
 fleetBusy=true;local ok,granted=pcall(function()return exports.ub_core:GrantFleetAdminDrive(src,s.entity,true)end);fleetBusy=false
 return fleetAnswer(ok and granted==true,ok and granted and 'Odobren ulazak u vozilo.' or 'Pristup nije potvrđen.')
end)
exports('AdminFleetCurrent',function(src,v,action)
 if GetInvokingResource()~='ub_core' or not headIdentity(src) or GetPedInVehicleSeat(v,-1)~=GetPlayerPed(src) or fleetBusy then return fleetAnswer(false,'Nedozvoljeno.')end
 local s=findSlot(v)
 if not s or s.borrower and (s.borrower.src~=src or activeWork(src)) or (GetWoodCargo and GetWoodCargo(v)>0) then return fleetAnswer(false,'Aktivno zaduženje ili teret.')end
 if action=='repair' then
  local repaired=exports.ub_core:FleetRepairPhysical(src,v)==true
  return fleetAnswer(repaired,repaired and 'Službeno vozilo popravljeno.' or 'Popravka nije potvrđena.')
 elseif action=='reset' and s.pos and not s.retiring and GetEntitySpeed(v)<=0.5 then
  for _,id in ipairs(GetPlayers())do if tonumber(id)~=src and GetVehiclePedIsIn(GetPlayerPed(tonumber(id)),false)==v then return fleetAnswer(false,'Vozilo ima putnike.')end end
  for seat=0,31 do local ok,p=pcall(GetPedInVehicleSeat,v,seat);if ok and p and p~=0 then return fleetAnswer(false,'Vozilo ima putnike.')end end
  for _,e in ipairs(GetAllVehicles())do if e~=v and DoesEntityExist(e) and GetEntityRoutingBucket(e)==0 and distance(GetEntityCoords(e),s.pos)<4 then return fleetAnswer(false,'Parking je zauzet.')end end
  SetEntityCoords(v,s.pos.x,s.pos.y,s.pos.z,false,false,false,false);SetEntityHeading(v,s.pos.w)
  local repaired=exports.ub_core:FleetRepairPhysical(src,v)==true
  if ownsSlot(s) then Entity(v).state:set('fuel',100.0,true)end
  return fleetAnswer(repaired,repaired and 'Vozilo vraćeno i popravljeno.' or 'Vozilo vraćeno; popravka nije potvrđena.')
 end
 return fleetAnswer(false,'Radnja nije dostupna.')
end)
