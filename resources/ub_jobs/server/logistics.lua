-- F7.1: only this server owns freight sessions, orders, entities and payout.
local sessions,busy,orphans={}, {}, {}
local ready=false
local job='kamiondzija'
local function notify(src,msg,kind)
 TriggerClientEvent('ox_lib:notify',src,{title='Balkan Logistics',description=msg,type=kind or 'inform'})
end
local function enabled() return ready and GetConvarInt('ub_logistics_enabled',0)==1 end
local function npcEnabled() return GetConvarInt('ub_logistics_npc_enabled',0)==1 end
local function cid(src)
 local p=exports.qbx_core:GetPlayer(src); return p and p.PlayerData.citizenid
end
local function authorized(src)
 return IsCurrentJobSession(src,job) and not IsServerPolice(src) and CheckJobLicense(src,job)==true
end
local function distance(a,b)
 return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)
end
local function pickup(r) return {x=r.px,y=r.py,z=r.pz} end
local function drop(r) return {x=r.dx,y=r.dy,z=r.dz} end
local function exists(v) return v and v~=0 and DoesEntityExist(v) end
local function mapped(r)
 return r and r.px and r.py and r.pz and r.ph and r.dx and r.dy and r.dz and distance(pickup(r),drop(r))>=150
end
local function occupied(r,vehicles)
 for _,veh in ipairs(vehicles) do
  if exists(veh) and distance(GetEntityCoords(veh),pickup(r))<12 then return true end
 end
 return false
end
local function npcCandidates()
 if not npcEnabled() then return {} end
 local rows=MySQL.query.await([[SELECT r.* FROM ub_freight_routes r WHERE r.contract_type='npc' AND r.enabled=1
  AND NOT EXISTS(SELECT 1 FROM ub_freight_orders o WHERE o.route_key=r.route_key AND o.status='reserved')]]) or {}
 local free,vehicles={},GetAllVehicles()
 for _,r in ipairs(rows) do
  if r.contract_type=='npc' and mapped(r) and not occupied(r,vehicles) then free[#free+1]=r end
 end
 return free
end
local function npcCooldown(worker)
 return tonumber(MySQL.scalar.await([[SELECT COALESCE(MAX(GREATEST(0,60-TIMESTAMPDIFF(SECOND,finished_at,CURRENT_TIMESTAMP))),0)
 FROM ub_freight_orders WHERE worker=? AND contract_type='npc' AND status='cancelled'
 AND finished_at>CURRENT_TIMESTAMP-INTERVAL 60 SECOND]],{worker})) or 0
end
local function truck(src)
 local ped=GetPlayerPed(src)
 if ped==0 or GetEntityHealth(ped)<=0 or GetPlayerRoutingBucket(src)~=0 then return end
 local v=GetVehiclePedIsIn(ped,false)
 if exists(v) and IsPlayersJobVehicle(src,v) and GetPedInVehicleSeat(v,-1)==ped and GetEntityModel(v)==joaat('packer') then return v end
end
local function valid(src,s) return cid(src)==s.cid and truck(src)==s.truck and exists(s.trailer) and GetEntityRoutingBucket(s.trailer)==0 end
local function registeredTrailer(s,v)
 return s.trailer==v and exists(v) and (not s.trailerNet or NetworkGetNetworkIdFromEntity(v)==s.trailerNet) and GetEntityModel(v)==joaat(s.route.model)
end
exports('IsFreightServiceTrailer',function(v)
 for _,s in pairs(sessions) do if registeredTrailer(s,v) then return true end end;return false
end)
local function foreignHitch(s)
 if not s.trailerNet or type(GetVehicleTrailerVehicle)~='function' or type(GetPlayers)~='function' then return false end
 for _,id in ipairs(GetPlayers()) do
  local src=tonumber(id);local ped=GetPlayerPed(src);local v=GetVehiclePedIsIn(ped,false)
  if exists(v) and v~=s.truck and GetPedInVehicleSeat(v,-1)==ped then
   local ok,attached,t=pcall(GetVehicleTrailerVehicle,v)
   if ok and attached==true and t==s.trailer then
    pcall(DetachVehicleFromTrailer,v)
    TriggerClientEvent('ub_core:client:serviceTrailerDenied',src,NetworkGetNetworkIdFromEntity(v),s.trailerNet)
    return true
   end
  end
 end
 return false
end
local function receipt(req) return MySQL.single.await('SELECT status,paid FROM ub_freight_orders WHERE request_key=?',{req}) end
local function erase(s)
 if exists(s.trailer) then DeleteEntity(s.trailer) end
end
local function status(s)
 if not s then return nil end
 return {route=s.route.label,kind=s.route.contract_type or 'stock',phase=s.phase,point=s.phase=='pickup' and pickup(s.route) or drop(s.route),qty=s.route.quantity,cargo=s.route.cargo,payout=s.route.payout}
end
local function push(src,s) TriggerClientEvent('ub_jobs:client:freightState',src,status(s)) end
local function cancel(src,s)
 -- Persisted receipt is authoritative; never return completed cargo.
 local ok,result=pcall(function()
  MySQL.query.await('CALL ub_freight_cancel(?)',{s.req})
  return receipt(s.req)
 end)
 if not ok or not result or result.status=='reserved' then
  orphans[s.req]=true
  print('[UB F7] Narudžba čeka SQL oporavak: '..s.req)
 end
 erase(s)
 if sessions[src]==s then sessions[src]=nil;push(src,nil) end
 return ok and result and result.status or 'pending',result and result.paid or 0
end
function HasActiveFreight(src) return sessions[src]~=nil or busy[src]==true end
local function guarded(src,fn,...)
 if busy[src] then return false,'Sačekaj prethodnu radnju.' end
 busy[src]=true
 local ok,a,b=pcall(fn,src,...)
 busy[src]=nil
 if not ok then print('[UB F7] '..tostring(a));return false,'Greška servera; provjeri stanje ugovora.' end
 return a,b
end
local function abort(src)
 local s=sessions[src]; if not s then return end
 if busy[src] then s.abort=true;return end
 return guarded(src,function() return cancel(src,s) end)
end
AddEventHandler('playerDropped',function() abort(source) end)
AddEventHandler('ub_jobs:server:jobEnded',abort)
-- A stopped resource loses runtime routes; recovered reservations always return to origin.
CreateThread(function()
 while not ready do
  local ok,err=pcall(function()
   for _,r in ipairs(MySQL.query.await("SELECT request_key FROM ub_freight_orders WHERE status='reserved'") or {}) do
    MySQL.query.await('CALL ub_freight_cancel(?)',{r.request_key})
    local row=receipt(r.request_key); if not row or row.status=='reserved' then error('active reservation not recovered') end
   end
  end)
  ready=ok
  if not ok then print('[UB F7] Freight recovery: '..tostring(err));Wait(10000) end
 end
 while true do
  Wait(15000)
  for req in pairs(orphans) do
   local ok,r=pcall(function() MySQL.query.await('CALL ub_freight_cancel(?)',{req});return receipt(req) end)
   if ok and (not r or r.status~='reserved') then orphans[req]=nil end
  end
 end
end)
lib.callback.register('ub_jobs:server:freightMenu',function(src)
 if not enabled() or not authorized(src) then return nil,'Posao ili logistika nisu aktivni.' end
 local worker=cid(src)
 local earnings=MySQL.scalar.await("SELECT earnings FROM ub_job_work WHERE citizenid=? AND job='kamiondzija'",{worker})
 if not earnings then return nil,'Nema radnog odnosa.' end
 local rows=MySQL.query.await([[SELECT r.route_key,r.label,r.cargo,r.quantity,r.payout,r.enabled,n.stock,
 CASE WHEN r.fuel_station IS NULL THEN d.capacity-d.stock-d.reserved ELSE f.capacity-f.stock END AS free_qty,
 EXISTS(SELECT 1 FROM ub_freight_orders o WHERE o.route_key=r.route_key AND o.status='reserved') AS taken
 FROM ub_freight_routes r JOIN ub_freight_nodes n ON n.node_key=r.origin AND n.cargo=r.cargo
 LEFT JOIN ub_freight_nodes d ON d.node_key=r.destination AND d.cargo=r.cargo
 LEFT JOIN ub_fuel_stock f ON f.station=r.fuel_station AND f.fuel=r.cargo WHERE r.contract_type='stock' ORDER BY r.route_key]]) or {}
 local candidates=npcCandidates()
 local remaining=math.max(0,JobsConfig.List[job].cap-tonumber(earnings))
 local minPay,maxPay
 for _,r in ipairs(candidates) do
  local p=math.min(remaining,tonumber(r.payout) or 0)
  minPay=not minPay and p or math.min(minPay,p)
  maxPay=not maxPay and p or math.max(maxPay,p)
 end
 local cooldown=npcEnabled() and npcCooldown(worker) or 0
 if cid(src)~=worker then return nil end
 return {routes=rows,active=status(sessions[src]),remaining=remaining,npc={enabled=npcEnabled(),available=#candidates,minPay=minPay or 0,maxPay=maxPay or 0,cooldown=cooldown}}
end)
lib.callback.register('ub_jobs:server:freightClaim',function(src,key)
 return guarded(src,function()
  if not enabled() or not authorized(src) or sessions[src] or type(key)~='string' or #key>32 then return false,'Nije moguće preuzeti ugovor.' end
  local v=truck(src); if not v or not IsNear2D(src,JobsConfig.List[job].base,95) or GetEntitySpeed(v)>1 then return false,'Stani službenim kamionom u logističkoj bazi.' end
  local worker=cid(src)
  local r
  local npc=key=='npc_random'
  if npc then
   if not npcEnabled() then return false,'NPC ugovori su isključeni.' end
   local cooldown=npcCooldown(worker)
   if cooldown>0 then return false,('Sačekaj %d s nakon otkazivanja NPC ture.'):format(cooldown) end
   local candidates=npcCandidates()
   if #candidates==0 then return false,'Trenutno nema slobodne NPC prikolice. Osvježi ponudu.' end
   local last=MySQL.scalar.await("SELECT route_key FROM ub_freight_orders WHERE worker=? AND contract_type='npc' ORDER BY id DESC LIMIT 1",{worker})
   if #candidates>1 then
    for i=#candidates,1,-1 do if candidates[i].route_key==last then table.remove(candidates,i) end end
   end
   r=candidates[math.random(#candidates)]
  else
   r=MySQL.single.await("SELECT * FROM ub_freight_routes WHERE route_key=? AND enabled=1 AND contract_type='stock'",{key})
   if not r or r.contract_type=='npc' then return false,'Odaberi stvarni ugovor ili nasumičnu NPC turu.' end
  end
  if not mapped(r) then return false,'Ruta nije mapirana.' end
  if occupied(r,GetAllVehicles()) then return false,'Mjesto prikolice je zauzeto.' end
  if cid(src)~=worker or not authorized(src) or truck(src)~=v or not IsNear2D(src,JobsConfig.List[job].base,95) or GetEntitySpeed(v)>1 then return false,'Radna smjena je prekinuta.' end
  key=r.route_key
  local req=MySQL.scalar.await('SELECT UUID()')
  if not req then return false,'SQL nedostupan.' end
  -- On ambiguous DB outcome, cancel by unique receipt, never repeat the reservation.
  local ok=pcall(function() MySQL.query.await('CALL ub_freight_reserve(?,?,?,?)',{req,worker,key,JobsConfig.List[job].cap}) end)
  local read,row=pcall(receipt,req)
  if not ok or not read or not row or row.status~='reserved' then
   if not ok or not read then orphans[req]=true end
   return false,npc and 'NPC ugovor trenutno nije dostupan, provjeri limit i osvježi ponudu.' or 'Nema robe, mjesta za istovar, slobodne prikolice ili preostale zarade.'
  end
  local s={req=req,cid=worker,route=r,truck=v,phase='pickup',created=os.time()}
  sessions[src]=s
  if cid(src)~=worker or not authorized(src) or truck(src)~=v then cancel(src,s);return false,'Radna smjena je prekinuta.' end
  -- Prevent an occupied pickup from spawning an overlapping trailer.
  if occupied(r,GetAllVehicles()) then cancel(src,s);return false,'Mjesto prikolice je zauzeto.' end
  s.trailer=CreateVehicleServerSetter(joaat(r.model),'trailer',r.px,r.py,r.pz,r.ph)
  if not exists(s.trailer) then cancel(src,s);return false,'Prikolica nije dostupna.' end
  SetEntityOrphanMode(s.trailer,2)
  Entity(s.trailer).state:set('ubFreight',req,true)
  if type(NetworkGetNetworkIdFromEntity)=='function' then
   s.trailerNet=NetworkGetNetworkIdFromEntity(s.trailer)
   Entity(s.trailer).state:set('ubServiceTrailer',true,true)
   Entity(s.trailer).state:set('ubServiceTruck',NetworkGetNetworkIdFromEntity(s.truck),true)
  end
  SetVehicleNumberPlateText(s.trailer,'UBTR'..string.sub(req,1,4))
  push(src,s)
  return true,('Dodijeljeno: %s ($%d maksimalno za payday). Prati GPS i poveži prikolicu.'):format(r.label,r.payout)
 end)
end)
-- On server builds exposing the trailer native, require the actual assigned hitch;
-- otherwise use server-observed co-location and tracking (not client-reported attachment).
local function coupled(s)
 if not exists(s.truck) or not exists(s.trailer) or distance(GetEntityCoords(s.truck),GetEntityCoords(s.trailer))>23 then return false end
 if type(GetVehicleTrailerVehicle)=='function' then
  local ok,attached,veh=pcall(GetVehicleTrailerVehicle,s.truck)
  if ok and type(attached)=='boolean' then return attached and veh==s.trailer end
 end
 return true
end
lib.callback.register('ub_jobs:server:freightPickup',function(src)
 return guarded(src,function()
  local s=sessions[src]
  if not s or s.phase~='pickup' or s.abort or not enabled() or not authorized(src) or not valid(src,s) or not coupled(s) or GetEntitySpeed(s.truck)>1 or distance(GetEntityCoords(s.trailer),pickup(s.route))>12 then return false,'Spoji službenu prikolicu i zaustavi se na preuzimanju.' end
  s.phase='transit';s.started=os.time();s.last=GetEntityCoords(s.trailer);s.sample=s.started;s.travel=0;s.gap=nil
  push(src,s)
  return true,'Teret preuzet. Prati GPS do istovara.'
 end)
end)
lib.callback.register('ub_jobs:server:freightDeliver',function(src)
 return guarded(src,function()
  local s=sessions[src]
  if not s or s.phase~='transit' or s.abort or s.gap or not enabled() or not authorized(src) or not valid(src,s) or not coupled(s) or GetEntitySpeed(s.truck)>1 or distance(GetEntityCoords(s.trailer),drop(s.route))>15 then return false,'Zaustavi kompletan kamion i prikolicu na istovaru.' end
  local direct=distance(pickup(s.route),drop(s.route))
  if s.travel<direct*0.75 or os.time()-s.started<math.max(20,direct/50) or distance(GetEntityCoords(s.trailer),s.last)>30 then return false,'Ruta nije fizički odvezena.' end
  -- Completion, stock transfer and payday earnings are one SQL transaction.
  local ok=pcall(function() MySQL.query.await('CALL ub_freight_complete(?,?,?)',{s.req,s.cid,JobsConfig.List[job].cap}) end)
  local read,row=pcall(receipt,s.req)
  if read and row and row.status=='complete' then
   erase(s);sessions[src]=nil;push(src,nil)
   return true,('Isporuka završena: +$%d za payday.'):format(row.paid)
  end
  if not ok or not read then return false,'SQL potvrda nedostupna. Ponovi provjeru na istovaru; nema duple isplate.' end
  return false,'Odredište nema mjesta ili je dostignut limit. Sačekaj, ili otkaži ugovor.'
 end)
end)
lib.callback.register('ub_jobs:server:freightCancel',function(src)
 return guarded(src,function()
  local s=sessions[src];if not s then return false,'Nema ugovora.' end
  local result,paid=cancel(src,s)
  if result=='complete' then return true,('Ugovor je već isporučen: +$%d za payday.'):format(paid) end
  return result=='cancelled',result=='cancelled' and (s.route.contract_type=='npc' and 'NPC ugovor otkazan bez zarade. Nova NPC tura za 60 s.' or 'Ugovor zatvoren; teret vraćen u zalihu.') or 'Ugovor zatvoren u igri; SQL potvrda čeka oporavak.'
 end)
end)
CreateThread(function()
 while true do
  Wait(1000)
  local now=os.time()
  for src,s in pairs(sessions) do
   if not busy[src] then
    local lost=s.abort or foreignHitch(s) or not enabled() or cid(src)~=s.cid or not IsCurrentJobSession(src,job) or not exists(s.truck) or not exists(s.trailer) or now-s.created>3600
    if not lost and s.phase=='transit' then
     if not valid(src,s) or not coupled(s) then s.gap=s.gap or now;lost=now-s.gap>=15
     else
      local pos=GetEntityCoords(s.trailer);local delta=distance(pos,s.last);local elapsed=math.max(1,now-s.sample)
      -- During temporary separation, no movement credit; teleport invalidates route.
      if delta>65*elapsed+12 or (s.gap and delta>25) or elapsed>10 then lost=true
      elseif not s.gap then s.travel=s.travel+delta end
      s.gap=nil;s.last=pos;s.sample=now
     end
    end
    if lost then local result=abort(src);notify(src,result=='cancelled' and (s.route.contract_type=='npc' and 'NPC ruta otkazana bez zarade.' or 'Ruta otkazana; teret vraćen u zalihu.') or result=='complete' and 'Isporuka je već knjižena za payday.' or 'Ruta zatvorena; SQL povrat čeka oporavak.','error') end
   end
  end
 end
end)
AddEventHandler('onResourceStop',function(name)
 if name~=GetCurrentResourceName() then return end
 for _,s in pairs(sessions) do erase(s) end
end)
local function admin(src) return src==0 or IsPlayerAceAllowed(src,'ub.business.admin') or exports.ub_core:IsUBHeadAdmin(src) end
local function tell(src,msg) if src==0 then print('[UB F7] '..msg) else notify(src,msg) end end
local bases={wood='drvosjeca',ore='rudar',farm='farmer',goods='skladistar'}
local fuelPoints={route68={x=49.4,y=2778.8,z=58.0},davis={x=265.6,y=-1261.3,z=29.3},sandy={x=2005.1,y=3773.9,z=32.4}}
lib.callback.register('ub_jobs:server:jobMapFreight',function(src)
 if src==0 or not exports.ub_core:IsUBHeadAdmin(src) then return nil end
 local rows=MySQL.query.await('SELECT route_key,label,enabled,contract_type,px,py,pz,dx,dy,dz FROM ub_freight_routes ORDER BY route_key')
 if not exports.ub_core:IsUBHeadAdmin(src) then return nil end
 return rows
end)
RegisterCommand('teretpunkt',function(src,args)
 if src==0 or not admin(src) or GetPlayerRoutingBucket(src)~=0 or #args~=2 then return end
 local ped=GetPlayerPed(src)
 if ped==0 or GetVehiclePedIsIn(ped,false)~=0 then return tell(src,'Mapiraj pješke na slobodnom prostoru.') end
 local pos=GetEntityCoords(ped);local heading=GetEntityHeading(ped)
 local r=MySQL.single.await('SELECT * FROM ub_freight_routes WHERE route_key=?',{args[1]})
 if not r or tonumber(r.enabled)~=0 then return tell(src,'Ruta mora postojati i biti deaktivirana.') end
 if MySQL.scalar.await("SELECT id FROM ub_freight_orders WHERE route_key=? AND status='reserved'",{args[1]}) then return tell(src,'Aktivan ugovor.') end
 local query,params
 if args[2]=='pickup' then
  local b=bases[args[1]]
  if b and distance(pos,JobsConfig.List[b].base)>180 then return tell(src,'Preuzimanje mora biti blizu baze radnika.') end
  query='UPDATE ub_freight_routes SET px=?,py=?,pz=?,ph=? WHERE route_key=? AND enabled=0 AND NOT EXISTS(SELECT 1 FROM ub_freight_orders o WHERE o.route_key=ub_freight_routes.route_key AND o.status=\'reserved\')';params={pos.x,pos.y,pos.z,heading,args[1]}
 elseif args[2]=='drop' then
  if r.fuel_station and (not fuelPoints[r.fuel_station] or distance(pos,fuelPoints[r.fuel_station])>75) then return tell(src,'Istovar mora biti blizu odgovarajuće stvarne pumpe.') end
  query='UPDATE ub_freight_routes SET dx=?,dy=?,dz=? WHERE route_key=? AND enabled=0 AND NOT EXISTS(SELECT 1 FROM ub_freight_orders o WHERE o.route_key=ub_freight_routes.route_key AND o.status=\'reserved\')';params={pos.x,pos.y,pos.z,args[1]}
 else return tell(src,'/teretpunkt ruta pickup|drop') end
 local changed=MySQL.update.await(query,params);tell(src,changed==1 and 'Tačka sačuvana.' or 'Tačka nije promijenjena; provjeri status rute.')
end,false)
RegisterCommand('teretaktiv',function(src,args)
 if not admin(src) then return end
 local v=tonumber(args[2]);if not args[1] or (v~=0 and v~=1) then return tell(src,'/teretaktiv ruta 0|1') end
 local r=MySQL.single.await('SELECT * FROM ub_freight_routes WHERE route_key=?',{args[1]})
 if not r then return tell(src,'Nepoznata ruta.') end
 if v==1 and (not r.px or not r.dx or distance(pickup(r),drop(r))<150) then return tell(src,'Prvo mapiraj obje tačke (minimalno 150 m razmaka).') end
 if v==1 then
  for _,other in ipairs(MySQL.query.await('SELECT * FROM ub_freight_routes WHERE enabled=1 AND route_key<>?',{args[1]}) or {}) do
   if other.px and distance(pickup(other),pickup(r))<20 then return tell(src,'Druga prikolica ima preblizu mjesto preuzimanja.') end
  end
 end
 MySQL.update.await('UPDATE ub_freight_routes SET enabled=? WHERE route_key=?',{v,args[1]});tell(src,'Stanje rute sačuvano.')
end,false)
-- Finite simulated external refinery supply / consuming raw depots; exact delta audited.
RegisterCommand('teretzaliha',function(src,args)
 if not admin(src) then return end
 local q=tonumber(args[3])
 if not args[1] or not args[2] or not q or q%1~=0 or q==0 or math.abs(q)>20000 then return tell(src,'/teretzaliha čvor roba +/-količina') end
 local ok=pcall(function() MySQL.query.await('CALL ub_freight_adjust(?,?,?,?)',{args[1],args[2],q,src==0 and 'console' or (cid(src) or ('admin:'..src))}) end)
 local n=MySQL.single.await('SELECT stock,reserved,capacity FROM ub_freight_nodes WHERE node_key=? AND cargo=?',{args[1],args[2]})
 tell(src,ok and n and ('Stanje: %d dostupno, %d rezervisano, kapacitet %d. Provjeri razliku.'):format(n.stock,n.reserved,n.capacity) or 'Promjena nije potvrđena.')
end,false)
