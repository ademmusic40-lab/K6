-- K5.3: deny by default, refresh from authoritative server role/ownership scope.
local allowed,shown,pending={},{},{}
local refreshing=false
local generation=0
local nextRefresh=0
local removedScheduled=false
local function normalize(n)
 if type(n)~='string' then return nil end
 return n:gsub('^/',''):lower()
end
exports('CanSuggestCommand',function(n)return allowed[normalize(n)]==true end)
local function remove(n)
 if not n or pending[n] then return end
 pending[n]=true
 if removedScheduled then return end
 removedScheduled=true
 SetTimeout(0,function()
  removedScheduled=false
  local q=pending;pending={}
  for k in pairs(q)do if allowed[k]~=true then TriggerEvent('chat:removeSuggestion','/'..k);shown[k]=nil end end
 end)
end
local function scrub()
 for _,c in ipairs(GetRegisteredCommands() or {})do local n=normalize(c.name);if n and not allowed[n] then remove(n)end end
 for n in pairs(shown)do if not allowed[n]then remove(n)end end
end
local function apply(a)
 allowed={}
 if type(a)=='table'then for n,v in pairs(a)do if v==true and type(n)=='string'then allowed[n]=true end end end
 scrub()
 local list={}
 local descriptions={aveh={help='Spawn privremenog Admin vozila',params={{name='model',help='Naziv GTA modela'},{name='tip (opcionalno)',help='automobile, bike, boat, heli, plane, submarine, trailer, train'}}},adveh={help='Ukloni svoje prazno Admin vozilo'}}
 for n in pairs(allowed)do
  if not shown[n]then local d=descriptions[n] or {};list[#list+1]={name='/'..n,help=d.help or 'UnitedBalkan',params=d.params};shown[n]=true end
 end
 if #list>0 then TriggerEvent('chat:addSuggestions',list)end
end
local function invalidate()
 generation=generation+1;apply({});nextRefresh=GetGameTimer()+1500
end
local function refresh()
 if refreshing or GetGameTimer()<nextRefresh then return end
 refreshing=true;local token=generation;nextRefresh=GetGameTimer()+15000+math.random(0,4000)
 local ok,result=pcall(lib.callback.await,'ub_core:server:commandSuggestions',false)
 if generation==token then apply(ok and result or {})end
 refreshing=false
end
RegisterNetEvent('chat:addSuggestion',function(name)
 local n=normalize(name);if n and not allowed[n]then remove(n)end
end)
RegisterNetEvent('chat:addSuggestions',function(list)
 if type(list)~='table'then return end
 for _,s in ipairs(list)do local n=type(s)=='table' and normalize(s.name);if n and not allowed[n]then remove(n)end end
end)
RegisterNetEvent('QBCore:Client:OnPlayerLoaded',invalidate)
RegisterNetEvent('QBCore:Client:OnPlayerUnload',invalidate)
RegisterNetEvent('QBCore:Client:OnJobUpdate',invalidate)
RegisterNetEvent('ub_jobs:client:setCurrentJob',invalidate)
RegisterNetEvent('ub_core:client:staffDuty',invalidate)
RegisterNetEvent('ub_core:client:orgOpsReset',invalidate)
RegisterNetEvent('ub_core:client:refreshCommandSuggestions',invalidate)
AddEventHandler('onClientResourceStart',function(r)if r=='chat' then shown={};invalidate()end end)
CreateThread(function()
 while true do scrub();refresh();Wait(1800)end
end)
