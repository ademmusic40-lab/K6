local function LoadMeta(cid)
    if type(cid) ~= 'string' or #cid == 0 or #cid > 50 then return nil end
    -- Existing characters use one indexed read; new meta is created only for a real Qbox row.
    local row=MySQL.single.await('SELECT m.* FROM ub_players_meta m JOIN players p ON p.citizenid=m.citizenid WHERE m.citizenid=?',{cid})
    if not row then
        if not MySQL.scalar.await('SELECT citizenid FROM players WHERE citizenid = ?', {cid}) then return nil end
        MySQL.query.await('INSERT IGNORE INTO ub_players_meta (citizenid, level) VALUES (?, ?)', {cid, UBCoreConfig.StartLevel})
        row=MySQL.single.await('SELECT m.* FROM ub_players_meta m JOIN players p ON p.citizenid=m.citizenid WHERE m.citizenid=?',{cid})
    end
    return row
end
local function OnLoaded(src)
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return end
    local cid = p.PlayerData.citizenid
    local row = LoadMeta(cid)
    local current = exports.qbx_core:GetPlayer(src)
    if row and current and current.PlayerData.citizenid == cid then
        TriggerClientEvent('ub_core:client:syncMeta', src, row)
    end
end
AddEventHandler('QBCore:Server:OnPlayerLoaded', function() OnLoaded(source) end)
AddEventHandler('QBCore:Server:PlayerLoaded', function(player)
    if player and player.PlayerData then OnLoaded(player.PlayerData.source) end
end)
local readAt={}
local function allowRead(src,key,ms)
    local now=GetGameTimer();local t=readAt[src] or {};readAt[src]=t
    if t[key] and now>=t[key] and now-t[key]<ms then return false end
    t[key]=now;return true
end
AddEventHandler('playerDropped',function()readAt[source]=nil end)
lib.callback.register('ub_core:server:getMyMeta', function(src)
    if not allowRead(src,'meta',1000) then return nil end
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return nil end
    local cid=p.PlayerData.citizenid;local row=LoadMeta(cid)
    local current=exports.qbx_core:GetPlayer(src)
    return current and current.PlayerData.citizenid==cid and row or nil
end)
exports('GetPlayerLevelByCid', function(cid)
    local m = LoadMeta(cid)
    return m and m.level or 0
end)
exports('GetPlayerMetaByCid', function(cid) return LoadMeta(cid) or {} end)

-- Callback za /stats sa kompletnom imovinom, zlatom, dijamantima i vozilima
lib.callback.register('ub_core:server:getFullStats', function(source)
    if not allowRead(source,'stats',1500) then return nil end
    local p = exports.qbx_core:GetPlayer(source)
    if not p then return nil end

    local cid = p.PlayerData.citizenid
    local meta = MySQL.single.await('SELECT * FROM ub_players_meta WHERE citizenid = ?', { cid }) or {}
    local lvl = meta.level or 0

    local house = MySQL.single.await('SELECT label, id FROM ub_properties WHERE owner = ? AND slot_cmd IN ("kuca","stan","vikendica") LIMIT 1', { cid })
    local businesses = MySQL.query.await('SELECT label FROM ub_properties WHERE owner = ? AND slot_cmd = "bizz" ORDER BY id', { cid }) or {}
    local bizNames={};for _,biz in ipairs(businesses) do bizNames[#bizNames+1]=biz.label end
    local garage = MySQL.single.await('SELECT label FROM ub_garages WHERE owner = ? LIMIT 1', { cid })
    local vehs = MySQL.query.await('SELECT vehicle, plate, slot_cmd FROM player_vehicles WHERE citizenid = ?', { cid }) or {}

    local vehNames = {}
    for _, v in ipairs(vehs) do
        vehNames[#vehNames + 1] = string.format('/%s: %s [%s]', v.slot_cmd or "vozilo", tostring(v.vehicle or "?"):upper(), v.plate or "?")
    end

    local gang = p.PlayerData.gang
    local job = p.PlayerData.job
    local orgLabel = 'Civil'
    local orgRank = '-'

    local ubOrg=UBOrganizationForCid and UBOrganizationForCid(cid)
    if ubOrg then
        orgLabel=ubOrg.label; orgRank=ubOrg.rank_label
    elseif gang and gang.name ~= 'none' then
        orgLabel = gang.label
        orgRank = gang.grade and gang.grade.name or 'Član'
    elseif job and (job.name == 'police' or job.name == 'mup' or job.name == 'saobracajna' or job.name == 'krim' or job.name == 'specijalna') then
        orgLabel = 'MUP (' .. job.label .. ')'
        orgRank = job.grade and job.grade.name or 'Policajac'
    end

    local current=exports.qbx_core:GetPlayer(source)
    if not current or current.PlayerData.citizenid~=cid then return nil end
    p=current
    return {
        fullName = (p.PlayerData.charinfo.firstname or 'Ime') .. '_' .. (p.PlayerData.charinfo.lastname or 'Prezime'),
        serverId = source,
        level = lvl,
        respect = meta.respect or 0,
        reqRespect = math.max(1, lvl) * (Economy.RespectPerLevel or 3),
        paydayMinutes = meta.payday_minutes or 0,
        phoneNumber = p.PlayerData.charinfo.phone or 'Nema mobitel',
        phoneCredit = meta.phone_credit or 0,
        cash = p.PlayerData.money.cash or 0,
        bank = p.PlayerData.money.bank or 0,
        gold = meta.gold_grams or 0,
        diamonds = meta.diamonds or 0,
        marriedTo = meta.married_to or 'Slobodan/na',
        orgLabel = orgLabel,
        orgRank = orgRank,
        orgBanPaydays = meta.org_ban_paydays or 0,
        hunger = math.floor(p.PlayerData.metadata.hunger or 100),
        thirst = math.floor(p.PlayerData.metadata.thirst or 100),
        houseLabel = house and string.format('%s (ID: %d)', house.label, house.id) or 'Nema',
        garageLabel = garage and garage.label or 'Nema',
        bizLabel = #bizNames>0 and table.concat(bizNames, ', ') or 'Nema',
        vehCount = #vehs,
        vehList = #vehNames > 0 and table.concat(vehNames, ', ') or 'Nema vozila'
    }
end)

-- E9: VIP remains cosmetic. Preserve existing capacity for manual review; no new donor slots.
RegisterCommand('dajslotvozila',function(src)
    if src~=0 and not exports.ub_core:IsUBHeadAdmin(src) then return end
    local msg='Dodatni donatorski slotovi nisu omogućeni. VIP pogodnosti su kozmetičke.'
    if src==0 then print('[UB E9] '..msg) else TriggerClientEvent('ox_lib:notify',src,{description=msg,type='error'}) end
end,false)

-- B7: persistent claim before any monetary side effect. Pending claims are never retried automatically.
local samples, activeSeconds = {}, {}
local function samePlayer(src,cid)
    local p=exports.qbx_core:GetPlayer(src)
    return p and p.PlayerData.citizenid==cid and p or nil
end
-- E9: do not claim a payday while a required integration is unavailable.
-- Once any side effect is possible, leave the claim pending on failure; never replay it.
local function settle(src,cid,hour,m)
    if not samePlayer(src,cid) then return 'skip' end
    if not UBPaydayReady() then return 'wait' end
    if UBK5WalletPending and UBK5WalletPending(cid) then return 'skip' end
    if tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM ub_payday_runs WHERE citizenid=? AND status='pending'",{cid}))>0 then return end
    if tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM ub_finance_operations WHERE citizenid=? AND status='pending'",{cid}))>0 then return end
    if tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM ub_org_finance WHERE citizenid=? AND status IN('pending','review')",{cid}))>0 then return end
    if not samePlayer(src,cid) then return 'skip' end
    if not UBPaydayReady() then return 'wait' end
    if MySQL.update.await("INSERT IGNORE INTO ub_payday_runs (citizenid,hour_id,stage) VALUES (?,?,'claimed')",{cid,hour})~=1 then return end
    local function phase(stage)
        if not samePlayer(src,cid) then error('character changed at '..stage) end
        if MySQL.update.await("UPDATE ub_payday_runs SET stage=? WHERE citizenid=? AND hour_id=? AND status='pending'",{stage,cid,hour})~=1 then error('cannot write payday phase '..stage) end
        if not samePlayer(src,cid) then error('character changed after '..stage) end
    end
    phase('job_started')
    local result=exports.ub_jobs:JobPayday(src,hour,cid)
    if not result then error('JobPayday failed; inspect pending claim') end
    phase('org_started')
    local orgPay=UBOrganizationPayday(src,cid,hour)
    if orgPay==nil then error('Organization payday failed; inspect pending claim') end
    if MySQL.update.await("UPDATE ub_payday_runs SET org_pay=? WHERE citizenid=? AND hour_id=? AND status='pending' AND stage='org_started'",{orgPay,cid,hour})~=1 then error('organization snapshot failed') end
    phase('org_paid')
    if result.unemployed then
        local n=orgPay>0 and 0 or UBEconomyPolicy.unemployment
        if MySQL.update.await("UPDATE ub_payday_runs SET job_key=?,base_pay=?,task_pay=0 WHERE citizenid=? AND hour_id=? AND status='pending'",{'unemployed',n,cid,hour})~=1 then error('unemployment snapshot failed') end
        if not samePlayer(src,cid) then error('character changed before unemployment') end
        if n>0 then
            if not exports.ub_core:CreditClassifiedCash(src,n,'ub-unemployment-payday','legal',cid) then error('unemployment credit failed') end
            if not exports.ub_core:RecordStateExpense('unemployment',n,'payday:'..cid..':'..hour) then error('treasury failed') end
        end
    end
    phase('job_paid')
    exports.qbx_core:Save(src)
    phase('rent_started')
    if GetResourceState('ub_vehicles')~='started' or not exports.ub_vehicles:ProcessEstateRent(src,hour,cid) then error('estate rent settlement failed') end
    phase('rent_settled')
    phase('finance_started')
    if not exports.ub_core:FinancePayday(src,hour,cid) then error('FinancePayday failed') end
    phase('finance_settled')
    exports.qbx_core:Save(src)
    local respect=m.respect+Economy.PayDayRespectReward
    local level=m.level
    local req=math.max(1,level)*Economy.RespectPerLevel
    if respect>=req then level=level+1; respect=respect-req end
    phase('progress_started')
    -- Atomic completion of UB metadata and journal (Qbox money is still a separate system).
    MySQL.update.await([[UPDATE ub_players_meta m JOIN ub_payday_runs r ON r.citizenid=m.citizenid
        SET m.level=?,m.respect=?,m.payday_minutes=0,r.stage='completed',r.status='completed'
        WHERE r.citizenid=? AND r.hour_id=? AND r.status='pending' AND r.stage='progress_started'
        AND m.level=? AND m.respect=?]],{level,respect,cid,hour,m.level,m.respect})
    if MySQL.scalar.await('SELECT status FROM ub_payday_runs WHERE citizenid=? AND hour_id=?',{cid,hour})~='completed' then error('payday completion did not commit') end
    local fresh=LoadMeta(cid)
    if samePlayer(src,cid) then
        if fresh then TriggerClientEvent('ub_core:client:syncMeta',src,fresh) end
        TriggerClientEvent('ox_lib:notify',src,{title='PayDay',description=orgPay>0 and ('Primio si PayDay, +1 Respekt i $%d organizacijske plate na račun!'):format(orgPay) or 'Primio si PayDay i +1 Respekt!',type='success'})
    end
    return 'settled'
end
local retryPayday={}
AddEventHandler('playerDropped',function() retryPayday[source]=nil; samples[source]=nil; activeSeconds[source]=nil end)
CreateThread(function()
    local lastHour=math.floor(os.time()/3600)
    while true do
        Wait(15000)
        local hour=math.floor(os.time()/3600)
        for _,id in ipairs(GetPlayers()) do
            local src=tonumber(id)
            local ok,err=pcall(function()
                local p=exports.qbx_core:GetPlayer(src); if not p then return end
                local cid=p.PlayerData.citizenid
                local ped=GetPlayerPed(src); if ped==0 then return end
                local pos=GetEntityCoords(ped)
                local prev=samples[src]
                samples[src]={cid=cid,pos=pos}
                if not prev or prev.cid~=cid then activeSeconds[src]=0; return end
                if #(pos-prev.pos)>=1.0 and GetEntityHealth(ped)>0 then
                    activeSeconds[src]=(activeSeconds[src] or 0)+15
                    if activeSeconds[src]>=60 and samePlayer(src,cid) then
                        local n=MySQL.update.await('UPDATE ub_players_meta SET payday_minutes=LEAST(60,payday_minutes+1) WHERE citizenid=?',{cid})
                        if n~=nil then activeSeconds[src]=activeSeconds[src]-60 end
                    end
                end
            end)
            if not ok then print('[ub B7 activity] '..tostring(err)) end
        end
        if hour>lastHour then
            lastHour=hour
            retryPayday={} -- never carry an unclaimed hour into another payday
            -- Quarantined faction code does not run in E9.
            if GetResourceState('ub_jobs')=='started' then
                local ok,err=pcall(function() exports.ub_jobs:RefreshFleet() end)
                if not ok then print('[UB E9 fleet] '..tostring(err)) end
            end
            for _,id in ipairs(GetPlayers()) do
                local src=tonumber(id)
                local ok,err=pcall(function()
                    local p=exports.qbx_core:GetPlayer(src); if not p then return end
                    local cid=p.PlayerData.citizenid; local m=LoadMeta(cid)
                    if m and m.payday_minutes>=Economy.PayDayMinMinutes then
                        local r=settle(src,cid,hour,m)
                        if r=='wait' and samePlayer(src,cid) and os.time()<hour*3600+300 then retryPayday[src]={cid=cid,hour=hour,untilAt=hour*3600+300} end
                    end
                end)
                if not ok then print('[ub B7 payday] '..tostring(err)) end
            end
        end
        for src,q in pairs(retryPayday)do
            if q.hour~=hour or os.time()>=q.untilAt or not samePlayer(src,q.cid) then retryPayday[src]=nil
            elseif UBPaydayReady() then
                -- A claim might exist even if a SQL call failed: remove queue before attempting settlement.
                retryPayday[src]=nil
                local ok,err=pcall(function()
                    local m=LoadMeta(q.cid)
                    if m and m.payday_minutes>=Economy.PayDayMinMinutes then
                        local r=settle(src,q.cid,q.hour,m)
                        if r=='wait' and samePlayer(src,q.cid) then retryPayday[src]=q end
                    end
                end)
                if not ok then print('[UB K5 deferred payday] '..tostring(err))end
            end
        end
    end
end)
