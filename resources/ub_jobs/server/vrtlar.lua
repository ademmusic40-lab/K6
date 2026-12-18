-- ub_jobs / server / vrtlar.lua
-- VRTLAR: kosilice, tereni različite veličine, isplata zavisi od površine i pokošenosti.

local VR = JobsConfig.Vrtlar
local Terrains = {}      -- lista { id, name, x, y, z, radius }
local ActiveMow = {}     -- [src] = { terrain, started }
local FILE = 'terrains.json'

local function Area(t) return math.pi * t.radius * t.radius end

local function Class(area)
    if area < 3000 then return 'Mali' elseif area < 12000 then return 'Srednji' end
    return 'Veliki'
end

local function SaveTerrains()
    SaveResourceFile(GetCurrentResourceName(), FILE, json.encode(Terrains), -1)
end

local function LoadTerrains()
    local raw = LoadResourceFile(GetCurrentResourceName(), FILE)
    local data = raw and json.decode(raw)
    if type(data)=='table' then
        Terrains = data
    else
        Terrains = {}
        for i, t in ipairs(VR.DefaultTerrains) do
            Terrains[i] = { id = i, name = t.name, x = t.center.x, y = t.center.y, z = t.center.z, radius = t.radius }
        end
        SaveTerrains()
    end
end
CreateThread(LoadTerrains)

local function FindTerrain(id)
    for _, t in ipairs(Terrains) do if t.id == id then return t end end
end

local function EstimatePay(t)
    return math.max(VR.MinPay, math.min(VR.MaxPay, math.floor(Area(t) * VR.RatePerM2)))
end

lib.callback.register('ub_jobs:server:getTerrains', function(src)
    local out = {}
    for _, t in ipairs(Terrains) do
        local a = Area(t)
        out[#out + 1] = { id = t.id, name = t.name, x = t.x, y = t.y, z = t.z, radius = t.radius,
            area = math.floor(a), class = Class(a), pay = EstimatePay(t) }
    end
    return out
end)

lib.callback.register('ub_jobs:server:startMow', function(src, terrainId)
    if not IsCurrentJobSession(src,'vrtlar') or ActiveMow[src] then return nil end
    local t = FindTerrain(terrainId)
    if not t then return nil end
    local n, total=math.ceil(t.radius/VR.CellSize),0
    for ix=-n,n do for iy=-n,n do if (ix*VR.CellSize)^2+(iy*VR.CellSize)^2<=t.radius^2 then total=total+1 end end end
    ActiveMow[src] = { terrain = t, started = os.time(),distance=0,cells={},covered=0,total=total }
    return { id = t.id, name = t.name, x = t.x, y = t.y, z = t.z, radius = t.radius, area = math.floor(Area(t)), pay = EstimatePay(t) }
end)

RegisterNetEvent('ub_jobs:server:cancelMow', function() ActiveMow[source] = nil end)

lib.callback.register('ub_jobs:server:finishMow', function(src)
    local m = ActiveMow[src]
    if not m or not IsCurrentJobSession(src,'vrtlar') then return false end
    local coverage=m.covered/math.max(1,m.total)
    if coverage < VR.TargetCoverage then return false,math.floor(coverage*100) end

    local t = m.terrain
    local ped = GetPlayerPed(src)
    -- mora biti na terenu i u kosilici
    if not IsNear2D(src, vec3(t.x, t.y, t.z), t.radius * 1.4) then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Vrtlar', description = 'Nisi na terenu!', type = 'error' })
    end
    local veh = GetVehiclePedIsIn(ped, false)
    if not IsPlayersJobVehicle(src,veh) or GetPedInVehicleSeat(veh,-1)~=ped or GetEntityModel(veh) ~= joaat('mower') then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Vrtlar', description = 'Moraš biti u kosilici!', type = 'error' })
    end

    -- fizički je nemoguće pokositi teren brže od ovoga
    local swath = VR.CutRadius * 2.0
    local minSeconds = math.floor((Area(t) * coverage) / (swath * VR.MaxMowerSpeed) * 0.6)
    if (os.time() - m.started) < minSeconds or m.distance*swath < Area(t)*VR.TargetCoverage*0.45 then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Vrtlar', description = 'Prebrzo! Teren nije stvarno pokošen.', type = 'error' })
    end

    ActiveMow[src] = nil
    local pay = math.floor(EstimatePay(t) * coverage)
    PayJobServer(src, 'vrtlar', pay, 'mow')
    return true
end)

-- Admin: dodaj teren na trenutnoj poziciji ----------------------------------
RegisterCommand('vrtlar_dodaj', function(src, args)
    if src == 0 or not exports.ub_core:IsUBHeadAdmin(src) then return end
    local radius = tonumber(args[#args])
    if not radius or radius~=radius or radius < 10 or radius > 150 or GetPlayerRoutingBucket(src)~=0 or GetPlayerPed(src)==0 or GetEntityHealth(GetPlayerPed(src))<=0 or GetVehiclePedIsIn(GetPlayerPed(src),false)~=0 then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Vrtlar', description = 'Upotreba: /vrtlar_dodaj [naziv] [radijus 10-150]', type = 'error' })
    end
    table.remove(args, #args)
    local name = #args > 0 and table.concat(args, ' ') or ('Teren ' .. (#Terrains + 1))
    if #name>100 or name:find('[<>%c]') then return end
    local c = GetEntityCoords(GetPlayerPed(src))
    local nextId = 1
    for _, t in ipairs(Terrains) do if t.id >= nextId then nextId = t.id + 1 end end
    Terrains[#Terrains + 1] = { id = nextId, name = name, x = c.x, y = c.y, z = c.z, radius = radius }
    SaveTerrains()
    TriggerClientEvent('ox_lib:notify', src, { title = 'Vrtlar', description = ('Teren "%s" dodan (ID %d, %d m²).'):format(name, nextId, math.floor(math.pi * radius * radius)), type = 'success' })
end, false)

RegisterCommand('vrtlar_ukloni', function(src, args)
    if src == 0 or not exports.ub_core:IsUBHeadAdmin(src) then return end
    local id = tonumber(args[1])
    for i, t in ipairs(Terrains) do
        if t.id == id then
            for _,m in pairs(ActiveMow)do if m.terrain==t then return TriggerClientEvent('ox_lib:notify',src,{title='Vrtlar',description='Teren je trenutno u radu.',type='error'})end end
            table.remove(Terrains, i)
            SaveTerrains()
            return TriggerClientEvent('ox_lib:notify', src, { title = 'Vrtlar', description = 'Teren uklonjen.', type = 'success' })
        end
    end
end, false)

AddEventHandler('playerDropped', function() ActiveMow[source] = nil end)

-- Server owns the coverage grid; client cannot report a completion percentage.
local function mark(m,pos)
 local t=m.terrain;local cs=VR.CellSize;local r=VR.CutRadius
 local ix0,iy0=math.floor((pos.x-t.x)/cs+.5),math.floor((pos.y-t.y)/cs+.5)
 local reach=math.ceil(r/cs)
 for ix=ix0-reach,ix0+reach do for iy=iy0-reach,iy0+reach do
  local dx,dy=ix*cs,iy*cs;local k=ix..':'..iy
  if not m.cells[k] and dx*dx+dy*dy<=t.radius*t.radius and (t.x+dx-pos.x)^2+(t.y+dy-pos.y)^2<=r^2 then
   m.cells[k]=true;m.covered=m.covered+1
  end
 end end
end
CreateThread(function()
 while true do
  Wait(200)
  for src,m in pairs(ActiveMow) do
   local ped=GetPlayerPed(src); local t=m.terrain
   if not IsCurrentJobSession(src,'vrtlar') or ped==0 or GetEntityHealth(ped)<=0 or os.time()-m.started>3600 then ActiveMow[src]=nil
   else
    local v=GetVehiclePedIsIn(ped,false)
    if IsPlayersJobVehicle(src,v) and GetPedInVehicleSeat(v,-1)==ped and GetEntityModel(v)==joaat('mower') and GetPlayerRoutingBucket(src)==0 and IsNear2D(src,vector3(t.x,t.y,t.z),t.radius) then
     local pos=GetEntityCoords(v)
     if m.pos then
      local d=#(pos-m.pos)
      if d<=VR.MaxMowerSpeed*.4+1 then m.distance=m.distance+d;mark(m,pos) end
     end
     m.pos=pos
     TriggerClientEvent('ub_jobs:client:mowCoverage',src,m.covered,m.total)
    else m.pos=nil end
   end
  end
 end
end)
AddEventHandler('playerDropped',function() ActiveMow[source]=nil end)
AddEventHandler('ub_jobs:server:jobEnded',function(src) ActiveMow[src]=nil end)
function HasMowWork(src)return ActiveMow[src]~=nil end
