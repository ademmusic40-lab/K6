-- ub_jobs / client / work_routes.lua
-- Generički pokretač zadataka: komanda posla -> server dodijeli tačku -> idi -> [E] -> progress bar -> server isplati.

local activeTask = nil   -- { coords, label, duration, scenario, radius, job }

local function HudTask(data) TriggerEvent('ub_hud:client:setTask', data) end

local function GroundZ(x, y, zHint)
    local found, z = GetGroundZFor_3dCoord(x, y, zHint + 50.0, false)
    return found and z or zHint
end

local function StartTask(jobKey)
    if GetCurrentUbJob() ~= jobKey then
        return lib.notify({ title = 'Pogrešan posao', description = 'Nisi zaposlen na ovom poslu! Kucaj /poslovi.', type = 'error' })
    end
    if activeTask then
        return lib.notify({ title = 'Zadatak aktivan', description = 'Već imaš označenu tačku (/otkazizadatak).', type = 'warning' })
    end

    local t, err = lib.callback.await('ub_jobs:server:requestTask', false, jobKey)
    if not t then
        return lib.notify({ title = 'Posao', description = err or 'Nije moguće dobiti zadatak.', type = 'error' })
    end

    activeTask = { coords = t.coords, label = t.label, duration = t.duration, scenario = t.scenario, radius = t.radius, job = jobKey }
    SetNewWaypoint(t.coords.x, t.coords.y)
    HudTask({ title = t.label, sub = 'Idi na označenu lokaciju (GPS)', progress = nil })
    lib.notify({ title = 'Novi zadatak', description = t.label .. ' — prati GPS.', type = 'inform' })
end

for jobKey, cfg in pairs(JobsConfig.List) do
    if cfg.task and jobKey ~= 'drvosjeca' and jobKey ~= 'bankar_transport' then
        RegisterCommand(cfg.cmd, function() StartTask(jobKey) end, false)
    end
end

RegisterCommand('otkazizadatak', function()
    if not activeTask then return end
    activeTask = nil
    TriggerServerEvent('ub_jobs:server:cancelTask')
    HudTask(nil)
    lib.hideTextUI()
    lib.notify({ title = 'Zadatak', description = 'Zadatak otkazan.', type = 'inform' })
end, false)

AddEventHandler('ub_jobs:client:jobChanged', function()
    if activeTask then
        activeTask = nil
        HudTask(nil)
        lib.hideTextUI()
    end
end)

CreateThread(function()
    local textShown = false
    while true do
        local sleep = 800
        if activeTask then
            local p = GetEntityCoords(PlayerPedId())
            local c = activeTask.coords
            local dx, dy = p.x - c.x, p.y - c.y
            local dist = math.sqrt(dx * dx + dy * dy)
            HudTask({ title = activeTask.label, sub = string.format('Udaljenost: %d m', math.floor(dist)), progress = nil })

            if dist < 60.0 then
                sleep = 0
                local gz = GroundZ(c.x, c.y, c.z)
                DrawMarker(1, c.x, c.y, gz - 0.9, 0,0,0, 0,0,0, activeTask.radius * 1.2, activeTask.radius * 1.2, 1.4, 255,200,0,150, false,true,2,false,nil,nil,false)
                if dist < activeTask.radius then
                    if not textShown then lib.showTextUI('[E] ' .. activeTask.label) textShown = true end
                    if IsControlJustReleased(0, 38) then
                        lib.hideTextUI() textShown = false
                        local task = activeTask
                        local allowed=lib.callback.await('ub_jobs:server:beginTask',false)
                        if not allowed then lib.notify({type='error',description='Stani na označenu tačku i provjeri službeno vozilo.'}) else
                        local done = lib.progressBar({
                            duration = task.duration, label = task.label .. '...', useWhileDead = false, canCancel = true,
                            disable = { move = (task.scenario ~= nil), car = false, combat = true },
                            anim = task.scenario and { scenario = task.scenario } or nil
                        })
                        if done then
                            activeTask = nil
                            HudTask(nil)
                            local ok=lib.callback.await('ub_jobs:server:completeTask2',false)
                            if not ok then TriggerServerEvent('ub_jobs:server:cancelTask'); lib.notify({type='error',description='Zadatak nije potvrđen.'}) end
                        else
                            TriggerServerEvent('ub_jobs:server:cancelTask'); activeTask=nil; HudTask(nil)
                        end
                        end
                    end
                elseif textShown then
                    lib.hideTextUI() textShown = false
                end
            elseif textShown then
                lib.hideTextUI() textShown = false
            end
        end
        Wait(sleep)
    end
end)

-- E9: these are deliberately disabled until their server-side systems exist.
RegisterCommand('istovarirobu',function() lib.notify({type='error',description='Snabdijevanje privatnih firmi još nije aktivno. Koristi redovnu rutu dostave.'}) end,false)


-- E5.3: these legacy commands performed unverified or destructive actions on entities.


RegisterNetEvent('ub_jobs:client:taskExpired',function() activeTask=nil; HudTask(nil); lib.hideTextUI() end)
