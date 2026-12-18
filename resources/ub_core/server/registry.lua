-- Server-only APIs. No network event grants money, records or documents.
local function get(src) return exports.qbx_core:GetPlayer(tonumber(src)) end
local function audit(cid, category, action, details)
    if type(cid) ~= 'string' or #cid > 50 or type(action) ~= 'string' or #action > 80 then return false end
    local encoded = json.encode(details or {})
    if #encoded > 16000 then return false end
    return MySQL.insert.await('INSERT INTO ub_core_audit (citizenid,category,action,details) VALUES (?,?,?,?)', {cid,category,action,encoded}) ~= nil
end
exports('RecordAdminAction', function(cid, action, details) return audit(cid,'admin',action,details) end)
exports('RecordEmployment', function(cid, action, details) return audit(cid,'employment',action,details) end)
exports('RecordCriminalCase', function(cid, action, details) return audit(cid,'criminal',action,details) end)
exports('RecordSecurityEvent', function(cid, action, details) return audit(cid,'security',action,details) end)
local last={}
local function allowed(src)
    local now=os.time()
    if last[src] and now-last[src]<3 then return false end
    last[src]=now
    return true
end
AddEventHandler('playerDropped',function() last[source]=nil end)
lib.callback.register('ub_core:server:registry',function(src)
    if not allowed(src) then return end
    local p=get(src); if not p then return end
    local cid=p.PlayerData.citizenid
    local result={
      money=MySQL.query.await('SELECT account,amount,reason,created_at FROM ub_core_money WHERE citizenid=? ORDER BY id DESC LIMIT 30',{cid}),
      vehicles=MySQL.query.await('SELECT vehicle,plate FROM player_vehicles WHERE citizenid=? LIMIT 100',{cid}),
      properties=MySQL.query.await('SELECT id,label,slot_cmd FROM ub_properties WHERE owner=? LIMIT 100',{cid}),
      employment=MySQL.query.await("SELECT action,created_at FROM ub_core_audit WHERE citizenid=? AND category='employment' ORDER BY id DESC LIMIT 30",{cid}),
      tutorial=MySQL.scalar.await('SELECT COUNT(*) FROM ub_core_tutorial WHERE citizenid=?',{cid})>0
    }
    local current=get(src); if current and current.PlayerData.citizenid==cid then return result end
end)
lib.callback.register('ub_core:server:completeTutorial',function(src)
    if not allowed(src) then return false end
    local p=get(src); if not p then return false end
    MySQL.query.await('INSERT IGNORE INTO ub_core_tutorial (citizenid) VALUES (?)',{p.PlayerData.citizenid})
    return true
end)
