-- E9: SQL is authoritative, including expiration and resource/character changes.
local cache={}
local function player(src) return exports.qbx_core:GetPlayer(src) end
local function sync(src,force)
 local p=player(src)
 if not p then cache[src]=nil;return 0 end
 local cid=p.PlayerData.citizenid
 local row=MySQL.single.await('SELECT vip_tier,vip_expires FROM ub_players_meta WHERE citizenid=?',{cid})
 local tier=0
 if row then
  local n,expiry=tonumber(row.vip_tier) or 0,tonumber(row.vip_expires) or 0
  if (n==1 or n==2) and (expiry==0 or expiry>os.time()) then tier=n end
 end
 p=player(src);if not p or p.PlayerData.citizenid~=cid then return 0 end
 local old=cache[src]
 cache[src]={cid=cid,tier=tier}
 if force or not old or old.cid~=cid or old.tier~=tier then
  Player(src).state:set('ubVipTier',tier,true)
  TriggerClientEvent('ub_vip:client:syncVip',src,tier)
 end
 return tier
end
local function safeSync(src,force)
 local ok,n=pcall(sync,src,force)
 if not ok then print('[UB E9 VIP] '..tostring(n));return 0 end
 return n
end
AddEventHandler('QBCore:Server:OnPlayerLoaded', function() local src=tonumber(source);if src and src>0 then safeSync(src,true) end end)
AddEventHandler('QBCore:Server:PlayerLoaded', function(p) if p and p.PlayerData then safeSync(p.PlayerData.source,true) end end)
AddEventHandler('playerDropped',function() cache[source]=nil end)
CreateThread(function()
 Wait(1500)
 while true do
  for _,id in ipairs(GetPlayers()) do safeSync(tonumber(id),false) end
  Wait(30000)
 end
end)
exports('GetPlayerVipTier',function(src) return safeSync(src,false) end)
RegisterCommand('dajvip',function(src,args)
 if src~=0 and not exports.ub_core:IsUBHeadAdmin(src) then return end
 local targetId=tonumber(args[1]);local tier=tonumber(args[2]);local days=tonumber(args[3])
 if not targetId or targetId%1~=0 or not tier or (tier~=0 and tier~=1 and tier~=2) or not days or days%1~=0 or days<0 or days>3650 then
  local msg='Upotreba: dajvip [ID] [0/1/2] [0-3650 dana]; 0 dana = bez isteka, tier 0 = ukidanje.'
  if src==0 then print(msg) else TriggerClientEvent('ox_lib:notify',src,{description=msg,type='error'}) end
  return
 end
 local p=player(targetId);if not p then return end
 local cid=p.PlayerData.citizenid
 local expires=(tier>0 and days>0) and (os.time()+days*86400) or 0
 -- Ensure valid metadata exists via core before write.
 exports.ub_core:GetPlayerMetaByCid(cid)
 p=player(targetId);if not p or p.PlayerData.citizenid~=cid then return end
 MySQL.update.await('UPDATE ub_players_meta SET vip_tier=?,vip_expires=? WHERE citizenid=?',{tier,expires,cid})
 p=player(targetId);if not p or p.PlayerData.citizenid~=cid then return end
 safeSync(targetId,true)
 TriggerClientEvent('ox_lib:notify',targetId,{title='VIP',description=tier==0 and 'VIP ukinut.' or 'VIP ažuriran. Pogledaj /vip.',type='inform'})
end,false)
RegisterNetEvent('ub_vip:server:changePlate',function()
 TriggerClientEvent('ox_lib:notify',source,{type='error',description='Tablice se mijenjaju kroz redovnu registraciju. VIP nema ekonomsku povlasticu.'})
end)
