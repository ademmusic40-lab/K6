local function emptyMeta()return {level=0,respect=0,payday_minutes=0}end
local MyMeta=emptyMeta()
local generation=0
local function loggedIn()return not not LocalPlayer.state.isLoggedIn end
RegisterNetEvent('ub_core:client:syncMeta',function(m)
    if loggedIn() and type(m)=='table' then MyMeta=m end
end)
exports('GetPlayerLevel',function()return MyMeta.level or 0 end)
exports('GetPlayerMeta',function()return MyMeta end)
local function FetchMeta()
    if not loggedIn() then return end
    local g=generation
    local ok,m=pcall(lib.callback.await,'ub_core:server:getMyMeta',false)
    if ok and type(m)=='table' and g==generation and loggedIn() then MyMeta=m end
end
RegisterNetEvent('QBCore:Client:OnPlayerLoaded',function()
    generation=generation+1;MyMeta=emptyMeta()
    local g=generation
    for _,delay in ipairs({1500,5000,12000})do SetTimeout(delay,function()if g==generation and (not MyMeta.citizenid) then FetchMeta()end end)end
end)
RegisterNetEvent('QBCore:Client:OnPlayerUnload',function()generation=generation+1;MyMeta=emptyMeta()end)
CreateThread(function()Wait(2000);FetchMeta()end)
CreateThread(function()
    while true do Wait(60000);if loggedIn() then FetchMeta()else MyMeta=emptyMeta()end end
end)
RegisterNetEvent('ub_core:client:addWanted', function(stars, reason)
    SetPlayerWantedLevel(PlayerId(), math.min(5, GetPlayerWantedLevel(PlayerId()) + stars), false)
    SetPlayerWantedLevelNow(PlayerId(), false)
    lib.notify({ title = 'Traženi nivo', description = reason, type = 'error' })
end)

RegisterNetEvent('ub_core:client:healFromFirstAid', function()
    local ped = PlayerPedId()
    SetEntityHealth(ped, math.min(200, GetEntityHealth(ped) + 65))
end)