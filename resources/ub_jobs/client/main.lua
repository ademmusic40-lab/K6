local ubDialog = UBUI or lib
-- ub_jobs / client / main.lua
local currentJobKey = nil
local currentJobCfg = nil
local k4=GetConvarInt('ub_k4_enabled',0)==1
local mapReady=GetConvarInt('ub_job_layout_enabled',0)~=1 and not k4
local mapLoading=false
function UBJobClientMapReady()return mapReady end
local function syncMap()
 if mapReady then return true end
 if mapLoading then return false end
 mapLoading=true
 local ok,r=pcall(lib.callback.await,'ub_jobs:server:jobMapPublic',false)
 if not ok then mapLoading=false;return false end
 if r and type(r.bases)=='table' and type(r.forest)=='table' then
  local complete=true
  for j in pairs(JobsConfig.List)do local p=r.bases[j];if not p or type(p.x)~='number' or type(p.y)~='number' or type(p.z)~='number' then complete=false;break end end
  if k4 then
   if type(r.rules)~='table' then complete=false else
    for j,c in pairs(JobsConfig.List)do
     local v=r.rules[j]
     if type(v)~='table' then complete=false;break end
     for _,field in ipairs({'minLevel','salary','cap','quitPaydays','fleetCount','taskPay','enabled'})do
      if type(v[field])~='number' then complete=false;break end
     end
    end
   end
  end
  if #r.forest~=#DrvosjecaConfig.forest then complete=false end
  for _,p in ipairs(r.forest)do if type(p.x)~='number' or type(p.y)~='number' or type(p.z)~='number' or type(p.w)~='number' then complete=false;break end end
  if complete then
   for j,c in pairs(JobsConfig.List)do local p=r.bases[j];c.base=vector3(p.x,p.y,p.z)
    if k4 then
     local v=r.rules[j]
     for _,field in ipairs({'minLevel','salary','cap','quitPaydays','fleetCount','taskPay'})do c[field]=v[field]end
     c.k4Disabled=v.enabled==0
    end
   end
   for i,p in ipairs(r.forest)do DrvosjecaConfig.forest[i]=vector4(p.x,p.y,p.z,p.w)end
   DrvosjecaConfig.base=JobsConfig.List.drvosjeca.base
   mapReady=true
  end
 end
 mapLoading=false
 return mapReady
end
local function waitMap()
 while not syncMap() do Wait(2000) end
end

function IsPlayerPolice()
    local pData = (QBX and QBX.PlayerData)
    local jName = pData and pData.job and pData.job.name or ''
    return JobsConfig.PoliceJobNames[jName] == true
end
exports('IsPlayerPolice', IsPlayerPolice)

function GetCurrentUbJob() return currentJobKey end
exports('GetCurrentUbJob', GetCurrentUbJob)

exports('GetCurrentJobInfo', function()
    if not currentJobKey or not currentJobCfg then return nil end
    return { key = currentJobKey, label = currentJobCfg.label, cmd = currentJobCfg.cmd,
             hint = currentJobCfg.task and currentJobCfg.task.label or nil }
end)

RegisterNetEvent('ub_jobs:client:setCurrentJob', function(jKey, jCfg)
    if not mapReady then waitMap() end
    currentJobKey = jKey
    currentJobCfg = jCfg and JobsConfig.List[jKey] or nil
    TriggerEvent('ub_jobs:client:jobChanged', jKey)
    if currentJobCfg and currentJobCfg.base then
        SetNewWaypoint(currentJobCfg.base.x, currentJobCfg.base.y)
    end
end)

-- /poslovi otvara novi NUI "Biro Rada"
RegisterCommand('poslovi', function()
    if k4 and not syncMap() then return lib.notify({type='error',description='Pravila poslova još nisu dostupna.'})end
    local list = {}
    for key, cfg in pairs(JobsConfig.List) do
        list[#list + 1] = { key = key, label = cfg.label, minLevel = cfg.minLevel, salary=cfg.salary, cap=cfg.cap, quitPaydays=cfg.quitPaydays, cmd = '/' .. cfg.cmd, locked=cfg.k4Disabled==true or JobsConfig.LockedSpecialJobs[key]==true, fleetCount = cfg.fleetCount, license = cfg.license, vehicle = cfg.vehicle ~= nil, requireCategoryB = cfg.requireCategoryB == true }
    end
    table.sort(list, function(a, b)
        if a.minLevel ~= b.minLevel then return a.minLevel < b.minLevel end
        return a.label < b.label
    end)
    local illegal = {}
    for _, ij in ipairs(JobsConfig.IllegalJobs) do local lim = JobsConfig.IllegalLimits[ij.id] or {}; illegal[#illegal + 1] = { label = ij.label, desc = ij.desc, level = lim.level, cap = lim.cap, count = lim.count, locked=GetConvarInt('ub_illegal_jobs_enabled',0)~=1 } end

    local eligibility=lib.callback.await('ub_core:server:illegalJobEligibility',false)
    exports.ub_hud:OpenJobs({
        level = exports.ub_core:GetPlayerLevel() or 1,
        current = currentJobKey,
        jobs = list,
        illegal = illegal,
        illegalBlocked = not eligibility or not eligibility.allowed,
        illegalReason = eligibility and eligibility.reason or 'Registar organizacija nije dostupan.',
        police = IsPlayerPolice()
    })
end, false)

RegisterCommand('koord', function()
    local c = GetEntityCoords(PlayerPedId())
    local h = GetEntityHeading(PlayerPedId())
    local s = string.format('vec3(%.1f, %.1f, %.1f)  heading %.1f', c.x, c.y, c.z, h)
    print('[ub_jobs] ' .. s)
    lib.setClipboard(s)
    lib.notify({ title = 'Koordinate', description = s .. ' (kopirano)', type = 'inform' })
end, false)

-- Blipovi + baza posla (marker, E za službeno vozilo)
CreateThread(function()
    waitMap()
    for _, cfg in pairs(JobsConfig.List) do
        local b = AddBlipForCoord(cfg.base.x, cfg.base.y, cfg.base.z)
        SetBlipSprite(b, cfg.blip or 280)
        SetBlipScale(b, 0.70)
        SetBlipColour(b, 3)
        SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentString('Posao: ' .. cfg.label)
        EndTextCommandSetBlipName(b)
    end

    local shown = false
    while true do
        local sleep = 1000
        if currentJobKey and currentJobCfg then
            local p = GetEntityCoords(PlayerPedId())
            local dx, dy = p.x - currentJobCfg.base.x, p.y - currentJobCfg.base.y
            local dist = math.sqrt(dx * dx + dy * dy)
            if dist < 15.0 then
                sleep = 0
                DrawMarker(27, currentJobCfg.base.x, currentJobCfg.base.y, currentJobCfg.base.z - 0.95, 0,0,0, 0,0,0, 1.5,1.5,1.0, 40,200,100,180, false,true,2,false,nil,nil,false)
                if dist < 2.5 then
                    if not shown then
                        lib.showTextUI(string.format('[E] Baza posla (%s) — službeno vozilo | /%s', currentJobCfg.label, currentJobCfg.cmd))
                        shown = true
                    end
                    if IsControlJustReleased(0, 38) then
                        if currentJobCfg.vehicle then
                            ExecuteCommand('sluzbenovozilo')
                        else
                            lib.notify({ title = currentJobCfg.label, description = 'Za ovaj posao nije potrebno vozilo — kucaj /' .. currentJobCfg.cmd, type = 'inform' })
                        end
                    end
                elseif shown then
                    lib.hideTextUI() shown = false
                end
            elseif shown then
                lib.hideTextUI() shown = false
            end
        end
        Wait(sleep)
    end
end)

CreateThread(function() Wait(5000); waitMap(); TriggerServerEvent('ub_jobs:server:restoreEmployment') end)
RegisterNetEvent('QBCore:Client:OnPlayerLoaded',function() CreateThread(function() waitMap(); TriggerServerEvent('ub_jobs:server:restoreEmployment') end) end)
RegisterNetEvent('ub_jobs:client:visitJob',function(key)
 if not mapReady then return lib.notify({type='error',description='Mape poslova još nisu dostupne.'})end
 local cfg=JobsConfig.List[key]; if not cfg then return end
 SetNewWaypoint(cfg.base.x,cfg.base.y)
 lib.notify({title=cfg.label,description=('Osnovica $%d | Limit $%d | Otkaz %d paydaya. Na bazi /zaposlise %s'):format(cfg.salary,cfg.cap,cfg.quitPaydays,key)})
end)
RegisterCommand('zaposlise',function(_,args)
 if not mapReady then return lib.notify({type='error',description='Mape poslova još nisu dostupne.'})end
 local key=args[1]; local cfg=JobsConfig.List[key]; if not cfg then return end
 if cfg.k4Disabled or JobsConfig.LockedSpecialJobs[key] then return lib.notify({type='error',description='Poseban posao je zaključan do integracije.'}) end
 if #(GetEntityCoords(PlayerPedId())-cfg.base)>5 then return end
 if ubDialog.alertDialog({header=cfg.label,content=('Osnovica $%d, limit $%d, staž %d paydaya. Komanda /%s. Dozvola: %s'):format(cfg.salary,cfg.cap,cfg.quitPaydays,cfg.cmd,cfg.license or 'nije potrebna'),cancel=true,labels={confirm='DA',cancel='NE'}})=='confirm' then TriggerServerEvent('ub_jobs:server:selectCivilJob',key) end
end,false)
