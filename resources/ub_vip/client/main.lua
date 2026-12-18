local ubDialog = UBUI or lib
local myVipTier = 0
local boomboxObj = nil
local boomboxSoundId = nil
local radioSounds={}
local function audioReady()
 if GetResourceState('xsound')=='started' then return true end
 lib.notify({title='VIP',description='Audio resurs nije dostupan.',type='inform'});return false
end
local function cleanup()
 if boomboxObj and DoesEntityExist(boomboxObj) then DeleteEntity(boomboxObj) end
 boomboxObj=nil
 if GetResourceState('xsound')=='started' then
  if boomboxSoundId then pcall(function() exports.xsound:Destroy(boomboxSoundId) end) end
  for id in pairs(radioSounds) do pcall(function() exports.xsound:Destroy(id) end) end
 end
 boomboxSoundId=nil;radioSounds={}
 ResetPedMovementClipset(PlayerPedId(),0.25)
end

RegisterNetEvent('ub_vip:client:syncVip', function(tier)
    local previous=myVipTier
    myVipTier = tonumber(tier) or 0
    if myVipTier<previous then cleanup() end
end)

RegisterCommand('vip', function()
    if myVipTier < 1 then
        return lib.notify({ title = 'VIP Sistem', description = 'Nemaš aktivan VIP paket!', type = 'error' })
    end

    local ped = PlayerPedId()
    local inVeh = IsPedInAnyVehicle(ped, false)
    local isPlatinum = (myVipTier >= 2)
    local tierLabel = isPlatinum and '💎 PLATINUM VIP' or '⭐ GOLD VIP'

    local options = {
        { title = '🌈 [GOLD] Neonke na vozilu', icon = 'lightbulb', disabled = not inVeh, onSelect = function() OpenNeonMenu() end },
        { title = '💡 [GOLD] Xenon svjetla u boji', icon = 'car-on', disabled = not inVeh, onSelect = function() OpenXenonMenu() end },
        { title = '🖼️ [GOLD] Livery (Naljepnice)', icon = 'brush', disabled = not inVeh, onSelect = function() OpenLiveryMenu() end },
        { title = '📻 [GOLD] VIP Radio u vozilu', icon = 'radio', disabled = not inVeh, onSelect = function() OpenCarRadioDialog() end },
        { title = '🔊 [GOLD] Prenosivi Boombox na podu', icon = 'volume-high', onSelect = function() OpenBoomboxMenu() end },
        {
            title = '🎨 [PLATINUM] Unikatne VIP boje vozila',
            description = isPlatinum and 'Kameleon, Zlato, Krom i perla efekti' or '🔒 Zahtijeva Platinum VIP!',
            icon = 'palette',
            disabled = (not inVeh) or (not isPlatinum),
            onSelect = function() OpenUniquePaintsMenu() end
        },
        {
            title = '🪪 [PLATINUM] Custom Tablice (1 vozilo)',
            description = 'Promjena tablica dostupna samo redovnom registracijom.',
            icon = 'id-card',
            disabled = true,
            onSelect = function()
                local veh = GetVehiclePedIsIn(ped, false)
                local oldPlate = GetVehicleNumberPlateText(veh):gsub('%s+', '')
                local inp = ubDialog.inputDialog('Platinum Custom Tablice', { { type = 'input', label = 'Tekst tablice (max 8)', max = 8, required = true } })
                if inp and inp[1] then TriggerServerEvent('ub_vip:server:changePlate', oldPlate, inp[1]) end
            end
        },
        {
            title = '🚶 [PLATINUM] VIP Stilovi hoda (/viphod)',
            description = isPlatinum and 'Promijeni stil hoda karaktera' or '🔒 Zahtijeva Platinum VIP!',
            icon = 'person-walking',
            disabled = not isPlatinum,
            onSelect = function() OpenWalkStyleMenu() end
        }
    }

    ubDialog.registerContext({ id = 'ub_vip_main', title = tierLabel .. ' — United Balkan', options = options })
    ubDialog.showContext('ub_vip_main')
end, false)

-- E8: do not mutate any real vehicle's tuning from the legacy VIP client menus.
local function openManagedTuning()
    lib.notify({title='UB Tuning',description='Kozmetičke modifikacije se sada ugrađuju i trajno spremaju u tuning radionici. Koristi /tuning.',type='inform'})
end
function OpenNeonMenu() openManagedTuning() end
function OpenXenonMenu() openManagedTuning() end
function OpenUniquePaintsMenu() openManagedTuning() end
function OpenLiveryMenu() openManagedTuning() end

function OpenCarRadioDialog()
    if myVipTier<1 or not audioReady() then return end
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    if veh == 0 then return end
    local soundId = 'ub_car_radio_' .. NetworkGetNetworkIdFromEntity(veh)
    local inp = ubDialog.inputDialog('VIP Radio u autu', {
        { type = 'input', label = 'YouTube / MP3 link (prazno = ugasi)', required = false },
        { type = 'slider', label = 'Jačina (%)', min = 10, max = 100, default = 60 }
    })
    if not inp or myVipTier<1 or not audioReady() then return end
    if not inp[1] or inp[1] == '' then return exports.xsound:Destroy(soundId) end
    exports.xsound:PlayUrlPos(soundId, inp[1], (inp[2] or 60) / 100.0, GetEntityCoords(veh), false)
    exports.xsound:Distance(soundId, 25.0)
    radioSounds[soundId]=true
    CreateThread(function()
        while radioSounds[soundId] and myVipTier>0 and GetResourceState('xsound')=='started' and DoesEntityExist(veh) and exports.xsound:soundExists(soundId) do
            exports.xsound:Position(soundId, GetEntityCoords(veh))
            Wait(250)
        end
    end)
end

function OpenBoomboxMenu()
    if myVipTier<1 or not audioReady() then return end
    ubDialog.registerContext({
        id = 'ub_vip_boombox',
        title = 'VIP Boombox',
        menu = 'ub_vip_main',
        options = {
            {
                title = '📻 Spusti Boombox i pusti muziku',
                onSelect = function()
                    if myVipTier<1 or not audioReady() or (boomboxObj and DoesEntityExist(boomboxObj)) then return end
                    local inp = ubDialog.inputDialog('Boombox Muzika', { { type = 'input', label = 'YouTube / MP3 link', required = true } })
                    if not inp or not inp[1] or myVipTier<1 or not audioReady() then return end
                    local c = GetOffsetFromEntityInWorldCoords(PlayerPedId(), 0.0, 1.0, -0.95)
                    lib.requestModel('prop_boombox_01')
                    boomboxObj = CreateObject(GetHashKey('prop_boombox_01'), c.x, c.y, c.z, false, false, false)
                    PlaceObjectOnGroundProperly(boomboxObj)
                    FreezeEntityPosition(boomboxObj, true)
                    boomboxSoundId = 'ub_boombox_' .. GetPlayerServerId(PlayerId())
                    exports.xsound:PlayUrlPos(boomboxSoundId, inp[1], 0.65, c, false)
                    exports.xsound:Distance(boomboxSoundId, 30.0)
                end
            },
            {
                title = '⬆️ Pokupi Boombox',
                onSelect = function()
                    if boomboxObj and DoesEntityExist(boomboxObj) then DeleteEntity(boomboxObj) boomboxObj = nil end
                    if boomboxSoundId and GetResourceState('xsound')=='started' and exports.xsound:soundExists(boomboxSoundId) then exports.xsound:Destroy(boomboxSoundId) boomboxSoundId = nil end
                end
            }
        }
    })
    ubDialog.showContext('ub_vip_boombox')
end

function OpenWalkStyleMenu()
    local opts = {}
    for _, w in ipairs(VipConfig.WalkStyles) do
        opts[#opts + 1] = {
            title = w.label,
            onSelect = function()
                if myVipTier<2 then return end
                local ped = PlayerPedId()
                if not w.clipset then ResetPedMovementClipset(ped, 0.25)
                else RequestAnimSet(w.clipset) while not HasAnimSetLoaded(w.clipset) do Wait(10) end SetPedMovementClipset(ped, w.clipset, 0.25) end
            end
        }
    end
    ubDialog.registerContext({ id = 'ub_vip_walk', title = 'Platinum VIP Hod', menu = 'ub_vip_main', options = opts })
    ubDialog.showContext('ub_vip_walk')
end

RegisterCommand('viphod', function()
    if myVipTier < 2 then return lib.notify({ title = 'Platinum VIP', description = 'Samo za Platinum VIP!', type = 'error' }) end
    OpenWalkStyleMenu()
end, false)

-- Legacy plate mutation removed; only registration can change a plate.
RegisterNetEvent('QBCore:Client:OnPlayerUnload',function() myVipTier=0;cleanup() end)
AddEventHandler('onResourceStop',function(r) if r==GetCurrentResourceName() then cleanup() end end)
