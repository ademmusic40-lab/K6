local propertySessions={}
local function idValid(n)return type(n)=='number' and n%1==0 and n>=1 and n<=2147483647 end
local function free(src)
 local p=exports.qbx_core:GetPlayer(src);local ped=GetPlayerPed(src);local m=p and p.PlayerData.metadata or {}
 return p and ped~=0 and GetEntityHealth(ped)>0 and GetVehiclePedIsIn(ped,false)==0 and not m.isdead and not m.inlaststand and GetResourceState('ub_police')=='started' and exports.ub_police:IsPoliceJailed(src)==false and exports.ub_police:IsPoliceDetainee(src)==false
end
-- E5.3: blocked legacy operations must be redesigned, not enabled by a public switch.
local function UBAllowLegacy(src)
 if src and src>0 then TriggerClientEvent('ox_lib:notify',src,{type='error',description='Funkcija je privremeno zaključana zbog sigurnosne integracije.'}) end
 return false
end
function SyncProperties(target)
    local rows = MySQL.query.await('SELECT id,slot_cmd,sub_type,label,enter_x,enter_y,enter_z,enter_w FROM ub_properties') or {}
    TriggerClientEvent('ub_properties:client:syncProperties', target or -1, rows)
end

exports('RefreshJobCompanyMarkers',function() if GetInvokingResource()=='ub_vehicles' then SyncProperties() end end)

RegisterNetEvent('ub_properties:server:requestProperties', function()
    SyncProperties(source)
end)

RegisterCommand('kreirajnekretninu', function(src, args)
    if src == 0 or not exports.ub_core:IsUBHeadAdmin(src) then return end
    local subType = args[1] and args[1]:lower()
    local price = tonumber(args[2])
    local label = table.concat(args, ' ', 3)

    local cfg = exports.ub_core:GetEconomy().PropertyLevels[subType]
    if not cfg or not price or price%1~=0 or price<1 or price>100000000 or #label<1 or #label>100 or label:find('[<>%c]') or GetPlayerRoutingBucket(src)~=0 or GetPlayerPed(src)==0 then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Korištenje', description = '/kreirajnekretninu [garsonjera/mala_kuca/trosoban_stan/srednja_kuca/vikendica/velika_kuca/vila/penthouse] [cijena] [naziv]', type = 'inform' })
    end

    local c = GetEntityCoords(GetPlayerPed(src))
    MySQL.insert.await('INSERT INTO ub_properties (slot_cmd, sub_type, label, min_level, price, enter_x, enter_y, enter_z) VALUES (?, ?, ?, ?, ?, ?, ?, ?)', {
        cfg.slot, subType, label, cfg.minLevel, price, c.x, c.y, c.z
    })
    SyncProperties()
    TriggerClientEvent('ox_lib:notify', src, { title = 'Kreirano', description = string.format('%s (%s, Lvl %d+) za $%d', label, cfg.label, cfg.minLevel, price), type = 'success' })
end, false)

lib.callback.register('ub_properties:server:getMyProperty', function(src, slotCmd)
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return nil end
    return MySQL.single.await('SELECT * FROM ub_properties WHERE owner = ? AND slot_cmd = ? LIMIT 1', { p.PlayerData.citizenid, slotCmd })
end)

RegisterNetEvent('ub_properties:server:enterProperty', function(propId)
    local src = source
    if not idValid(propId) or not free(src) then return end
    local prop = MySQL.single.await('SELECT * FROM ub_properties WHERE id = ?', { propId })
    if not prop or prop.slot_cmd == 'bizz' then return end

    local p = exports.qbx_core:GetPlayer(src)
    if not p or GetPlayerRoutingBucket(src)~=0 or GetPlayerPed(src)==0 or #(GetEntityCoords(GetPlayerPed(src))-vector3(prop.enter_x,prop.enter_y,prop.enter_z))>5 then return end
    local cid = p.PlayerData.citizenid
    if not exports.ub_vehicles:CanEnterEstate(src,prop.id) then
        return TriggerClientEvent('ox_lib:notify',src,{title='Nekretnina',description='Nemaš pristup ili je transakcija u toku.',type='error'})
    end
    local current=exports.qbx_core:GetPlayer(src)
    if not current or current.PlayerData.citizenid~=cid or GetPlayerRoutingBucket(src)~=0 or GetVehiclePedIsIn(GetPlayerPed(src),false)~=0 then return end
    local cfg = exports.ub_core:GetEconomy().PropertyLevels[prop.sub_type]
    local intCoords = cfg and cfg.interior or vec3(266.0, -1007.4, -101.0)
    propertySessions[src]={id=tonumber(prop.id),cid=cid,point=intCoords,outside=vec3(prop.enter_x,prop.enter_y,prop.enter_z)}
    SetPlayerRoutingBucket(src, prop.id)
    -- Send only UI-relevant data, never the owner's balances or private identity.
    TriggerClientEvent('ub_properties:client:teleportedInside',src,{id=prop.id,sub_type=prop.sub_type,label=prop.label},intCoords)
end)

RegisterNetEvent('ub_properties:server:exitProperty',function()
 local src=source; local q=propertySessions[src]; local p=exports.qbx_core:GetPlayer(src)
 if not q or not p or p.PlayerData.citizenid~=q.cid or GetPlayerRoutingBucket(src)~=q.id then return end
 propertySessions[src]=nil; SetPlayerRoutingBucket(src,0)
 TriggerClientEvent('ub_properties:client:teleportedOutside',src,q.outside)
end)
AddEventHandler('playerDropped',function() propertySessions[source]=nil end)
-- Only a verified owner actually inside the correct property may use storage.
function UBPropertyStorageAccess(src,id,expected)
 if not idValid(id) or not free(src) then return nil end
 local q=propertySessions[src];local p=exports.qbx_core:GetPlayer(src)
 if not q or q.id~=id or not p or q.cid~=p.PlayerData.citizenid or expected and expected~=q.cid or GetPlayerRoutingBucket(src)~=q.id then return nil end
 local function localCheck()return propertySessions[src]==q and GetPlayerRoutingBucket(src)==q.id and #(GetEntityCoords(GetPlayerPed(src))-q.point)<=8 end
 if not localCheck()then return nil end
 local r=MySQL.single.await([[SELECT id,owner,label,slot_cmd,safe_cash,safe_cash_legal,safe_gold,safe_diamonds FROM ub_properties
 WHERE id=? AND owner=? AND slot_cmd<>'bizz' AND NOT EXISTS(SELECT 1 FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=? AND status NOT IN('complete','cancelled'))]],{id,q.cid,id})
 local now=exports.qbx_core:GetPlayer(src)
 if not r or not now or now.PlayerData.citizenid~=q.cid or not localCheck() or not free(src) then return nil end
 return r,q
end
exports('ValidatePropertyStorageAccess',function(src,id,expected)
 if GetInvokingResource()~='ub_core' then return false end
 return UBPropertyStorageAccess(src,id,expected)~=nil
end)
AddEventHandler('QBCore:Server:OnPlayerUnload',function(s)
 local src=tonumber(s) or source;local q=propertySessions[src]
 if q then propertySessions[src]=nil;if GetPlayerRoutingBucket(src)==q.id then SetPlayerRoutingBucket(src,0);TriggerClientEvent('ub_properties:client:teleportedOutside',src,q.outside)end end
end)
AddEventHandler('onResourceStop',function(n)
 if n~=GetCurrentResourceName()then return end
 for src,q in pairs(propertySessions)do if GetPlayerRoutingBucket(src)==q.id then SetPlayerRoutingBucket(src,0);SetEntityCoords(GetPlayerPed(src),q.outside.x,q.outside.y,q.outside.z,false,false,false,false)end end
end)

exports('HasEstateOccupants',function(id)
 if GetInvokingResource()~='ub_vehicles' then return true end
 for src,q in pairs(propertySessions) do if q.id==id and GetPlayerPed(src)~=0 then return true end end
 return false
end)
-- All ownership, lock, rental and sale mutations now route through the shared asset transaction engine.
exports('TriggerAlarmIfInstalled', function(coords, thiefSrc)
local rows = MySQL.query.await('SELECT * FROM ub_properties WHERE has_alarm = 1 AND alarm_active = 1') or {}
for _, prop in ipairs(rows) do
if #(vec3(coords.x, coords.y, coords.z) - vec3(prop.enter_x, prop.enter_y, prop.enter_z)) < 5.0 then
TriggerClientEvent('ub_core:client:addWanted', thiefSrc, 3, 'Aktivirao se kućni sigurnosni alarm!')
-- Police dispatch is quarantined in E9; do not silently invoke legacy events.
print('[UB E9] RP alarm bez policijskog dispatcha: '..prop.id)
return true
end
end
return false
end)