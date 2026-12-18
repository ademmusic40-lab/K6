local cfg=UBSchool.categories
local function active(row,key)
    local c=cfg[key]
    return c and row and (row[c.column]==true or tonumber(row[c.column])==1) or false
end
local function getRow(cid)
    if type(cid)~='string' or cid=='' then return nil end
    return MySQL.single.await('SELECT * FROM ub_licenses WHERE citizenid=?',{cid})
end
local function has(cid,key)
    return active(getRow(cid),key) and UBPenaltyStatus(cid,key).state=='valid'
end
exports('HasLicense',has)
exports('GetLicenses',function(cid)
    local row=getRow(cid)
    local result={}
    for _,key in ipairs(UBSchool.order) do result[key]=active(row,key) and UBPenaltyStatus(cid,key).state=='valid' end
    return result
end)
local function eligible(cid,key,row,level)
    local c=cfg[key]
    if not c then return false,'Nepoznata kategorija' end
    if active(row,key) then return false,'Već posjeduješ dozvolu' end
    if level==nil or level<c.level then return false,'Potreban level '..c.level end
    if c.requires and not has(cid,c.requires) then return false,'Potrebna kategorija '..c.requires end
    return true,'Ispunjavaš uslove'
end
exports('CanApplyForLicense',function(cid,key)
    if type(cid)~='string' or cid=='' then return false,'Nepoznat karakter' end
    return eligible(cid,key,getRow(cid),tonumber(exports.ub_core:GetPlayerLevelByCid(cid)))
end)
lib.callback.register('ub_autoskola:server:getMyLicenses',function(src)
    local p=exports.qbx_core:GetPlayer(src)
    if not p then return {} end
    local cid=p.PlayerData.citizenid; local row=getRow(cid) or {}; for _,key in ipairs(UBSchool.order) do if UBPenaltyStatus(cid,key).state~='valid' then row[cfg[key].column]=0 end end; return row
end)
lib.callback.register('ub_autoskola:server:getCatalog',function(src)
    local p=exports.qbx_core:GetPlayer(src)
    local ped=GetPlayerPed(src)
    if not p or ped==0 or #(GetEntityCoords(ped)-UBSchool.coords)>5 then return nil end
    local cid=p.PlayerData.citizenid
    local row=getRow(cid)
    local level=tonumber(exports.ub_core:GetPlayerLevelByCid(cid))
    local result={}
    for _,key in ipairs(UBSchool.order) do
        local ok,reason=eligible(cid,key,row,level)
        result[key]={owned=active(row,key),eligible=ok,reason=reason,penalty=UBPenaltyStatus(cid,key)}
    end
    return result
end)
-- D1 intentionally has no network event granting licenses or charging for exams.

-- D2: free reservations only; payment is deliberately unavailable until exams exist.
local pending={}
local function candidate(src)
    local p=exports.qbx_core:GetPlayer(src)
    local ped=GetPlayerPed(src)
    if not p or ped==0 or #(GetEntityCoords(ped)-UBSchool.coords)>5 then return nil end
    return p.PlayerData.citizenid
end
lib.callback.register('ub_autoskola:server:applications',function(src)
    local cid=candidate(src)
    if not cid then return nil end
    return MySQL.query.await('SELECT category,status,quoted_price FROM ub_school_applications WHERE citizenid=?',{cid})
end)
lib.callback.register('ub_autoskola:server:reserve',function(src,key)
    if type(key)~='string' or not cfg[key] or not UBSchool.registration.enabled then return false,'Prijava nije dostupna' end
    local cid=candidate(src)
    if not cid or pending[cid] then return false,'Prijava nije dostupna' end
    pending[cid]=true
    local success,ok,msg=pcall(function()
        local allowed,reason=eligible(cid,key,getRow(cid),tonumber(exports.ub_core:GetPlayerLevelByCid(cid)))
        if not allowed then return false,reason end
        if candidate(src)~=cid then return false,'Vrati se u autoškolu' end
        local changed=MySQL.update.await('INSERT IGNORE INTO ub_school_applications (citizenid,category,quoted_price) VALUES (?,?,?)',{cid,key,cfg[key].price})
        if changed~=1 then return false,'Prijava već postoji' end
        return true,'Prijava evidentirana. Naplata još nije aktivna.'
    end)
    pending[cid]=nil
    if not success then print('[ub_autoskola D2] '..tostring(ok)); return false,'Greška evidencije' end
    return ok,msg
end)
lib.callback.register('ub_autoskola:server:cancel',function(src,key)
    if type(key)~='string' or not cfg[key] then return false end
    local cid=candidate(src)
    if not cid or pending[cid] then return false end
    pending[cid]=true
    local ok,n=pcall(function() return MySQL.update.await("DELETE FROM ub_school_applications WHERE citizenid=? AND category=? AND status='reserved' AND theory_retry_at IS NULL",{cid,key}) end)
    pending[cid]=nil
    return ok and n==1
end)

-- D3: server-only answer keys; free development exams until D4.
local sessions={}
local practical={}
local function shuffle(t)
    for i=#t,2,-1 do local j=math.random(i); t[i],t[j]=t[j],t[i] end
    return t
end
local function finish(cid,key,passed)
    return MySQL.update.await("UPDATE ub_school_applications SET status=?, theory_retry_at=IF(?=1,NULL,DATE_ADD(NOW(),INTERVAL 10 MINUTE)) WHERE citizenid=? AND category=? AND status='theory_running'",{passed and 'theory_passed' or 'reserved',passed and 1 or 0,cid,key})==1
end
lib.callback.register('ub_autoskola:server:startTheory',function(src,key)
    local cid=candidate(src)
    if not cid or type(key)~='string' or not cfg[key] or pending[cid] or sessions[cid] or practical[cid] then return nil,'Ispit nije dostupan' end
    pending[cid]=true
    local ok,data,msg=pcall(function()
        local allowed,reason=eligible(cid,key,getRow(cid),tonumber(exports.ub_core:GetPlayerLevelByCid(cid)))
        if not allowed then return nil,reason end
        if candidate(src)~=cid then return nil,'Vrati se u autoškolu' end
        local n=MySQL.update.await("UPDATE ub_school_applications SET status='theory_running', theory_retry_at=DATE_ADD(NOW(),INTERVAL 13 MINUTE) WHERE citizenid=? AND category=? AND (status='reserved' OR status='theory_running') AND (theory_retry_at IS NULL OR theory_retry_at<=NOW())",{cid,key})
        if n~=1 then return nil,'Prijava nije dostupna ili traje čekanje' end
        local pool=UBTheoryQuestions[key]; local ids={}; for i=1,#pool do ids[i]=i end; shuffle(ids)
        local public,correct={},{}
        for i=1,10 do
            local q=pool[ids[i]]; local order=shuffle({2,3,4}); local opts={}
            for j,v in ipairs(order) do opts[j]=q[v]; if v==2 then correct[i]=j end end
            public[i]={question=q[1],options=opts}
        end
        sessions[cid]={src=src,key=key,deadline=os.time()+180,correct=correct}
        return {questions=public,seconds=180,category=key}
    end)
    pending[cid]=nil
    if not ok then print('[D3] '..tostring(data)); return nil,'Greška ispita' end
    return data,msg
end)
lib.callback.register('ub_autoskola:server:submitTheory',function(src,answers)
    local p=exports.qbx_core:GetPlayer(src); local cid=p and p.PlayerData.citizenid
    local s=cid and sessions[cid]
    if not s or s.src~=src or pending[cid] then return nil,'Nema aktivnog ispita' end
    pending[cid]=true; sessions[cid]=nil
    local score=0
    if candidate(src)==cid and os.time()<s.deadline and type(answers)=='table' then
        for i=1,10 do if answers[i]==s.correct[i] then score=score+1 end end
    end
    local passed=score>=8
    local ok,saved=pcall(finish,cid,s.key,passed)
    pending[cid]=nil
    if not ok or not saved then return nil,'Rezultat nije sačuvan; kontaktiraj administraciju' end
    return {score=score,passed=passed}
end)
CreateThread(function()
    while true do
        Wait(1000)
        for cid,s in pairs(sessions) do
            if os.time()>=s.deadline or candidate(s.src)~=cid then
                sessions[cid]=nil; pending[cid]=true
                local ok,err=pcall(finish,cid,s.key,false)
                pending[cid]=nil
                if not ok then print('[D3] '..tostring(err)) end
            end
        end
    end
end)

-- D4: no client event can grant a licence or report a checkpoint.
local occupied={}
local function practicalEligible(cid,key)
 local row=getRow(cid)
 if active(row,key) then
  local state=UBPenaltyStatus(cid,key).state
  if state~='retake' then return false,'Dozvola nije dostupna za ponovno polaganje' end
  local c=cfg[key]
  if c.requires and not has(cid,c.requires) then return false,'Potrebna važeća kategorija '..c.requires end
  return true,nil,true
 end
 return eligible(cid,key,row,tonumber(exports.ub_core:GetPlayerLevelByCid(cid)))
end
local function identity(src)
 local p=exports.qbx_core:GetPlayer(src); return p and p.PlayerData.citizenid
end
local function cleanup(s)
 for _,e in ipairs({s.npc or 0,s.trailer or 0,s.vehicle or 0}) do if e~=0 and DoesEntityExist(e) then DeleteEntity(e) end end
 occupied[s.key]=nil
end
local function conclude(cid,s,pass,reason)
 practical[cid]=nil; pending[cid]=true
 local ok,err=pcall(function()
  if pass then
   local allowed,_,retake=practicalEligible(cid,s.key)
   if (retake==true)~=(s.retake==true) then allowed=false end
   if not allowed or identity(s.src)~=cid then pass=false end
  end
  if pass then
   local col=cfg[s.key].column -- whitelist from server config only
   local queries={
    {query='INSERT INTO ub_licenses (citizenid,`'..col..'`) VALUES (?,1) ON DUPLICATE KEY UPDATE `'..col..'`=1',values={cid}},
    {query="UPDATE ub_school_applications SET status='completed',practical_retry_at=NULL WHERE citizenid=? AND category=?",values={cid,s.key}},
    {query="UPDATE ub_school_practical_attempts SET status='passed',score=? WHERE id=?",values={s.score,s.id}}
   }
   if s.retake then queries[#queries+1]={query='UPDATE ub_license_penalties SET points=0,anchor_paydays=(SELECT COUNT(*) FROM ub_payday_runs WHERE citizenid=? AND status=\'completed\'),suspended_until=NULL WHERE citizenid=? AND category=?',values={cid,cid,s.key}} end
   local saved=MySQL.transaction.await(queries)
   if not saved then error('SQL transaction failed') end
  else
   MySQL.update.await("UPDATE ub_school_practical_attempts SET status='failed',score=? WHERE id=?",{s.score,s.id})
   MySQL.update.await("UPDATE ub_school_applications SET practical_retry_at=DATE_ADD(NOW(),INTERVAL 10 MINUTE) WHERE citizenid=? AND category=?",{cid,s.key})
  end
 end)
 cleanup(s); pending[cid]=nil
 if identity(s.src)==cid then TriggerClientEvent('ub_autoskola:practicalEnd',s.src,ok and pass,ok and reason or 'Greška evidencije; kontaktiraj administraciju') end
 if not ok then print('[D4] '..tostring(err)) end
end
lib.callback.register('ub_autoskola:server:startPractical',function(src,key)
 local cid=candidate(src); local r=type(key)=='string' and UBPractical[key]
 if not cid or not r or not r.enabled or pending[cid] or sessions[cid] or practical[cid] or occupied[key] then return nil,'Ruta nije dostupna' end
 pending[cid]=true; occupied[key]=true
 local s={src=src,key=key,score=100,index=1}
 local ok,data,msg=pcall(function()
  local allowed,why,retake=practicalEligible(cid,key)
  s.retake=retake==true
  if not allowed then return nil,why end
  if s.retake then
   MySQL.update.await("INSERT IGNORE INTO ub_school_applications (citizenid,category,status,quoted_price) VALUES (?,?,'theory_passed',?)",{cid,key,cfg[key].price})
   MySQL.update.await("UPDATE ub_school_applications SET status='theory_passed' WHERE citizenid=? AND category=? AND status='completed'",{cid,key})
  end
  local app=MySQL.single.await("SELECT * FROM ub_school_applications WHERE citizenid=? AND category=? AND status='theory_passed' AND (practical_retry_at IS NULL OR practical_retry_at<=NOW())",{cid,key})
  if not app then return nil,'Položi teoriju ili sačekaj novi termin' end
  local uncertain=MySQL.scalar.await("SELECT COUNT(*) FROM ub_school_practical_attempts WHERE citizenid=? AND category=? AND status IN ('pending','paid','review')",{cid,key})
  if tonumber(uncertain)>0 then return nil,'Prethodna naplata zahtijeva provjeru administratora' end
  local previous=MySQL.scalar.await("SELECT COUNT(*) FROM ub_school_practical_attempts WHERE citizenid=? AND category=? AND status='failed'",{cid,key})
  local amount=(s.retake or tonumber(previous)>0) and math.ceil(cfg[key].price*.3) or cfg[key].price
  if candidate(src)~=cid then return nil,'Vrati se u autoškolu' end
  local bucket=GetPlayerRoutingBucket(src)
  -- Reserve the spawn area across categories.
  for _,v in ipairs(GetAllVehicles()) do if GetEntityRoutingBucket(v)==bucket and #(GetEntityCoords(v)-vec3(r.spawn.x,r.spawn.y,r.spawn.z))<12 then return nil,'Mjesto za vozilo je zauzeto' end end
  s.vehicle=CreateVehicleServerSetter(joaat(r.model),r.kind,r.spawn.x,r.spawn.y,r.spawn.z,r.spawn.w)
  if s.vehicle==0 or not DoesEntityExist(s.vehicle) then return nil,'Vozilo nije dostupno' end
  SetEntityRoutingBucket(s.vehicle,bucket)
  if r.trailer then
   local h=math.rad(r.spawn.w); s.trailer=CreateVehicleServerSetter(joaat(r.trailer),'trailer',r.spawn.x+math.sin(h)*10,r.spawn.y-math.cos(h)*10,r.spawn.z,r.spawn.w)
   if s.trailer==0 or not DoesEntityExist(s.trailer) then return nil,'Prikolica nije dostupna' end
   SetEntityRoutingBucket(s.trailer,bucket)
  end
  local p=exports.qbx_core:GetPlayer(src)
  if not p or p.PlayerData.citizenid~=cid or (p.PlayerData.money.bank or 0)<amount then return nil,'Nedovoljno novca na računu' end
  s.id=MySQL.insert.await('INSERT INTO ub_school_practical_attempts (citizenid,category,amount) VALUES (?,?,?)',{cid,key,amount})
  if candidate(src)~=cid then MySQL.update.await("UPDATE ub_school_practical_attempts SET status='cancelled' WHERE id=?",{s.id}); return nil,'Vrati se u autoškolu' end
  if not exports.ub_core:ChangeMoney(src,'bank',-amount,'Autoškola D4 '..s.id) then
   MySQL.update.await("UPDATE ub_school_practical_attempts SET status='review' WHERE id=?",{s.id}); return nil,'Naplata nije potvrđena; kontaktiraj administraciju'
  end
  if not exports.ub_core:RecordStateRevenue('license',amount,'school_'..s.id) then return nil,'Uplata zahtijeva provjeru administratora' end
  MySQL.update.await("UPDATE ub_school_practical_attempts SET status='paid' WHERE id=?",{s.id})
  s.boardDeadline=os.time()+120; s.lastSpeed=0; s.bucket=bucket
  practical[cid]=s
  return {vehicle=NetworkGetNetworkIdFromEntity(s.vehicle),trailer=s.trailer and NetworkGetNetworkIdFromEntity(s.trailer),key=key,points=r.points,spawn=r.spawn,speed=r.speed}
 end)
 pending[cid]=nil
 if not ok or not data then cleanup(s); if not ok then print('[D4] '..tostring(data)) end; return nil,ok and msg or 'Greška prijave' end
 return data
end)
CreateThread(function()
 while true do
  Wait(1000)
  for cid,s in pairs(practical) do
   local ok,err=pcall(function()
    local r=UBPractical[s.key]; local now=os.time(); local ped=GetPlayerPed(s.src)
    if identity(s.src)~=cid or ped==0 or not DoesEntityExist(s.vehicle) or GetPlayerRoutingBucket(s.src)~=s.bucket then conclude(cid,s,false,'Ispit prekinut'); return end
    local driving=GetPedInVehicleSeat(s.vehicle,-1)==ped
    if not s.started then
     if now>s.boardDeadline then conclude(cid,s,false,'Nisi preuzeo vozilo'); return end
     if not driving then return end
     s.started=now; s.health=GetEntityHealth(s.vehicle); s.lastPos=GetEntityCoords(s.vehicle)
    elseif not driving then conclude(cid,s,false,'Napustio si vozilo'); return end
    if now-s.started>r.max+60 then conclude(cid,s,false,'Vrijeme isteklo'); return end
    local pos=GetEntityCoords(s.vehicle); local speed=GetEntitySpeed(s.vehicle)*3.6; local health=GetEntityHealth(s.vehicle)
    if health<=0 or #(pos-s.lastPos)>math.max(100,r.speed/3.6*3) then conclude(cid,s,false,'Vozilo uništeno ili nepravilno kretanje'); return end
    s.lastPos=pos
    if health<s.health-5 then s.score=s.score-(s.health-health>50 and 25 or 10) end
    s.health=health
    if speed>r.speed+5 and now-s.lastSpeed>=5 then s.score=s.score-(speed>r.speed+20 and 15 or 5); s.lastSpeed=now end
    if s.score<70 then conclude(cid,s,false,'Nedovoljno bodova'); return end
    local target=r.points[s.index]
    if target and #(pos-target)<(r.kind=='plane' and 35 or 15) then
     if s.index<#r.points then s.index=s.index+1
     elseif now-s.started>=r.min and speed<10 and (not s.trailer or (DoesEntityExist(s.trailer) and #(GetEntityCoords(s.trailer)-pos)<22)) then conclude(cid,s,true,'Praktični ispit položen'); return end
    end
    TriggerClientEvent('ub_autoskola:practicalProgress',s.src,s.index,s.score,math.max(0,r.min-(now-s.started)))
   end)
   if not ok then print('[D4 monitor] '..tostring(err)); if practical[cid] then conclude(cid,s,false,'Greška ispita') end end
  end
 end
end)
AddEventHandler('onResourceStop',function(name) if name==GetCurrentResourceName() then for _,s in pairs(practical) do cleanup(s) end end end)

-- G6.1: read-only status of actually earned categories, used only while inspecting a physical licence.
exports('GetPoliceLicenseStatus',function(cid)
 if GetInvokingResource()~='ub_documents' or type(cid)~='string' or #cid<1 or #cid>50 then return nil end
 local row=getRow(cid);local result={}
 for _,key in ipairs(UBSchool.order)do
  if active(row,key) then
   local s=UBPenaltyStatus(cid,key)
   result[#result+1]={category=key,state=s.state,remaining=math.max(0,tonumber(s.remaining) or 0),points=math.max(0,tonumber(s.points) or 0)}
  end
 end
 return result
end)
