-- E2: journal before money changes; unresolved operations require manual reconciliation.
local busy=false
local offers={}
local ownedEntities={}
local fuelSessions={}
local maintenanceRuns={}
local tuningRuns={}
local function tuningPending(vin)
 return MySQL.scalar.await("SELECT id FROM ub_vehicle_tuning_operations WHERE vin=? AND status NOT IN ('complete','cancelled') LIMIT 1",{vin})
end
local function publishTuning(v,f)
 if not f.tuning then return end
 -- This revision is a visual sync hint, never trusted for purchases or fuel accounting.
 Entity(v).state:set('ubTuningRevision',f.tuning.revision,true)
end
local function tunedEntry(base,mods)
 local e={};for k,v in pairs(base) do e[k]=v end
 local fuel,interval=UBTuning.effects(mods)
 if e.consumptionPer100Km then e.consumptionPer100Km=e.consumptionPer100Km*fuel;e.idlePerHour=(e.idlePerHour or 0.8)*fuel end
 e.serviceMultiplier=interval
 return e
end
local function storedTuning(row,entry)
 local revision=tonumber(row.ub_tuning_revision) or 0
 if not row.ub_tuning_json or row.ub_tuning_json=='' then
  if revision~=0 then return end
  return {mods={},revision=0}
 end
 local ok,mods=pcall(json.decode,row.ub_tuning_json)
 if not ok or type(mods)~='table' then return end
 for k,v in pairs(mods) do if not UBTuning.valid(entry,k,v) then return end end
 if revision<0 or revision%1~=0 then return end
 return {mods=mods,revision=revision}
end
local function maintenancePending(vin)
 return MySQL.scalar.await("SELECT id FROM ub_vehicle_service WHERE vin=? AND status NOT IN ('complete','cancelled') LIMIT 1",{vin})
end
local function publishMaintenance(v,f)
 local m=f.maintenance; if not m then return end
 local wear,interval=UBMaintenance.condition(f.entry,m.km,m.last)
 Entity(v).state:set('ubMaintenance',{km=m.km,last=m.last,interval=interval,fault=m.fault,tyres=m.tyres,windows=m.windows,revision=m.revision,repairTyres=(m.skipUntil and GetGameTimer()<m.skipUntil) and m.repairTyres or 0,repairWindows=(m.skipUntil and GetGameTimer()<m.skipUntil) and m.repairWindows or 0,road=f.entry.domain=='road'},true)
end
local function fuelPending(vin)
 return MySQL.scalar.await("SELECT id FROM ub_fuel_purchases WHERE vin=? AND status NOT IN ('complete','cancelled') LIMIT 1",{vin})
  or MySQL.scalar.await("SELECT id FROM ub_fuel_operations WHERE vin=? AND status NOT IN ('complete','cancelled') LIMIT 1",{vin})
end
local function engineRunning(v)
 if type(GetIsVehicleEngineRunning)=='function' then
  local ok,r=pcall(GetIsVehicleEngineRunning,v)
  if ok and type(r)=='boolean' then return r end
 end
 return nil
end
-- E4.2: only server-tracked entities; damage never increases health in storage.
local approvals={}
local function health(v)
 if not DoesEntityExist(v) or type(GetVehicleEngineHealth)~='function' or type(GetVehicleBodyHealth)~='function' then return end
 local ok,e,b=pcall(function() return GetVehicleEngineHealth(v),GetVehicleBodyHealth(v) end)
 if not ok or type(e)~='number' or type(b)~='number' or e~=e or b~=b then return end
 return math.floor(math.max(-4000,math.min(1000,e))),math.floor(math.max(0,math.min(1000,b)))
end
local function saveDamage(vin,v)
 local e,b=health(v); if not e then return false end
 return MySQL.update.await('UPDATE player_vehicles SET engine_health=LEAST(COALESCE(engine_health,1000),?),body_health=LEAST(COALESCE(body_health,1000),?) WHERE ub_vin=?',{e,b,vin})~=nil
end
local function pendingClaim(vin)
 if fuelPending(vin) or maintenanceRuns[vin] or tuningRuns[vin] or maintenancePending(vin) or tuningPending(vin) then return true end
 if MySQL.scalar.await("SELECT id FROM ub_garage_payments WHERE vin=? AND status NOT IN ('complete','cancelled') LIMIT 1",{vin}) then return true end
 if MySQL.scalar.await("SELECT id FROM ub_vehicle_impounds WHERE vin=? AND status='pending' LIMIT 1",{vin}) then return true end
 return MySQL.scalar.await("SELECT id FROM ub_insurance_claims WHERE vin=? AND status NOT IN ('complete','cancelled') LIMIT 1",{vin})
end
local function norm(p) return (p or ""):gsub("%s+",""):upper() end
local function present(r)
 local v=ownedEntities[r.ub_vin]; if v and DoesEntityExist(v) then return true end
 for _,e in ipairs(GetAllVehicles()) do if norm(GetVehicleNumberPlateText(e))==norm(r.plate) or Entity(e).state.ubOwnedVin==r.ub_vin then return true end end
 return false
end
local function notify(src,msg,kind) TriggerClientEvent('ox_lib:notify',src,{title='UB Motors',description=msg,type=kind or 'error'}) end
local function player(src) return exports.qbx_core:GetPlayer(src) end
local function same(src,cid) local p=player(src); return p and p.PlayerData.citizenid==cid end
local function near(src,x,y,z,r) local ped=GetPlayerPed(src); return ped~=0 and #(GetEntityCoords(ped)-vector3(x,y,z))<=r end
local function close(a,b) local ped=GetPlayerPed(b); if ped==0 or GetPlayerRoutingBucket(a)~=GetPlayerRoutingBucket(b) then return false end local c=GetEntityCoords(ped); return near(a,c.x,c.y,c.z,5) end
local function run(src,fn)
 if busy then return notify(src,'Transakcija u toku. Pokušaj ponovo.') end
 busy=true; local ok,err=xpcall(fn,debug.traceback); busy=false
 if not ok then print('[E2] '..err); notify(src,'Transakcija zaustavljena. Kontaktiraj administraciju.') end
end
local function unresolved(cid) return MySQL.scalar.await("SELECT id FROM ub_vehicle_sales WHERE (buyer=? OR seller=?) AND status NOT IN ('complete','cancelled') LIMIT 1",{cid,cid}) end
local function slot(p,entry)
 local cat=({scooter='moped',motorcycle='bike',boat='boat',plane='aircraft',helicopter='aircraft'})[entry.class] or 'car'
 local prefixes={moped='mo',bike='mo',boat='plovilo',aircraft='letjelica',car='v'}
 local cid=p.PlayerData.citizenid; local meta=exports.ub_core:GetPlayerMetaByCid(cid) or {}
 local max=exports.ub_core:GetEconomy().VehicleLimits.GetAllowedCounts(meta.level or 0,meta)[cat] or 0
 local rows=MySQL.query.await('SELECT slot_cmd FROM player_vehicles WHERE citizenid=?',{cid}); local used={}
 for _,r in ipairs(rows) do if r.slot_cmd then used[r.slot_cmd]=true end end
 for i=1,max do local s=prefixes[cat]..(i==1 and '' or tostring(i)); if not used[s] then return s end end
end
local function journal(kind,buyer,seller,plate,price,tax)
 return MySQL.insert.await('INSERT INTO ub_vehicle_sales (kind,buyer,seller,plate,price,tax,status) VALUES (?,?,?,?,?,?,\'pending\')',{kind,buyer,seller or '',plate,price,tax})
end
local function status(id,s) MySQL.update.await('UPDATE ub_vehicle_sales SET status=? WHERE id=?',{s,id}) end
local function money(src,cid,n,id) return same(src,cid) and exports.ub_core:ChangeMoney(src,'bank',n,'Vehicle E2 '..id,cid)==true end
local function finish(id,tax,kind) if tax>0 and not exports.ub_core:RecordStateRevenue(kind,tax,'sale_'..id) then status(id,'tax_review'); return false end status(id,'complete'); return true end
exports('BuyDealerVehicle',function(src,did,vid)
 if GetInvokingResource()~='ub_properties' then return end
 run(src,function()
  local p=player(src); if not p then return end local cid=p.PlayerData.citizenid
  local d=MySQL.single.await('SELECT * FROM ub_dealerships WHERE id=?',{tonumber(did) or 0})
  local row=MySQL.single.await('SELECT * FROM ub_dealership_vehicles WHERE id=? AND dealership_id=?',{tonumber(vid) or 0,tonumber(did) or 0})
  if not d or not row or not near(src,d.menu_x,d.menu_y,d.menu_z,4) then return notify(src,'Nevažeći salon.') end
  local e=exports.ub_vehicles:GetVehicleCatalogEntry(row.model); if not e or unresolved(cid) then return notify(src,'Vozilo nedostupno ili transakcija na provjeri.') end
  local sl=slot(p,e); if not sl then return notify(src,'Nema slobodnog slota ili dovoljnog levela.') end
  local tax=exports.ub_core:CalculateTax('vehicle',e.price); if not tax then return end
  if (p.PlayerData.money.bank or 0)<e.price+tax then return notify(src,'Nedovoljno sredstava.') end
  local plate; for i=1,30 do local candidate=('UB%06d'):format(math.random(0,999999)); if not MySQL.scalar.await('SELECT id FROM player_vehicles WHERE plate=?',{candidate}) then plate=candidate; break end end
  if not plate then return end
  local id=journal('dealer',cid,nil,plate,e.price,tax); if not id then return end
  if not money(src,cid,-e.price-tax,id) then status(id,'debit_review'); return notify(src,'Naplata nije potvrđena.') end
  status(id,'debited')
  local inserted=MySQL.insert.await([[INSERT INTO player_vehicles (license,citizenid,vehicle,hash,mods,plate,state,slot_cmd,buy_price,alarm_on,park_x,park_y,park_z,park_w,engine_health,body_health) VALUES (?,?,?,?,?,?,0,?,?,1,?,?,?,?,1000,1000)]],{p.PlayerData.license,cid,e.model,GetHashKey(e.model),'{}',plate,sl,e.price,d.spawn_x,d.spawn_y,d.spawn_z,d.spawn_w})
  if not inserted then status(id,'ownership_review'); return end
  status(id,'owned'); finish(id,tax,'vehicle_tax'); notify(src,'Kupljeno! Preuzmi vozilo komandom /'..sl,'success')
 end)
end)
RegisterNetEvent('ub_vehicles:server:offerSellToPlayer',function(plate,target,price)
 local src=source; target=tonumber(target)
 if type(plate)~='string' or #plate>12 or not target or target==src or type(price)~='number' or price%1~=0 or price<1 or price>990000 then return end
 run(src,function()
  local a,b=player(src),player(target); if not a or not b or not close(src,target) then return end
  local row=MySQL.single.await('SELECT * FROM player_vehicles WHERE citizenid=? AND plate=?',{a.PlayerData.citizenid,plate}); if not row then return end
  local tax=exports.ub_core:CalculateTax('privateVehicle',price); if tax==nil then return end
  if unresolved(a.PlayerData.citizenid) or unresolved(b.PlayerData.citizenid) then return notify(src,"Transakcija na provjeri.") end
  local token=('%d:%d:%d'):format(src,target,math.random(1,2147483647)); offers[target]={token=token,seller=src,a=a.PlayerData.citizenid,b=b.PlayerData.citizenid,plate=plate,id=row.id,price=price,tax=tax,expires=os.time()+60}
  TriggerClientEvent('ub_vehicles:client:receiveBuyOffer',target,src,a.PlayerData.charinfo.firstname,row.vehicle,plate,price,token,tax)
 end)
end)
RegisterNetEvent('ub_vehicles:server:acceptBuyOffer',function(token)
 local src=source; run(src,function()
  local o=offers[src]; if not o or o.token~=token or o.expires<os.time() then return notify(src,'Ponuda istekla ili nevažeća.') end
  offers[src]=nil
  if not same(src,o.b) or not same(o.seller,o.a) or not close(src,o.seller) or unresolved(o.a) or unresolved(o.b) then return end
  local row=MySQL.single.await('SELECT * FROM player_vehicles WHERE id=? AND citizenid=? AND plate=?',{o.id,o.a,o.plate}); if not row then return end
  local e=exports.ub_vehicles:GetVehicleCatalogEntry(row.vehicle); local b=player(src); local sl=e and slot(b,e); if not sl then return notify(src,'Nema slobodnog slota.') end
  if (b.PlayerData.money.bank or 0)<o.price+o.tax then return notify(src,'Nedovoljno sredstava.') end
  if row.stored_garage_id or row.ub_impound_id or (row.state~=nil and tonumber(row.state)~=0) then return notify(src,'Vozilo mora biti izvan privatne garaže.') end
  if MySQL.scalar.await('SELECT COUNT(*) FROM player_vehicles WHERE plate=?',{o.plate})~=1 then return notify(src,'Duplikat tablice: kontaktiraj administraciju.') end
  -- No transfer while any matching network vehicle exists, including occupied vehicles.
  local function absent()
   if present(row) or pendingClaim(row.ub_vin) then return false end
   for _,v in ipairs(GetAllVehicles()) do
    if GetVehicleNumberPlateText(v):gsub('%s+',''):upper()==o.plate:gsub('%s+',''):upper() then return false end
   end
   return true
  end
  if not absent() then return notify(src,'Vozilo je na mapi. Prodaja moguća samo kada nije spawnovano.') end
  if not same(src,o.b) or not same(o.seller,o.a) or not close(src,o.seller) then return end
  local id=journal('private',o.b,o.a,o.plate,o.price,o.tax); if not id then return end
  if not absent() then status(id,'cancelled'); return end
  if not money(src,o.b,-o.price-o.tax,id) then status(id,'debit_review'); return notify(src,'Naplata na provjeri.') end
  status(id,'debited')
  if not absent() or not same(src,o.b) or not same(o.seller,o.a) then status(id,'ownership_review'); return end
  local changed=MySQL.update.await([[UPDATE player_vehicles SET citizenid=?,license=?,slot_cmd=?,stored_garage_id=NULL,ub_registered_until=0 WHERE id=? AND citizenid=? AND plate=? AND stored_garage_id IS NULL AND ub_impound_id IS NULL AND state<>2]],{o.b,b.PlayerData.license,sl,o.id,o.a,o.plate})
  if changed~=1 then status(id,'ownership_review'); return end
  status(id,'owned')
  if not money(o.seller,o.a,o.price,id) then status(id,'credit_review'); return notify(src,'Vlasništvo preneseno; isplata na provjeri.') end
  status(id,'credited')
  if finish(id,o.tax,'private_vehicle_tax') then
   notify(src,'Kupljeno! Slot /'..sl,'success'); notify(o.seller,'Vozilo prodano za $'..o.price,'success')
  else notify(src,'Vozilo kupljeno; porez na provjeri.') end
 end)
end)
-- State buyback: quote is bound to owner, row and price; no automatic retry of ambiguous payouts.
local stateOffers={}
local function stateRow(cid,plate)
 if type(plate)~='string' or #plate>12 then return end
 local r=MySQL.single.await('SELECT * FROM player_vehicles WHERE citizenid=? AND plate=?',{cid,plate})
 if not r or fuelPending(r.ub_vin) or pendingClaim(r.ub_vin) or present(r) or r.stored_garage_id or r.ub_impound_id or (r.state~=nil and tonumber(r.state)~=0) or MySQL.scalar.await('SELECT COUNT(*) FROM player_vehicles WHERE plate=?',{plate})~=1 then return end
 for _,v in ipairs(GetAllVehicles()) do
  if GetVehicleNumberPlateText(v):gsub('%s+',''):upper()==plate:gsub('%s+',''):upper() then return end
 end
 local e=exports.ub_vehicles:GetVehicleCatalogEntry(r.vehicle)
 if not e then return end
 local paid=tonumber(r.buy_price) or 0
 local price=math.floor(math.min(e.price,paid)*0.60)
 if price<1 then return end
 return r,price
end
lib.callback.register('ub_vehicles:server:stateQuote',function(src,plate)
 if busy or GetPlayerRoutingBucket(src)~=0 then return end
 local p=player(src); if not p then return end
 local cid=p.PlayerData.citizenid
 if unresolved(cid) then return end
 local r,price=stateRow(cid,plate); if not r or not same(src,cid) then return end
 local token=('%d:%d:%d'):format(src,os.time(),math.random(1,2147483647))
 stateOffers[src]={cid=cid,id=r.id,plate=plate,price=price,token=token,expires=os.time()+60}
 return {token=token,price=price}
end)
RegisterNetEvent('ub_vehicles:server:sellToState',function(token)
 local src=source
 run(src,function()
  local o=stateOffers[src]; stateOffers[src]=nil
  if not o or o.token~=token or o.expires<os.time() or not same(src,o.cid) or GetPlayerRoutingBucket(src)~=0 or unresolved(o.cid) then return notify(src,'Ponuda nevažeća ili transakcija na provjeri.') end
  local r,price=stateRow(o.cid,o.plate)
  if not r or r.id~=o.id or price~=o.price then return notify(src,'Vozilo ili cijena više nisu dostupni.') end
  local budget=exports.ub_core:GetStateBudget()
  if not budget or tonumber(budget.balance)<price then return notify(src,'Država nema dovoljno sredstava.') end
  local id=journal('state','',o.cid,o.plate,price,0); if not id then return end
  if not same(src,o.cid) then status(id,'cancelled'); return end
  -- Treasury procedure locks budget and never uses reserves for this category.
  if not exports.ub_core:RecordStateExpense('vehicle_buyback',price,'buyback_'..id) then
   status(id,'budget_review'); return notify(src,'Otkup nije potvrđen; administracija mora provjeriti budžet.')
  end
  status(id,'budget_debited')
  local again,amount=stateRow(o.cid,o.plate)
  if not again or again.id~=o.id or amount~=price or not same(src,o.cid) then status(id,'ownership_review'); return end
  -- Pay before deleting ownership. Unresolved journal blocks normal commerce/spawn.
  if not money(src,o.cid,price,id) then status(id,'credit_review'); return notify(src,'Isplata na provjeri.') end
  status(id,'credited')
  local changed=MySQL.update.await('DELETE FROM player_vehicles WHERE id=? AND citizenid=? AND plate=? AND stored_garage_id IS NULL AND ub_impound_id IS NULL AND state<>2',{o.id,o.cid,o.plate})
  if changed~=1 then status(id,'ownership_review'); return notify(src,'Isplata izvršena; vlasništvo na provjeri.') end
  status(id,'complete'); notify(src,'Država otkupila vozilo za $'..price,'success')
 end)
end)
AddEventHandler('playerDropped',function() stateOffers[source]=nil end)

AddEventHandler('playerDropped',function() local src=source; for target,o in pairs(offers) do if target==src or o.seller==src then offers[target]=nil end end end)
exports('VehicleCommerceBlocked',function(cid) return busy or unresolved(cid)~=nil end)

local function spawnRow(src,r,e,x,y,z,w)
  local t=storedTuning(r,e)
  if not t then return notify(src,'Tuning zapis nije ispravan; kontaktiraj administraciju.') end
  local base=e;e=tunedEntry(base,t.mods)
  local kind=({boat='boat',plane='plane',helicopter='heli',motorcycle='bike',scooter='bike'})[e.class] or 'automobile'
  local v=CreateVehicleServerSetter(GetHashKey(e.model),kind,x,y,z,w or 0)
  if v==0 or not DoesEntityExist(v) then return end
  local eh,bh=tonumber(r.engine_health),tonumber(r.body_health)
  if not eh or not bh then DeleteEntity(v); return end
  if eh<1000 or bh<1000 then
   if type(SetVehicleEngineHealth)~='function' or type(SetVehicleBodyHealth)~='function' then DeleteEntity(v); return notify(src,'Oštećeno vozilo zahtijeva servis ili podršku servera za vraćanje stanja.') end
   local ok=pcall(function() SetVehicleEngineHealth(v,eh+0.0); SetVehicleBodyHealth(v,bh+0.0) end)
   local a,b=health(v)
   if not ok or not a or math.abs(a-eh)>2 or math.abs(b-bh)>2 then DeleteEntity(v); return end
  end
  local litres=math.max(0,math.min(e.tankLitres,tonumber(r.ub_fuel_litres) or e.tankLitres))
  fuelSessions[r.ub_vin]={entry=e,baseEntry=base,tuning=t,litres=litres,pos=GetEntityCoords(v),tick=GetGameTimer(),
   maintenance={km=tonumber(r.ub_mileage_km) or 0,last=tonumber(r.ub_service_km) or 0,
    fault=tonumber(r.ub_mechanical_fault)==1,tyres=tonumber(r.ub_tyre_mask) or 0,
    windows=tonumber(r.ub_window_mask) or 0,revision=tonumber(r.ub_service_revision) or 0}}
  publishMaintenance(v,fuelSessions[r.ub_vin]);publishTuning(v,fuelSessions[r.ub_vin])
  Entity(v).state:set('ubFuelPercent',litres/e.tankLitres*100,true)
  Entity(v).state:set('ubFuelKind',e.fuel,true)
  ownedEntities[r.ub_vin]=v
  Entity(v).state:set("ubOwnedVin",r.ub_vin,true); Entity(v).state:set("vehicleid",r.id,true); SetVehicleNumberPlateText(v,r.plate); SetEntityOrphanMode(v,2)

 return v
end
local function clearSpawn(x,y,z,radius)
 local pos=vector3(x,y,z)
 for _,v in ipairs(GetAllVehicles()) do if DoesEntityExist(v) and GetEntityRoutingBucket(v)==0 and #(GetEntityCoords(v)-pos)<radius then return false end end
 if type(GetPlayers)=='function' then for _,id in ipairs(GetPlayers()) do local ped=GetPlayerPed(tonumber(id)); if ped~=0 and GetPlayerRoutingBucket(tonumber(id))==0 and #(GetEntityCoords(ped)-pos)<3 then return false end end end
 return true
end
local function giveKeys(src,v) pcall(function() exports.qbx_vehiclekeys:GiveKeys(src,v) end) end
lib.callback.register('ub_vehicles:server:spawnOwned',function(src,slotCmd)
 if busy or type(slotCmd)~='string' or #slotCmd>20 then return end
 local result
 run(src,function()
  local p=player(src); if not p then return end local cid=p.PlayerData.citizenid
  if unresolved(cid) then return end
  local r=MySQL.single.await('SELECT * FROM player_vehicles WHERE citizenid=? AND slot_cmd=?',{cid,slotCmd})
  if not r or fuelPending(r.ub_vin) or pendingClaim(r.ub_vin) or r.stored_garage_id or r.ub_impound_id or (r.state~=nil and tonumber(r.state)~=0) or not r.park_x or not same(src,cid) or GetPlayerRoutingBucket(src)~=0 then return end
  local e=exports.ub_vehicles:GetVehicleCatalogEntry(r.vehicle); if not e then return end
  for _,v in ipairs(GetAllVehicles()) do if GetVehicleNumberPlateText(v):gsub('%s+',''):upper()==r.plate:gsub('%s+',''):upper() then if GetEntityRoutingBucket(v)==0 and ownedEntities[r.ub_vin]==v then result=NetworkGetNetworkIdFromEntity(v); giveKeys(src,v) end return end end
  if present(r) then return end
  if not clearSpawn(r.park_x,r.park_y,r.park_z,e.domain=='air' and 14 or 5) then return notify(src,'Parking mjesto je zauzeto.') end
  local v=spawnRow(src,r,e,r.park_x,r.park_y,r.park_z,r.park_w)
  if v then result=NetworkGetNetworkIdFromEntity(v); giveKeys(src,v) end
 end)
 return result
end)

-- E3: share the commerce mutex with registration.
local fees={scooter=200,motorcycle=250,starter=300,standard=400,suv=500,sport=700,super=1000,van=500,truck=800,bus=800,farm=300,boat=600,plane=1000,helicopter=1000}
local desk=vector3(-267.8,-958.4,31.2)
local function registrationRow(src,plate)
 local p=player(src); if not p or type(plate)~='string' or #plate>12 or GetPlayerRoutingBucket(src)~=0 or not near(src,desk.x,desk.y,desk.z,4) then return end
 local cid=p.PlayerData.citizenid
 if unresolved(cid) then return end
 local r=MySQL.single.await('SELECT * FROM player_vehicles WHERE citizenid=? AND plate=?',{cid,plate})
 local e=r and exports.ub_vehicles:GetVehicleCatalogEntry(r.vehicle)
 if not e or not r.ub_vin then return end
 return r,fees[e.class],cid
end
lib.callback.register('ub_vehicles:server:registrationQuote',function(src,plate)
 local r,fee=registrationRow(src,plate); if r then return {fee=fee,vin=r.ub_vin,expires=r.ub_registered_until} end
end)
RegisterNetEvent('ub_vehicles:server:registerVehicle',function(plate)
 local src=source
 run(src,function()
  local r,fee,cid=registrationRow(src,plate); if not r or not fee then return notify(src,'Registracija dostupna na šalteru dokumenata.') end
  if tonumber(r.ub_registered_until)>os.time() then return notify(src,'Registracija još važi.') end
  if MySQL.scalar.await("SELECT id FROM ub_registration_payments WHERE vin=? AND status NOT IN ('complete','cancelled') LIMIT 1",{r.ub_vin}) then return notify(src,'Registracija na provjeri.') end
  if not same(src,cid) or (player(src).PlayerData.money.bank or 0)<fee then return notify(src,'Nedovoljno sredstava.') end
  local id=MySQL.insert.await('INSERT INTO ub_registration_payments(vin,citizenid,amount) VALUES(?,?,?)',{r.ub_vin,cid,fee}); if not id then return end
  if not money(src,cid,-fee,'reg_'..id) then return notify(src,'Naplata na provjeri.') end
  MySQL.update.await("UPDATE ub_registration_payments SET status='debited' WHERE id=?",{id})
  if not exports.ub_core:RecordStateRevenue('registration',fee,'registration_'..id) then return notify(src,'Budžet na provjeri.') end
  if MySQL.update.await('UPDATE player_vehicles SET ub_registered_until=? WHERE ub_vin=? AND citizenid=?',{os.time()+30*86400,r.ub_vin,cid})~=1 then return end
  MySQL.update.await("UPDATE ub_registration_payments SET status='complete' WHERE id=?",{id}); notify(src,'Registracija važi 30 dana.','success')
 end)
end)
exports('GetVehicleRegistration',function(plate)
 if type(plate)~='string' then return end
 local r=MySQL.single.await('SELECT ub_vin,plate,citizenid,vehicle,ub_registered_until FROM player_vehicles WHERE ub_plate_key=?',{plate:gsub(' ',''):upper()})
 if r then r.valid=tonumber(r.ub_registered_until)>os.time() end; return r
end)

-- E3.1: plate replacement uses the same commerce mutex and payment journal.
RegisterNetEvent('ub_vehicles:server:replacePlate',function(plate)
 local src=source
 run(src,function()
  local r,_,cid=registrationRow(src,plate)
  if not r or r.stored_garage_id or r.ub_impound_id or tonumber(r.state)==2 or present(r) then return notify(src,'Dođi na šalter; vozilo ne smije biti na mapi ili u garaži.') end
  if MySQL.scalar.await("SELECT id FROM ub_registration_payments WHERE vin=? AND status NOT IN ('complete','cancelled') LIMIT 1",{r.ub_vin}) then return notify(src,'Uplata na provjeri.') end
  local new
  for i=1,30 do local x=('UB%06d'):format(math.random(0,999999)); if not MySQL.scalar.await('SELECT id FROM player_vehicles WHERE ub_plate_key=?',{x}) then new=x; break end end
  if not new or not same(src,cid) or (player(src).PlayerData.money.bank or 0)<150 then return notify(src,'Zamjena nije dostupna.') end
  local id=MySQL.insert.await("INSERT INTO ub_registration_payments(vin,citizenid,amount,operation,new_plate) VALUES(?,?,150,'plate',?)",{r.ub_vin,cid,new}); if not id then return end
  if not money(src,cid,-150,'plate_'..id) then return notify(src,'Naplata na provjeri.') end
  MySQL.update.await("UPDATE ub_registration_payments SET status='debited' WHERE id=?",{id})
  if not exports.ub_core:RecordStateRevenue('registration',150,'registration_'..id) then return end
  if present(r) then return end
  if MySQL.update.await('UPDATE player_vehicles SET plate=? WHERE ub_vin=? AND citizenid=? AND plate=?',{new,r.ub_vin,cid,r.plate})~=1 then return end
  MySQL.update.await("UPDATE ub_registration_payments SET status='complete' WHERE id=?",{id})
  notify(src,'Nove tablice: '..new,'success')
 end)
end)
exports('IsTrackedOwnedVehicle',function(entity,vin) return ownedEntities[vin]==entity and DoesEntityExist(entity) end)

-- E4: policies are bound to VIN and owner; transfers revoke via SQL trigger.
local insuranceFees={scooter=150,motorcycle=200,starter=225,standard=300,suv=375,sport=550,super=750,van=375,truck=600,bus=600,farm=225,boat=450,plane=750,helicopter=750}
local function policy(vin,cid)
 return MySQL.single.await([[SELECT id,vin,citizenid,amount,expires_at FROM ub_vehicle_policies WHERE vin=? AND citizenid=? AND status='active' AND expires_at>? ORDER BY id DESC LIMIT 1]],{vin,cid,os.time()})
end
local function insuranceRow(src,plate)
 local r,_,cid=registrationRow(src,plate)
 if not r then return end
 local e=exports.ub_vehicles:GetVehicleCatalogEntry(r.vehicle)
 return r,insuranceFees[e.class],cid
end
lib.callback.register('ub_vehicles:server:insuranceQuote',function(src,plate)
 local r,fee,cid=insuranceRow(src,plate); if not r or not fee then return end
 local p=policy(r.ub_vin,cid)
 return {fee=fee,expires=p and p.expires_at or 0,expiryLabel=p and os.date('!%d.%m.%Y. %H:%M UTC',tonumber(p.expires_at)) or nil,registered=tonumber(r.ub_registered_until)>os.time()}
end)
RegisterNetEvent('ub_vehicles:server:buyInsurance',function(plate)
 local src=source
 run(src,function()
  local r,fee,cid=insuranceRow(src,plate)
  if not r or not fee then return notify(src,'Osiguranje dostupno na šalteru dokumenata.') end
  if tonumber(r.ub_registered_until)<=os.time() then return notify(src,'Prvo registruj vozilo.') end
  if policy(r.ub_vin,cid) then return notify(src,'Polisa još važi.') end
  if MySQL.scalar.await("SELECT id FROM ub_vehicle_policies WHERE vin=? AND status IN ('pending','debited','review') LIMIT 1",{r.ub_vin}) then return notify(src,'Uplata osiguranja na provjeri.') end
  if not same(src,cid) or (player(src).PlayerData.money.bank or 0)<fee then return notify(src,'Nedovoljno sredstava.') end
  local id=MySQL.insert.await("INSERT INTO ub_vehicle_policies(vin,citizenid,amount,status) VALUES(?,?,?,'pending')",{r.ub_vin,cid,fee}); if not id then return end
  if not money(src,cid,-fee,'insurance_'..id) then return notify(src,'Naplata na provjeri.') end
  MySQL.update.await("UPDATE ub_vehicle_policies SET status='debited' WHERE id=?",{id})
  if not exports.ub_core:RecordStateRevenue('registration',fee,'insurance_'..id) then return notify(src,'Budžet na provjeri.') end
  local changed=MySQL.update.await([[UPDATE ub_vehicle_policies p JOIN player_vehicles v ON v.ub_vin=p.vin AND v.citizenid=p.citizenid SET p.status='active',p.expires_at=? WHERE p.id=? AND p.status='debited' AND v.ub_registered_until>?]],{os.time()+30*86400,id,os.time()})
  if changed~=1 then return notify(src,'Polisa na provjeri.') end
  notify(src,'Osiguranje aktivno 30 dana.','success')
 end)
end)
exports('GetVehicleInsurance',function(vin)
 if type(vin)~='string' or #vin~=36 then return end
 local r=MySQL.single.await('SELECT ub_vin,citizenid,ub_registered_until FROM player_vehicles WHERE ub_vin=?',{vin})
 if not r then return end
 local p=policy(vin,r.citizenid)
 return {vin=vin,valid=p~=nil,registered=tonumber(r.ub_registered_until)>os.time(),expires=p and p.expires_at or 0,policyId=p and p.id or nil}
end)

-- E4.1: supervised repair, no cash payout. Server reads health; no client price.
-- Disabled until the deployment confirms server health and repair native support.
local repairDesk=vector3(-267.8,-958.4,31.2)
local repairQuotes={}
local function claimSnapshot(src,plate)
 if GetConvarInt('ub_insurance_claims_enabled',0)~=1 then return end
 local r,_,cid=insuranceRow(src,plate); if not r or tonumber(r.ub_registered_until)<=os.time() then return end
 local v=ownedEntities[r.ub_vin]; local ped=GetPlayerPed(src)
 if not v or not DoesEntityExist(v) or ped==0 or GetVehiclePedIsIn(ped,false)~=v or GetPedInVehicleSeat(v,-1)~=ped or GetEntitySpeed(v)>0.5 or GetEntityRoutingBucket(v)~=0 or #(GetEntityCoords(v)-repairDesk)>4 then return end
 local p=policy(r.ub_vin,cid); if not p then return end
 if MySQL.scalar.await("SELECT id FROM ub_insurance_claims WHERE vin=? AND status NOT IN ('complete','cancelled') LIMIT 1",{r.ub_vin}) then return end
 if type(GetVehicleEngineHealth)~='function' or type(GetVehicleBodyHealth)~='function' or type(SetVehicleFixed)~='function' then return end
 local eh,bh=health(v)
 if not eh then return end
 if eh~=eh or bh~=bh or eh<=0 or bh<=0 or eh>1000 or bh>1000 then return end
 eh,bh=math.floor(eh),math.floor(bh)
 local approval=approvals[r.ub_vin]
 if not approval or approval.expires<os.time() or approval.vehicle~=v or approval.cid~=cid or approval.policy~=p.id or approval.engine~=eh or approval.body~=bh then return end
 if not saveDamage(r.ub_vin,v) then return end
 local cost=math.floor((2000-eh-bh)*0.5)
 if cost<50 then return end
 local coverage=math.floor(cost*0.7)
 -- Cap total covered repair costs per policy at twice its premium.
 local used=tonumber(MySQL.scalar.await("SELECT COALESCE(SUM(coverage),0) FROM ub_insurance_claims WHERE policy_id=? AND status<>'cancelled'",{p.id})) or 0
 if used+coverage>tonumber(p.amount)*2 then return end
 return {vin=r.ub_vin,cid=cid,plate=r.plate,vehicle=v,policy=p.id,engine=eh,body=bh,cost=cost,coverage=coverage}
end
lib.callback.register('ub_vehicles:server:claimQuote',function(src,plate)
 if busy then return end
 local q=claimSnapshot(src,plate); if not q then return end
 q.expires=os.time()+30; repairQuotes[src]=q
 return {cost=q.cost,coverage=q.coverage,share=q.cost-q.coverage}
end)
RegisterNetEvent('ub_vehicles:server:repairClaim',function()
 local src=source
 run(src,function()
  local old=repairQuotes[src]; repairQuotes[src]=nil
  if not old or old.expires<os.time() then return end
  local q=claimSnapshot(src,old.plate)
  if not q or q.cid~=old.cid or q.vin~=old.vin or q.vehicle~=old.vehicle or q.policy~=old.policy or q.engine~=old.engine or q.body~=old.body then return notify(src,'Ponuda više ne važi.') end
  local share=q.cost-q.coverage
  local budget=exports.ub_core:GetStateBudget()
  if not budget or tonumber(budget.balance)<q.coverage or not same(src,q.cid) or (player(src).PlayerData.money.bank or 0)<share then return notify(src,'Nedovoljno sredstava.') end
  approvals[q.vin]=nil
  local id=MySQL.insert.await('INSERT INTO ub_insurance_claims(vin,citizenid,policy_id,engine_health,body_health,cost,coverage) VALUES(?,?,?,?,?,?,?)',{q.vin,q.cid,q.policy,q.engine,q.body,q.cost,q.coverage}); if not id then return end
  local function mark(s) MySQL.update.await('UPDATE ub_insurance_claims SET status=? WHERE id=?',{s,id}) end
  if not money(src,q.cid,-share,'claim_'..id) then mark('debit_review'); return end
  mark('owner_debited')
  if not exports.ub_core:RecordStateExpense('vehicle_claim',q.coverage,'claim_'..id) then mark('budget_review'); return end
  mark('budget_debited')
  local v=q.vehicle; local ped=GetPlayerPed(src)
  if not same(src,q.cid) or ownedEntities[q.vin]~=v or not DoesEntityExist(v) or GetPedInVehicleSeat(v,-1)~=ped or GetEntitySpeed(v)>0.5 or #(GetEntityCoords(v)-repairDesk)>4 then mark('repair_review'); return end
  SetVehicleFixed(v)
  Wait(1000)
  if not DoesEntityExist(v) or GetVehicleEngineHealth(v)<999 or GetVehicleBodyHealth(v)<999 then mark('repair_review'); return end
  if MySQL.update.await('UPDATE player_vehicles SET engine_health=1000,body_health=1000 WHERE ub_vin=? AND citizenid=?',{q.vin,q.cid})==nil then mark('repair_review'); return end
  mark('complete'); notify(src,'Popravka završena. Učešće $'..share,'success')
 end)
end)
AddEventHandler('playerDropped',function() repairQuotes[source]=nil end)

-- Approval is deliberately manual: telemetry cannot determine intent.
RegisterCommand('ubapproveclaim',function(src,args)
 if src~=0 and not IsPlayerAceAllowed(src,'ub.insurance.approve') then return end
 local target=tonumber(args[1]); local plate=args[2]; local reason=table.concat(args,' ',3)
 if not target or not plate or #reason<5 or #reason>200 then return end
 run(src,function()
  local r,_,cid=insuranceRow(target,plate); if not r or fuelPending(r.ub_vin) or pendingClaim(r.ub_vin) then return end
  local v=ownedEntities[r.ub_vin]; if not v then return end
  local e,b=health(v); if not e then return end
  local p=policy(r.ub_vin,cid); if not p then return end
  local id=MySQL.insert.await('INSERT INTO ub_claim_approvals(vin,citizenid,policy_id,engine_health,body_health,reviewer,reason) VALUES(?,?,?,?,?,?,?)',{r.ub_vin,cid,p.id,e,b,tostring(src),reason})
  if not id then return end
  approvals[r.ub_vin]={vehicle=v,cid=cid,policy=p.id,engine=e,body=b,expires=os.time()+120}
  notify(target,'Administrator je odobrio procjenu štete na 120 sekundi.','success')
 end)
end,false)
CreateThread(function()
 while true do
  Wait(5000)
  if not busy then
   busy=true
   local ok,err=xpcall(function()
    for vin,v in pairs(ownedEntities) do
     if DoesEntityExist(v) then
      saveDamage(vin,v)
      local f=fuelSessions[vin]
      if f then
       if f.tuning and Entity(v).state.ubTuningRevision~=f.tuning.revision then publishTuning(v,f) end
       local pos=GetEntityCoords(v); local now=GetGameTimer(); local dt=math.max(0,math.min(15,(now-f.tick)/1000)); local dist=math.min(#(pos-f.pos),dt*150)
       local running=engineRunning(v)
       if running==nil then running=GetPedInVehicleSeat(v,-1)~=0 end
       local m=f.maintenance
       if m then
        local km=UBMaintenance.distance(f.entry,#(pos-f.pos),(now-f.tick)/1000)
        if not maintenanceRuns[vin] then
         m.km=m.km+km
         local _,_,overdue=UBMaintenance.condition(f.entry,m.km,m.last)
         if overdue and f.entry.domain=='road' and GetEntitySpeed(v)<1 then m.fault=true end
         MySQL.update.await('UPDATE player_vehicles SET ub_mileage_km=?,ub_mechanical_fault=?,ub_tyre_mask=?,ub_window_mask=? WHERE ub_vin=?',{m.km,m.fault and 1 or 0,m.tyres,m.windows,vin})
         publishMaintenance(v,f)
        end
       end
       local used=UBFuel.calculateUse(f.entry,dist,dt,running)
       f.pos=pos; f.tick=now; f.litres=math.max(0,f.litres-used)
       if not f.blocked then
        MySQL.update.await('UPDATE player_vehicles SET ub_fuel_litres=? WHERE ub_vin=?',{f.litres,vin})
        Entity(v).state:set('ubFuelPercent',f.litres/f.entry.tankLitres*100,true)
        if f.litres<=0 and type(SetVehicleEngineOn)=='function' then pcall(SetVehicleEngineOn,v,false,true,true) end
       end
      end
     else ownedEntities[vin]=nil; approvals[vin]=nil; fuelSessions[vin]=nil end
    end
   end,debug.traceback)
   busy=false
   if not ok then print('[E4.2] '..err) end
  end
 end
end)

-- E5.2: quote, reservation, timer and settlement are server-owned.
local fills,quotes,lastQuote={},{},{}
local serial=0
local function token(src)
 serial=serial+1
 return ('%s:%s:%s'):format(src,GetGameTimer(),serial)
end
local function pedestrian(src)
 local ped=GetPlayerPed(src)
 if ped==0 or GetEntityHealth(ped)<=0 or GetPlayerRoutingBucket(src)~=0 or GetVehiclePedIsIn(ped,false)~=0 then return end
 return GetEntityCoords(ped)
end
local function physical(src,v,entry,station,anchor)
 for vin,q in pairs(maintenanceRuns) do if q.v==v then return false end end
 for vin,q in pairs(tuningRuns) do if q.v==v then return false end end
 local pos=pedestrian(src)
 if not pos or not DoesEntityExist(v) or GetEntityRoutingBucket(v)~=0 or GetEntitySpeed(v)>=0.5 or GetPedInVehicleSeat(v,-1)~=0 or engineRunning(v)==true then return false end
 local c=GetEntityCoords(v)
 local reach=entry.domain=='road' and 5.0 or 9.0
 return #(pos-c)<=reach and (not station or (#(c-station.pos)<=station.radius and #(pos-station.pos)<=station.radius+reach)) and (not anchor or #(c-anchor)<1)
end
local function citizen(src)
 local p=player(src)
 return p and p.PlayerData.citizenid
end
local function blockedCid(cid)
 return unresolved(cid) or MySQL.scalar.await("SELECT id FROM ub_fuel_operations WHERE citizenid=? AND status NOT IN ('complete','cancelled') LIMIT 1",{cid})
end
local function canRow(cid)
 MySQL.insert.await('INSERT IGNORE INTO ub_fuel_cans(citizenid,units) VALUES(?,0)',{cid})
 return MySQL.single.await('SELECT fuel,units FROM ub_fuel_cans WHERE citizenid=?',{cid})
end
local function stockFor(station,kind,except)
 local n=tonumber(MySQL.scalar.await('SELECT stock FROM ub_fuel_stock WHERE station=? AND fuel=?',{station.id,kind})) or 0
 for src,q in pairs(fills) do
  if src~=except and q.station==station and q.kind==kind and q.mode~='transfer' then n=n-q.units end
 end
 return math.max(0,n)
end
local function vehicleContext(src,net,cid)
 if type(net)~='number' or net%1~=0 or net<1 or net>65535 then return end
 local v=NetworkGetEntityFromNetworkId(net)
 if v==0 or not DoesEntityExist(v) then return end
 for vin,e in pairs(ownedEntities) do
  local f=fuelSessions[vin]
  if e==v and f and not f.blocked and physical(src,v,f.entry) then
   if MySQL.scalar.await('SELECT citizenid FROM player_vehicles WHERE ub_vin=? AND stored_garage_id IS NULL AND ub_impound_id IS NULL AND state<>2',{vin})==cid and same(src,cid) and not pendingClaim(vin) then return f,vin,v end
  end
 end
end
local function quoteContext(src,mode,net,kind,except)
 local cid=citizen(src); local pos=pedestrian(src)
 if not cid or not pos or blockedCid(cid) then return end
 local q={cid=cid,mode=mode,net=net}
 if mode=='can' then
  if kind~='petrol' and kind~='diesel' then return end
  local station=UBFuel.stationAt(pos,'road',kind)
  if not station then return end
  local can=canRow(cid); if not can then return end
  local current=tonumber(can.units) or 0
  if current>0.00001 and can.fuel~=kind then return end
  q.kind=kind; q.station=station; q.current=current; q.capacity=UBFuel.canCapacity
  q.stock=stockFor(station,kind,except); q.anchor=pos
 elseif mode=='vehicle' or mode=='transfer' then
  local f,vin,v=vehicleContext(src,net,cid)
  if not f then return end
  q.f=f; q.vin=vin; q.v=v; q.kind=f.entry.fuel; q.current=f.litres; q.capacity=f.entry.tankLitres; q.anchor=GetEntityCoords(v)
  for id,a in pairs(fills) do if id~=except and a.vin==vin then return end end
  if mode=='transfer' then
   if f.entry.domain~='road' or (q.kind~='petrol' and q.kind~='diesel') then return end
   local can=canRow(cid)
   if not can or can.fuel~=q.kind then return end
   q.stock=tonumber(can.units) or 0
  else
   q.station=UBFuel.stationAt(q.anchor,f.entry.domain,q.kind)
   if not q.station or not physical(src,v,f.entry,q.station) then return end
   q.stock=stockFor(q.station,q.kind,except)
  end
 else return end
 if not same(src,cid) then return end
 q.max=UBFuel.maxUnits(q.capacity,q.current,q.stock)
 return q
end
local function public(q)
 return {token=q.token,mode=q.mode,kind=q.kind,label=UBFuel.labels[q.kind],unit=UBFuel.unit[q.kind],
  price=q.mode=='transfer' and 0 or UBFuel.prices[q.kind],current=q.current,capacity=q.capacity,
  stock=q.stock,max=q.max,rate=q.mode=='transfer' and 0.7 or UBFuel.rate[q.kind],
  station=q.station and q.station.name or 'Prenos iz kanistera'}
end
lib.callback.register('ub_vehicles:server:fuelQuote2',function(src,mode,net,kind)
 local now=GetGameTimer()
 if fills[src] or busy or (lastQuote[src] and now-lastQuote[src]<600) then return end
 lastQuote[src]=now
 local q=quoteContext(src,mode,net,kind)
 if not q or q.max<0.1 then return end
 q.token=token(src); q.expires=now+45000; quotes[src]=q
 return public(q)
end)
lib.callback.register('ub_vehicles:server:canInfo',function(src)
 if busy or fills[src] then return end
 local cid=citizen(src); if not cid then return end
 local c=MySQL.single.await('SELECT fuel,units FROM ub_fuel_cans WHERE citizenid=?',{cid})
 if not same(src,cid) then return end
 return {kind=c and c.fuel or nil,units=c and tonumber(c.units) or 0,capacity=UBFuel.canCapacity}
end)
local function validSession(src,q)
 if not same(src,q.cid) then return false end
 if q.mode=='can' then
  local pos=pedestrian(src)
  return pos and #(pos-q.anchor)<=2 and #(pos-q.station.pos)<=q.station.radius
 end
 return ownedEntities[q.vin]==q.v and fuelSessions[q.vin]==q.f and physical(src,q.v,q.f.entry,q.station,q.anchor)
end
lib.callback.register('ub_vehicles:server:startFill2',function(src,id,units)
 if busy or fills[src] or not UBFuel.validUnits(units) then return end
 local result
 run(src,function()
  local old=quotes[src]; quotes[src]=nil
  if not old or old.token~=id or old.expires<GetGameTimer() or not same(src,old.cid) then return end
  local q=quoteContext(src,old.mode,old.net,old.kind)
  if not q or q.cid~=old.cid or q.kind~=old.kind or q.vin~=old.vin or q.v~=old.v or q.station~=old.station or not validSession(src,q) or units>q.max then return end
  q.units=units; q.amount=q.mode=='transfer' and 0 or UBFuel.cost(q.kind,units)
  if (player(src).PlayerData.money.bank or 0)<q.amount then return end
  q.token=token(src); q.seconds=UBFuel.duration(q.kind,units,q.mode); q.finish=GetGameTimer()+q.seconds*1000
  fills[src]=q
  result={token=q.token,seconds=q.seconds,units=units,amount=q.amount,kind=q.kind}
 end)
 return result
end)
local function endFill(src,q,ok,msg)
 if fills[src]==q then fills[src]=nil end
 if same(src,q.cid) then
  TriggerClientEvent('ub_vehicles:client:fillResult2',src,q.token,ok,msg)
 end
end
RegisterNetEvent('ub_vehicles:server:cancelFill2',function(id)
 local src=source; local q=fills[src]
 if q and q.token==id and not q.settling then endFill(src,q,false,'Postupak otkazan. Nema naplate.') end
end)
AddEventHandler('playerDropped',function()
 local src=source; quotes[src]=nil; lastQuote[src]=nil
 local q=fills[src]
 if q and not q.settling then fills[src]=nil end
end)
-- Single SQL multi-table update applies quantity, stock/can and journal together.
-- Core bank debit is a separate resource call; uncertain debit remains blocked for review.
local function settle(src,q)
 local fresh=quoteContext(src,q.mode,q.net,q.kind,src)
 if not fresh or fresh.cid~=q.cid or fresh.vin~=q.vin or fresh.v~=q.v or fresh.station~=q.station or q.units>fresh.max or not validSession(src,q) or (player(src).PlayerData.money.bank or 0)<q.amount then
  return false,'Uslovi nisu ispunjeni. Nema naplate.'
 end
 local id=MySQL.insert.await("INSERT INTO ub_fuel_operations(citizenid,vin,station,fuel,action,units,amount,status) VALUES(?,NULLIF(?,''),NULLIF(?,''),?,?,?,?,'pending')",{q.cid,q.vin or '',q.station and q.station.id or '',q.kind,q.mode,q.units,q.amount})
 if not id then return false,'Evidencija nije dostupna.' end
 if not validSession(src,q) then MySQL.update.await("UPDATE ub_fuel_operations SET status='cancelled' WHERE id=?",{id}); return false,'Postupak prekinut. Nema naplate.' end
 -- Freeze periodic persistence until the journal commit is verified.
 if q.f then q.f.blocked=true end
 if q.amount>0 and not money(src,q.cid,-q.amount,'fuel2_'..id) then
  MySQL.update.await("UPDATE ub_fuel_operations SET status='debit_review' WHERE id=?",{id})
  return false,'Naplata na provjeri. Obrati se administraciji.'
 end
 MySQL.update.await("UPDATE ub_fuel_operations SET status='debited' WHERE id=?",{id})
 local sql,args
 if q.mode=='vehicle' then
  sql=[[UPDATE ub_fuel_operations o JOIN player_vehicles v ON v.ub_vin=o.vin AND v.citizenid=o.citizenid
    JOIN ub_fuel_stock s ON s.station=o.station AND s.fuel=o.fuel
    SET v.ub_fuel_litres=?,s.stock=s.stock-o.units,o.status='complete'
    WHERE o.id=? AND o.status='debited' AND s.stock>=o.units]]
  args={fresh.current+q.units,id}
 elseif q.mode=='can' then
  sql=[[UPDATE ub_fuel_operations o JOIN ub_fuel_cans c ON c.citizenid=o.citizenid
    JOIN ub_fuel_stock s ON s.station=o.station AND s.fuel=o.fuel
    SET c.units=c.units+o.units,c.fuel=o.fuel,s.stock=s.stock-o.units,o.status='complete'
    WHERE o.id=? AND o.status='debited' AND s.stock>=o.units AND c.units+o.units<=? AND (c.units=0 OR c.fuel=o.fuel)]]
  args={id,UBFuel.canCapacity}
 else
  sql=[[UPDATE ub_fuel_operations o JOIN player_vehicles v ON v.ub_vin=o.vin AND v.citizenid=o.citizenid
    JOIN ub_fuel_cans c ON c.citizenid=o.citizenid AND c.fuel=o.fuel
    SET v.ub_fuel_litres=?,c.units=c.units-o.units,o.status='complete'
    WHERE o.id=? AND o.status='debited' AND c.units>=o.units]]
  args={fresh.current+q.units,id}
 end
 MySQL.update.await(sql,args)
 if MySQL.scalar.await('SELECT status FROM ub_fuel_operations WHERE id=?',{id})~='complete' then
  return false,'Transakcija na provjeri. Ne ponavljaj uplatu.'
 end
 if q.f then
  q.f.litres=fresh.current+q.units; q.f.blocked=false
  if DoesEntityExist(q.v) then Entity(q.v).state:set('ubFuelPercent',q.f.litres/q.f.entry.tankLitres*100,true) end
 end
 return true,('Dopunjeno %.1f %s. Naplaćeno $%d.'):format(q.units,UBFuel.unit[q.kind],q.amount)
end
CreateThread(function()
 while true do
  Wait(250)
  for src,q in pairs(fills) do
   if not q.settling then
    if not validSession(src,q) then endFill(src,q,false,'Prekinuto: vozilo ili igrač se pomjerio. Nema naplate.')
    elseif GetGameTimer()>=q.finish and not busy then
     q.settling=true; busy=true
     local ok,success,msg=xpcall(function() return settle(src,q) end,debug.traceback)
     busy=false
     if not ok then print('[UB E5.2 fuel] '..tostring(success)); success=false; msg='Transakcija na provjeri.' end
     endFill(src,q,success,msg)
    end
   end
  end
 end
end)
-- Stock replenishment is server-only; no client network endpoint. No free automatic restock.
local function restock(station,kind,units)
 if type(station)~='string' or not UBFuel.prices[kind] or type(units)~='number' or units~=units or units<=0 or units>30000 then return false end
 local affected=MySQL.update.await('UPDATE ub_fuel_stock SET stock=LEAST(capacity,stock+?) WHERE station=? AND fuel=?',{units,station,kind})
 return affected~=nil and affected>0
end
RegisterCommand('ubgorivozaliha',function(src,args)
 if src~=0 and not IsPlayerAceAllowed(src,'ub.fuel.restock') then return end
 run(src,function()
  local ok=restock(args[1],args[2],tonumber(args[3]))
  if src==0 then print('[UB fuel restock] '..tostring(ok)) else notify(src,ok and 'Zaliha dopunjena.' or 'Nevažeća zaliha ili puna stanica.',ok and 'success' or 'error') end
 end)
end,false)
-- Read-only hook for future trucking logistics. Do NOT expose a public event for stock delivery.
exports('GetFuelStationStock',function(station,kind)
 if type(station)~='string' or not UBFuel.prices[kind] then return end
 return MySQL.single.await('SELECT stock,capacity FROM ub_fuel_stock WHERE station=? AND fuel=?',{station,kind})
end)

-- E6. The same lock and VIN registry protect maintenance, fuel and ownership.
local serviceQuotes,lastService,lastDamage={},{},{}
local function tracked(net)
 if type(net)~='number' or net%1~=0 or net<1 or net>65535 then return end
 local v=NetworkGetEntityFromNetworkId(net)
 if v==0 or not DoesEntityExist(v) then return end
 for vin,e in pairs(ownedEntities) do
  if e==v and fuelSessions[vin] and fuelSessions[vin].maintenance then return vin,v,fuelSessions[vin] end
 end
end
local function mechanic(src)
 if GetResourceState('ub_jobs')~='started' then return false end
 local ok,r=pcall(function() return exports.ub_jobs:CanPerformMechanicWork(src) end)
 return ok and r==true
end
local function stationary(src,v,f,anchor)
 local pos=pedestrian(src)
 if not pos or not DoesEntityExist(v) or GetEntityRoutingBucket(v)~=0 or GetEntitySpeed(v)>=0.5 or GetPedInVehicleSeat(v,-1)~=0 or engineRunning(v)==true then return false end
 local c=GetEntityCoords(v)
 return #(pos-c)<= (f.entry.domain=='road' and 5 or 9) and (not anchor or #(c-anchor)<1)
end
local function workshop(v,entry)
 for _,w in ipairs(UBMaintenance.workshops) do
  if w.domain==entry.domain and #(GetEntityCoords(v)-w.pos)<=w.radius then return w end
 end
end
local function fullRepairAvailable(v)
 return type(SetVehicleEngineHealth)=='function' and type(SetVehicleBodyHealth)=='function' and health(v)~=nil
end
local function serviceBusy(vin)
 if maintenanceRuns[vin] then return true end
 for _,q in pairs(fills) do if q.vin==vin then return true end end
 return pendingClaim(vin)
end
local function quoteService(owner,net,worker,fee)
 local p=player(owner); if not p then return end
 local cid=p.PlayerData.citizenid
 local vin,v,f=tracked(net); if not vin or f.blocked or not stationary(owner,v,f) or serviceBusy(vin) or unresolved(cid) then return end
 if MySQL.scalar.await('SELECT citizenid FROM player_vehicles WHERE ub_vin=? AND stored_garage_id IS NULL AND ub_impound_id IS NULL AND state<>2',{vin})~=cid or not same(owner,cid) then return end
 local workerCid
 if worker then
  local mp=player(worker)
  if not mp or worker==owner or not mechanic(worker) or f.entry.domain~='road' or not stationary(worker,v,f) then return end
  workerCid=mp.PlayerData.citizenid
  if type(fee)~='number' or fee%1~=0 or fee<UBMaintenance.minimumMechanicFee or fee>UBMaintenance.maximumMechanicFee then return end
 else
  if not workshop(v,f.entry) then return end
 end
 local e,b=health(v); local full=fullRepairAvailable(v)
 local m=f.maintenance; local amount=fee or UBMaintenance.price(f.entry,m.tyres,m.windows,full and e or nil,full and b or nil)
 local q={id=token(owner),owner=owner,cid=cid,worker=worker,workerCid=workerCid,vin=vin,v=v,f=f,amount=amount,full=full,anchor=GetEntityCoords(v),expires=GetGameTimer()+30000}
 q.share=worker and math.floor(amount*(1-UBMaintenance.partsShare)) or 0
 serviceQuotes[owner]=q
 return {token=q.id,amount=amount,share=q.share,full=full,mechanic=worker,duration=UBMaintenance.duration}
end
local function quoteRate(src)
 local now=GetGameTimer()
 if lastService[src] and now-lastService[src]<1500 then return false end
 lastService[src]=now; return not busy
end
lib.callback.register('ub_vehicles:server:serviceQuote',function(src,net)
 if not quoteRate(src) then return end
 local result; run(src,function() result=quoteService(src,net) end); return result
end)
lib.callback.register('ub_vehicles:server:mechanicOffer',function(src,owner,net,price)
 if not quoteRate(src) or type(owner)~='number' or owner%1~=0 or not mechanic(src) then return false end
 local result; run(src,function() result=quoteService(owner,net,src,price) end)
 if result then TriggerClientEvent('ub_vehicles:client:serviceOffer',owner,result); return true end
 return false
end)
local function serviceValid(q)
 return same(q.owner,q.cid) and ownedEntities[q.vin]==q.v and fuelSessions[q.vin]==q.f and stationary(q.owner,q.v,q.f,q.anchor)
  and (q.worker and same(q.worker,q.workerCid) and mechanic(q.worker) and stationary(q.worker,q.v,q.f,q.anchor) or not q.worker and workshop(q.v,q.f.entry)~=nil)
end
lib.callback.register('ub_vehicles:server:serviceStart',function(src,id)
 local q=serviceQuotes[src]; if not q or id~=q.id or busy then return end
 local result; run(src,function()
  serviceQuotes[src]=nil
  if GetGameTimer()>q.expires or serviceBusy(q.vin) or not serviceValid(q) then return end
  for _,other in pairs(maintenanceRuns) do if other.owner==src or other.worker==src or q.worker and (other.owner==q.worker or other.worker==q.worker) then return end end
  for _,other in pairs(tuningRuns) do if other.owner==src or other.worker==src or q.worker and (other.owner==q.worker or other.worker==q.worker) then return end end
  local p=player(src)
  if not p or (p.PlayerData.money.bank or 0)<q.amount then return end
  q.finish=GetGameTimer()+UBMaintenance.duration*1000
  maintenanceRuns[q.vin]=q; result=true
  if q.worker then TriggerClientEvent('ub_vehicles:client:serviceProgress',q.worker,q.id,UBMaintenance.duration,true) end
 end)
 return result
end)
RegisterNetEvent('ub_vehicles:server:serviceCancel',function(id)
 local src=source
 for _,q in pairs(maintenanceRuns) do if q.id==id and (q.owner==src or q.worker==src) and not q.settling then q.cancelled=true end end
end)
local function settleService(q)
 if not serviceValid(q) or maintenancePending(q.vin) or fuelPending(q.vin) then return false,'Servis prekinut. Nema naplate.' end
 if q.full and not fullRepairAvailable(q.v) then return false,'Popravka motora nije dostupna. Nema naplate.' end
 local p=player(q.owner); if not p or (p.PlayerData.money.bank or 0)<q.amount then return false,'Nema dovoljno novca.' end
 local m=q.f.maintenance
 local id=MySQL.insert.await("INSERT INTO ub_vehicle_service(vin,citizenid,mechanic,amount,mechanic_share,service_km,repair_health,status) VALUES (?,?,NULLIF(?,''),?,?,?,?, 'pending')",{q.vin,q.cid,q.workerCid or '',q.amount,q.share,m.km,q.full and 1 or 0})
 if not id then return false,'Servis trenutno nedostupan.' end
 if not money(q.owner,q.cid,-q.amount,'service_'..id) then
  MySQL.update.await("UPDATE ub_vehicle_service SET status='debit_review' WHERE id=?",{id}); return false,'Naplata na provjeri.'
 end
 MySQL.update.await("UPDATE ub_vehicle_service SET status='debited' WHERE id=?",{id})
 if q.full then
  local ok=pcall(function() SetVehicleEngineHealth(q.v,1000.0); SetVehicleBodyHealth(q.v,1000.0) end)
  local e,b=health(q.v)
  if not ok or not e or e<998 or b<998 then return false,'Popravka na provjeri administracije (račun #'..id..').' end
 end
 local sql=[[UPDATE player_vehicles v JOIN ub_vehicle_service s ON s.vin=v.ub_vin
 SET v.ub_service_km=s.service_km,v.ub_mileage_km=s.service_km,v.ub_mechanical_fault=0,v.ub_tyre_mask=0,v.ub_window_mask=0,
 v.ub_service_revision=v.ub_service_revision+1,v.engine_health=IF(s.repair_health=1,1000,v.engine_health),
 v.body_health=IF(s.repair_health=1,1000,v.body_health),s.status=IF(s.mechanic_share>0,'applied','complete')
 WHERE s.id=? AND s.status='debited' AND v.citizenid=s.citizenid]]
 MySQL.update.await(sql,{id})
 local status=MySQL.scalar.await('SELECT status FROM ub_vehicle_service WHERE id=?',{id})
 if status~='complete' and status~='applied' then return false,'Servis na provjeri (#'..id..').' end
 m.repairTyres=m.tyres; m.repairWindows=m.windows; m.last=m.km; m.fault=false; m.tyres=0; m.windows=0; m.revision=m.revision+1; m.skipUntil=GetGameTimer()+5000
 publishMaintenance(q.v,q.f)
 if status=='applied' then
  if not same(q.worker,q.workerCid) or not exports.ub_core:CreditClassifiedCash(q.worker,q.share,'ub-vehicle-service-'..id,'legal',q.workerCid) then
   MySQL.update.await("UPDATE ub_vehicle_service SET status='credit_review' WHERE id=?",{id})
   return false,'Servis završen, isplata mehaničara na provjeri (#'..id..').'
  end
  MySQL.update.await("UPDATE ub_vehicle_service SET status='complete' WHERE id=?",{id})
  notify(q.worker,('Servis završen. Zarada $%d u gotovini.'):format(q.share),'success')
 end
 return true,('Servis završen. Plaćeno $%d.'):format(q.amount)
end
CreateThread(function()
 while true do
  Wait(500)
  if not busy then
   for vin,q in pairs(maintenanceRuns) do
    if not busy then
     busy=true
     local ok,finished,success,msg=xpcall(function()
      if q.cancelled or not serviceValid(q) then return true,false,'Servis prekinut. Nema naplate.' end
      if GetGameTimer()<q.finish then return false end
      q.settling=true
      local yes,desc=settleService(q); return true,yes,desc
     end,debug.traceback)
     busy=false
     if not ok then print('[UB E6] '..tostring(finished)); finished=true; success=false; msg='Servis na provjeri administracije.' end
     if finished then
      maintenanceRuns[vin]=nil
      if same(q.owner,q.cid) then TriggerClientEvent('ub_vehicles:client:serviceResult',q.owner,q.id,success,msg) end
      if q.worker and same(q.worker,q.workerCid) then TriggerClientEvent('ub_vehicles:client:serviceResult',q.worker,q.id,success,msg) end
     end
    end
   end
  end
  local now=GetGameTimer(); for src,q in pairs(serviceQuotes) do if now>q.expires then serviceQuotes[src]=nil end end
 end
end)
-- Physical tyre/glass reports are monotone (no positive repair from a client).
RegisterNetEvent('ub_vehicles:server:damageParts',function(net,revision,tyres,windows)
 local src=source; local now=GetGameTimer()
 if busy or lastDamage[src] and now-lastDamage[src]<1500 or not UBMaintenance.validMask(tyres) or not UBMaintenance.validMask(windows) then return end
 lastDamage[src]=now
 local vin,v,f=tracked(net)
 if not vin or maintenanceRuns[vin] or NetworkGetEntityOwner(v)~=src or GetPedInVehicleSeat(v,-1)~=GetPlayerPed(src) or GetPlayerRoutingBucket(src)~=0 then return end
 local m=f.maintenance
 if revision~=m.revision or m.skipUntil and now<m.skipUntil then return end
 local t,w=m.tyres | tyres,m.windows | windows
 if t==m.tyres and w==m.windows then return end
 run(src,function()
  if MySQL.update.await('UPDATE player_vehicles SET ub_tyre_mask=ub_tyre_mask | ?,ub_window_mask=ub_window_mask | ? WHERE ub_vin=? AND ub_service_revision=?',{t,w,vin,m.revision})==1 then
   m.tyres=t; m.windows=w; publishMaintenance(v,f)
  end
 end)
end)
AddEventHandler('playerDropped',function()
 local src=source; serviceQuotes[src]=nil; lastService[src]=nil; lastDamage[src]=nil
 for owner,q in pairs(serviceQuotes) do if q.worker==src then serviceQuotes[owner]=nil end end
 for _,q in pairs(maintenanceRuns) do if q.owner==src or q.worker==src then q.cancelled=true end end
end)

-- E7: one server-owned VIN, one persistence state; shares the commerce mutex.
local garageQuotes,garageRate={},{ }
local function garage(id)
 if not UBGarage.validId(id) then return end
 return MySQL.single.await([[SELECT g.*,p.owner AS property_owner,
 (SELECT l.tenant FROM ub_asset_leases l WHERE l.status='active' AND ((g.garage_type='small_2' AND l.asset_kind='property' AND l.asset_id=g.linked_prop_id AND l.landlord=p.owner) OR (g.garage_type='large_10' AND l.asset_kind='garage' AND l.asset_id=g.id AND l.landlord=g.owner)) LIMIT 1) AS tenant
 FROM ub_garages g LEFT JOIN ub_properties p ON p.id=g.linked_prop_id WHERE g.id=?]],{id})
end
local function garageEstatePending(g)
 if MySQL.scalar.await("SELECT id FROM ub_asset_operations WHERE asset_kind='garage' AND asset_id=? AND status NOT IN ('complete','cancelled') LIMIT 1",{g.id}) then return true end
 return g.linked_prop_id and MySQL.scalar.await("SELECT id FROM ub_asset_operations WHERE asset_kind='property' AND asset_id=? AND status NOT IN ('complete','cancelled') LIMIT 1",{g.linked_prop_id})~=nil
end
local function atGarage(src,g)
 local ped=GetPlayerPed(src)
 return g and ped~=0 and GetEntityHealth(ped)>0 and GetPlayerRoutingBucket(src)==0 and near(src,g.enter_x,g.enter_y,g.enter_z,UBGarage.radius)
end
local function onFoot(src)
 local ped=GetPlayerPed(src)
 return ped~=0 and GetEntityHealth(ped)>0 and GetPlayerRoutingBucket(src)==0 and GetVehiclePedIsIn(ped,false)==0
end
local function emptyVehicle(v)
 if not DoesEntityExist(v) then return false end
 -- Check driver and NPC/passenger seats, plus all players (large buses).
 for seat=-1,31 do
  local ok,ped=pcall(GetPedInVehicleSeat,v,seat)
  if not ok and seat==-1 then return false end
  if ok and ped and ped~=0 then return false end
 end
 if type(GetPlayers)=='function' then for _,id in ipairs(GetPlayers()) do
  local ped=GetPlayerPed(tonumber(id)); if ped~=0 and GetVehiclePedIsIn(ped,false)==v then return false end
 end end
 return true
end
local function stationaryEmpty(src,v,reach)
 return onFoot(src) and DoesEntityExist(v) and GetEntityRoutingBucket(v)==0 and GetEntitySpeed(v)<0.5 and engineRunning(v)~=true
  and #(GetEntityCoords(GetPlayerPed(src))-GetEntityCoords(v))<=reach and emptyVehicle(v)
end
local function garageRowForNet(net)
 local vin,v,f=tracked(net); if not vin then return end
 local r=MySQL.single.await('SELECT * FROM player_vehicles WHERE ub_vin=?',{vin})
 if r and ownedEntities[vin]==v and DoesEntityExist(v) then return r,v,f end
end
local function noActivity(r)
 return not unresolved(r.citizenid) and not serviceBusy(r.ub_vin)
end
local function flushVehicle(r,v,f)
 -- Persist the latest server mileage/fuel plus the known negative damage snapshot.
 local m=f.maintenance; if not m or f.blocked then return false end
 local now=GetGameTimer(); local pos=GetEntityCoords(v); local dt=(now-f.tick)/1000
 local distance=UBMaintenance.distance(f.entry,#(pos-f.pos),dt)
 m.km=m.km+distance
 local _,_,overdue=UBMaintenance.condition(f.entry,m.km,m.last)
 if overdue and f.entry.domain=='road' and GetEntitySpeed(v)<1 then m.fault=true end
 local running=engineRunning(v)==true
 f.litres=math.max(0,f.litres-UBFuel.calculateUse(f.entry,distance*1000,math.max(0,math.min(dt,15)),running))
 f.pos=pos;f.tick=now
 saveDamage(r.ub_vin,v)
 local result=MySQL.update.await([[UPDATE player_vehicles SET ub_fuel_litres=?,ub_mileage_km=?,ub_mechanical_fault=?,ub_tyre_mask=?,ub_window_mask=?
 WHERE ub_vin=? AND citizenid=?]],{f.litres,m.km,m.fault and 1 or 0,m.tyres,m.windows,r.ub_vin,r.citizenid})
 publishMaintenance(v,f); Entity(v).state:set('ubFuelPercent',f.litres/f.entry.tankLitres*100,true)
 return result~=nil
end
local function removeTracked(vin,v)
 if ownedEntities[vin]~=v or not emptyVehicle(v) then return false end
 DeleteEntity(v)
 if DoesEntityExist(v) then return false end
 ownedEntities[vin]=nil;fuelSessions[vin]=nil;approvals[vin]=nil
 return true
end
local function garageRows(src)
 local p=player(src); if not p then return {} end
 local cid=p.PlayerData.citizenid
 -- Never return other citizens' identities or vehicles.
 local rows=MySQL.query.await([[SELECT g.id,g.label,g.garage_type,g.ub_public_key,g.ub_domain,g.price,g.min_level,
 g.enter_x,g.enter_y,g.enter_z,g.ub_spawn_x,
 CASE WHEN (g.garage_type='large_10' AND g.owner IS NOT NULL AND (g.owner=? OR g.ub_locked=0 OR EXISTS(SELECT 1 FROM ub_asset_leases l WHERE l.asset_kind='garage' AND l.asset_id=g.id AND l.landlord=g.owner AND l.status='active' AND l.tenant=?)))
 OR (g.garage_type='small_2' AND p.owner IS NOT NULL AND (p.owner=? OR g.ub_locked=0 OR EXISTS(SELECT 1 FROM ub_asset_leases l WHERE l.asset_kind='property' AND l.asset_id=p.id AND l.landlord=p.owner AND l.status='active' AND l.tenant=?))) THEN 1 ELSE 0 END AS access_ok,
 CASE WHEN g.garage_type='large_10' AND g.owner IS NULL THEN 1 ELSE 0 END AS is_for_sale,
 CASE WHEN g.garage_type='large_10' AND g.owner IS NOT NULL AND g.ub_rent_price>=10 THEN 1 ELSE 0 END AS for_rent,
 (SELECT COUNT(*) FROM player_vehicles v WHERE v.stored_garage_id=g.id AND v.citizenid=?) AS stored
 FROM ub_garages g LEFT JOIN ub_properties p ON p.id=g.linked_prop_id]],{cid,cid,cid,cid,cid}) or {}
 local out={}
 for _,g in ipairs(rows) do
  if tonumber(g.access_ok)==1 or tonumber(g.is_for_sale)==1 or tonumber(g.for_rent)==1 or tonumber(g.stored)>0 then
   g.capacity=UBGarage.capacity[g.garage_type] or 0; out[#out+1]=g
  end
 end
 return out
end
lib.callback.register('ub_vehicles:server:garageList',garageRows)
-- Compatibility for old property menus without unsafe write endpoints.
lib.callback.register('ub_properties:server:getMyGarages',garageRows)
lib.callback.register('ub_vehicles:server:garageContents',function(src,id)
 local p=player(src);local g=garage(id)
 if not p or not onFoot(src) or not atGarage(src,g) then return end
 local cid=p.PlayerData.citizenid
 local rows=MySQL.query.await([[SELECT id,vehicle,plate,ub_mileage_km,ub_fuel_litres,ub_mechanical_fault
 FROM player_vehicles WHERE stored_garage_id=? AND citizenid=? AND ub_impound_id IS NULL]],{id,cid}) or {}
 if not same(src,cid) or not atGarage(src,g) then return end
 if not UBGarage.allowed(g,cid) and #rows==0 then return end
 local used=g.garage_type=='public' and #rows or tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM player_vehicles WHERE stored_garage_id=?',{id})) or 0
 return {label=g.label,capacity=UBGarage.capacity[g.garage_type] or 0,used=used,access=UBGarage.allowed(g,cid),vehicles=rows}
end)
lib.callback.register('ub_vehicles:server:garageStore',function(src,id,net)
 if busy then return false end
 local result=false
 run(src,function()
  local p=player(src);local g=garage(id); if not p or not atGarage(src,g) or not g.ub_spawn_x or garageEstatePending(g) then return end
  local cid=p.PlayerData.citizenid
  local r,v,f=garageRowForNet(net)
  if not r or r.citizenid~=cid or r.ub_impound_id or tonumber(r.state)==2 or not UBGarage.allowed(g,cid) or not UBGarage.matches(g,f.entry) or not noActivity(r) then return end
  if not same(src,cid) or not stationaryEmpty(src,v,UBGarage.radius) or #(GetEntityCoords(v)-vector3(g.enter_x,g.enter_y,g.enter_z))>UBGarage.radius+4 then return end
  if r.stored_garage_id then
   -- If the DB committed but deletion failed, retry only this exact empty tracked vehicle.
   if tonumber(r.stored_garage_id)==id then result=removeTracked(r.ub_vin,v) end
   return
  end
  local capacity=UBGarage.capacity[g.garage_type]; if not capacity then return end
  local n=tonumber(g.garage_type=='public' and MySQL.scalar.await('SELECT COUNT(*) FROM player_vehicles WHERE stored_garage_id=? AND citizenid=?',{id,cid}) or MySQL.scalar.await('SELECT COUNT(*) FROM player_vehicles WHERE stored_garage_id=?',{id})) or 0
  if n>=capacity or not flushVehicle(r,v,f) then return end
  g=garage(id)
  if not g or not UBGarage.allowed(g,cid) or not same(src,cid) or not atGarage(src,g) or not stationaryEmpty(src,v,UBGarage.radius) then return end
  -- Verify the ownership of linked property inside the guarded SQL update.
  local changed=MySQL.update.await([[UPDATE player_vehicles v JOIN ub_garages g ON g.id=?
 LEFT JOIN ub_properties p ON p.id=g.linked_prop_id
 SET v.stored_garage_id=g.id,v.state=1
 WHERE v.ub_vin=? AND v.citizenid=? AND v.stored_garage_id IS NULL AND v.ub_impound_id IS NULL AND v.state<>2
 AND ((g.garage_type='large_10' AND g.owner IS NOT NULL AND (g.owner=v.citizenid OR g.ub_locked=0 OR EXISTS(SELECT 1 FROM ub_asset_leases l WHERE l.asset_kind='garage' AND l.asset_id=g.id AND l.landlord=g.owner AND l.tenant=v.citizenid AND l.status='active')))
 OR (g.garage_type='small_2' AND p.owner IS NOT NULL AND (p.owner=v.citizenid OR g.ub_locked=0 OR EXISTS(SELECT 1 FROM ub_asset_leases l WHERE l.asset_kind='property' AND l.asset_id=p.id AND l.landlord=p.owner AND l.tenant=v.citizenid AND l.status='active'))))]],{id,r.ub_vin,cid})
  if changed~=1 then return end
  if removeTracked(r.ub_vin,v) then result=true
  else notify(src,'Spremljeno u bazu, ali vozilo je još na mapi. Ne pokušavaj spawn; kontaktiraj administraciju.') end
 end)
 return result
end)
lib.callback.register('ub_vehicles:server:garageRetrieve',function(src,id,vehicleId)
 if busy or not UBGarage.validId(vehicleId) then return end
 local result
 run(src,function()
  local p=player(src);local g=garage(id)
  if not p or not atGarage(src,g) or not onFoot(src) or not g.ub_spawn_x or not g.ub_spawn_y or not g.ub_spawn_z or garageEstatePending(g) then return end
  local cid=p.PlayerData.citizenid
  -- Former owners may collect their own cars left in a private garage; never store new cars there.
  local r=MySQL.single.await('SELECT * FROM player_vehicles WHERE id=? AND citizenid=? AND stored_garage_id=? AND ub_impound_id IS NULL AND state=1',{vehicleId,cid,id})
  if not r or not noActivity(r) or present(r) or not same(src,cid) or not atGarage(src,g) then return end
  local e=exports.ub_vehicles:GetVehicleCatalogEntry(r.vehicle); if not UBGarage.matches(g,e) then return end
  local space=e.domain=='air' and 14 or ((e.class=='truck' or e.class=='bus') and 8 or 5)
  if not clearSpawn(g.ub_spawn_x,g.ub_spawn_y,g.ub_spawn_z,space) then return notify(src,'Izlazno parking mjesto je zauzeto.') end
  local v=spawnRow(src,r,e,g.ub_spawn_x,g.ub_spawn_y,g.ub_spawn_z,g.ub_spawn_w)
  if not v then return end
  -- If the guarded change fails, destroy the newly created, still-unoccupied car.
  local changed=MySQL.update.await([[UPDATE player_vehicles SET stored_garage_id=NULL,state=0,park_x=?,park_y=?,park_z=?,park_w=?
 WHERE id=? AND citizenid=? AND stored_garage_id=? AND ub_impound_id IS NULL AND state=1]],{g.ub_spawn_x,g.ub_spawn_y,g.ub_spawn_z,g.ub_spawn_w or 0,r.id,cid,id})
  if changed~=1 then removeTracked(r.ub_vin,v); return end
  if same(src,cid) then giveKeys(src,v);result=NetworkGetNetworkIdFromEntity(v) end
 end)
 return result
end)
-- Park outside: save the real server-observed position. No client-supplied coordinates.
RegisterNetEvent('ub_vehicles:server:parkVehicle',function(plate)
 local src=source
 if type(plate)~='string' or #plate>12 then return end
 run(src,function()
  local p=player(src);local ped=GetPlayerPed(src)
  if not p or ped==0 or GetEntityHealth(ped)<=0 or GetPlayerRoutingBucket(src)~=0 then return end
  local v=GetVehiclePedIsIn(ped,false)
  if v==0 or GetPedInVehicleSeat(v,-1)~=ped or GetEntitySpeed(v)>0.5 then return end
  local cid=p.PlayerData.citizenid;local r=MySQL.single.await('SELECT * FROM player_vehicles WHERE citizenid=? AND ub_plate_key=?',{cid,norm(plate)})
  if not r or r.stored_garage_id or r.ub_impound_id or tonumber(r.state)==2 or ownedEntities[r.ub_vin]~=v or not noActivity(r) then return end
  local f=fuelSessions[r.ub_vin]
  if not f or not flushVehicle(r,v,f) or not same(src,cid) or not DoesEntityExist(v) or GetPedInVehicleSeat(v,-1)~=ped or GetEntitySpeed(v)>0.5 then return end
  local c=GetEntityCoords(v)
  if MySQL.update.await('UPDATE player_vehicles SET park_x=?,park_y=?,park_z=?,park_w=?,state=0 WHERE ub_vin=? AND citizenid=? AND stored_garage_id IS NULL AND ub_impound_id IS NULL',{c.x,c.y,c.z,GetEntityHeading(v),r.ub_vin,cid})~=nil then notify(src,'Parking lokacija sačuvana.','success') end
 end)
end)
local function garagePaymentPending(id,kind)
 return MySQL.scalar.await("SELECT id FROM ub_garage_payments WHERE garage_id=? AND kind=? AND status NOT IN ('complete','cancelled') LIMIT 1",{id,kind})
end
local function allowQuote(src)
 local now=GetGameTimer(); if garageRate[src] and now-garageRate[src]<1500 then return false end
 garageRate[src]=now;return not busy
end
lib.callback.register('ub_vehicles:server:garageBuyQuote',function(src,id)
 if not allowQuote(src) then return end
 local p=player(src);local g=garage(id)
 if not p or not atGarage(src,g) or not onFoot(src) or g.garage_type~='large_10' or g.owner or not g.ub_spawn_x or garagePaymentPending(id,'buy') or MySQL.scalar.await("SELECT id FROM ub_asset_operations WHERE asset_kind='garage' AND asset_id=? AND status NOT IN ('complete','cancelled') LIMIT 1",{id}) then return end
 local cid=p.PlayerData.citizenid;local price=tonumber(g.price)
 if not price or price<1 or price>UBGarage.maxGaragePrice or (exports.ub_core:GetPlayerLevelByCid(cid) or 0)<tonumber(g.min_level) then return end
 local q={id=token(src),kind='buy',cid=cid,garage=id,amount=price,expires=GetGameTimer()+30000};garageQuotes[src]=q
 return {token=q.id,amount=price,label=g.label}
end)
-- G6.5: all police authorization comes from the canonical MUP organization registry.
local function police(src)
 local p=player(src);if not p then return false end
 local ok,org=pcall(function()return exports.ub_police:CanPoliceImpound(src,p.PlayerData.citizenid)end)
 return ok and type(org)=='number' and org>0 and org or false
end
local function towActive(vin)
 return MySQL.scalar.await("SELECT id FROM ub_police_tows WHERE vin=? AND active_slot=1 LIMIT 1",{vin})
end
local function policeReason(reason)
 return type(reason)=='string' and #reason<=120 and not reason:find('[<>^%c]') and #reason:match('^%s*(.-)%s*$')>=5
end
exports('GetPoliceTrackedVehicle',function(src,net)
 if GetInvokingResource()~='ub_police' or not onFoot(src) then return nil end
 local r,v,f=garageRowForNet(net)
 if not r or not f or not DoesEntityExist(v) or GetEntityRoutingBucket(v)~=0 or #(GetEntityCoords(GetPlayerPed(src))-GetEntityCoords(v))>70 or norm(GetVehicleNumberPlateText(v))~=norm(r.plate) or GetEntityModel(v)~=GetHashKey(f.entry.model) or tonumber(r.state)~=0 or r.ub_impound_id or r.stored_garage_id then return nil end
 return {entity=v,id=r.id,vin=r.ub_vin,owner=r.citizenid,plate=r.plate,domain=f.entry.domain}
end)
lib.callback.register('ub_vehicles:server:impoundVehicle',function(src,net,reason)
 if busy or not police(src) or not policeReason(reason) then return false end
 local result=false
 run(src,function()
  local p=player(src);local org=police(src);if not p or not org then return end
  local officer=p.PlayerData.citizenid
  local r,v,f=garageRowForNet(net)
  if not r or r.citizenid==officer or r.stored_garage_id or f.entry.domain~='road' or towActive(r.ub_vin) or not noActivity(r) or not stationaryEmpty(src,v,5) then return end
  if r.ub_impound_id then
   local held=MySQL.scalar.await("SELECT id FROM ub_vehicle_impounds WHERE id=? AND vin=? AND status='held'",{r.ub_impound_id,r.ub_vin})
   if held and same(src,officer) and police(src)==org and stationaryEmpty(src,v,5) then result=removeTracked(r.ub_vin,v) end
   return
  end
  if tonumber(r.state)==2 then return end
  if not flushVehicle(r,v,f) or not same(src,officer) or police(src)~=org or not stationaryEmpty(src,v,5) then return end
  local id=MySQL.insert.await("INSERT INTO ub_vehicle_impounds(vin,citizenid,officer,reason,fee,status) VALUES (?,?,?,?,?,'pending')",{r.ub_vin,r.citizenid,officer,reason,UBGarage.feeFor(f.entry)})
  if not id then return end
  if not same(src,officer) or police(src)~=org or not stationaryEmpty(src,v,5) then MySQL.update.await("UPDATE ub_vehicle_impounds SET status='cancelled' WHERE id=?",{id}); return end
  MySQL.update.await([[UPDATE player_vehicles v JOIN ub_vehicle_impounds i ON i.vin=v.ub_vin AND i.citizenid=v.citizenid
 SET v.ub_impound_id=i.id,v.state=2,i.status='held'
 WHERE i.id=? AND i.status='pending' AND v.stored_garage_id IS NULL AND v.ub_impound_id IS NULL AND v.state<>2]],{id})
  if MySQL.scalar.await('SELECT status FROM ub_vehicle_impounds WHERE id=?',{id})~='held' then return end
  if removeTracked(r.ub_vin,v) then
   result=true
   for _,playerId in ipairs(GetPlayers()) do local target=tonumber(playerId); if same(target,r.citizenid) then notify(target,'Vozilo '..r.plate..' je zaplijenjeno. Koristi /depo za detalje.') end end
  else notify(src,'Zapljena evidentirana, vozilo još na mapi. Potrebna administrativna provjera.') end
 end)
 return result
end)
local function depot()
 return MySQL.single.await('SELECT * FROM ub_garages WHERE ub_public_key=?',{UBGarage.releaseKey})
end
lib.callback.register('ub_vehicles:server:impoundList',function(src)
 local p=player(src);local g=depot();if not p or not g then return end
 local rows=MySQL.query.await([[SELECT v.id,v.vehicle,v.plate,i.fee,i.reason,i.status
 FROM player_vehicles v JOIN ub_vehicle_impounds i ON i.id=v.ub_impound_id AND i.vin=v.ub_vin AND i.citizenid=v.citizenid
 WHERE v.citizenid=?]],{p.PlayerData.citizenid}) or {}
 return {id=g.id,near=atGarage(src,g) and onFoot(src),x=g.enter_x,y=g.enter_y,vehicles=rows}
end)
lib.callback.register('ub_vehicles:server:impoundQuote',function(src,vehicleId)
 if not allowQuote(src) or not UBGarage.validId(vehicleId) then return end
 local p=player(src);local g=depot()
 if not p or not g or not atGarage(src,g) or not onFoot(src) then return end
 local cid=p.PlayerData.citizenid
 local r=MySQL.single.await([[SELECT v.*,i.fee,i.status AS impound_status FROM player_vehicles v
 JOIN ub_vehicle_impounds i ON i.id=v.ub_impound_id AND i.vin=v.ub_vin AND i.citizenid=v.citizenid
 WHERE v.id=? AND v.citizenid=?]],{vehicleId,cid})
 if not r or r.impound_status~='held' or present(r) or not noActivity(r) then return end
 local fee=tonumber(r.fee);if not fee or fee<1 or fee>10000 then return end
 local q={id=token(src),kind='release',cid=cid,garage=g.id,vehicle=r.id,vin=r.ub_vin,impound=r.ub_impound_id,amount=fee,expires=GetGameTimer()+30000}
 garageQuotes[src]=q;return {token=q.id,amount=fee,plate=r.plate}
end)
lib.callback.register('ub_vehicles:server:garagePay',function(src,id)
 if busy then return false end
 local result=false
 run(src,function()
  local q=garageQuotes[src]; if not q or id~=q.id then return end
  garageQuotes[src]=nil
  local g=garage(q.garage)
  if GetGameTimer()>q.expires or not same(src,q.cid) or not atGarage(src,g) or not onFoot(src) then return end
  local p=player(src);if not p or (p.PlayerData.money.bank or 0)<q.amount then return end
  if q.kind=='buy' then
   if g.garage_type~='large_10' or g.owner or tonumber(g.price)~=q.amount or not g.ub_spawn_x or garagePaymentPending(q.garage,'buy') or MySQL.scalar.await("SELECT id FROM ub_asset_operations WHERE asset_kind='garage' AND asset_id=? AND status NOT IN ('complete','cancelled') LIMIT 1",{q.garage}) or (exports.ub_core:GetPlayerLevelByCid(q.cid) or 0)<tonumber(g.min_level) then return end
  else
   local r=MySQL.single.await([[SELECT v.*,i.status AS impound_status,i.fee FROM player_vehicles v JOIN ub_vehicle_impounds i ON i.id=v.ub_impound_id AND i.vin=v.ub_vin AND i.citizenid=v.citizenid WHERE v.id=? AND v.citizenid=? AND v.ub_impound_id=?]],{q.vehicle,q.cid,q.impound})
   if not r or r.impound_status~='held' or tonumber(r.fee)~=q.amount or r.ub_vin~=q.vin or present(r) or not noActivity(r) or g.ub_public_key~=UBGarage.releaseKey then return end
  end
  local jid=MySQL.insert.await("INSERT INTO ub_garage_payments(kind,citizenid,garage_id,vin,impound_id,amount,status) VALUES (?,?,?,NULLIF(?,''),NULLIF(?,0),?,'pending')",{q.kind,q.cid,q.garage,q.vin or '',q.impound or 0,q.amount})
  if not jid then return end
  if not same(src,q.cid) or not atGarage(src,g) or not onFoot(src) then MySQL.update.await("UPDATE ub_garage_payments SET status='cancelled' WHERE id=?",{jid});return end
  if not money(src,q.cid,-q.amount,'garage_'..jid) then MySQL.update.await("UPDATE ub_garage_payments SET status='debit_review' WHERE id=?",{jid}); return end
  MySQL.update.await("UPDATE ub_garage_payments SET status='debited' WHERE id=?",{jid})
  -- Deposit to state budget; unique reference prevents duplicate treasury posting.
  if not exports.ub_core:RecordStateRevenue(q.kind=='buy' and 'property_tax' or 'fine',q.amount,'garage_'..jid) then return end
  if q.kind=='buy' then
   MySQL.update.await([[UPDATE ub_garages g JOIN ub_garage_payments j ON j.garage_id=g.id
 SET g.owner=j.citizenid,j.status='complete' WHERE j.id=? AND j.status='debited' AND g.owner IS NULL AND g.garage_type='large_10']],{jid})
  else
   MySQL.update.await([[UPDATE player_vehicles v JOIN ub_vehicle_impounds i ON i.id=v.ub_impound_id AND i.vin=v.ub_vin AND i.citizenid=v.citizenid
 JOIN ub_garage_payments j ON j.impound_id=i.id
 SET v.ub_impound_id=NULL,v.stored_garage_id=j.garage_id,v.state=1,i.status='released',i.released_at=CURRENT_TIMESTAMP,j.status='complete'
 WHERE j.id=? AND j.status='debited' AND i.status='held' AND v.citizenid=j.citizenid]],{jid})
  end
  result=MySQL.scalar.await('SELECT status FROM ub_garage_payments WHERE id=?',{jid})=='complete'
  if not result then notify(src,'Uplata na provjeri (#'..jid..'). Ne ponavljaj.') end
 end)
 return result
end)
RegisterCommand('kreirajgarazu',function(src,args)
 if src==0 or not IsPlayerAceAllowed(src,'ub.garage.admin') or not onFoot(src) then return end
 local mode=args[1];local label=table.concat(args,' ',3);if #label<2 or #label>120 then return end
 run(src,function()
  local ped=GetPlayerPed(src);local c=GetEntityCoords(ped);local h=GetEntityHeading(ped)
  local id
  if mode=='velika' then
   local price=tonumber(args[2]);if not price or price%1~=0 or price<1 or price>UBGarage.maxGaragePrice then return end
   id=MySQL.insert.await("INSERT INTO ub_garages(garage_type,label,min_level,price,enter_x,enter_y,enter_z,enter_w) VALUES ('large_10',?,8,?,?,?,?,?)",{label,price,c.x,c.y,c.z,h})
  elseif mode=='mala' then
   local prop=tonumber(args[2]);if not UBGarage.validId(prop) then return end
   local house=MySQL.single.await('SELECT id,owner,min_level,slot_cmd,enter_x,enter_y,enter_z FROM ub_properties WHERE id=?',{prop})
   if not house or not tostring(house.slot_cmd):match('^kuca') and not tostring(house.slot_cmd):match('^stan') or #(c-vector3(house.enter_x,house.enter_y,house.enter_z))>60 or MySQL.scalar.await("SELECT id FROM ub_garages WHERE linked_prop_id=?",{prop}) then return end
   id=MySQL.insert.await("INSERT INTO ub_garages(garage_type,label,linked_prop_id,min_level,price,enter_x,enter_y,enter_z,enter_w) VALUES ('small_2',?,?,?,0,?,?,?,?)",{label,prop,house.min_level,c.x,c.y,c.z,h})
  end
  if id then notify(src,'Garaža #'..id..' kreirana. Stani na izlazno mjesto i /garazaspawn '..id,'success') end
 end)
end,false)
RegisterCommand('garazaspawn',function(src,args)
 if src==0 or not IsPlayerAceAllowed(src,'ub.garage.admin') or not onFoot(src) then return end
 local id=tonumber(args[1])
 run(src,function()
  local g=garage(id);if not g then return end
  local ped=GetPlayerPed(src);local c=GetEntityCoords(ped);local dist=#(c-vector3(g.enter_x,g.enter_y,g.enter_z))
  if dist<5 or dist>60 then return notify(src,'Izlaz mora biti 5–60 m od ulaza.') end
  MySQL.update.await('UPDATE ub_garages SET ub_spawn_x=?,ub_spawn_y=?,ub_spawn_z=?,ub_spawn_w=? WHERE id=?',{c.x,c.y,c.z,GetEntityHeading(ped),id})
  notify(src,'Izlaz garaže postavljen.','success')
 end)
end,false)
AddEventHandler('playerDropped',function() garageQuotes[source]=nil;garageRate[source]=nil end)

-- E7.1 Unified asset ownership panel and leases; same lock as garage and vehicle changes.
local assetQuotes,assetRates={},{}
local function asset(kind,id)
 if not UBGarage.validId(id) then return end
 if kind=='property' then
  local a=MySQL.single.await('SELECT * FROM ub_properties WHERE id=?',{id})
  if a then a.kind=kind;a.locked=tonumber(a.locked)==1;a.linked=false;if UBBusiness.isBusiness(a) and a.owner=='' then a.owner=nil end;return a end
 elseif kind=='garage' then
  local a=garage(id)
  if a and a.garage_type~='public' then
   a.kind=kind;a.linked=a.garage_type=='small_2';if a.linked then a.owner=a.property_owner end
   a.locked=tonumber(a.ub_locked)==1;a.rent_price=a.linked and 0 or a.ub_rent_price
   return a
  end
 end
end
local function assetPending(a)
 if MySQL.scalar.await("SELECT id FROM ub_asset_operations WHERE asset_kind=? AND asset_id=? AND status NOT IN ('complete','cancelled') LIMIT 1",{a.kind,a.id}) then return true end
 if UBBusiness.isBusiness(a) then
  if not UBBusiness.validInt(tonumber(a.ub_business_balance),0,UBBusinessCatalog.maxBalance) or not UBBusiness.validInt(tonumber(a.ub_business_open),0,1) then return true end
  if MySQL.scalar.await("SELECT id FROM ub_business_finance WHERE property_id=? AND status NOT IN ('complete','cancelled') LIMIT 1",{a.id}) or UBRetail.pending(a) then return true end
 end
 return a.kind=='garage' and garagePaymentPending(a.id,'buy')~=nil
end
local function leases(a)
 return MySQL.query.await("SELECT id,tenant,landlord,price FROM ub_asset_leases WHERE asset_kind=? AND asset_id=? AND status='active'",{a.kind,a.id}) or {}
end
-- K4: authorized price edits share the same serialized commerce path as asset sales.
local function k4AssetAdmin(src)
 if not exports.ub_core:IsUBHeadAdmin(src) then return end
 local p=player(src);local lic=GetPlayerIdentifierByType(src,'license')
 if p and type(lic)=='string' and #lic>0 and #lic<=100 then return p.PlayerData.citizenid,lic end
end
local function k4AssetState(kind,id)
 local a=asset(kind,id)
 if not a or (a.owner and a.owner~='') or a.linked or assetPending(a) or #leases(a)>0 then return nil end
 if kind=='property' and MySQL.scalar.await('SELECT property_id FROM ub_job_company_settings WHERE property_id=?',{id}) then return nil end
 local price=tonumber(a.price)
 if not price or price<0 or price%1~=0 then return nil end
 local rev=tonumber(MySQL.scalar.await('SELECT COALESCE(MAX(id),0) FROM ub_k4_asset_price_history WHERE asset_kind=? AND asset_id=?',{kind,id}))
 if not rev then return nil end
 return {kind=kind,id=id,label=a.label,price=price,revision=rev}
end
lib.callback.register('ub_vehicles:server:k4AssetView',function(src,kind,id)
 if not k4AssetAdmin(src) or not exports.ub_core:IsK4Ready() or (kind~='property' and kind~='garage') or not UBGarage.validId(id) then return {ok=false,message='Nedozvoljeno.'}end
 local c,lic=k4AssetAdmin(src)
 local ok,r=pcall(k4AssetState,kind,id)
 local c2,l2=k4AssetAdmin(src)
 if not ok or not r or c~=c2 or lic~=l2 then return {ok=false,message='Nekretnina nije slobodna državna imovina ili nije dostupna.'}end
 return {ok=true,asset=r}
end)
lib.callback.register('ub_vehicles:server:k4AssetSave',function(src,d)
 local c,lic=k4AssetAdmin(src)
 local function integer(v,l,h)return type(v)=='number' and v%1==0 and v>=l and v<=h end
 if not c or not exports.ub_core:IsK4Ready() or busy or type(d)~='table' or (d.kind~='property' and d.kind~='garage') or not UBGarage.validId(d.id) or not integer(d.price,1,750000) or not integer(d.expected,0,2147483647) or not integer(d.revision,0,9007199254740990) or type(d.reason)~='string' or #d.reason<3 or #d.reason>180 or d.reason:find('[<>^%c]') or #d.reason:match('^%s*(.-)%s*$')<3 then return {ok=false,message='Neispravna ili nedozvoljena izmjena.'}end
 local result={ok=false,message='Cijena nije potvrđena. Osvježi prikaz.'}
 run(src,function()
  local a=k4AssetState(d.kind,d.id);local c2,l2=k4AssetAdmin(src)
  if not a or a.price~=d.expected or a.revision~=d.revision or c2~=c or l2~=lic or a.price==d.price then return end
  MySQL.query.await('CALL ub_k4_asset_price(?,?,?,?,?,?,?)',{d.kind,d.id,d.price,d.expected,d.revision,lic,d.reason})
  local r=k4AssetState(d.kind,d.id)
  if r and r.price==d.price and r.revision>d.revision then result={ok=true,message='Državna cijena odmah ažurirana. Stare ponude se ponovo provjeravaju.'}end
 end)
 return result
end)
local function assetNear(src,a) return onFoot(src) and atGarage(src,a) end
local function businessPolicy()
 local p=exports.ub_core:GetEconomyPolicy()
 return p and p.business
end
local function businessSlots(cid)
 local policy=businessPolicy();if not policy then return 0,0,nil end
 local max=math.min(3,math.max(0,math.floor(tonumber(policy.maxOwned) or 0)))
 local slots=MySQL.query.await("SELECT id,ub_business_slot FROM ub_properties WHERE owner=? AND slot_cmd='bizz'",{cid})
 if not slots then return 0,max,nil end
 local used={};for _,r in ipairs(slots) do local n=tonumber(r.ub_business_slot);if n then used[n]=true end end
 local review=MySQL.scalar.await([[SELECT j.id FROM ub_asset_operations j JOIN ub_properties p ON p.id=j.asset_id
  WHERE j.asset_kind='property' AND p.slot_cmd='bizz' AND j.buyer=? AND j.operation IN ('buy','private') AND j.status NOT IN ('complete','cancelled') LIMIT 1]],{cid})
 if review or #slots>=max then return #slots,max,nil end
 for n=1,max do if not used[n] then return #slots,max,n end end
 return #slots,max,nil
end
local function allowedBuyer(cid,a)
 if a.linked or (exports.ub_core:GetPlayerLevelByCid(cid) or 0)<(tonumber(a.min_level) or 0) then return false end
 if UBBusiness.isBusiness(a) then
  if not UBBusiness.types[a.sub_type] or (UBJobCompanyConfig.is(a) and not UBJobCompany.mapped(a)) then return false end
  local _,_,slot=businessSlots(cid)
  return slot~=nil,slot
 end
 if a.kind=='property' then
  local count=tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM ub_properties WHERE owner=? AND slot_cmd=?',{cid,a.slot_cmd})) or 0
  return count<1
 end
 return a.kind=='garage' and a.garage_type=='large_10' and a.ub_spawn_x~=nil
end
local function assetTax(a,amount)
 return exports.ub_core:CalculateTax(UBBusiness.isBusiness(a) and 'business' or 'property',amount)
end
local function assetBuyback(a)
 local fraction=0.5
 if UBBusiness.isBusiness(a) then local policy=businessPolicy();if not policy then return 0 end;fraction=tonumber(policy.stateBuyback) or 0 end
 return math.floor((tonumber(a.price) or 0)*fraction)
end
local function vacant(a)
 if #leases(a)>0 or MySQL.scalar.await("SELECT j.id FROM ub_asset_rent_payments j JOIN ub_asset_leases l ON l.id=j.lease_id WHERE l.asset_kind=? AND l.asset_id=? AND j.status NOT IN ('complete','cancelled') LIMIT 1",{a.kind,a.id}) then return false end
 if a.kind=='property' then
  if UBBusiness.isBusiness(a) and ((tonumber(a.ub_business_balance) or 0)>0 or tonumber(a.ub_business_open)==1 or UBSupply.blocksSale(a) or UBJobCompany.blocksSale(a)) then return false end
  if (tonumber(a.safe_cash) or 0)>0 or (tonumber(a.safe_gold) or 0)>0 or (tonumber(a.safe_diamonds) or 0)>0 or (tonumber(a.stock) or 0)>0 then return false end
  if GetResourceState('ub_properties')=='started' then
   local ok,occupied=pcall(function() return exports.ub_properties:HasEstateOccupants(a.id) end)
   if not ok or occupied then return false end
   if not UBBusiness.isBusiness(a) then
    local checked,empty=pcall(function()return exports.ub_properties:IsEstateStorageEmpty(tonumber(a.id))end)
    if not checked or empty~=true then return false end
   end
  elseif not UBBusiness.isBusiness(a) then return false end
  if MySQL.scalar.await("SELECT id FROM ub_player_accessories WHERE location_id=? AND location NOT IN ('player','thief_bag') LIMIT 1",{a.id}) then return false end
  if MySQL.scalar.await("SELECT v.id FROM player_vehicles v JOIN ub_garages g ON g.id=v.stored_garage_id WHERE g.linked_prop_id=? LIMIT 1",{a.id}) then return false end
 else
  if MySQL.scalar.await('SELECT id FROM player_vehicles WHERE stored_garage_id=? LIMIT 1',{a.id}) then return false end
 end
 return true
end
local function assetView(src,a)
 local p=player(src);if not p or not a then return end
 local cid=p.PlayerData.citizenid;local owner=a.owner==cid;local near=assetNear(src,a)
 local ls=a.linked and leases({kind='property',id=a.linked_prop_id}) or leases(a);local tenant=false
 for _,l in ipairs(ls) do if l.tenant==cid and l.landlord==a.owner then tenant=true end end
 local biz=UBBusiness.isBusiness(a)
 if not owner and not tenant and not near and not (biz and not a.owner) then return end
 local pending=assetPending(a)
 local view={kind=a.kind,id=a.id,label=a.label,slot=a.slot_cmd,type=a.kind=='garage' and a.garage_type or a.sub_type,owner=owner,tenant=tenant,owned=a.owner~=nil,locked=a.locked,linked=a.linked,linkedId=a.linked_prop_id,
  price=tonumber(a.price) or 0,rent=tonumber(a.rent_price) or 0,minLevel=tonumber(a.min_level) or 0,leased=#ls>0,near=near,pending=pending,
  statePrice=assetBuyback(a),x=a.enter_x,y=a.enter_y,
  credit=tonumber(MySQL.scalar.await('SELECT balance FROM ub_asset_rent_credits WHERE citizenid=?',{cid})) or 0}
 if biz then
  local count,max,slot=businessSlots(cid)
  local level=tonumber(exports.ub_core:GetPlayerLevelByCid(cid)) or 0
  local tax=UBBusiness.validPrice(view.price) and assetTax(a,view.price) or nil
  view.business=true;view.registration=UBBusiness.registration(a.id);view.typeLabel=UBBusiness.label(a.sub_type);view.companyCount=count;view.companyMax=max
  view.playerLevel=level;view.purchaseTax=tax;view.purchaseTotal=tax and view.price+tax or nil
  local clean=a.owner or vacant(a)
  view.canBuy=not a.owner and not pending and clean==true and slot~=nil and level>=view.minLevel and tax~=nil and UBBusiness.types[a.sub_type]~=nil
  view.blockReason=(not UBBusiness.types[a.sub_type] and 'Nepodržana vrsta firme.') or (level<view.minLevel and 'Nedovoljan level.') or (count>=max and 'Dostignut limit firmi.') or (not slot and 'Druga kupovina čeka provjeru.') or (not tax and 'Nevažeća cijena.') or (not clean and 'Firma ima neriješenu imovinu ili ugovor.')
  view.companySlot=owner and tonumber(a.ub_business_slot) or nil
  view.businessOpen=tonumber(a.ub_business_open)==1
  view.retailSupported=UBBusinessCatalog.retailSupported(a.sub_type)
  if UBJobCompanyConfig.is(a) then view.workCompany=UBJobCompany.public(a);if not view.workCompany then view.canBuy=false;view.blockReason='Preduzeće nije mapirano u registru.' end end
  view.businessBalance=owner and (tonumber(a.ub_business_balance) or 0) or nil
  view.saleBlocked=owner and (view.businessOpen or view.businessBalance>0 or UBSupply.blocksSale(a) or UBJobCompany.blocksSale(a)) or false
 end
 if not same(src,cid) then return end
 return view
end
lib.callback.register('ub_vehicles:server:estateList',function(src,slot)
 local p=player(src);if not p then return {} end;local cid=p.PlayerData.citizenid
 if slot=='bizz' then
  local rows=MySQL.query.await([[SELECT DISTINCT p.id,p.label,p.slot_cmd,p.sub_type,p.enter_x,p.enter_y,p.price,p.min_level,
   (p.owner=?) AS mine,(p.owner IS NULL) AS available FROM ub_properties p
   LEFT JOIN ub_asset_leases l ON l.asset_kind='property' AND l.asset_id=p.id AND l.status='active' AND l.tenant=? AND l.landlord=p.owner
   WHERE p.slot_cmd='bizz' AND (p.owner=? OR p.owner IS NULL OR l.id IS NOT NULL)
   ORDER BY mine DESC,available DESC,p.price,p.id]],{cid,cid,cid}) or {}
  for _,r in ipairs(rows) do r.kind='property';r.business=true;r.mine=r.mine==true or tonumber(r.mine)==1;r.available=r.available==true or tonumber(r.available)==1;r.typeLabel=UBBusiness.label(r.sub_type) end
  return same(src,cid) and rows or {}
 end
 local props=MySQL.query.await([[SELECT DISTINCT p.id,p.label,p.slot_cmd,p.sub_type,p.enter_x,p.enter_y FROM ub_properties p
 LEFT JOIN ub_asset_leases l ON l.asset_kind='property' AND l.asset_id=p.id AND l.status='active' AND l.tenant=? AND l.landlord=p.owner
 WHERE p.owner=? OR l.id IS NOT NULL]],{cid,cid}) or {}
 local garages=MySQL.query.await([[SELECT DISTINCT g.id,g.label,g.enter_x,g.enter_y FROM ub_garages g LEFT JOIN ub_properties p ON p.id=g.linked_prop_id
 LEFT JOIN ub_asset_leases l ON l.status='active' AND l.tenant=? AND ((l.asset_kind='garage' AND l.asset_id=g.id AND l.landlord=g.owner) OR (l.asset_kind='property' AND l.asset_id=g.linked_prop_id AND l.landlord=p.owner))
 WHERE g.garage_type<>'public' AND (g.owner=? OR p.owner=? OR l.id IS NOT NULL)]],{cid,cid,cid}) or {}
 local result={}
 for _,a in ipairs(props) do if not slot or slot=='all' or slot==a.slot_cmd then a.kind='property';result[#result+1]=a end end
 for _,a in ipairs(garages) do if not slot or slot=='all' or slot=='garage' then a.kind='garage';result[#result+1]=a end end
 return result
end)
lib.callback.register('ub_vehicles:server:estateView',function(src,kind,id) return assetView(src,asset(kind,id)) end)
local function creditPending(cid)
 return MySQL.scalar.await("SELECT id FROM ub_asset_operations WHERE operation='rent_claim' AND seller=? AND status NOT IN ('complete','cancelled') LIMIT 1",{cid})
end
local function assetUpdate(a,field,value)
 -- Whitelist dynamic identifiers: only internal field names, never user strings.
 local tableName=a.kind=='property' and 'ub_properties' or 'ub_garages'
 local column=field=='lock' and (a.kind=='property' and 'locked' or 'ub_locked') or (a.kind=='property' and 'rent_price' or 'ub_rent_price')
 if UBBusiness.isBusiness(a) and field=='lock' then
  return (MySQL.update.await('UPDATE ub_properties SET locked=?,ub_business_open=IF(?=1,0,ub_business_open) WHERE id=? AND owner=? AND ub_business_revision=?',{value,value,a.id,a.owner,a.ub_business_revision}) or 0)>0
 end
 if a.linked then
  if field~='lock' then return false end
  return MySQL.update.await('UPDATE ub_garages g JOIN ub_properties p ON p.id=g.linked_prop_id SET g.ub_locked=? WHERE g.id=? AND p.owner=?',{value,a.id,a.owner})~=nil
 end
 return MySQL.update.await(('UPDATE %s SET %s=? WHERE id=? AND owner=?'):format(tableName,column),{value,a.id,a.owner})~=nil
end
local function assetStatus(id,status) MySQL.update.await('UPDATE ub_asset_operations SET status=? WHERE id=?',{status,id}) end
local function assetJournal(q)
 if q.business then
  return MySQL.insert.await([[INSERT INTO ub_asset_operations(asset_kind,asset_id,operation,buyer,seller,amount,tax,status,ub_business_slot,ub_business_revision)
  VALUES (?,?,?,?,?,?,?,'pending',NULLIF(?,0),?)]],{q.kind,q.asset,q.operation,q.buyer or '',q.seller or '',q.amount,q.tax or 0,q.businessSlot or 0,q.businessRevision})
 end
 return MySQL.insert.await("INSERT INTO ub_asset_operations(asset_kind,asset_id,operation,buyer,seller,amount,tax,status) VALUES (?,?,?,?,?,?,?,'pending')",{q.kind,q.asset,q.operation,q.buyer or '',q.seller or '',q.amount,q.tax or 0})
end
local function transferAsset(a,q,id)
 if q.business then
  MySQL.update.await([[UPDATE ub_properties a JOIN ub_asset_operations j ON j.asset_kind='property' AND j.asset_id=a.id LEFT JOIN ub_garages g ON g.linked_prop_id=a.id
   SET a.owner=NULLIF(j.buyer,''),a.ub_business_slot=j.ub_business_slot,a.ub_business_open=0,a.locked=1,a.rent_price=0,g.ub_locked=1,g.ub_rent_price=0,j.status='complete'
   WHERE j.id=? AND j.status='settled' AND a.slot_cmd='bizz' AND COALESCE(a.owner,'')=j.seller AND a.ub_business_revision=j.ub_business_revision AND a.ub_business_balance=0 AND a.ub_business_open=0]],{id})
  return MySQL.scalar.await('SELECT status FROM ub_asset_operations WHERE id=?',{id})=='complete'
 end
 local tableName=a.kind=='property' and 'ub_properties' or 'ub_garages'
 local lock=a.kind=='property' and 'locked' or 'ub_locked'
 local rent=a.kind=='property' and 'rent_price' or 'ub_rent_price'
 local join=a.kind=='property' and ' LEFT JOIN ub_garages g ON g.linked_prop_id=a.id' or ''
 local extra=a.kind=='property' and ',g.ub_locked=1,g.ub_rent_price=0' or ''
 local sql=("UPDATE %s a JOIN ub_asset_operations j ON j.asset_id=a.id AND j.asset_kind=?%s SET a.owner=NULLIF(j.buyer,''),a.%s=1,a.%s=0,j.status='complete'%s WHERE j.id=? AND j.status='settled' AND COALESCE(a.owner,'')=j.seller"):format(tableName,join,lock,rent,extra)
 MySQL.update.await(sql,{a.kind,id})
 return MySQL.scalar.await('SELECT status FROM ub_asset_operations WHERE id=?',{id})=='complete'
end
local function assetSettle(src,q)
 local a=asset(q.kind,q.asset)
 if not a or a.linked or assetPending(a) or not vacant(a) or not assetNear(src,a) or not same(src,q.actor) or (a.owner or '')~=(q.seller or '') then return false end
 local business=UBBusiness.isBusiness(a)==true
 if (q.business==true)~=business or (business and (tonumber(a.ub_business_revision)~=q.businessRevision or a.sub_type~=q.businessType or not UBBusiness.validPrice(q.amount))) then return false end
 if q.operation=='state' then
  if q.amount~=assetBuyback(a) or q.amount<1 then return false end
  local budget=exports.ub_core:GetStateBudget();if not budget or tonumber(budget.balance)<q.amount then return false end
 else
  local allowed,freeSlot=allowedBuyer(q.buyer,a)
  if not allowed or not same(src,q.buyer) or q.tax~=assetTax(a,q.amount) then return false end
  if business then q.businessSlot=freeSlot end
  local p=player(src);if not p or (p.PlayerData.money.bank or 0)<q.amount+q.tax then return false end
  if q.operation=='buy' and (a.owner or tonumber(a.price)~=q.amount) then return false end
  if q.operation=='private' and (not same(q.sellerSrc,q.seller) or not assetNear(q.sellerSrc,a) or q.seller==q.buyer) then return false end
 end
 local id=assetJournal(q);if not id then return false end
 if not same(src,q.actor) or not assetNear(src,a) or (q.operation=='private' and (not same(q.sellerSrc,q.seller) or not assetNear(q.sellerSrc,a))) then assetStatus(id,'cancelled');return false end
 if q.operation=='state' then
  if not exports.ub_core:RecordStateExpense(business and 'business_buyback' or 'property_buyback',q.amount,'estate_'..id) then assetStatus(id,'treasury_review');return false end
  assetStatus(id,'treasury_posted')
  if not money(src,q.seller,q.amount,'estate_'..id) then assetStatus(id,'credit_review');return false end
 else
  if not money(src,q.buyer,-q.amount-q.tax,'estate_'..id) then assetStatus(id,'debit_review');return false end
  assetStatus(id,'debited')
  if business then
   if q.operation=='buy' and not exports.ub_core:RecordStateRevenue('state_sale',q.amount,'biz_sale_'..id) then assetStatus(id,'treasury_review');return false end
   if q.tax>0 and not exports.ub_core:RecordStateRevenue('business_tax',q.tax,'biz_tax_'..id) then assetStatus(id,'treasury_review');return false end
  else
   local revenue=q.operation=='buy' and q.amount+q.tax or q.tax
   if revenue>0 and not exports.ub_core:RecordStateRevenue('property_tax',revenue,'estate_'..id) then assetStatus(id,'treasury_review');return false end
  end
  if q.operation=='private' and not money(q.sellerSrc,q.seller,q.amount,'estate_'..id) then assetStatus(id,'credit_review');return false end
 end
 assetStatus(id,'settled')
 if not transferAsset(a,q,id) then return false end
 if q.sellerSrc and same(q.sellerSrc,q.seller) then notify(q.sellerSrc,(business and 'Firma prodana. $' or 'Nekretnina prodana. $')..q.amount..' u banci.','success') end
 return true
end
lib.callback.register('ub_vehicles:server:estateAction',function(src,action,kind,id,data)
 if busy or type(action)~='string' then return {ok=false} end
 local now=GetGameTimer(); if assetRates[src] and now-assetRates[src]<600 then return {ok=false} end;assetRates[src]=now
 data=type(data)=='table' and data or {}
 local result={ok=false,message='Uslovi nisu ispunjeni ili transakcija čeka provjeru.'}
 run(src,function()
  local p=player(src);if not p then return end;local cid=p.PlayerData.citizenid
  if action=='confirm' then
   local q=assetQuotes[src];if not q or q.id~=data.token or q.expires<now or q.actor~=cid then return end
   assetQuotes[src]=nil;result.ok=assetSettle(src,q);return
  elseif action=='claim' then
   local credit=tonumber(MySQL.scalar.await('SELECT balance FROM ub_asset_rent_credits WHERE citizenid=?',{cid})) or 0
   if credit<1 or creditPending(cid) then return end
   credit=math.min(credit,1000000)
   local jid=assetJournal({kind='rent',asset=0,operation='rent_claim',seller=cid,amount=credit});if not jid then return end
   MySQL.update.await([[UPDATE ub_asset_rent_credits c JOIN ub_asset_operations j ON j.seller=c.citizenid
 SET c.balance=c.balance-j.amount,j.status='debited' WHERE j.id=? AND j.status='pending' AND c.balance>=j.amount]],{jid})
   if MySQL.scalar.await('SELECT status FROM ub_asset_operations WHERE id=?',{jid})~='debited' then return end
   if not money(src,cid,credit,'estate_rent_'..jid) then assetStatus(jid,'credit_review');return end
   assetStatus(jid,'complete');result.ok=true;return
  end
  local a=asset(kind,id);if not a or assetPending(a) or a.linked and garageEstatePending(a) or not same(src,cid) then return end
  if action=='lock' and a.owner==cid then
   result.ok=assetUpdate(a,'lock',a.locked and 0 or 1)
  elseif action=='rentSetting' and a.owner==cid and not a.linked then
   local n=data.price;if type(n)~='number' or n%1~=0 or n<0 or n>5000 or n>0 and n<10 then return end
   result.ok=assetUpdate(a,'rent',n)
  elseif action=='rent' and a.owner and a.owner~=cid and not a.linked and assetNear(src,a) then
   local price=tonumber(a.rent_price)
   if not price or price<10 or price>5000 or tonumber(data.price)~=price or #leases(a)>0 or (p.PlayerData.money.cash or 0)<price then return end
   if MySQL.scalar.await("SELECT id FROM ub_asset_leases WHERE tenant=? AND asset_kind=? AND status='active' LIMIT 1",{cid,a.kind}) then return end
   if not same(src,cid) or not assetNear(src,a) then return end
   local lid=MySQL.insert.await("INSERT INTO ub_asset_leases(asset_kind,asset_id,landlord,tenant,price,status) VALUES (?,?,?,?,?,'active')",{a.kind,a.id,a.owner,cid,price})
   result.ok=lid~=nil and lid~=0
  elseif action=='cancelRent' then
   result.ok=MySQL.update.await("UPDATE ub_asset_leases SET status='cancelled' WHERE asset_kind=? AND asset_id=? AND tenant=? AND status='active'",{a.kind,a.id,cid})>0
  elseif action=='buy' or action=='state' or action=='offer' then
   if a.linked or not assetNear(src,a) or not vacant(a) then return end
   local q={id=token(src),kind=a.kind,asset=a.id,actor=cid,expires=now+30000,seller=a.owner or '',tax=0}
   if UBBusiness.isBusiness(a) then q.business=true;q.businessRevision=tonumber(a.ub_business_revision);q.businessType=a.sub_type;if q.businessRevision==nil then return end end
   if action=='buy' then
    if a.owner or not allowedBuyer(cid,a) then return end
    q.operation='buy';q.buyer=cid;q.amount=tonumber(a.price)
    if q.amount then if q.business and not UBBusiness.validPrice(q.amount) then return end;q.tax=assetTax(a,q.amount);if q.tax==nil then return end end
   elseif action=='state' then
    if a.owner~=cid then return end
    q.operation='state';q.amount=assetBuyback(a);q.buyer=''
   else
    local target=data.target;local price=data.price
    if a.owner~=cid or type(target)~='number' or target%1~=0 or target==src or type(price)~='number' or price%1~=0 or price<1 or price>1000000 then return end
    local buyer=player(target);if not buyer or not assetNear(target,a) or not allowedBuyer(buyer.PlayerData.citizenid,a) then return end
    q.operation='private';q.buyer=buyer.PlayerData.citizenid;q.actor=q.buyer;q.sellerSrc=src;q.amount=price;if q.business and not UBBusiness.validPrice(price) then return end;q.tax=assetTax(a,price);if q.tax==nil then return end
    if price+q.tax>1000000 then return end
    assetQuotes[target]=q
    TriggerClientEvent('ub_properties:client:estateOffer',target,{token=q.id,label=a.label,amount=price,tax=q.tax,kind=a.kind,id=a.id,business=q.business})
    result.ok=true;return
   end
   if not q.amount or q.amount<1 or (q.business and not UBBusiness.validPrice(q.amount)) or q.amount+q.tax>1000000 then return end
   assetQuotes[src]=q;result={ok=true,quote={token=q.id,amount=q.amount,tax=q.tax,operation=q.operation}}
  end
  if result.ok and not result.quote then result.view=assetView(src,asset(kind,id)) end
 end)
 return result
end)
-- F1 canonical lookup for later management: no monetary or ownership mutations.
exports('GetBusinessRecord',function(id)
 local a=asset('property',id)
 if not UBBusiness.isBusiness(a) then return nil end
 return {id=a.id,registration=UBBusiness.registration(a.id),owner=a.owner,slot=tonumber(a.ub_business_slot),revision=tonumber(a.ub_business_revision),type=a.sub_type,label=a.label,locked=a.locked,price=tonumber(a.price),minLevel=tonumber(a.min_level),pending=assetPending(a),open=tonumber(a.ub_business_open)==1,balance=tonumber(a.ub_business_balance) or 0}
end)
-- F2: all money and ownership-changing actions share the commerce lock.
-- A journal is created before touching Qbox; uncertain outcomes require reconciliation.
do
 local quotes,rates={},{}
 local function owned(src,id)
  local p=player(src);if not p then return end
  local cid=p.PlayerData.citizenid;local a=asset('property',id)
  if not UBBusiness.isBusiness(a) or a.owner~=cid or not same(src,cid) then return end
  if not UBBusinessCatalog.groups[a.sub_type] and not UBJobCompanyConfig.is(a) then return end
  return a,cid
 end
 local function snapshot(src,a,cid)
  local policy=businessPolicy();local rev=tonumber(a.ub_business_revision)
  local balance=tonumber(a.ub_business_balance)
  if not policy or not rev or not balance then return end
  local variation=tonumber(policy.priceVariation)
  if not UBBusinessCatalog.range(100,variation) then return end
  local prices={};local overrides={}
  for _,r in ipairs(MySQL.query.await('SELECT sku,price_cents FROM ub_business_prices WHERE property_id=? AND ownership_revision=?',{a.id,rev}) or {}) do overrides[r.sku]=tonumber(r.price_cents) end
  for _,r in ipairs(UBBusinessCatalog.groups[a.sub_type] or {}) do
   local lo,hi=UBBusinessCatalog.range(r[3],variation);local n=overrides[r[1]]
   prices[#prices+1]={sku=r[1],label=r[2],baseCents=r[3],minCents=lo,maxCents=hi,priceCents=UBBusiness.validInt(n,lo,hi) and n or r[3]}
  end
  local history=MySQL.query.await([[SELECT id,kind,amount,balance_before,balance_after,status,created_at FROM ub_business_finance
   WHERE property_id=? AND ownership_revision=? AND citizenid=? ORDER BY id DESC LIMIT 30]],{a.id,rev,cid}) or {}
  local totals=MySQL.single.await([[SELECT
   COALESCE(SUM(CASE WHEN kind='capital_in' THEN amount ELSE 0 END),0) AS capitalIn,
   COALESCE(SUM(CASE WHEN kind='capital_out' THEN amount ELSE 0 END),0) AS capitalOut,
   COALESCE(SUM(CASE WHEN kind='revenue' THEN amount ELSE 0 END),0) AS revenue,
   COALESCE(SUM(CASE WHEN kind='expense' THEN CAST(amount AS SIGNED) WHEN kind='expense_refund' THEN -CAST(amount AS SIGNED) ELSE 0 END),0) AS expenses
   FROM ub_business_finance WHERE property_id=? AND ownership_revision=? AND citizenid=? AND status='complete']],{a.id,rev,cid}) or {}
  local pending=assetPending(a)
  local supply=UBSupply.snapshot(src,a,cid);if not supply then return end
  local retail=UBRetail.ownerSnapshot(a,cid)
  local npc=UBNpc.ownerSnapshot(a,cid)
  local work=UBJobCompanyConfig.is(a) and UBJobCompany.snapshot(a,cid) or nil
  if not same(src,cid) then return end
  local p=player(src);if not p then return end
  return {supply=supply,retail=retail,npc=npc,work=work,workPending=work and work.pending>0 or false,id=a.id,label=a.label,registration=UBBusiness.registration(a.id),revision=rev,open=tonumber(a.ub_business_open)==1,locked=a.locked,near=assetNear(src,a),pending=pending,balance=balance,
   bank=tonumber(p.PlayerData.money.bank) or 0,maximumBalance=UBBusinessCatalog.maxBalance,maximumTransfer=UBBusinessCatalog.maxTransfer,
   priceVariation=variation,prices=prices,history=history,capitalIn=tonumber(totals.capitalIn) or 0,capitalOut=tonumber(totals.capitalOut) or 0,
   revenue=tonumber(totals.revenue) or 0,expenses=tonumber(totals.expenses) or 0,profit=(tonumber(totals.revenue) or 0)-(tonumber(totals.expenses) or 0)}
 end
 local function financeStatus(jid,from,to)
  MySQL.update.await('UPDATE ub_business_finance SET status=? WHERE id=? AND status=?',{to,jid,from})
  return MySQL.scalar.await('SELECT status FROM ub_business_finance WHERE id=?',{jid})==to
 end
 local function moveBalance(jid,from,to)
  MySQL.update.await([[UPDATE ub_properties p JOIN ub_business_finance j ON j.property_id=p.id
   SET p.ub_business_balance=j.balance_after,j.status=?
   WHERE j.id=? AND j.status=? AND p.slot_cmd='bizz' AND p.owner=j.citizenid
   AND p.ub_business_revision=j.ownership_revision AND p.ub_business_balance=j.balance_before]],{to,jid,from})
  return MySQL.scalar.await('SELECT status FROM ub_business_finance WHERE id=?',{jid})==to
 end
 local function cashEligible(src,a,cid,kind,n)
  if not same(src,cid) or not assetNear(src,a) or not UBBusiness.validInt(n,1,UBBusinessCatalog.maxTransfer) then return end
  local bal=tonumber(a.ub_business_balance);if not UBBusiness.validInt(bal,0,UBBusinessCatalog.maxBalance) then return end
  local p=player(src);if not p then return end
  if kind=='capital_in' and bal+n<=UBBusinessCatalog.maxBalance and (tonumber(p.PlayerData.money.bank) or 0)>=n then return bal,bal+n end
  if kind=='capital_out' and bal>=n then return bal,bal-n end
 end
 local function bank(src,cid,n,jid)
  if not same(src,cid) then return false end
  if exports.ub_core:ChangeMoney(src,'bank',n,'Business F2 #'..jid)~=true then return false end
  if not same(src,cid) then return false end
  -- Qbox money and oxmysql business account are separate systems. Never auto-retry.
  local ok,saved=pcall(function() return exports.qbx_core:Save(src) end)
  return ok and saved~=false and same(src,cid)
 end
 local function settle(src,a,cid,q)
  local before,after=cashEligible(src,a,cid,q.kind,q.amount)
  if before==nil or before~=q.before or after~=q.after then return false end
  local jid=MySQL.insert.await([[INSERT INTO ub_business_finance(property_id,citizenid,ownership_revision,kind,amount,balance_before,balance_after,status)
   VALUES (?,?,?,?,?,?,?,'pending')]],{a.id,cid,q.revision,q.kind,q.amount,before,after})
  if not jid or jid==0 then return false end
  if not same(src,cid) or not assetNear(src,a) then financeStatus(jid,'pending','cancelled');return false end
  if q.kind=='capital_in' then
   if not bank(src,cid,-q.amount,jid) then financeStatus(jid,'pending','debit_review');return false end
   if not financeStatus(jid,'pending','debited') then return false end
   return moveBalance(jid,'debited','complete')
  else
   if not moveBalance(jid,'pending','reserved') then return false end
   if not bank(src,cid,q.amount,jid) then financeStatus(jid,'reserved','credit_review');return false end
   return financeStatus(jid,'reserved','complete')
  end
 end
 lib.callback.register('ub_vehicles:server:businessView',function(src,id)
  if busy then return {ok=false,message='Transakcija u toku. Pokušaj ponovo.'} end
  local result={ok=false,message='Firma nije dostupna ili nisi vlasnik.'}
  run(src,function()
   local a,cid=owned(src,id);if not a then return end
   local s=snapshot(src,a,cid);if s then result={ok=true,snapshot=s} end
  end)
  return result
 end)
 lib.callback.register('ub_vehicles:server:businessAction',function(src,id,action,data)
  if busy or type(action)~='string' or type(data)~='table' then return {ok=false,message='Zahtjev nije dostupan.'} end
  local now=GetGameTimer();local key=(action=='confirm' or action=='supplyConfirm') and 'confirm' or 'action';local rate=rates[src] or {};rates[src]=rate
  if rate[key] and now-rate[key]<500 then return {ok=false,message='Pričekaj prije sljedećeg zahtjeva.'} end;rate[key]=now
  local result={ok=false,message='Uslovi nisu ispunjeni. Ako transakcija čeka provjeru, ne ponavljaj je.'}
  run(src,function()
   local a,cid=owned(src,id);if not a then return end
   local rev=tonumber(a.ub_business_revision)
   if not rev or data.revision~=rev then result.message='Vlasništvo se promijenilo. Ponovo otvori firmu.';return end
   if assetPending(a) then result.snapshot=snapshot(src,a,cid);result.message='Firma ima neriješenu transakciju. Kontaktiraj administraciju.';return end
   if not same(src,cid) then return end
   if action=='setOpen' then
    if type(data.open)~='boolean' or (data.open and not assetNear(src,a)) then return end
    MySQL.update.await('UPDATE ub_properties SET ub_business_open=?,locked=? WHERE id=? AND owner=? AND ub_business_revision=?',{data.open and 1 or 0,data.open and 0 or 1,a.id,cid,rev})
    local current=asset('property',a.id)
    result.ok=current and current.owner==cid and tonumber(current.ub_business_revision)==rev and (tonumber(current.ub_business_open)==1)==data.open and current.locked~=data.open or false
   elseif action=='setPrice' then
    if UBJobCompanyConfig.is(a) then return end
    local item=UBBusinessCatalog.item(a.sub_type,data.sku);local policy=businessPolicy()
    if not item or not policy then return end
    local lo,hi=UBBusinessCatalog.range(item[3],tonumber(policy.priceVariation));if not lo then return end
    local n=data.priceCents;if not UBBusiness.validInt(n,lo,hi) then return end
    MySQL.update.await([[INSERT INTO ub_business_prices(property_id,ownership_revision,sku,price_cents)
     SELECT id,ub_business_revision,?,? FROM ub_properties WHERE id=? AND owner=? AND ub_business_revision=? AND slot_cmd='bizz'
     ON DUPLICATE KEY UPDATE price_cents=VALUES(price_cents),updated_at=CURRENT_TIMESTAMP]],{item[1],n,a.id,cid,rev})
    result.ok=tonumber(MySQL.scalar.await('SELECT price_cents FROM ub_business_prices WHERE property_id=? AND ownership_revision=? AND sku=?',{a.id,rev,item[1]}))==n
   elseif action=='prepare' then
    local before,after=cashEligible(src,a,cid,data.kind,data.amount);if before==nil then return end
    local q={token=token(src),actor=cid,id=a.id,revision=rev,kind=data.kind,amount=data.amount,before=before,after=after,expires=now+30000}
    quotes[src]=q;result={ok=true,quote={token=q.token,kind=q.kind,amount=q.amount,before=before,after=after}}
   elseif action=='confirm' then
    local q=quotes[src]
    if not q or q.token~=data.token or q.actor~=cid or q.id~=a.id or q.revision~=rev or q.expires<now then return end
    quotes[src]=nil;result.ok=settle(src,a,cid,q)
   elseif action:sub(1,6)=='supply' then
    if UBJobCompanyConfig.is(a) then return end
    result=UBSupply.action(src,a,cid,action,data,{assetNear=assetNear,same=same,token=token})
   else return end
   if not result.quote and not result.work then
    local current,newCid=owned(src,id)
    if current and newCid==cid and tonumber(current.ub_business_revision)==rev then result.snapshot=snapshot(src,current,cid) end
    if not result.snapshot then result.ok=false;result.message='Stanje nije potvrđeno. Ponovo otvori firmu prije ponavljanja.' end
   end
  end)
  return result
 end)
 RegisterCommand('kreirajveleprodaju',function(src,args)
  if src<=0 or not IsPlayerAceAllowed(src,'ub.business.admin') then return end
  run(src,function() UBSupply.createDepot(src,args,{onFoot=onFoot,notify=notify}) end)
 end,false)
 AddEventHandler('playerDropped',function() quotes[source]=nil;rates[source]=nil end)
end
-- F4 customer checkout shares the exact same lock as property, supply and bank actions.
do
 local ctx={player=player,same=same,near=assetNear,pending=assetPending,policy=businessPolicy,token=token}
 lib.callback.register('ub_vehicles:server:retailView',function(src,id)
  local result={ok=false,message='Trgovina nije dostupna na ovoj lokaciji.'}
  if busy then return result end
  run(src,function()
   local p=player(src);local a=asset('property',id)
   if not p or not a then return end
   local snap=UBRetail.snapshot(src,a,p.PlayerData.citizenid,ctx)
   if snap then result={ok=true,snapshot=snap} end
  end)
  return result
 end)
 lib.callback.register('ub_vehicles:server:retailAction',function(src,id,action,data)
  local result={ok=false,message='Transakcija nije potvrđena. Osvježi stanje prije ponavljanja.'}
  if busy or type(action)~='string' or type(data)~='table' then return result end
  run(src,function()
   local p=player(src);local a=asset('property',id)
   if not p or not a then return end
   local cid=p.PlayerData.citizenid
   result=UBRetail.action(src,a,cid,action,data,ctx)
   -- Only return the new customer-facing view; never reveal owner balances.
   if not result.quote and same(src,cid) then
    local fresh=asset('property',id)
    if fresh then result.snapshot=UBRetail.snapshot(src,fresh,cid,ctx) end
   end
  end)
  return result
 end)
end
-- A server-only access check replaces the old legacy rental pointer.
exports('CanEnterEstate',function(src,id)
 if GetInvokingResource()~='ub_properties' or busy then return false end
 local p=player(src);local a=asset('property',id)
 if not p or not a or not a.owner or not assetNear(src,a) or assetPending(a) then return false end
 local cid=p.PlayerData.citizenid
 if cid==a.owner or not a.locked then return not busy and same(src,cid) end
 for _,l in ipairs(leases(a)) do if l.tenant==cid and l.landlord==a.owner then return not busy and same(src,cid) end end
 return false
end)
-- One lease per type; old multiple tenants are retained and treated individually.
exports('ProcessEstateRent',function(src,hour,expectedCid)
 if GetInvokingResource()~='ub_core' or type(hour)~='number' then return false end
 for i=1,100 do if not busy then break end;Wait(50) end;if busy then return false end
 local success=false
 run(src,function()
  local p=player(src);if not p then return end;local cid=p.PlayerData.citizenid
  if expectedCid~=cid then return end
  local ls=MySQL.query.await("SELECT * FROM ub_asset_leases WHERE tenant=? AND status='active'",{cid}) or {}
  for _,l in ipairs(ls) do
   if not same(src,cid) then return end
   if MySQL.scalar.await("SELECT id FROM ub_asset_rent_payments WHERE lease_id=? AND status NOT IN ('complete','cancelled') LIMIT 1",{l.id}) then notify(src,'Najamnina čeka provjeru administracije.');goto nextLease end
   local a=asset(l.asset_kind,l.asset_id)
   if not a or a.owner~=l.landlord then MySQL.update.await("UPDATE ub_asset_leases SET status='cancelled' WHERE id=?",{l.id})
   elseif assetPending(a) then return
   else
    local n=tonumber(l.price);if not n or n<10 or n>5000 then return end
    if (player(src).PlayerData.money.cash or 0)<n then
     MySQL.update.await("UPDATE ub_asset_leases SET status='cancelled' WHERE id=?",{l.id})
     notify(src,'Najam otkazan: nema dovoljno gotovine.')
    elseif not MySQL.scalar.await('SELECT id FROM ub_asset_rent_payments WHERE lease_id=? AND hour_id=?',{l.id,hour}) then
     local jid=MySQL.insert.await("INSERT INTO ub_asset_rent_payments(lease_id,hour_id,landlord,tenant,amount,status) VALUES (?,?,?,?,?,'pending')",{l.id,hour,l.landlord,cid,n})
     if not jid then return end
     if not same(src,cid) or not exports.ub_core:ChangeMoney(src,'cash',-n,'estate-rent-'..jid,cid) then MySQL.update.await("UPDATE ub_asset_rent_payments SET status='debit_review' WHERE id=?",{jid});return end
     MySQL.update.await("UPDATE ub_asset_rent_payments SET status='debited' WHERE id=?",{jid})
     MySQL.insert.await('INSERT IGNORE INTO ub_asset_rent_credits(citizenid,balance) VALUES (?,0)',{l.landlord})
     MySQL.update.await([[UPDATE ub_asset_rent_credits c JOIN ub_asset_rent_payments j ON j.landlord=c.citizenid SET c.balance=c.balance+j.amount,j.status='complete' WHERE j.id=? AND j.status='debited']],{jid})
     if MySQL.scalar.await('SELECT status FROM ub_asset_rent_payments WHERE id=?',{jid})~='complete' then return end
     notify(src,('Najamnina $%d plaćena.'):format(n),'success')
    else
     local status=MySQL.scalar.await('SELECT status FROM ub_asset_rent_payments WHERE lease_id=? AND hour_id=?',{l.id,hour});if status~='complete' then return end
    end
   end
   ::nextLease::
  end
  success=true
 end)
 return success
end)
AddEventHandler('playerDropped',function() assetQuotes[source]=nil;assetRates[source]=nil end)

-- E8: no client-supplied price, complete vehicle-properties payload, or instant completion.
local tuningOpen,tuningQuotes,tuningOffers,tuningRate,syncRate={},{},{},{},{}
local function tuneTier(cid)
 local row=MySQL.single.await('SELECT vip_tier,vip_expires FROM ub_players_meta WHERE citizenid=?',{cid})
 if not row then return 0 end
 local expiry=tonumber(row.vip_expires) or 0
 return (expiry==0 or expiry>os.time()) and (tonumber(row.vip_tier) or 0) or 0
end
local function tuneEntitled(q)
 local tier=tuneTier(q.cid)
 for _,item in ipairs(q.items or {}) do if not UBTuning.vipAllowed(UBTuning.byKey[item.key],item.value,tier) then return false end end
 return true
end
local function tuneShop(v)
 local pos=GetEntityCoords(v)
 for _,s in ipairs(UBTuning.shops) do if #(pos-s.pos)<=s.radius then return s end end
end
local function tuneRateLimit(src)
 local now=GetGameTimer();if tuningRate[src] and now-tuningRate[src]<650 then return false end
 tuningRate[src]=now;return not busy
end
local function tuneParticipant(src)
 for _,q in pairs(tuningRuns) do if q.owner==src or q.worker==src then return true end end
 for _,q in pairs(maintenanceRuns) do if q.owner==src or q.worker==src then return true end end
 return false
end
local function tuneValid(q,withWorker)
 if not same(q.owner,q.cid) or ownedEntities[q.vin]~=q.v or fuelSessions[q.vin]~=q.f or q.f.tuning.revision~=q.revision then return false end
 if not stationaryEmpty(q.owner,q.v,6) or #(GetEntityCoords(q.v)-q.anchor)>1 then return false end
 local shop=tuneShop(q.v);if not shop or shop.id~=q.shop.id then return false end
 if withWorker and q.worker then
  return same(q.worker,q.workerCid) and mechanic(q.worker) and stationaryEmpty(q.worker,q.v,6)
 end
 return true
end
local function tuneRow(src,net)
 local p=player(src);if not p then return end
 local r,v,f=garageRowForNet(net)
 if not r or not f.tuning or f.entry.domain~='road' or r.citizenid~=p.PlayerData.citizenid or r.stored_garage_id or r.ub_impound_id or tonumber(r.state)==2 or not noActivity(r) then return end
 local shop=tuneShop(v)
 if not shop or not same(src,r.citizenid) or not stationaryEmpty(src,v,6) then return end
 return r,v,f,shop
end
local function acceptedWorker(src,q)
 local offer=tuningOffers[src]
 if offer and offer.expires>=GetGameTimer() and offer.cid==q.cid and offer.vin==q.vin and offer.v==q.v and same(offer.worker,offer.workerCid) and mechanic(offer.worker) and stationaryEmpty(offer.worker,q.v,6) and not tuneParticipant(offer.worker) then return offer end
end
lib.callback.register('ub_vehicles:server:tuningWorker',function(src,owner,net)
 if not tuneRateLimit(src) or type(owner)~='number' or owner%1~=0 or owner==src or not mechanic(src) or tuneParticipant(src) then return false end
 local result=false
 run(src,function()
  local p=player(src);local r,v,f,shop=tuneRow(owner,net)
  if not p or not r or not stationaryEmpty(src,v,6) or not mechanic(src) then return end
  tuningOffers[owner]={worker=src,workerCid=p.PlayerData.citizenid,cid=r.citizenid,vin=r.ub_vin,v=v,expires=GetGameTimer()+120000}
  notify(owner,('Mehaničar ID %d je ponudio ugradnju modifikacija. Izaberi ga u /tuning meniju.'):format(src),'inform')
  result=true
 end)
 return result
end)
lib.callback.register('ub_vehicles:server:tuningOpen',function(src,net)
 if not tuneRateLimit(src) or tuneParticipant(src) then return end
 local result
 run(src,function()
  local r,v,f,shop=tuneRow(src,net);if not r then return end
  local q={id=token(src),owner=src,cid=r.citizenid,vin=r.ub_vin,v=v,f=f,shop=shop,anchor=GetEntityCoords(v),revision=f.tuning.revision,expires=GetGameTimer()+180000}
  tuningOpen[src]=q;tuningQuotes[src]=nil
  local worker=acceptedWorker(src,q)
  result={token=q.id,model=f.entry.model,class=f.entry.class,shop=shop.name,plate=r.plate,current=f.tuning.mods,worker=worker and worker.worker,vip=tuneTier(q.cid)}
 end)
 return result
end)
lib.callback.register('ub_vehicles:server:tuningQuote',function(src,openId,changes,useWorker)
 if not tuneRateLimit(src) then return end
 local result
 run(src,function()
  local q=tuningOpen[src]
  if not q or q.id~=openId or q.expires<GetGameTimer() or not tuneValid(q,false) or not noActivity({citizenid=q.cid,ub_vin=q.vin}) or tuneParticipant(src) then return end
  tuningQuotes[src]=nil
  local mods,items,total=UBTuning.plan(q.f.baseEntry,q.f.tuning.mods,changes)
  if not mods then return end
  local worker
  if useWorker==true then worker=acceptedWorker(src,q);if not worker then return end end
  local t={};for k,v in pairs(q) do t[k]=v end
  t.id=token(src);t.mods=mods;t.items=items;t.amount=total;t.expires=GetGameTimer()+30000
  t.worker=worker and worker.worker;t.workerCid=worker and worker.workerCid
  t.share=t.worker and math.floor(total*UBTuning.workerShare) or 0
  t.duration=UBTuning.duration+math.max(0,#items-1)*2
  if not tuneEntitled(t) then return end
  tuningQuotes[src]=t
  local fuel,interval=UBTuning.effects(mods)
  result={token=t.id,items=items,amount=total,share=t.share,worker=t.worker,duration=t.duration,fuelMultiplier=fuel,serviceKm=UBMaintenance.interval(tunedEntry(q.f.baseEntry,mods))}
 end)
 return result
end)
lib.callback.register('ub_vehicles:server:tuningStart',function(src,id)
 if busy then return end
 local result
 run(src,function()
  local q=tuningQuotes[src]
  if not q or q.id~=id then return end
  tuningQuotes[src]=nil
  if q.expires<GetGameTimer() or not tuneEntitled(q) or not tuneValid(q,true) or not noActivity({citizenid=q.cid,ub_vin=q.vin}) or tuneParticipant(src) or q.worker and tuneParticipant(q.worker) then return end
  local p=player(src);if not p or (p.PlayerData.money.bank or 0)<q.amount then return end
  tuningOpen[src]=nil;tuningOffers[src]=nil
  q.finish=GetGameTimer()+q.duration*1000;tuningRuns[q.vin]=q
  if q.worker then TriggerClientEvent('ub_vehicles:client:tuningWork',q.worker,q.id,q.duration) end
  result={token=q.id,seconds=q.duration}
 end)
 return result
end)
RegisterNetEvent('ub_vehicles:server:tuningCancel',function(id)
 local src=source
 for _,q in pairs(tuningRuns) do if q.id==id and (q.owner==src or q.worker==src) and not q.settling then q.cancelled=true end end
end)
RegisterNetEvent('ub_vehicles:server:tuningClose',function(id)
 local src=source;local q=tuningOpen[src]
 if q and q.id==id then tuningOpen[src]=nil;tuningQuotes[src]=nil end
end)
local function settleTuning(q)
 if not tuneEntitled(q) or not tuneValid(q,true) or tuningPending(q.vin) or fuelPending(q.vin) or maintenancePending(q.vin) then return false,'Ugradnja prekinuta. Nema naplate.' end
 local r=MySQL.single.await('SELECT citizenid,ub_tuning_revision,stored_garage_id,ub_impound_id,state FROM player_vehicles WHERE ub_vin=?',{q.vin})
 if not r or r.citizenid~=q.cid or tonumber(r.ub_tuning_revision)~=q.revision or r.stored_garage_id or r.ub_impound_id or tonumber(r.state)==2 then return false,'Vozilo više nije dostupno.' end
 local p=player(q.owner)
 if not p or (p.PlayerData.money.bank or 0)<q.amount or not tuneValid(q,true) then return false,'Nema sredstava ili je vozilo pomjereno.' end
 local encoded=json.encode(q.mods)
 local id=MySQL.insert.await([[INSERT INTO ub_vehicle_tuning_operations(vin,citizenid,mechanic,shop,amount,mechanic_share,old_revision,new_tuning,status)
 VALUES (?,?,NULLIF(?,''),?,?,?,?,?,'pending')]],{q.vin,q.cid,q.workerCid or '',q.shop.id,q.amount,q.share,q.revision,encoded})
 if not id then return false,'Evidencija trenutno nije dostupna.' end
 if not tuneValid(q,true) then
  MySQL.update.await("UPDATE ub_vehicle_tuning_operations SET status='cancelled' WHERE id=?",{id});return false,'Ugradnja prekinuta. Nema naplate.'
 end
 if not money(q.owner,q.cid,-q.amount,'tuning_'..id) then
  MySQL.update.await("UPDATE ub_vehicle_tuning_operations SET status='debit_review' WHERE id=?",{id});return false,'Naplata na provjeri (#'..id..').'
 end
 MySQL.update.await("UPDATE ub_vehicle_tuning_operations SET status='debited' WHERE id=?",{id})
 -- NPC workshop proceeds go to treasury; mechanic real-player share is separate legal cash.
 local revenue=q.amount-q.share
 if revenue>0 and not exports.ub_core:RecordStateRevenue('state_sale',revenue,'tuning_'..id) then return false,'Budžet na provjeri (#'..id..').' end
 MySQL.update.await([[UPDATE player_vehicles v JOIN ub_vehicle_tuning_operations j ON j.vin=v.ub_vin AND j.citizenid=v.citizenid
 SET v.ub_tuning_json=j.new_tuning,v.ub_tuning_revision=v.ub_tuning_revision+1,j.status=IF(j.mechanic_share>0,'applied','complete')
 WHERE j.id=? AND j.status='debited' AND v.ub_tuning_revision=j.old_revision AND v.stored_garage_id IS NULL AND v.ub_impound_id IS NULL AND v.state<>2]],{id})
 local state=MySQL.scalar.await('SELECT status FROM ub_vehicle_tuning_operations WHERE id=?',{id})
 if state~='applied' and state~='complete' then return false,'Ugradnja na provjeri (#'..id..').' end
 q.f.tuning={mods=q.mods,revision=q.revision+1}
 q.f.entry=tunedEntry(q.f.baseEntry,q.mods)
 if DoesEntityExist(q.v) then publishTuning(q.v,q.f);publishMaintenance(q.v,q.f) end
 if state=='applied' then
  if not same(q.worker,q.workerCid) or not exports.ub_core:CreditClassifiedCash(q.worker,q.share,'ub-tuning-'..id,'legal',q.workerCid) then
   MySQL.update.await("UPDATE ub_vehicle_tuning_operations SET status='credit_review' WHERE id=?",{id});return false,'Modifikacije sačuvane, isplata mehaničara na provjeri (#'..id..').'
  end
  MySQL.update.await("UPDATE ub_vehicle_tuning_operations SET status='complete' WHERE id=?",{id})
  notify(q.worker,('Ugradnja završena. $%d u legalnoj gotovini.'):format(q.share),'success')
 end
 return true,('Modifikacije sačuvane. Naplaćeno $%d.'):format(q.amount)
end
-- F6 admin settings: separate ACE from ordinary ownership; no client source of defaults or coords.
lib.callback.register('ub_vehicles:server:jobCompanyConfig',function(src)
 if src<=0 or not IsPlayerAceAllowed(src,'ub.business.admin') then return {ok=false,message='Nemaš dozvolu.'} end
 return {ok=true,rows=UBJobCompany.list()}
end)
lib.callback.register('ub_vehicles:server:jobCompanyAdmin',function(src,action,job,data)
 if src<=0 or not IsPlayerAceAllowed(src,'ub.business.admin') or busy or type(job)~='string' or not UBJobCompanyConfig.byJob[job] then return {ok=false,message='Zahtjev nije dostupan.'} end
 local result={ok=false,message='Promjena nije potvrđena, osvježi postavke.'}
 run(src,function()
  if not IsPlayerAceAllowed(src,'ub.business.admin') then return end
  if action=='configure' then result.ok=UBJobCompany.configure(job,data)
  elseif action=='map' then
   if not onFoot(src) or GetPlayerRoutingBucket(src)~=0 then return end
   local ped=GetPlayerPed(src);local c=GetEntityCoords(ped)
   result.ok=UBJobCompany.map(job,c.x,c.y,c.z,GetEntityHeading(ped))
   if result.ok then exports.ub_properties:RefreshJobCompanyMarkers() end
  end
  if result.ok then result.message='Promjena trajno snimljena.' end
 end)
 return result
end)
CreateThread(function()
 Wait(15000)
 local cursor=0
 while true do
  if not busy and GetResourceState('oxmysql')=='started' then
   local ok,err=xpcall(function()
    local rows=UBJobCompany.pendingBatch(cursor)
    for _,r in ipairs(rows) do
     if busy then break end
     cursor=tonumber(r.id);busy=true
     local done,why=xpcall(function() UBJobCompany.settle(r) end,debug.traceback)
     busy=false
     if not done then print('[UB F6] '..tostring(why)) end
     Wait(0)
    end
    if #rows<50 and not busy then cursor=0 end
   end,debug.traceback)
   if not ok then print('[UB F6] '..tostring(err)) end
  end
  Wait(5000)
 end
end)
-- F5 server-only scheduler. Bounded DB pages, same commerce lock, no catch-up.
-- Never keep the global lock across the deliberately inserted inter-company yield.
CreateThread(function()
 Wait(30000)
 local cursor=0
 while true do
  if not busy and GetResourceState('qbx_core')=='started' and GetResourceState('oxmysql')=='started' and GetResourceState('ox_inventory')=='started' then
   local ok,err=xpcall(function()
    local rows,slot=UBNpc.candidates(cursor)
    for _,row in ipairs(rows) do
     if busy then break end
     cursor=tonumber(row.id)
     busy=true
     local saleOk,saleErr=xpcall(function()
      local a=asset('property',cursor)
      UBNpc.runSale(a,slot,{player=player,policy=businessPolicy,pending=assetPending})
     end,debug.traceback)
     busy=false
     if not saleOk then error(saleErr) end
     Wait(0)
    end
    if #rows<25 and not busy then cursor=0 end
   end,debug.traceback)
   if not ok then print('[UB F5 NPC] '..tostring(err)) end
  end
  Wait(30000)
 end
end)
CreateThread(function()
 while true do
  Wait(500)
  if not busy then
   for vin,q in pairs(tuningRuns) do
    if not busy then
     busy=true
     local ok,finished,success,msg=xpcall(function()
      if q.cancelled or not tuneValid(q,true) then return true,false,'Ugradnja prekinuta. Nema naplate.' end
      if GetGameTimer()<q.finish then return false end
      q.settling=true
      local yes,desc=settleTuning(q);return true,yes,desc
     end,debug.traceback)
     busy=false
     if not ok then print('[UB E8] '..tostring(finished));finished=true;success=false;msg='Operacija na provjeri administracije.' end
     if finished then
      tuningRuns[vin]=nil
      if same(q.owner,q.cid) then TriggerClientEvent('ub_vehicles:client:tuningResult',q.owner,q.id,success,msg) end
      if q.worker and same(q.worker,q.workerCid) then TriggerClientEvent('ub_vehicles:client:tuningResult',q.worker,q.id,success,msg) end
     end
    end
   end
  end
  local now=GetGameTimer()
  for src,q in pairs(tuningOpen) do if now>q.expires then tuningOpen[src]=nil end end
  for src,q in pairs(tuningQuotes) do if now>q.expires then tuningQuotes[src]=nil end end
  for src,q in pairs(tuningOffers) do if now>q.expires then tuningOffers[src]=nil end end
 end
end)
-- Client native application gets canonical values directly from server memory, not client state bags.
lib.callback.register('ub_vehicles:server:tuningSync',function(src,net)
 local now=GetGameTimer();if syncRate[src] and now-syncRate[src]<250 then return end;syncRate[src]=now
 local vin,v,f=tracked(net)
 if not vin or not f.tuning or NetworkGetEntityOwner(v)~=src or GetPlayerRoutingBucket(src)~=GetEntityRoutingBucket(v) then return end
 return {vin=vin,revision=f.tuning.revision,mods=f.tuning.mods,class=f.entry.class}
end)
AddEventHandler('playerDropped',function()
 local src=source;tuningOpen[src]=nil;tuningQuotes[src]=nil;tuningOffers[src]=nil;tuningRate[src]=nil;syncRate[src]=nil
 for owner,q in pairs(tuningOffers) do if q.worker==src then tuningOffers[owner]=nil end end
 for _,q in pairs(tuningRuns) do if q.owner==src or q.worker==src then q.cancelled=true end end
end)

-- G6.5 police tow route: officer requests, employee claims, timed loading, verified depot delivery.
-- Loaded vehicle is in SQL transport custody rather than a client-controlled attachment.
local TC=UBGarage.tow
local towLoads,towTrucks,towRate={},{},{}
local towReady=false
local function towBad(m)return {ok=false,message=m or 'Šlep radnja nije potvrđena.'}end
local function towOK(m,d)d=d or {};d.ok=true;d.message=m;return d end
local function towId(x)return type(x)=='number' and x%1==0 and x>0 and x<=9007199254740991 end
local function towWorker(src,net)
 if not TC.enabled then return nil end
 local ok,r=pcall(function()return exports.ub_jobs:GetPoliceTowWorker(src,net)end)
 if ok and type(r)=='table' and same(src,r.cid) and DoesEntityExist(r.entity) then return r end
end
local function towSerial(src,fn)
 if not TC.enabled or not towReady then return towBad('Šlep služba nije uključena ili se učitava.')end
 local t=GetGameTimer()
 if busy or towRate[src] and t-towRate[src]<800 then return towBad('Sačekaj prije nove radnje.')end
 towRate[src]=t;busy=true
 local ok,r=pcall(fn);busy=false
 if not ok then print('[UB G6.5 tow] '..tostring(r));return towBad('Evidencija nije potvrđena. Provjeri stvarno stanje.')end
 return r or towBad()
end
local function towDistance(v,p)return #(GetEntityCoords(v)-p)end
local function towTarget(q)
 local v=ownedEntities[q.vin]
 if not v or not DoesEntityExist(v) then return nil end
 local r,entity,f=garageRowForNet(NetworkGetNetworkIdFromEntity(v))
 if not r or entity~=v or r.citizenid~=q.owner_cid or norm(r.plate)~=norm(q.plate) or norm(GetVehicleNumberPlateText(v))~=norm(q.plate) or r.ub_impound_id or r.stored_garage_id or tonumber(r.state)~=0 or f.entry.domain~='road' or GetEntityRoutingBucket(v)~=0 or GetEntitySpeed(v)>0.5 or engineRunning(v)==true or not emptyVehicle(v) then return nil end
 if towDistance(v,vector3(q.x+0.0,q.y+0.0,q.z+0.0))>8 then return nil end
 return r,v,f
end
lib.callback.register('ub_vehicles:server:policeTowRequest',function(src,net,reason)
 return towSerial(src,function()
  local org=police(src);local p=player(src);local officer=p and p.PlayerData.citizenid
  if not org or not officer or not policeReason(reason) then return towBad('Potrebna MUP dužnost i RP razlog.')end
  local r,v,f=garageRowForNet(net)
  if not r or r.citizenid==officer or r.ub_impound_id or r.stored_garage_id or tonumber(r.state)~=0 or f.entry.domain~='road' or not noActivity(r) or not stationaryEmpty(src,v,5) or norm(GetVehicleNumberPlateText(v))~=norm(r.plate) then return towBad('Potrebno je prazno zaustavljeno privatno vozilo.')end
  if not same(src,officer) or police(src)~=org or not stationaryEmpty(src,v,5) then return towBad()end
  local pos=GetEntityCoords(v);local t=os.time()
  local n=MySQL.update.await([[INSERT IGNORE INTO ub_police_tows(vin,owner_cid,plate,org_id,officer_cid,reason,x,y,z,created_at,expires_at)
 SELECT ub_vin,citizenid,plate,?,?,?,?,?,?,?,? FROM player_vehicles WHERE ub_vin=? AND citizenid=? AND state=0 AND ub_impound_id IS NULL AND stored_garage_id IS NULL]],{org,officer,reason,pos.x,pos.y,pos.z,t,t+TC.requestSeconds,r.ub_vin,r.citizenid})
  return n==1 and towOK('Šlep zahtjev evidentiran.') or towBad('Vozilo već ima aktivan zahtjev ili se stanje promijenilo.')
 end)
end)
lib.callback.register('ub_vehicles:server:policeTowCancel',function(src,id)
 return towSerial(src,function()
  local org=police(src);local p=player(src);if not org or not p or not towId(id) then return towBad()end
  local n=MySQL.update.await([[UPDATE ub_police_tows SET status='cancelled',active_slot=NULL,worker_slot=NULL,closed_at=? WHERE id=? AND org_id=? AND officer_cid=? AND status IN('open','assigned')]],{os.time(),id,org,p.PlayerData.citizenid})
  return n==1 and towOK('Zahtjev otkazan.') or towBad('Zahtjev više nije dostupan.')
 end)
end)
lib.callback.register('ub_vehicles:server:policeTowMine',function(src)
 return towSerial(src,function()
  local org=police(src);local p=player(src);if not org or not p then return towBad()end
  local a=p.PlayerData.citizenid
  local rows=MySQL.query.await("SELECT id,plate,status,reason FROM ub_police_tows WHERE org_id=? AND officer_cid=? AND active_slot=1 ORDER BY id DESC LIMIT ?",{org,a,TC.listLimit})
  if not same(src,a) or police(src)~=org then return towBad()end
  return towOK(nil,{rows=rows})
 end)
end)
lib.callback.register('ub_vehicles:server:towList',function(src,net)
 return towSerial(src,function()
  local w=towWorker(src,net);if not w then return towBad('Potrebno službeno vozilo posla šlep službe i C kategorija.')end
  local rows=MySQL.query.await([[SELECT id,plate,reason,status,(worker_cid=?) AS mine FROM ub_police_tows WHERE expires_at>? AND (status='open' OR (worker_cid=? AND status IN('assigned','loaded','review'))) ORDER BY (worker_cid=?) DESC,id LIMIT ?]],{w.cid,os.time(),w.cid,w.cid,TC.listLimit})
  if not towWorker(src,net) then return towBad()end
  return towOK(nil,{rows=rows})
 end)
end)
local function ownTow(w,id,status)
 if not towId(id) then return nil end
 return MySQL.single.await('SELECT * FROM ub_police_tows WHERE id=? AND worker_cid=? AND status=? AND expires_at>?',{id,w.cid,status,os.time()})
end
lib.callback.register('ub_vehicles:server:towClaim',function(src,net,id)
 return towSerial(src,function()
  local w=towWorker(src,net);if not w or not towId(id) then return towBad()end
  local r=MySQL.single.await("SELECT * FROM ub_police_tows WHERE id=? AND status='open' AND expires_at>?",{id,os.time()})
  if not r or r.owner_cid==w.cid or not towTarget(r) then return towBad('Vozilo više nije na mjestu prijave.')end
  local again=towWorker(src,net);if not again or again.cid~=w.cid or again.entity~=w.entity then return towBad()end
  local t=os.time()
  local n=MySQL.update.await([[UPDATE IGNORE ub_police_tows SET status='assigned',worker_cid=?,worker_slot=1,assigned_at=? WHERE id=? AND status='open' AND expires_at>? AND owner_cid<>?]],{w.cid,t,id,t,w.cid})
  if n~=1 then return towBad('Zahtjev je preuzet ili već imaš rutu.')end
  towTrucks[id]={cid=w.cid,src=src,entity=w.entity,net=net,deadline=tonumber(r.expires_at)}
  return towOK('Šlep ruta preuzeta.',{position={x=r.x,y=r.y,z=r.z},id=id})
 end)
end)
local function towMatch(w,id,net)
 local t=towTrucks[id];return t and t.cid==w.cid and t.entity==w.entity and t.net==net
end
lib.callback.register('ub_vehicles:server:towGPS',function(src,net,id)
 return towSerial(src,function()
  local w=towWorker(src,net);if not w or not towMatch(w,id,net) then return towBad()end
  local r=ownTow(w,id,'assigned');if r then return towOK('Lokacija utovara.',{position={x=r.x,y=r.y,z=r.z}})end
  r=ownTow(w,id,'loaded');local g=r and depot()
  if g then return towOK('Lokacija depoa.',{position={x=g.enter_x,y=g.enter_y,z=g.enter_z}})end
  return towBad()
 end)
end)
local function loadScene(src,net,id)
 local w=towWorker(src,net);if not w or not towMatch(w,id,net) or GetEntitySpeed(w.entity)>0.5 then return nil end
 local q=ownTow(w,id,'assigned');if not q then return nil end
 local r,v,f=towTarget(q)
 if not r or not noActivity(r) or towDistance(w.entity,GetEntityCoords(v))>TC.loadRange then return nil end
 local w2=towWorker(src,net);if not w2 or w2.cid~=w.cid or w2.entity~=w.entity or GetEntitySpeed(w.entity)>0.5 then return nil end
 return w,q,r,v,f
end
lib.callback.register('ub_vehicles:server:towLoadBegin',function(src,net,id)
 return towSerial(src,function()
  local w,q,r,v=loadScene(src,net,id);if not w then return towBad('Parkiraj službeni flatbed uz prazno prijavljeno vozilo.')end
  towLoads[id]={cid=w.cid,src=src,truck=w.entity,v=v,at=GetGameTimer()}
  return towOK(nil,{duration=TC.loadSeconds*1000})
 end)
end)
lib.callback.register('ub_vehicles:server:towLoadFinish',function(src,net,id)
 return towSerial(src,function()
  local w,q,r,v,f=loadScene(src,net,id);local l=towLoads[id]
  if not w or not l or l.cid~=w.cid or l.v~=v or l.truck~=w.entity or GetGameTimer()-l.at<TC.loadSeconds*1000 or GetGameTimer()-l.at>(TC.loadSeconds+15)*1000 then return towBad('Utovar nije potvrđen.')end
  towLoads[id]=nil
  local g=depot();if not g or not flushVehicle(r,v,f) then return towBad('Depo ili stanje vozila nije dostupno.')end
  local w2,q2,r2,v2=loadScene(src,net,id);if not w2 or v2~=v or w2.cid~=w.cid or r2.ub_vin~=r.ub_vin then return towBad()end
  local imp=MySQL.insert.await("INSERT INTO ub_vehicle_impounds(vin,citizenid,officer,reason,fee,status) VALUES(?,?,?,?,?,'pending')",{r.ub_vin,r.citizenid,q.officer_cid,q.reason,UBGarage.feeFor(f.entry)})
  if not imp then return towBad()end
  -- noActivity now sees the pending impound; do not repeat it, but revalidate physical/worker identity.
  local w3=towWorker(src,net);local rr,vv=towTarget(q)
  if not w3 or w3.cid~=w.cid or not towMatch(w3,id,net) or not rr or vv~=v or GetEntitySpeed(w3.entity)>0.5 or towDistance(w3.entity,GetEntityCoords(v))>TC.loadRange then
   MySQL.update.await("UPDATE ub_vehicle_impounds SET status='cancelled' WHERE id=? AND status='pending'",{imp});return towBad()
  end
  local t=os.time()
  MySQL.update.await([[UPDATE player_vehicles v JOIN ub_vehicle_impounds i ON i.vin=v.ub_vin AND i.citizenid=v.citizenid
 JOIN ub_police_tows q ON q.vin=v.ub_vin AND q.owner_cid=v.citizenid
 SET v.ub_impound_id=i.id,v.state=2,i.status='transport',q.status='loaded',q.impound_id=i.id,q.loaded_at=?,q.expires_at=?
 WHERE i.id=? AND i.status='pending' AND q.id=? AND q.status='assigned' AND q.worker_cid=? AND q.expires_at>? AND v.state=0 AND v.stored_garage_id IS NULL AND v.ub_impound_id IS NULL]],{t,t+TC.transportSeconds,imp,id,w.cid,t})
  local state=MySQL.scalar.await('SELECT status FROM ub_vehicle_impounds WHERE id=?',{imp})
  if state~='transport' then
   if state=='pending' then MySQL.update.await("UPDATE ub_vehicle_impounds SET status='cancelled' WHERE id=? AND status='pending'",{imp})end
   return towBad('Utovar nije knjižen.')
  end
  if not removeTracked(r.ub_vin,v) then
   MySQL.update.await("UPDATE ub_police_tows SET status='review' WHERE id=? AND status='loaded'",{id});return towBad('Utovar zahtijeva administrativnu provjeru; nema zarade.')
  end
  if towTrucks[id] then towTrucks[id].deadline=t+TC.transportSeconds end
  return towOK('Vozilo preuzeto. Odvezi flatbed do depoa.',{position={x=g.enter_x,y=g.enter_y,z=g.enter_z}})
 end)
end)
lib.callback.register('ub_vehicles:server:towAbandon',function(src,net,id)
 return towSerial(src,function()
  local w=towWorker(src,net);if not w or not towMatch(w,id,net) or not ownTow(w,id,'assigned') then return towBad('Možeš vratiti samo neutovarenu rutu.')end
  local n=MySQL.update.await([[UPDATE ub_police_tows SET status='open',worker_cid=NULL,worker_slot=NULL,assigned_at=NULL WHERE id=? AND worker_cid=? AND status='assigned' AND expires_at>?]],{id,w.cid,os.time()})
  if n==1 then towTrucks[id]=nil;towLoads[id]=nil;return towOK('Dojava vraćena šlep službi.')end
  return towBad()
 end)
end)
lib.callback.register('ub_vehicles:server:towDeliver',function(src,net,id)
 return towSerial(src,function()
  local w=towWorker(src,net);if not w or not towMatch(w,id,net) then return towBad()end
  local q=ownTow(w,id,'loaded');local g=depot()
  if not q or not g or GetEntitySpeed(w.entity)>0.5 or towDistance(w.entity,vector3(g.enter_x,g.enter_y,g.enter_z))>TC.deliveryRange then return towBad('Zaustavi isti službeni flatbed kod policijskog depoa.')end
  local r=MySQL.single.await('SELECT * FROM player_vehicles WHERE ub_vin=? AND ub_impound_id=? AND state=2',{q.vin,q.impound_id})
  if not r or present(r) then return towBad('Stanje vozila nije potvrđeno.')end
  local w2=towWorker(src,net)
  if not w2 or not towMatch(w2,id,net) or GetEntitySpeed(w2.entity)>0.5 or towDistance(w2.entity,vector3(g.enter_x,g.enter_y,g.enter_z))>TC.deliveryRange then return towBad()end
  MySQL.query.await('CALL ub_police_tow_finish(?,?,?,?,?)',{id,w2.cid,w2.cap,w2.pay,os.time()})
  local result=MySQL.single.await("SELECT reward FROM ub_police_tows WHERE id=? AND worker_cid=? AND status='completed'",{id,w.cid})
  if not result then return towBad('Ishod nije potvrđen. Provjeri listu prije ponavljanja.')end
  towTrucks[id]=nil;towLoads[id]=nil
  for _,s in ipairs(GetPlayers())do local x=tonumber(s);if same(x,q.owner_cid) then notify(x,'Vozilo '..q.plate..' stiglo je u policijski depo. /depo')end end
  return towOK(('Vozilo predato. +$%d za payday.'):format(tonumber(result.reward)),{reward=result.reward})
 end)
end)
-- Recovery: never pay on expiry/restart. Only release transport custody if the actual vehicle is no longer present.
local function towSweep(startup)
 local now=os.time()
 MySQL.update.await([[UPDATE ub_police_tows SET status='expired',active_slot=NULL,worker_slot=NULL,closed_at=? WHERE status IN('open','assigned') AND expires_at<=?]],{now,now})
 if startup then MySQL.update.await([[UPDATE ub_police_tows SET status='open',worker_cid=NULL,worker_slot=NULL,assigned_at=NULL WHERE status='assigned' AND expires_at>?]],{now})end
 for id,t in pairs(towTrucks)do
  if not same(t.src,t.cid) or not DoesEntityExist(t.entity) or (t.deadline and t.deadline<=now) then
   MySQL.update.await([[UPDATE ub_police_tows SET status='open',worker_cid=NULL,worker_slot=NULL,assigned_at=NULL WHERE id=? AND status='assigned' AND worker_cid=? AND expires_at>?]],{id,t.cid,now})
   -- Expedite recovery of loaded custody if the worker lost their session/vehicle.
   MySQL.update.await("UPDATE ub_police_tows SET expires_at=GREATEST(created_at+1,?) WHERE id=? AND status='loaded' AND worker_cid=?",{now,id,t.cid})
   towTrucks[id]=nil;towLoads[id]=nil
  end
 end
 local rows=MySQL.query.await("SELECT id,vin,impound_id,status FROM ub_police_tows WHERE status IN('loaded','review') AND (expires_at<=? OR ?=1)",{now,startup and 1 or 0})
 for _,q in ipairs(rows or {})do
  local r=MySQL.single.await('SELECT * FROM player_vehicles WHERE ub_vin=? AND ub_impound_id=? AND state=2',{q.vin,q.impound_id})
  if r and not present(r) then
   MySQL.update.await([[UPDATE ub_police_tows q JOIN ub_vehicle_impounds i ON i.id=q.impound_id
 SET q.status='expired',q.active_slot=NULL,q.worker_slot=NULL,q.closed_at=?,i.status='held'
 WHERE q.id=? AND q.status IN('loaded','review') AND i.status='transport']],{now,q.id})
   towLoads[q.id]=nil;towTrucks[q.id]=nil
  else MySQL.update.await("UPDATE ub_police_tows SET status='review' WHERE id=? AND status='loaded'",{q.id})end
 end
end
CreateThread(function()
 local startup=true
 while true do
  Wait(10000)
  if not busy then busy=true;local ok,err=pcall(towSweep,startup);busy=false
   if ok then startup=false;towReady=true else print('[UB G6.5 tow recovery] '..tostring(err))end
  end
 end
end)

CreateThread(function()
 while true do Wait(500)
  for id,l in pairs(towLoads)do
   if GetGameTimer()-l.at>(TC.loadSeconds+15)*1000 or not same(l.src,l.cid) or not DoesEntityExist(l.truck) or not DoesEntityExist(l.v) or GetPedInVehicleSeat(l.truck,-1)~=GetPlayerPed(l.src) or GetEntitySpeed(l.truck)>0.5 or GetEntitySpeed(l.v)>0.5 or not emptyVehicle(l.v) or towDistance(l.truck,GetEntityCoords(l.v))>TC.loadRange then towLoads[id]=nil end
  end
 end
end)

-- K5.2: administrative management uses the existing commerce mutex and VIN registry.
local function fleetAdmin(src)
 local ok,cid,ped=pcall(function()return exports.ub_core:FleetAdminIdentity(src)end)
 if ok then return cid,ped end
end
local function fa(ok,msg,extra)local r=extra or {};r.ok=ok;r.message=msg;return r end
local function validFleetId(id)return type(id)=='number' and id%1==0 and id>=1 and id<=2147483647 end
local function adminPoint(src,foot)
 local cid,ped=fleetAdmin(src);if not cid then return end
 if foot and GetVehiclePedIsIn(ped,false)~=0 then return end
 local c=GetEntityCoords(ped)
 if math.abs(c.x)>10000 or math.abs(c.y)>10000 or math.abs(c.z)>3000 then return end
 return {x=c.x,y=c.y,z=c.z,w=GetEntityHeading(ped)%360}
end
local function available(r)
 return r and r.ub_vin and tonumber(r.state)==0 and not r.ub_impound_id and not r.stored_garage_id and noActivity(r) and not towActive(r.ub_vin)
end
local function matching(r,v)
 return v and DoesEntityExist(v) and ownedEntities[r.ub_vin]==v and norm(GetVehicleNumberPlateText(v))==norm(r.plate) and GetEntityModel(v)==GetHashKey(r.vehicle) and GetEntityRoutingBucket(v)==0
end
local function parking(r)
 local x,y,z,w=tonumber(r.park_x),tonumber(r.park_y),tonumber(r.park_z),tonumber(r.park_w) or 0
 if x and y and z and w and math.abs(x)<=10000 and math.abs(y)<=10000 and math.abs(z)<=3000 and w>=0 and w<360 then return {x=x,y=y,z=z,w=w} end
end
local function parkClear(p,v,e,ped)
 if not p then return false end
 local point=vector3(p.x,p.y,p.z);local radius=e.domain=='air' and 14 or 4
 for _,x in ipairs(GetAllVehicles())do if x~=v and DoesEntityExist(x) and GetEntityRoutingBucket(x)==0 and #(GetEntityCoords(x)-point)<radius then return false end end
 for _,id in ipairs(GetPlayers())do local q=GetPlayerPed(tonumber(id));if q~=0 and q~=ped and GetPlayerRoutingBucket(tonumber(id))==0 and GetVehiclePedIsIn(q,false)~=v and #(GetEntityCoords(q)-point)<3 then return false end end
 return true
end
local function movePrivate(r,v,f,p,ped)
 if not matching(r,v) or GetEntitySpeed(v)>0.5 or not parkClear(p,v,f.entry,ped) then return false end
 if ped then
  if GetPedInVehicleSeat(v,-1)~=ped then return false end
  for seat=0,31 do local ok,x=pcall(GetPedInVehicleSeat,v,seat);if ok and x and x~=0 then return false end end
  for _,id in ipairs(GetPlayers())do local x=GetPlayerPed(tonumber(id));if x~=ped and GetVehiclePedIsIn(x,false)==v then return false end end
 elseif not emptyVehicle(v) or GetEntitySpeed(v)>0.5 then return false end
 -- No respawn-by-delete: teleport the SAME entity, preserving all physical damage and tuning.
 SetEntityCoords(v,p.x,p.y,p.z,false,false,false,false);SetEntityHeading(v,p.w)
 local dest=vector3(p.x,p.y,p.z)
 for _=1,15 do
  if not matching(r,v) then return false end
  local actual=GetEntityCoords(v);f.pos=actual;f.tick=GetGameTimer()
  if #(actual-dest)<3 then return true end
  Wait(100)
 end
 return false
end
local function adminRun(src,fn)
 local actor=fleetAdmin(src);if not actor then return fa(false,'Samo glavni admin.')end
 if busy then return fa(false,'Transakcija vozila je u toku.')end
 busy=true
 local ok,r=xpcall(function()return fn(actor)end,debug.traceback)
 busy=false
 if not ok then print('[UB K5.2 fleet] '..tostring(r));return fa(false,'Radnja nije potvrđena; provjeri log.')end
 return r or fa(false,'Radnja nije potvrđena.')
end
local function summaryRow(r)
 local v=ownedEntities[r.ub_vin]
 return {id=tonumber(r.id),model=r.vehicle,plate=r.plate,cid=r.citizenid,slot=r.slot_cmd,park=parking(r),state=tonumber(r.state),stored=r.stored_garage_id~=nil,impound=r.ub_impound_id~=nil,spawned=matching(r,v)==true,occupied=matching(r,v) and not emptyVehicle(v) or false}
end
lib.callback.register('ub_vehicles:server:fleetAdminList',function(src,d)
 local actor=fleetAdmin(src);if not actor or type(d)~='table' then return fa(false,'Nedozvoljeno.')end
 local after=tonumber(d.after) or 0
 if after%1~=0 or after<0 or after>2147483647 then return fa(false,'Neispravan ID.')end
 local search=tostring(d.search or ''):upper()
 if #search>50 or search:find('[^%w%s_-]') then return fa(false,'Neispravna pretraga.')end
 local q,params
 if search=='' then q='SELECT * FROM player_vehicles WHERE id>? ORDER BY id LIMIT 31';params={after}
 elseif tonumber(search) and validFleetId(tonumber(search)) then q='SELECT * FROM player_vehicles WHERE id=?';params={tonumber(search)}
 else q='SELECT * FROM player_vehicles WHERE (ub_plate_key=? OR citizenid=?) AND id>? ORDER BY id LIMIT 31';params={norm(search),search,after} end
 local rows=MySQL.query.await(q,params);if type(rows)~='table' or fleetAdmin(src)~=actor then return fa(false,'Baza ili sesija nije dostupna.')end
 local out={};for i=1,math.min(30,#rows)do out[#out+1]=summaryRow(rows[i])end
 return fa(true,nil,{rows=out,nextId=#rows>30 and tonumber(rows[30].id) or nil})
end)
-- Deletion is permanent ownership removal, not an economy sale. Refuse if any cargo
-- is loaded or storage cannot be verified on this installation.
local function cargoEmpty(r)
 local columns=MySQL.scalar.await("SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='player_vehicles' AND COLUMN_NAME IN ('trunk','glovebox')")
 if tonumber(columns)~=2 then return false end
 local row=MySQL.single.await("SELECT COALESCE(trunk,'[]') AS trunk,COALESCE(glovebox,'[]') AS glovebox FROM player_vehicles WHERE id=?",{r.id})
 if not row then return false end
 for _,k in ipairs({'trunk','glovebox'})do
  local ok,items=pcall(json.decode,row[k]);if not ok or type(items)~='table' or next(items) then return false end
  for _,key in ipairs({k..r.plate,k..norm(r.plate)})do
   local success,inventory=pcall(function()return exports.ox_inventory:GetInventory(key)end)
   if not success or inventory and (inventory.open or next(inventory.items or {})) then return false end
  end
 end
 return true
end
lib.callback.register('ub_vehicles:server:fleetAdminAction',function(src,d)
 if type(d)~='table' or not validFleetId(d.id) or type(d.cid)~='string' or #d.cid>50 or type(d.plate)~='string' or #d.plate>12 or type(d.reason)~='string' or #d.reason<3 or #d.reason>180 or d.reason:find('[<>%c]') then return fa(false,'Neispravan zahtjev.')end
 return adminRun(src,function(actor)
  local r=MySQL.single.await('SELECT * FROM player_vehicles WHERE id=? AND plate=? AND citizenid=?',{d.id,d.plate,d.cid})
  if not available(r) or fleetAdmin(src)~=actor then return fa(false,'Vozilo je u garaži, depou, transakciji ili više ne postoji.')end
  local v=ownedEntities[r.ub_vin];local e=exports.ub_vehicles:GetVehicleCatalogEntry(r.vehicle)
  if not e then return fa(false,'Model nije u katalogu.')end
  local live=matching(r,v)
  if not live and present(r) then return fa(false,'Nepotvrđeni ili dupli entitet na mapi.')end
  if d.action=='drive' then
   if not live then
    local p=parking(r)
    if not p or not parkClear(p,nil,e) then return fa(false,'Parking nije slobodan.')end
    v=spawnRow(src,r,e,p.x,p.y,p.z,p.w)
   end
   if not v or not emptyVehicle(v) or fleetAdmin(src)~=actor then return fa(false,'Vozilo nije slobodno.')end
   return fa(exports.ub_core:GrantFleetAdminDrive(src,v,false)==true,'Zahtjev za privremeni pristup.')
  elseif d.action=='park' then
   local p=adminPoint(src,false);local _,ped=fleetAdmin(src)
   local inCar=ped and GetVehiclePedIsIn(ped,false)
   if inCar and inCar~=0 and (not live or inCar~=v or GetPedInVehicleSeat(v,-1)~=ped or GetEntitySpeed(v)>0.5) then return fa(false,'Parkiraj odabrano vozilo ili stani pješke na mjesto.')end
   if live and (GetEntitySpeed(v)>0.5 or inCar~=v and not emptyVehicle(v)) or not parkClear(p,live and v or nil,e,ped) then return fa(false,'Parking ili vozilo je zauzeto.')end
   if live and not flushVehicle(r,v,fuelSessions[r.ub_vin]) then return fa(false,'Stanje vozila nije sačuvano.')end
   if fleetAdmin(src)~=actor then return fa(false,'Sesija promijenjena.')end
   local n=MySQL.update.await('UPDATE player_vehicles SET park_x=?,park_y=?,park_z=?,park_w=? WHERE id=? AND ub_vin=? AND citizenid=? AND state=0 AND stored_garage_id IS NULL AND ub_impound_id IS NULL',{p.x,p.y,p.z,p.w,r.id,r.ub_vin,r.citizenid})
   if n==nil then return fa(false,'Parking nije potvrđen.')end
   print(('[UB Fleet] %s park private #%d: %s'):format(actor,r.id,d.reason));return fa(true,'Novi početni parking sačuvan.')
  elseif d.action=='delete' and d.confirm==r.plate then
   if live and (not emptyVehicle(v) or GetEntitySpeed(v)>0.5) then return fa(false,'Prvo isprazni i zaustavi vozilo.')end
   if not cargoEmpty(r) or fleetAdmin(src)~=actor then return fa(false,'Gepek/pretinac nisu prazni ili skladište nije potvrđeno.')end
   if live then
    if not flushVehicle(r,v,fuelSessions[r.ub_vin]) or not emptyVehicle(v) or not removeTracked(r.ub_vin,v) then return fa(false,'Vozilo nije sigurno uklonjeno.')end
   end
   if present(r) or fleetAdmin(src)~=actor or not cargoEmpty(r) then return fa(false,'Stanje se promijenilo.')end
   print(('[UB Fleet] %s delete private #%d %s %s: %s'):format(actor,r.id,r.plate,r.citizenid,d.reason))
   local n=MySQL.update.await('DELETE FROM player_vehicles WHERE id=? AND ub_vin=? AND citizenid=? AND state=0 AND stored_garage_id IS NULL AND ub_impound_id IS NULL',{r.id,r.ub_vin,r.citizenid})
   return fa(n==1,n==1 and 'Vozilo trajno obrisano iz vlasništva; bez isplate.' or 'Brisanje nije potvrđeno.')
  end
  return fa(false,'Nepoznata radnja.')
 end)
end)
lib.callback.register('ub_vehicles:server:fleetAdminAdd',function(src,d)
 if type(d)~='table' or not validFleetId(d.owner) or type(d.model)~='string' or #d.model>32 or type(d.reason)~='string' or #d.reason<3 or #d.reason>180 or d.reason:find('[<>%c]') then return fa(false,'Neispravan zahtjev.')end
 return adminRun(src,function(actor)
  local target=player(d.owner);local e=exports.ub_vehicles:GetVehicleCatalogEntry(d.model);local p=adminPoint(src,true)
  if not target or not e or not p then return fa(false,'Igrač mora biti online, model odobren, admin pješke.')end
  local data=target.PlayerData;local cid=data.citizenid
  if unresolved(cid) then return fa(false,'Igrač ima neriješenu transakciju.')end
  local sl=slot(target,e)
  if not sl then return fa(false,'Igrač nema slobodan slot za tu kategoriju.')end
  local plate
  for i=1,30 do local candidate=('UA%06d'):format(math.random(0,999999));if not MySQL.scalar.await('SELECT id FROM player_vehicles WHERE ub_plate_key=?',{candidate})then plate=candidate;break end end
  if not plate or not same(d.owner,cid) or fleetAdmin(src)~=actor or not parkClear(p,nil,e,GetPlayerPed(src)) then return fa(false,'Parking ili sesija nisu dostupni.')end
  local id=MySQL.insert.await([[INSERT INTO player_vehicles (license,citizenid,vehicle,hash,mods,plate,state,slot_cmd,buy_price,alarm_on,park_x,park_y,park_z,park_w,engine_health,body_health) VALUES (?,?,?,?,?,?,0,?,?,1,?,?,?,?,1000,1000)]],{data.license,cid,e.model,GetHashKey(e.model),'{}',plate,sl,0,p.x,p.y,p.z,p.w})
  if not id then return fa(false,'Upis nije potvrđen.')end
  print(('[UB Fleet] %s add private #%d to %s: %s'):format(actor,id,cid,d.reason))
  -- No free state buyback profit: admin-issued vehicle has buy_price=0.
  return fa(true,('Vozilo #%d (%s) dodijeljeno. Preuzimanje /%s.'):format(id,plate,sl),{id=id})
 end)
end)
exports('AdminOwnedCurrent',function(src,v,action)
 if GetInvokingResource()~='ub_core' then return fa(false,'Nedozvoljeno.')end
 return adminRun(src,function(actor)
  local _,ped=fleetAdmin(src)
  if not ped or GetPedInVehicleSeat(v,-1)~=ped then return fa(false,'Moraš voziti vozilo.')end
  local r,f
  for vin,entity in pairs(ownedEntities)do if entity==v then r=MySQL.single.await('SELECT * FROM player_vehicles WHERE ub_vin=?',{vin});f=fuelSessions[vin];break end end
  if not f or not available(r) or not matching(r,v) or fleetAdmin(src)~=actor or GetPedInVehicleSeat(v,-1)~=ped then return fa(false,'Vozilo nije dostupno.')end
  if action=='reset' then
   if not flushVehicle(r,v,f) or not movePrivate(r,v,f,parking(r),ped) then return fa(false,'Parking zauzet ili stanje nije potvrđeno.')end
   return fa(true,'Vraćen na parking bez popravke.')
  elseif action=='repair' then
   if not exports.ub_core:FleetRepairPhysical(src,v) then return fa(false,'Server nije potvrdio fizičku popravku.')end
   local eh,bh=health(v)
   if not eh or eh<999 or bh<999 or not matching(r,v) or fleetAdmin(src)~=actor or GetPedInVehicleSeat(v,-1)~=ped then return fa(false,'Fizička popravka nije potvrđena; stanje baze nije uvećano.')end
   local m=f.maintenance
   local n=MySQL.update.await([[UPDATE player_vehicles SET engine_health=1000,body_health=1000,ub_mechanical_fault=0,ub_tyre_mask=0,ub_window_mask=0,ub_service_km=?,ub_service_revision=ub_service_revision+1 WHERE id=? AND ub_vin=?]],{m.km,r.id,r.ub_vin})
   if n~=1 then return fa(false,'Popravka nije potvrđena u bazi.')end
   m.last=m.km;m.fault=false;m.repairTyres=m.tyres;m.repairWindows=m.windows;m.tyres=0;m.windows=0;m.revision=m.revision+1;m.skipUntil=GetGameTimer()+5000;publishMaintenance(v,f)
   print(('[UB Fleet] %s repaired private #%d'):format(actor,r.id))
   return fa(true,'Vozilo popravljeno; gorivo i tuning nepromijenjeni.')
  end
  return fa(false,'Nepoznata radnja.')
 end)
end)
exports('AdminResetOwned',function(src,actor)
 if GetInvokingResource()~='ub_core' or fleetAdmin(src)~=actor then return end
 -- Keyset pages; process one row under the normal vehicle mutex, release between rows.
 local result={reset=0,skipped=0};local cursor=0
 while fleetAdmin(src)==actor do
  local rows=MySQL.query.await('SELECT id FROM player_vehicles WHERE id>? AND state=0 AND stored_garage_id IS NULL AND ub_impound_id IS NULL ORDER BY id LIMIT 50',{cursor})
  if type(rows)~='table' then return end
  if #rows==0 then break end
  for _,idrow in ipairs(rows)do
   cursor=tonumber(idrow.id)
   if fleetAdmin(src)~=actor then return result end
   for _=1,30 do if not busy then break end;Wait(100)end
   local r=adminRun(src,function(a)
    if a~=actor then return fa(false)end
    local row=MySQL.single.await('SELECT * FROM player_vehicles WHERE id=?',{cursor})
    if not available(row) then return fa(false)end
    local e=exports.ub_vehicles:GetVehicleCatalogEntry(row.vehicle);local p=parking(row)
    if not e or not p then return fa(false)end
    local v=ownedEntities[row.ub_vin]
    if matching(row,v) then
     local f=fuelSessions[row.ub_vin]
     if not f or not emptyVehicle(v) or GetEntitySpeed(v)>0.5 or exports.ub_core:FleetAdminDriver(v)>0 or not parkClear(p,v,e) or not flushVehicle(row,v,f) or fleetAdmin(src)~=actor then return fa(false)end
     return fa(movePrivate(row,v,f,p,nil))
    end
    if present(row) or not parkClear(p,nil,e) or fleetAdmin(src)~=actor then return fa(false)end
    -- Only missing outside vehicles: restore recorded health, fuel, tuning and wear.
    local spawned=spawnRow(src,row,e,p.x,p.y,p.z,p.w)
    return fa(spawned~=nil)
   end)
   if r.ok then result.reset=result.reset+1 else result.skipped=result.skipped+1 end
   Wait(20)
  end
 end
 return result
end)
