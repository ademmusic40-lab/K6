-- ub_hud / client / main.lua  (NUI HUD, F1 vodič, TAB lista, /stats, Biro Rada)

local civilJob = 'Nezaposlen'
local turf = nil
local jailSeconds = 0
local hudVisible = true
local panelOpen = false
local currentPanel = nil
local scoreHeld = false
local wasHidden = false
-- K3.2: local, persistent visual settings. No economic or gameplay writes.
local MONEY_DURATION = 10000
local defaults = {moneyScale=45,needsScale=70,vehicleScale=50,moneyMode='temporary'}
local function clamp(v,lo,hi,fallback)
    v=tonumber(v)
    if not v or v~=v or v==math.huge or v==-math.huge then return fallback end
    return math.max(lo,math.min(hi,v))
end
local scale = clamp(GetResourceKvpString('ub_hud_scale'),0.7,1.8,1.0)
local settings={}
for _,k in ipairs({'moneyScale','needsScale','vehicleScale'}) do
    settings[k]=clamp(GetResourceKvpString('ub_hud_'..k),30,120,defaults[k])
end
settings.moneyMode = GetResourceKvpString('ub_hud_moneyMode')=='always' and 'always' or defaults.moneyMode
local shownAt=nil
local function Send(msg) SendNUIMessage(msg) end
local function SettingsView()
    return {scale=scale,moneyScale=settings.moneyScale,needsScale=settings.needsScale,vehicleScale=settings.vehicleScale,moneyMode=settings.moneyMode}
end
local function SendSettings() Send({type='hudSettings',data=SettingsView()}) end
local function MoneyVisible()
    if currentPanel=='hudSettings' or settings.moneyMode=='always' then return true end
    if shownAt==nil then return false end
    local elapsed=GetGameTimer()-shownAt
    if elapsed<0 or elapsed>=MONEY_DURATION then shownAt=nil; return false end
    return true
end

-- ---------------------------------------------------------------- eventi (iste imena kao prije)
RegisterNetEvent('ub_hud:client:updateCivilJob', function(lbl) civilJob = lbl or 'Nezaposlen' end)
RegisterNetEvent('ub_hud:client:setTurfHud', function(data) turf = data end)
RegisterNetEvent('ub_hud:client:updateTurfHudScore', function(att, def)
    if turf then turf.attScore = att turf.defScore = def end
end)
RegisterNetEvent('ub_hud:client:setJailHud', function(sec) jailSeconds = sec or 0 end)
AddEventHandler('ub_hud:client:setTask', function(data) Send({ type = 'task', data = data }) end)

CreateThread(function()
    while true do
        Wait(1000)
        -- G6.3 jail seconds are confirmed by the server, not decremented locally.
        if turf and turf.timeLeft and turf.timeLeft > 0 then turf.timeLeft = turf.timeLeft - 1 end
    end
end)

-- ---------------------------------------------------------------- skala
local function ApplyScale(v)
    scale=clamp(v,0.7,1.8,scale)
    SetResourceKvp('ub_hud_scale',tostring(scale))
    SendSettings()
end
local function SaveHudOption(key,value)
    if key=='scale' then
        local n=clamp(value,.7,1.8,nil)
        if not n then return false end
        ApplyScale(n);return true
    elseif key=='reset' then
        scale=1.0;SetResourceKvp('ub_hud_scale',tostring(scale))
        for k,v in pairs(defaults) do settings[k]=v;SetResourceKvp('ub_hud_'..k,tostring(v)) end
        shownAt=nil
    elseif key=='moneyMode' then
        if value~='temporary' and value~='always' then return false end
        settings.moneyMode=value;shownAt=nil
        SetResourceKvp('ub_hud_'..key,value)
    elseif key=='moneyScale' or key=='needsScale' or key=='vehicleScale' then
        local n=clamp(value,30,120,nil)
        if not n then return false end
        settings[key]=n
        SetResourceKvp('ub_hud_'..key,tostring(n))
    else return false end
    SendSettings();return true
end

RegisterCommand('hudscale', function(_, args)
    local v=clamp(args[1],0.7,1.8,nil)
    if not v then return lib.notify({ title = 'HUD', description = 'Upotreba: /hudscale 0.7 - 1.8 (trenutno ' .. scale .. ')', type = 'inform' }) end
    ApplyScale(v)
end, false)
RegisterCommand('hud', function()
    hudVisible=not hudVisible
    if not hudVisible then shownAt=nil;Send({type='hideHud'});wasHidden=true end
end, false)

local function ShowMoney()
    if not hudVisible or panelOpen or IsNuiFocused() or IsPauseMenuActive() or not LocalPlayer.state.isLoggedIn then return end
    shownAt=GetGameTimer()
    Send({type='moneyVisibility',show=true})
end
RegisterCommand('novac',ShowMoney,false)
RegisterKeyMapping('novac','UnitedBalkan: prikaži novac na 10 sekundi','keyboard','F7')

CreateThread(function() Wait(1000);SendSettings() end)

-- ---------------------------------------------------------------- HUD petlja
local reqPerLevel = 3
CreateThread(function()
    Wait(3000)
    local ok, eco = pcall(function() return exports.ub_core:GetEconomy() end)
    if ok and eco and eco.RespectPerLevel then reqPerLevel = eco.RespectPerLevel end
end)

-- sakrij GTA-ov novac (imamo svoj)
CreateThread(function()
    while true do
        HideHudComponentThisFrame(3)
        HideHudComponentThisFrame(4)
        Wait(0)
    end
end)

local function GetMeta()
    local ok, m = pcall(function() return exports.ub_core:GetPlayerMeta() end)
    return (ok and m) or { level = 1, respect = 0 }
end

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local hide = (not hudVisible) or IsPauseMenuActive() or not LocalPlayer.state.isLoggedIn
        if hide then
            if not LocalPlayer.state.isLoggedIn or not hudVisible then shownAt=nil end
            if not wasHidden then Send({ type = 'hideHud' }) wasHidden = true end
            Wait(500)
        else
            wasHidden = false
            local pData = (QBX and QBX.PlayerData) or {}
            local meta = GetMeta()
            local money = pData.money or {}
            local md = pData.metadata or {}

            local veh = GetVehiclePedIsIn(ped, false)
            local vdata = nil
            if veh ~= 0 then
                local class=GetVehicleClass(veh)
                if GetPedInVehicleSeat(veh,-1)==ped or class~=8 then
                    local state=Entity(veh).state
                    -- Use UB's authoritative replicated fuel first, not stale vanilla fuel.
                    local fuel=state.ubFuelPercent
                    if type(fuel)~='number' or fuel~=fuel then fuel=state.fuel end
                    if type(fuel)~='number' or fuel~=fuel then fuel=GetVehicleFuelLevel(veh) end
                    local maintenance=state.ubMaintenance
                    local engineFault=type(maintenance)=='table' and maintenance.road==true and maintenance.fault==true
                    vdata={
                        speed=math.max(0,math.floor(GetEntitySpeed(veh)*3.6)),
                        fuel=clamp(fuel,0,100,0),
                        fuelKind=state.ubFuelKind=='electric' and 'electric' or 'petrol',
                        eng=clamp(GetVehicleEngineHealth(veh)/10,0,100,0),
                        engineFault=engineFault,
                        conditionApplicable=class~=13,
                        beltApplicable=class~=8 and (class<13 or class>=17) and class~=21,
                        belt=LocalPlayer.state.seatbelt and true or false
                    }
                end
            end

            Send({ type = 'hud', data = {
                armor = GetPedArmour(ped),
                hunger = md.hunger or 100,
                thirst = md.thirst or 100,
                moneyVisible = MoneyVisible(),
                cash = money.cash or 0,
                bank = money.bank or 0,
                level = meta.level or 1,
                respect = meta.respect or 0,
                reqRespect = (meta.level or 1) * reqPerLevel,
                job = civilJob,
                veh = vdata,
                wanted = GetPlayerWantedLevel(PlayerId()),
                jail = jailSeconds,
                turf = turf
            } })
            Wait(vdata and 90 or 250)
        end
    end
end)

-- ---------------------------------------------------------------- paneli
local function OpenPanel(name, data)
    if panelOpen or IsNuiFocused() then return end
    panelOpen = true
    currentPanel=name
    SetNuiFocus(true, true)
    Send({ type = 'open', panel = name, data = data })
end

local function ClosePanel()
    if not panelOpen then return end
    panelOpen = false
    currentPanel=nil
    SetNuiFocus(false, false)
    Send({ type = 'close' })
end

RegisterNUICallback('close', function(_, cb) ClosePanel() cb('ok') end)

exports('OpenJobs', function(data) OpenPanel('jobs', data) end)

RegisterNUICallback('jobSelect', function(d, cb)
    ClosePanel()
    if d and d.key then TriggerEvent('ub_jobs:client:visitJob', d.key) end
    cb('ok')
end)
RegisterNUICallback('jobQuit', function(_, cb)
    ClosePanel()
    TriggerServerEvent('ub_jobs:server:quitCivilJob')
    cb('ok')
end)
RegisterNUICallback('ask', function(d, cb)
    ClosePanel()
    if d and d.text and #d.text > 0 then ExecuteCommand('pitaj ' .. d.text) end
    cb('ok')
end)
RegisterNUICallback('report', function(d, cb)
    ClosePanel()
    if d and d.id and d.text then ExecuteCommand('prijavi ' .. d.id .. ' ' .. d.text) end
    cb('ok')
end)
RegisterNUICallback('hudScale', function(d, cb)
    if type(d)=='table' then
        if d.delta=='reset' then ApplyScale(1.0) else ApplyScale(scale+(tonumber(d.delta) or 0)) end
    end
    cb('ok')
end)
RegisterNUICallback('hudSettings',function(d,cb)
    if panelOpen and (currentPanel=='hudSettings' or currentPanel=='guide') and type(d)=='table' and SaveHudOption(d.key,d.value) then cb({ok=true})
    else cb({ok=false});SendSettings() end
end)
RegisterCommand('hudpostavke',function()
    if currentPanel=='hudSettings' then ClosePanel();return end
    if not LocalPlayer.state.isLoggedIn or IsPauseMenuActive() then return end
    OpenPanel('hudSettings',SettingsView())
end,false)

-- ---------------------------------------------------------------- /stats
RegisterCommand('stats', function()
    local s = lib.callback.await('ub_core:server:getFullStats', false)
    if not s then return end
    s.civilJob = civilJob
    OpenPanel('stats', s)
end, false)

-- ---------------------------------------------------------------- vodič (F1)
local function BuildGuide()
    local jobLine = civilJob
    local okInfo, info = pcall(function() return exports.ub_jobs:GetCurrentJobInfo() end)
    local jobLines = {
        { '/poslovi', 'Biro Rada: izaberi posao, daj otkaz, pregled ilegalnih poslova' },
        { 'Baza posla', 'Dođi na zeleni marker i pritisni [E] za službeno vozilo' },
        { '/otkazizadatak', 'Otkaži trenutnu tačku zadatka' },
    }
    if okInfo and info then
        table.insert(jobLines, 1, { 'Tvoj posao: ' .. info.label, '/' .. info.cmd .. (info.hint and (' — ' .. info.hint) or '') })
    else
        table.insert(jobLines, 1, { 'Tvoj posao: ' .. jobLine, 'Trenutno nemaš civilni posao. Kucaj /poslovi!' })
    end
    jobLines[#jobLines + 1] = { '/kosi', 'Vrtlar: izaberi teren (mali/srednji/veliki), plata zavisi od površine' }
    jobLines[#jobLines + 1] = { '/otkazikosenje', 'Vrtlar: odustani od terena' }
    jobLines[#jobLines + 1] = { '/popravi [cijena]', 'Mehaničar: popravka vozila u blizini' }
    jobLines[#jobLines + 1] = { '/natovari  /istovari', 'Šlepa: utovar iza šlepe, istovar na deponiji' }
    jobLines[#jobLines + 1] = { '/istovarirobu', 'Dostavljač: istovar robe u biznis' }
    jobLines[#jobLines + 1] = { '/dj [link] | /dj stop', 'DeeJay: muzika u klubu' }

    return {
        scale = scale,
        hudSettings = SettingsView(),
        tabs = {
            { label = 'Osnovno', lines = {
                { 'F1', 'Otvori / zatvori ovaj vodič' },
                { 'TAB (drži)', 'Lista igrača' },
                { 'M  ili  /mobitel', 'Mobitel' },
                { '/stats', 'Lična karta: level, novac, imovina, vozila' },
                { '/izaberispawn', 'Izaberi gdje se spawnuješ' },
                { '/bankomat', 'Banka' },
                { '/kazne  /platikaznu', 'Vlastite kazne, dosje i plaćanje iz banke' },
                { '/trafika', 'Kiosk (kredit, imenik, kanister, uže)' },
                { '/koristi', 'Hrana, piće, cigarete, ilegalni RP predmeti i prva pomoć iz inventara' },
                { '/odjeca  /torba  /rever', 'Odjeća, torba i unutrašnji rever za oružje' },
                { '/vip  /viphod', 'VIP meni' },
                { '/oglas  /kockaj', 'Oglasi i kockanje' },
                { 'F7  /novac', 'Prikaži novac i status na 10 sekundi' },
                { '/hudpostavke', 'Pojedinačne veličine i način prikaza novca' },
                { '/hudscale  /hud', 'Ukupna veličina i uključivanje HUD-a' },
            } },
            { label = 'Vozila', lines = {
                { '/v  ...  /v10', 'Tvoji automobili (slotovi 1-10)' },
                { '/mo  ...  /mo5', 'Motori' },
                { '/plovilo  /letjelica', 'Plovila i letjelice (do 3 slota)' },
                { '/biciklo', 'Biciklo' },
                { '/parkiraj', 'Parkiraj vozilo' },
                { '/pretinac  /gepek', 'Pretinac i gepek vozila' },
                { '/garaza', 'Garaža' },
                { '/rent', 'Rent-a-car' },
            } },
            { label = 'Nekretnine', lines = {
                { '/kuca  /stan  /vikendica', 'Meni tvoje nekretnine' },
                { '/bizz', 'Meni tvog biznisa' },
                { '/vlasnik', 'Vlasnički meni' },
                { '/otkazirent  /unrent', 'Otkaži najam' },
            } },
            { label = 'Posao', lines = jobLines, note = 'Ilegalno: /kradi [ID], /provala, /obijauto, /prodajdrogu, /hakujatm. Zaključano do faze kriminaliteta; zabranjeno članovima legalnih organizacija.' },
            { label = 'Organizacija / MUP', lines = {
                { '/organizacija', 'Članstvo, pozivi i GPS sjedišta' },
                { '/orgadmin', 'Administracija organizacija (samo ovlašteni admin)' },
                { '/f  /duznost  /sluzba', 'Org chat, dužnost i radio' },
                { '/mup', 'MUP NUI: provjera dokumenata, pretres i privođenje' },
                { '/lisice  /sprovedi  /uauto  /uhapsi', 'Policijsko privođenje i hapšenje' },
                { '/kazna  /zatvor  /dosje', 'Kazna, zatvorski prijem i kazneni dosje' },
            }, note = 'Policijske radnje samo za ovlaštene članove MUP-a na dužnosti. Ilegalni poslovi još nisu aktivirani.' },
            { label = 'Pomoć', kind = 'help', lines = {} },
            { label = 'Postavke HUD-a', kind = 'hud', lines = {}, note = 'Za pregled tokom igre koristi /hudpostavke.' },
        }
    }
end

RegisterCommand('vodic', function()
    if panelOpen then ClosePanel() else OpenPanel('guide', BuildGuide()) end
end, false)
RegisterKeyMapping('vodic', 'Otvori United Balkan Vodič', 'keyboard', 'F1')

-- ---------------------------------------------------------------- TAB lista
-- Server-wide character roster, 16 rows per page; no NUI focus.
local scoreGeneration,scorePage,scoreData=0,1,nil
local scorePageSize=16
local function canScore()
 return not panelOpen and not IsNuiFocused() and not IsPauseMenuActive() and LocalPlayer.state.isLoggedIn
end
local function renderScore()
 if not scoreHeld or not scoreData then return end
 local pages=math.max(1,math.ceil(#scoreData.rows/scorePageSize))
 scorePage=math.min(pages,math.max(1,scorePage))
 local rows={}
 for i=(scorePage-1)*scorePageSize+1,math.min(#scoreData.rows,scorePage*scorePageSize)do rows[#rows+1]=scoreData.rows[i]end
 Send({type='score',show=true,data={rows=rows,count=scoreData.count,page=scorePage,pages=pages}})
end
local function closeScore()
 scoreHeld=false;scoreGeneration=scoreGeneration+1;scoreData=nil
 Send({type='score',show=false})
end
RegisterCommand('+ubscore',function()
 if scoreHeld or not canScore()then return end
 scoreHeld=true;scoreGeneration=scoreGeneration+1;local g=scoreGeneration;scorePage=1
 Send({type='score',show=true,data={rows={},count=0,page=1,pages=1,loading=true}})
 CreateThread(function()
  while scoreHeld and g==scoreGeneration and canScore()do
   local ok,r=pcall(lib.callback.await,'ub_core:server:scoreboard',false)
   if not scoreHeld or g~=scoreGeneration then return end
   if ok and type(r)=='table' and type(r.rows)=='table' then scoreData=r;renderScore()end
   Wait(1500)
  end
  if g==scoreGeneration then closeScore()end
 end)
 CreateThread(function()
  while scoreHeld and g==scoreGeneration and canScore()do
   for _,k in ipairs({37,14,15,241,242,172,173})do DisableControlAction(0,k,true)end
   if IsDisabledControlJustPressed(0,173) or IsDisabledControlJustPressed(0,242)then scorePage=scorePage+1;renderScore()end
   if IsDisabledControlJustPressed(0,172) or IsDisabledControlJustPressed(0,241)then scorePage=scorePage-1;renderScore()end
   Wait(0)
  end
  if g==scoreGeneration then closeScore()end
 end)
end,false)
RegisterCommand('-ubscore',closeScore,false)
RegisterKeyMapping('+ubscore','Lista igrača (drži TAB)', 'keyboard','TAB')
RegisterNetEvent('QBCore:Client:OnPlayerUnload',closeScore)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and panelOpen then SetNuiFocus(false, false) end
end)
