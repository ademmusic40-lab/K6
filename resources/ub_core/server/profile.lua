-- Qbox is authoritative for identity, money, needs and last position.
local sessions = {}
local busy = {}
local function player(src) return exports.qbx_core:GetPlayer(src) end
local function flush(src)
    local s = sessions[src]
    if not s or busy[src] then return end
    busy[src] = true
    local now = os.time()
    local elapsed = math.max(0, math.min(now - s.last, UBCoreConfig.SessionFlushSeconds * 3))
    if elapsed > 0 then
        local ok, err = pcall(function()
            MySQL.update.await('UPDATE ub_character_profile SET play_seconds=play_seconds+?, last_seen=CURRENT_TIMESTAMP WHERE citizenid=?', {elapsed,s.cid})
        end)
        if ok then s.last = now else print('[ub_core] Session save failed: '..tostring(err)) end
    end
    busy[src] = nil
end
local function track(src)
    local p = player(src)
    if not p then return end
    local cid = p.PlayerData.citizenid
    if sessions[src] and sessions[src].cid == cid then return end
    if sessions[src] then flush(src) end
    MySQL.query.await('INSERT IGNORE INTO ub_character_profile (citizenid) VALUES (?)', {cid})
    local current = player(src)
    if current and current.PlayerData.citizenid == cid and (not sessions[src] or sessions[src].cid ~= cid) then
        sessions[src] = {cid=cid,last=os.time()}
    end
end
CreateThread(function()
    while true do
        for _, id in ipairs(GetPlayers()) do
            local src = tonumber(id)
            local ok, err = pcall(function()
                if player(src) then track(src); flush(src)
                elseif sessions[src] then flush(src); sessions[src]=nil end
            end)
            if not ok then print('[ub_core] Profile: '..tostring(err)) end
        end
        Wait(UBCoreConfig.SessionFlushSeconds * 1000)
    end
end)
AddEventHandler('playerDropped', function()
    local src=source
    flush(src)
    sessions[src]=nil
end)
local function profile(src)
    local p=player(src)
    if not p then return nil end
    local d=p.PlayerData
    local cid=d.citizenid
    local m=exports.ub_core:GetPlayerMetaByCid(cid)
    local history=MySQL.single.await('SELECT profile_id, play_seconds, created_at, last_seen FROM ub_character_profile WHERE citizenid=?',{cid}) or {}
    local licenses=MySQL.single.await('SELECT * FROM ub_licenses WHERE citizenid=?',{cid}) or {}
    local employment=MySQL.single.await('SELECT job, earnings+bonus_earnings AS earnings, paydays FROM ub_job_work WHERE citizenid=?',{cid}) or {}
    local jail=tonumber(MySQL.scalar.await('SELECT COALESCE(MAX(jail_remaining),0) FROM ub_police_cases WHERE subject_cid=? AND jail_active=1',{cid})) or 0
    local current=player(src)
    if not current or current.PlayerData.citizenid~=cid then return nil end
    local c=d.charinfo or {}
    return { profileId=history.profile_id, citizenid=cid, firstName=c.firstname, lastName=c.lastname, birthdate=c.birthdate, gender=c.gender, phone=c.phone,
        level=m.level or 0, respect=m.respect or 0, playSeconds=history.play_seconds or 0, createdAt=history.created_at, lastSeen=history.last_seen,
        cash=d.money.cash, bank=d.money.bank, spawnType=m.spawn_type, paydayMinutes=m.payday_minutes or 0,
        employment=employment, licenses=licenses, jailSeconds=jail, hunger=(d.metadata or {}).hunger, thirst=(d.metadata or {}).thirst }
end
exports('GetCharacterProfile',profile)
local lastRequest={}
lib.callback.register('ub_core:server:getProfile',function(src)
    local now=os.time()
    if lastRequest[src] and now-lastRequest[src]<2 then return nil end
    lastRequest[src]=now
    return profile(src)
end)
AddEventHandler('playerDropped',function() lastRequest[source]=nil end)
