-- G4: the registry/SQL owns authorization; world entities and inventory operations are tracked separately.
local C,A=UBOrgConfig,UBOrgAssets
local inv=exports.ox_inventory
local fleet,loansBusy,uniforms={}, {}, {}
local fleetReady,adminBusy,hookReady=false,false,false
local serial=0
local boot=tostring(os.time())..':'..tostring(math.random(1,99999999))
local function player(s)local p=exports.qbx_core:GetPlayer(s);return p and p.PlayerData end
local function cid(s)local p=player(s);return p and p.citizenid end
local function fail(m)return {ok=false,message=m or 'Radnja nije potvrđena; osvježi meni.'}end
local function ok(m)return {ok=true,message=m}end
local function safe(fn)
 local good,r=pcall(fn);if not good then print('[UB G4] '..tostring(r));return fail('Radnja nije potvrđena. Provjeri evidenciju.') end;return r
end
local function lock(t,k,fn)
 if t[k] then return fail('Radnja je već u toku.') end
 t[k]=true;local r=safe(fn);t[k]=nil;return r
end
local function alive(s)
 local p=GetPlayerPed(s);return p~=0 and GetPlayerRoutingBucket(s)==0 and GetEntityHealth(p)>0 and p or nil
end
local function dist(p,q)local x,y,z=p.x-q.x,p.y-q.y,p.z-q.z;return math.sqrt(x*x+y*y+z*z)end
local function near(s,p,r)
 local ped=alive(s);return ped and p and GetVehiclePedIsIn(ped,false)==0 and dist(GetEntityCoords(ped),p)<=r
end
local function mapPos(s)
 local ped=alive(s);if not ped or GetVehiclePedIsIn(ped,false)~=0 then return end
 local p=GetEntityCoords(ped)
 if not p or math.abs(p.x)>10000 or math.abs(p.y)>10000 or math.abs(p.z)>3000 then return end
 return {x=p.x,y=p.y,z=p.z,w=GetEntityHeading(ped)%360}
end
local function row(id)return MySQL.single.await('SELECT * FROM ub_organizations WHERE id=?',{id})end
local function point(id,kind)return MySQL.single.await('SELECT * FROM ub_org_asset_points WHERE org_id=? AND kind=?',{id,kind})end
local function member(s,actor)
 if cid(s)~=actor then return nil,false end
 local o,read=UBOrganizationForCid(actor)
 if not read or cid(s)~=actor then return nil,false end
 if o and tonumber(o.enabled)==1 then return o,true end
 return nil,true
end
local function permitted(o,rank,bit)return o and tonumber(o.rank_no) and tonumber(rank) and tonumber(o.rank_no)>=tonumber(rank) and (not bit or ((tonumber(o.permissions) or 0)&bit)==bit) end
local function vehicleAllowed(o,model,minRank,mask)
 return o and A.vehicleRankAllowed(o.kind,model,tonumber(o.rank_no),tonumber(o.permissions) or 0,minRank,mask)
end
local function admin(s,actor,id)
 local o=row(id);local role=UBOrganizationAuthorityRole(s,o,actor);return role and o or nil,role
end
local function sameRevision(o,r)return o and tonumber(o.revision)==r end
local function call(q,p)local r=MySQL.query.await(q,p);return r~=nil and r~=false end
local function modelName(s)
 local ped=alive(s);if not ped then return end
 local m=GetEntityModel(ped)
 if m==joaat('mp_m_freemode_01') then return 'male' elseif m==joaat('mp_f_freemode_01') then return 'female' end
end
local function vehicleConfigScope(src,actor,id)
 local o=row(id)
 if not o then return end
 local role=UBOrganizationAuthorityRole(src,o,actor)
 if role then return o,role end
 local m=member(src,actor)
 if m and tonumber(m.id)==id and tonumber(m.rank_no)==10 and tonumber(m.revision)==tonumber(o.revision) then return o,4 end
end
lib.callback.register('ub_core:server:orgVehicleAccessView',function(src,id)
 local actor=cid(src);if not actor then return fail() end
 return safe(function()
  if id==nil then local m=member(src,actor);id=m and tonumber(m.id) end
  if not C.int(id,1,2147483647) then return fail('Nema organizacije.') end
  local o,role=vehicleConfigScope(src,actor,id)
  if not o then return fail('Samo lider ili nadležna osoba.') end
  local ranks=MySQL.query.await('SELECT rank_no,label,permissions FROM ub_org_ranks WHERE org_id=? ORDER BY rank_no',{id})
  local models=MySQL.query.await('SELECT model,quantity,min_rank,rank_mask FROM ub_org_vehicles_config WHERE org_id=? ORDER BY model',{id})
  local latest,r=vehicleConfigScope(src,actor,id)
  if not ranks or not models or r~=role or not sameRevision(latest,tonumber(o.revision)) then return fail('Stanje se promijenilo.') end
  for _,v in ipairs(models) do v.policyFloor=o.kind=='police' and A.policeFloor(v.model) or nil end
  return {ok=true,org={id=id,label=o.label,kind=o.kind,revision=tonumber(o.revision)},ranks=ranks,models=models}
 end)
end)
lib.callback.register('ub_core:server:orgVehicleAccessSet',function(src,d)
 local actor=cid(src)
 if not actor or type(d)~='table' or not C.int(d.id,1,2147483647) or not C.int(d.revision,1,9007199254740991) or not C.key(d.model,32) or not C.int(d.mask,0,1023) or type(d.reset)~='boolean' then return fail() end
 if adminBusy then return fail('Druga izmjena u toku.') end
 adminBusy=true
 local result=safe(function()
  local o,role=vehicleConfigScope(src,actor,d.id)
  if not sameRevision(o,d.revision) or o.kind=='police' or not A.modelAllowed(o.kind,d.model) then return fail('Nema ovlaštenja, stari prikaz ili MUP automatska politika.') end
  local ranks=MySQL.query.await('SELECT rank_no,label,permissions FROM ub_org_ranks WHERE org_id=? ORDER BY rank_no',{d.id})
  if not ranks then return fail() end
  local valid=0;for _,r in ipairs(ranks) do local n=tonumber(r.rank_no);if C.int(n,1,10) then valid=valid | (1 << (n-1)) end end
  if (d.mask & valid)~=d.mask and not d.reset then return fail('Nepostojeći čin.') end
  local newest,newRole=vehicleConfigScope(src,actor,d.id)
  if role~=newRole or not sameRevision(newest,d.revision) then return fail('Nadležnost promijenjena.') end
  return call('CALL ub_org_vehicle_rank_set(?,?,?,?,?,?,?)',{actor,d.id,d.revision,d.model,d.mask,d.reset and 1 or 0,role}) and ok('Pristup vozilu sačuvan.') or fail()
 end)
 adminBusy=false;return result
end)
lib.callback.register('ub_core:server:orgAssetAdminView',function(src,id)
 local actor=cid(src);if not actor or not C.int(id,1,2147483647) then return fail() end
 return safe(function()
  local o,role=admin(src,actor,id);if not o then return fail('Nemaš nadležnost.') end
  local slots=MySQL.query.await('SELECT * FROM ub_org_vehicle_slots WHERE org_id=? ORDER BY model,slot_no',{id})
  local points=MySQL.query.await('SELECT * FROM ub_org_asset_points WHERE org_id=?',{id})
  local ranks=MySQL.query.await('SELECT rank_no,label FROM ub_org_ranks WHERE org_id=? ORDER BY rank_no',{id})
  local templates=MySQL.query.await('SELECT model,quantity,min_rank FROM ub_org_vehicles_config WHERE org_id=? ORDER BY model',{id})
  local gear=MySQL.query.await('SELECT * FROM ub_org_equipment_config WHERE org_id=? ORDER BY item_name',{id})
  local clothes=MySQL.query.await('SELECT id,label,model,min_rank FROM ub_org_uniforms WHERE org_id=? ORDER BY label',{id})
  local loans=MySQL.query.await("SELECT id,citizenid,item_name,status,created_at FROM ub_org_equipment_loans WHERE org_id=? ORDER BY (status IN('pending','returning','review')) DESC,id DESC LIMIT 50",{id})
  local newer,nr=admin(src,actor,id)
  if not slots or not points or not ranks or not templates or not gear or not clothes or not loans or nr~=role or not sameRevision(newer,tonumber(o.revision)) then return fail('Stanje se promijenilo.') end
  return {ok=true,org={id=id,label=o.label,kind=o.kind,revision=tonumber(o.revision)},slots=slots,points=points,ranks=ranks,templates=templates,gear=gear,uniforms=clothes,loans=loans}
 end)
end)
lib.callback.register('ub_core:server:orgAssetAdminAction',function(src,d)
 local actor=cid(src)
 if not actor or type(d)~='table' or not C.int(d.id,1,2147483647) or not C.int(d.revision,1,9007199254740991) then return fail() end
 if adminBusy then return fail('Druga izmjena je u toku.') end
 adminBusy=true
 local result=safe(function()
  local o,role=admin(src,actor,d.id);if not sameRevision(o,d.revision) then return fail('Nema nadležnosti ili stari prikaz.') end
  local function post(q,p)
   local latest,newRole=admin(src,actor,d.id)
   if newRole~=role or not sameRevision(latest,d.revision) then return fail('Nadležnost ili stanje izmijenjeni.') end
   return call(q,p) and ok('Konfiguracija sačuvana.') or fail()
  end
  if d.action=='map' then
   if d.kind~='vehicle' and d.kind~='equipment' and d.kind~='uniform' then return fail() end
   local model,slot='',0
   if d.kind=='vehicle' then
    if not A.modelAllowed(o.kind,d.model) or not C.int(d.slot,1,A.maxSlots) then return fail('Vozilo ili parking mjesto nije dozvoljeno.') end
    model,slot=d.model,d.slot
   end
   local p=mapPos(src);if not p then return fail('Mapiraj pješke u glavnom svijetu.') end
   return post('CALL ub_org_asset_map(?,?,?,?,?,?,?,?,?,?)',{actor,d.id,d.revision,d.kind,model,slot,p.x,p.y,p.z,p.w})
  elseif d.action=='slot_remove' and C.int(d.slotId,1,A.maxSlotId) then
   return post('CALL ub_org_slot_remove(?,?,?,?)',{actor,d.id,d.revision,d.slotId})
  elseif d.action=='uniform_remove' and C.int(d.uniformId,1,2147483647) then
   return post('CALL ub_org_uniform_set(?,?,?,?,?,?,?,?,?)',{actor,d.id,d.revision,d.uniformId,'','male',1,'{}',1})
  elseif d.action=='uniform_save' then
   local appearance=A.uniformData(d.appearance);local m=modelName(src)
   if not appearance or not m or m~=d.model or not C.text(d.label,1,60) or not C.int(d.rank,1,10) or not C.int(d.uniformId,0,2147483647) then return fail('Neispravan freemode model, čin ili odjeća.') end
   return post('CALL ub_org_uniform_set(?,?,?,?,?,?,?,?,?)',{actor,d.id,d.revision,d.uniformId,d.label,m,d.rank,json.encode(appearance),0})
  end
  return fail('Nepoznata radnja.')
 end)
 adminBusy=false;return result
end)
-- Stable server-owned fleet, no adoption of arbitrary state-bag-tagged client entities.
local function exists(v)return v and v~=0 and DoesEntityExist(v) end
local function owned(slot)
 local v=slot.entity
 return exists(v) and slot.netId~=nil and NetworkGetNetworkIdFromEntity(v)==slot.netId and GetEntityModel(v)==joaat(slot.model)
end
local function occupied(v)
 if not exists(v) then return false end
 for seat=-1,15 do local good,p=pcall(GetPedInVehicleSeat,v,seat);if good and p and p~=0 then return true end end
 for _,s in ipairs(GetPlayers()) do if GetVehiclePedIsIn(GetPlayerPed(tonumber(s)),false)==v then return true end end
 return false
end
local function plate(slot)return ('UO%06d'):format(slot.id) end
local function normalized(s)return tostring(s or ''):upper():gsub('%s+','') end
local function vehicleAudit(slot,actor,action,reason)
 local good,id=pcall(function()return MySQL.insert.await('INSERT INTO ub_org_audit(org_id,actor,action,detail) VALUES(?,?,?,?)',{slot.orgId,actor,action,plate(slot)..' / '..(reason or '')})end)
 if not good or not tonumber(id) or tonumber(id)<1 then print('[UB G4 vehicle audit] '..action..' '..plate(slot)..' '..actor);return false end
 return true
end
local function license(s,actor,model)
 local def=A.models[model]
 if not def then return false end
 local good,res=pcall(function()return exports.ub_autoskola:HasLicense(actor,def.license) and exports.ub_documents:HasPhysicalDocument(s,'driving') end)
 if not good or cid(s)~=actor then return false,false end
 return res==true,true
end
local function unlock(v,yes)pcall(SetVehicleDoorsLocked,v,yes and 1 or 2)end
local function publish(slot)
 if not owned(slot) then return end
 local state=Entity(slot.entity).state
 local driver=UBFleetAdminDriver and UBFleetAdminDriver(slot.entity) or 0
 if driver==0 then driver=slot.borrower and slot.borrower.src or slot.ransom and slot.ransom.stage=='drive' and slot.ransom.src or 0 end
 if state.ubServiceVehicle~=true then state:set('ubServiceVehicle',true,true) end
 if state.ubOrgFleet~=slot.id then state:set('ubOrgFleet',slot.id,true) end
 if state.ubServiceDriver~=driver then state:set('ubServiceDriver',driver,true) end
end
exports('IsOrganizationServiceVehicle',function(v)
 for _,s in pairs(fleet) do if s.entity==v and owned(s) then return true end end;return false
end)
local function release(slot)
 local user=slot.borrower
 if user and cid(user.src)==user.cid and owned(slot) then
  pcall(function() exports.qbx_vehiclekeys:RemoveKeys(user.src,slot.entity) end)
 end
 slot.borrower=nil
 if owned(slot) then publish(slot);unlock(slot.entity,false);if user then TriggerClientEvent('ub_core:client:serviceVehiclePermit',user.src,slot.netId,false) end end
end
local function erase(slot)
 if slot.borrower or slot.ransom then return false end
 if owned(slot) then
  if occupied(slot.entity) or UBFleetAdminDriver and UBFleetAdminDriver(slot.entity)>0 then return false end
  DeleteEntity(slot.entity);if owned(slot) then return false end
 end
 slot.entity=nil;slot.netId=nil;return true
end
local function spawn(slot)
 if not fleetReady or slot.retiring or not C.int(slot.id,1,A.maxSlotId) then return false end
 local p=slot.pos;local def=A.models[slot.model]
 if not def then return false end
 if MySQL.scalar.await('SELECT id FROM player_vehicles WHERE ub_plate_key=? LIMIT 1',{plate(slot)}) then return false end
 for _,v in ipairs(GetAllVehicles()) do
  if exists(v) and (normalized(GetVehicleNumberPlateText(v))==plate(slot) or GetEntityRoutingBucket(v)==0 and dist(GetEntityCoords(v),p)<A.spawnRadius) then return false end
 end
 local v=CreateVehicleServerSetter(joaat(slot.model),def.kind,p.x,p.y,p.z,p.w)
 if not v or v==0 then return false end
 for _=1,10 do
  if exists(v) and NetworkGetNetworkIdFromEntity(v)~=0 and GetEntityModel(v)==joaat(slot.model) then break end
  Wait(50)
 end
 if not exists(v) then return false end
 slot.entity=v;slot.netId=NetworkGetNetworkIdFromEntity(v)
 if not slot.netId or slot.netId==0 or GetEntityModel(v)~=joaat(slot.model) then DeleteEntity(v);slot.entity=nil;slot.netId=nil;return false end
 SetEntityRoutingBucket(v,0);SetEntityOrphanMode(v,2);SetVehicleNumberPlateText(v,plate(slot))
 Entity(v).state:set('fuel',100.0,true);Entity(v).state:set('ubOrgFleet',slot.id,true);Entity(v).state:set('ubOrgId',slot.orgId,true)
 publish(slot);unlock(v,false)
 return true
end
local function match(slot,r)
 return slot.orgId==tonumber(r.org_id) and slot.model==r.model and dist(slot.pos,r)<0.01 and math.abs(slot.pos.w-r.w)<0.01
end
local function allowedRows()
 return MySQL.query.await([[SELECT s.*,o.kind,v.min_rank,v.rank_mask FROM ub_org_vehicle_slots s JOIN ub_org_vehicles_config v ON v.org_id=s.org_id AND v.model=s.model JOIN ub_organizations o ON o.id=s.org_id WHERE o.enabled=1 AND s.slot_no<=v.quantity ORDER BY s.id LIMIT 1000]])
end
local function refreshFleet(reset)
 if GetConvarInt('ub_org_fleet_enabled',0)~=1 then
  fleetReady=false
  for id,s in pairs(fleet) do s.retiring=true;if erase(s) then fleet[id]=nil end end
  return
 end
 local rows=allowedRows();if type(rows)~='table' then fleetReady=false;return end
 local want,count={},0
 for _,r in ipairs(rows) do
  local id=tonumber(r.id)
  if count<A.maxFleet and C.int(id,1,A.maxSlotId) and A.modelAllowed(r.kind,r.model) then want[id]=r;count=count+1 end
 end
 fleetReady=true
 for id,s in pairs(fleet) do
  local r=want[id]
  if not r or not match(s,r) then s.retiring=true else s.minRank=tonumber(r.min_rank);s.rankMask=tonumber(r.rank_mask) end
  if not owned(s) then if s.borrower then vehicleAudit(s,s.borrower.cid,'vehicle_revoke','entity lost') end;release(s);s.entity=nil;s.netId=nil end
  if s.borrower then
   local u=s.borrower;local o,read=member(u.src,u.cid);local licensed,licenseRead=license(u.src,u.cid,s.model)
   if cid(u.src)~=u.cid or not alive(u.src) or read and (not o or not r or tonumber(o.id)~=s.orgId or not vehicleAllowed(o,s.model,r and r.min_rank or s.minRank,r and r.rank_mask) or licenseRead and not licensed) then vehicleAudit(s,u.cid,'vehicle_revoke','membership/license/config');release(s) end
  end
  if s.retiring then
   if erase(s) then fleet[id]=nil end
  elseif s.returning then if erase(s) then s.returning=nil end
  elseif reset then erase(s) end
 end
 local spawned=0
 for id,r in pairs(want) do
  local s=fleet[id]
  if not s then
   s={id=id,orgId=tonumber(r.org_id),model=r.model,minRank=tonumber(r.min_rank),rankMask=tonumber(r.rank_mask),pos={x=r.x,y=r.y,z=r.z,w=r.w}}
   fleet[id]=s
  end
  if not owned(s) and not s.retiring and not s.ransom and spawned<10 then if spawn(s) then spawned=spawned+1 end end
 end
end
local function withFleet(fn)
 if not fleetReady then return fail('Flota još nije dostupna.') end
 return safe(fn)
end
local vehicleBusy=false
lib.callback.register('ub_core:server:orgVehicleClaim',function(src,id)
 local actor=cid(src);if not actor or not C.int(id,1,A.maxSlotId) or vehicleBusy then return fail() end
 vehicleBusy=true
 local result=withFleet(function()
  local s=fleet[id];if not s or s.retiring or s.borrower or s.ransom or s.returning or not owned(s) or UBFleetAdminDriver and UBFleetAdminDriver(s.entity)>0 or occupied(s.entity) or not near(src,s.pos,A.claimRadius) or dist(GetEntityCoords(s.entity),s.pos)>A.claimRadius then return fail('Vozilo nije dostupno na parkingu.') end
  local o=member(src,actor)
  if not o or tonumber(o.id)~=s.orgId or not vehicleAllowed(o,s.model,s.minRank,s.rankMask) then return fail('Nedovoljan čin ili članstvo.') end
  for _,v in pairs(fleet) do if v.borrower and v.borrower.cid==actor then return fail('Prvo razduži postojeće vozilo.') end end
  if not license(src,actor,s.model) then return fail('Potrebna kategorija '..A.models[s.model].license..' i fizička vozačka.') end
  local current=MySQL.single.await([[SELECT s.*,v.min_rank,v.rank_mask,o.kind,o.enabled FROM ub_org_vehicle_slots s JOIN ub_org_vehicles_config v ON v.org_id=s.org_id AND v.model=s.model JOIN ub_organizations o ON o.id=s.org_id WHERE s.id=? AND s.slot_no<=v.quantity]],{id})
  local latest=member(src,actor)
  if not current or tonumber(current.enabled)~=1 or not match(s,current) or not latest or tonumber(latest.id)~=s.orgId or not vehicleAllowed(latest,s.model,current.min_rank,current.rank_mask) or fleet[id]~=s or not fleetReady or s.retiring or s.borrower or s.ransom or s.returning or not owned(s) or UBFleetAdminDriver and UBFleetAdminDriver(s.entity)>0 or occupied(s.entity) or not near(src,s.pos,A.claimRadius) or dist(GetEntityCoords(s.entity),s.pos)>A.claimRadius then return fail('Stanje se promijenilo.') end
  s.borrower={src=src,cid=actor};publish(s)
  local good,given=pcall(function()return exports.qbx_vehiclekeys:GiveKeys(src,s.entity)end)
  if not good or given==false or cid(src)~=actor then release(s);return fail('Ključevi nisu potvrđeni.') end
  unlock(s.entity,true)
  if not vehicleAudit(s,actor,'vehicle_claim') then release(s);return fail('Evidencija nije potvrđena; vozilo razduženo.') end
  if cid(src)~=actor or not owned(s) then release(s);return fail('Sesija promijenjena.') end
  TriggerClientEvent('ub_core:client:serviceVehiclePermit',src,s.netId,true)
  return {ok=true,message='Vozilo zaduženo.',netId=s.netId}
 end)
 vehicleBusy=false;return result
end)
lib.callback.register('ub_core:server:orgVehicleReturn',function(src,id)
 local actor=cid(src);if not actor or not C.int(id,1,A.maxSlotId) or vehicleBusy then return fail() end
 vehicleBusy=true
 local result=safe(function()
  local s=fleet[id]
  if not s or not s.borrower or s.borrower.cid~=actor or s.borrower.src~=src or not owned(s) or occupied(s.entity) or not near(src,s.pos,A.returnRadius) or dist(GetEntityCoords(s.entity),s.pos)>A.returnRadius then return fail('Vrati vozilo na njegovo parking mjesto i izađi iz njega.') end
  if not vehicleAudit(s,actor,'vehicle_return_request') then return fail('Evidencija povrata nije potvrđena. Pokušaj kasnije.') end
  if cid(src)~=actor or not s.borrower or s.borrower.cid~=actor or not owned(s) or occupied(s.entity) or not near(src,s.pos,A.returnRadius) or dist(GetEntityCoords(s.entity),s.pos)>A.returnRadius then return fail('Stanje se promijenilo.') end
  release(s);if not vehicleAudit(s,actor,'vehicle_return') then return ok('Vozilo razduženo; završni audit zahtijeva provjeru.') end;return ok('Vozilo razduženo.')
 end)
 vehicleBusy=false;return result
end)
-- Issue and revoke only the registered server entity, never a vehicle id supplied by the client.
CreateThread(function()
 local hour=math.floor(os.time()/3600)
 while true do
  Wait(10000)
  if not vehicleBusy then
   vehicleBusy=true;local h=math.floor(os.time()/3600)
   local success,err=pcall(refreshFleet,h>hour)
   if success then hour=h else fleetReady=false;print('[UB G4 fleet] '..tostring(err)) end
   vehicleBusy=false
  end
 end
end)
CreateThread(function()
 while true do
  Wait(500)
  for _,s in pairs(fleet) do
   if owned(s) then
    publish(s);local adminDriver=UBFleetAdminDriver and UBFleetAdminDriver(s.entity) or 0;if not s.borrower and adminDriver==0 and not (s.ransom and s.ransom.stage=='drive') then unlock(s.entity,false) end
    local d=GetPedInVehicleSeat(s.entity,-1)
    if d and d~=0 then
     local u=s.borrower or s.ransom and s.ransom.stage=='drive' and {src=s.ransom.src,cid=s.ransom.actor};local permittedDriver=u and cid(u.src)==u.cid and GetPlayerPed(u.src)==d
     if not permittedDriver and (adminDriver==0 or GetPlayerPed(adminDriver)~=d) then
      unlock(s.entity,false)
      -- Server RPC attempt plus client notification; no eject-at-speed teleport.
      pcall(SetVehicleEngineOn,s.entity,false,true,true);pcall(TaskLeaveVehicle,d,s.entity,0)
      for _,sid in ipairs(GetPlayers()) do
       local n=tonumber(sid);if GetPlayerPed(n)==d then TriggerClientEvent('ub_core:client:serviceVehicleDenied',n,NetworkGetNetworkIdFromEntity(s.entity));break end
      end
     end
    end
   end
  end
 end
end)
-- Inventory ledger and physical reconciliation. Never retry an ambiguous inventory mutation.
local function itemSlots(src,item)
 local result=inv:Search(src,'slots',item)
 return type(result)=='table' and result or {}
end
local function loanItem(src,r)
 local found
 for _,s in pairs(itemSlots(src,r.item_name)) do
  local m=s.metadata
  if m and tostring(m.ubOrgLoan)==tostring(r.id) and m.ubOrgOwner==r.citizenid and tonumber(m.ubOrgId)==tonumber(r.org_id) and tonumber(s.count)==1 then
   if found then return nil end;found=s
  end
 end
 return found
end
local function step(r,old,new)
 return call('CALL ub_org_loan_step(?,?,?,?)',{r.id,r.citizenid,old,new})
end
local function loanRow(id,actor)
 return MySQL.single.await('SELECT * FROM ub_org_equipment_loans WHERE id=? AND citizenid=?',{id,actor})
end
local function returnLoan(src,actor,r,automatic)
 if r.status~='issued' or cid(src)~=actor then return fail('Zaduženje zahtijeva administratorsku provjeru.') end
 if not automatic and not near(src,point(r.org_id,'equipment'),A.pointRadius) then return fail('Vrati se do skladišta organizacije.') end
 local s=loanItem(src,r)
 if not s then step(r,'issued','review');return fail('Predmet nije pronađen; zaduženje je na provjeri.') end
 if cid(src)~=actor or not step(r,'issued','returning') then return fail() end
 local removed=false
 if cid(src)==actor then
  local good,res=pcall(function()return inv:RemoveItem(src,r.item_name,1,s.metadata,s.slot)end)
  removed=good and res==true and cid(src)==actor and not loanItem(src,r)
 end
 if not step(r,'returning',removed and 'returned' or 'review') or not removed then return fail('Povrat je zaustavljen radi provjere.') end
 return ok('Predmet vraćen u skladište.')
end
local function protectedSlot(s)return type(s)=='table' and type(s.metadata)=='table' and s.metadata.ubOrgLoan~=nil end
local function setupHook()
 if hookReady then return end
 local good,id=pcall(function()return inv:registerHook('swapItems',function(d)
  if not protectedSlot(d.fromSlot) and not protectedSlot(d.toSlot) then return true end
  return cid(d.source)~=nil and d.fromType=='player' and d.toType=='player' and tonumber(d.fromInventory)==d.source and tonumber(d.toInventory)==d.source
 end)end)
 hookReady=good and (type(id)=='number' and id>0 or type(id)=='string' and #id>0)
 if not hookReady then print('[UB G4] Inventory hook unavailable; issuance blocked') end
end
CreateThread(setupHook)
AddEventHandler('onResourceStart',function(n)if n=='ox_inventory' then setupHook() end end)
AddEventHandler('onResourceStop',function(n)if n=='ox_inventory' then hookReady=false end end)
lib.callback.register('ub_core:server:orgEquipmentIssue',function(src,item)
 local actor=cid(src);if not actor or type(item)~='string' or not hookReady then return fail('Skladište nije dostupno.') end
 return lock(loansBusy,actor,function()
  local o=member(src,actor)
  if not o or not A.itemAllowed(o.kind,item) or not inv:Items(item) or not near(src,point(o.id,'equipment'),A.pointRadius) then return fail('Nedozvoljen predmet ili nisi kod skladišta.') end
  local cfg=MySQL.single.await('SELECT quantity,min_rank FROM ub_org_equipment_config WHERE org_id=? AND item_name=?',{o.id,item})
  if not cfg or not permitted(o,cfg.min_rank,C.permissions.equipment) or not inv:CanCarryItem(src,item,1) then return fail('Nedovoljan čin ili nema mjesta u inventaru.') end
  local latest=member(src,actor)
  if not latest or tonumber(latest.id)~=tonumber(o.id) or not permitted(latest,cfg.min_rank,C.permissions.equipment) or not near(src,point(o.id,'equipment'),A.pointRadius) then return fail('Stanje se promijenilo.') end
  if not call('CALL ub_org_loan_begin(?,?,?)',{o.id,actor,item}) then return fail() end
  local r=MySQL.single.await("SELECT * FROM ub_org_equipment_loans WHERE org_id=? AND citizenid=? AND item_name=? AND status='pending' AND active_slot=1",{o.id,actor,item})
  if not r then return fail() end
  local given=false
  local now=member(src,actor)
  local currentCfg=MySQL.single.await('SELECT min_rank FROM ub_org_equipment_config WHERE org_id=? AND item_name=?',{o.id,item})
  if currentCfg and now and tonumber(now.id)==tonumber(o.id) and permitted(now,currentCfg.min_rank,C.permissions.equipment) and near(src,point(o.id,'equipment'),A.pointRadius) and cid(src)==actor then
   local good,res=pcall(function()return inv:AddItem(src,item,1,{ubOrgLoan=tostring(r.id),ubOrgOwner=actor,ubOrgId=tonumber(o.id),description='Službeno zaduženje #'..r.id})end)
   given=good and res==true and cid(src)==actor and loanItem(src,r)~=nil
  end
  if not step(r,'pending',given and 'issued' or 'review') or not given then return fail('Zaduženje zahtijeva provjeru; ne ponavljaj.') end
  return ok('Predmet zadužen.')
 end)
end)
lib.callback.register('ub_core:server:orgEquipmentReturn',function(src,id)
 local actor=cid(src);if not actor or not C.int(id,1,9007199254740991) then return fail() end
 return lock(loansBusy,actor,function()local r=loanRow(id,actor);return r and returnLoan(src,actor,r,false) or fail('Zaduženje nije tvoje.')end)
end)
-- Uniforms: cosmetic only, model-specific, not saved as civilian skin.
lib.callback.register('ub_core:server:orgUniformWear',function(src,id)
 local actor=cid(src);if not actor or not C.int(id,1,2147483647) then return fail() end
 return safe(function()
  local o=member(src,actor)
  if not o or not near(src,point(o.id,'uniform'),A.pointRadius) then return fail('Dođi do garderobe organizacije.') end
  local r=MySQL.single.await('SELECT * FROM ub_org_uniforms WHERE id=? AND org_id=?',{id,o.id})
  if not r or not permitted(o,r.min_rank) or r.model~=modelName(src) then return fail('Odjeća nije dostupna za tvoj model/čin.') end
  local data=A.uniformData(json.decode(r.appearance))
  local latest=member(src,actor)
  if not data or not latest or tonumber(latest.id)~=tonumber(o.id) or not permitted(latest,r.min_rank) or not near(src,point(o.id,'uniform'),A.pointRadius) or modelName(src)~=r.model then return fail('Stanje se promijenilo.') end
  serial=serial+1;local token=boot..':'..serial
  uniforms[src]={cid=actor,org=tonumber(o.id),id=id,token=token,model=r.model}
  return {ok=true,token=token,model=r.model,appearance=data}
 end)
end)
lib.callback.register('ub_core:server:orgUniformRemove',function(src,token)
 local u=uniforms[src]
 if not u or u.cid~=cid(src) or u.token~=token then return fail('Nema aktivne uniforme.') end
 uniforms[src]=nil;return ok('Uniforma razdužena.')
end)
-- Member NUI plus own outstanding loans/vehicle even after leaving an organization.
lib.callback.register('ub_core:server:orgAssetsView',function(src)
 local actor=cid(src);if not actor then return fail() end
 return safe(function()
  local o=member(src,actor);local data={ok=true,vehicles={},loans={},gear={},uniforms={},points={}}
  local l=MySQL.query.await([[SELECT l.id,l.item_name,l.status,l.org_id,o.label,p.x,p.y,p.z FROM ub_org_equipment_loans l JOIN ub_organizations o ON o.id=l.org_id LEFT JOIN ub_org_asset_points p ON p.org_id=l.org_id AND p.kind='equipment' WHERE l.citizenid=? AND l.active_slot=1 ORDER BY l.id]],{actor})
  if not l then return fail() end;data.loans=l
  for _,s in pairs(fleet) do
   local own=s.borrower and s.borrower.cid==actor and s.borrower.src==src
   if own or o and tonumber(o.id)==s.orgId and vehicleAllowed(o,s.model,s.minRank,s.rankMask) and not s.retiring then
    data.vehicles[#data.vehicles+1]={id=s.id,model=s.model,plate=plate(s),pos=s.pos,own=own==true,available=fleetReady and not s.retiring and not s.borrower and not s.ransom and not s.returning and owned(s) and not occupied(s.entity) or false}
   end
  end
  if o then
   data.label=o.label
   data.points=MySQL.query.await('SELECT * FROM ub_org_asset_points WHERE org_id=?',{o.id}) or {}
   local gear=MySQL.query.await([[SELECT e.item_name,e.min_rank,e.quantity,(SELECT COUNT(*) FROM ub_org_equipment_loans l WHERE l.org_id=e.org_id AND l.item_name=e.item_name AND l.active_slot=1) AS used FROM ub_org_equipment_config e WHERE e.org_id=?]],{o.id}) or {}
   for _,g in ipairs(gear) do if permitted(o,g.min_rank,C.permissions.equipment) and A.itemAllowed(o.kind,g.item_name) and inv:Items(g.item_name) then data.gear[#data.gear+1]=g end end
   data.uniforms=MySQL.query.await('SELECT id,label,model,min_rank FROM ub_org_uniforms WHERE org_id=? AND min_rank<=? AND model=?',{o.id,tonumber(o.rank_no),modelName(src) or 'none'}) or {}
   local newer=member(src,actor)
   if not newer or tonumber(newer.id)~=tonumber(o.id) or tonumber(newer.revision)~=tonumber(o.revision) then return fail('Članstvo promijenjeno.') end
  end
  if cid(src)~=actor then return fail('Sesija promijenjena.') end
  return data
 end)
end)
-- Reconcile online holders after changes; no auto reissue of missing items or pending/review records.
local function checkPlayer(s)
 local actor=cid(s);if not actor or loansBusy[actor] then return end
 local u=uniforms[s]
 if u then
  local o,read=member(s,actor)
  local r=MySQL.single.await('SELECT min_rank,model FROM ub_org_uniforms WHERE id=? AND org_id=?',{u.id,u.org})
  if actor~=u.cid or read and (not o or tonumber(o.id)~=u.org or not r or not permitted(o,r.min_rank) or modelName(s)~=u.model) then uniforms[s]=nil;TriggerClientEvent('ub_core:client:orgUniformRestore',s,u.token) end
 end
 if not hookReady then return end
 lock(loansBusy,actor,function()
  local o,read=member(s,actor)
  if not read then return fail('Registar nedostupan.') end
  local rows=MySQL.query.await("SELECT * FROM ub_org_equipment_loans WHERE citizenid=? AND status='issued' AND active_slot=1",{actor}) or {}
  for _,r in ipairs(rows) do
   local e=MySQL.single.await('SELECT min_rank FROM ub_org_equipment_config WHERE org_id=? AND item_name=?',{r.org_id,r.item_name})
   if not o or tonumber(o.id)~=tonumber(r.org_id) or not e or not permitted(o,e.min_rank,C.permissions.equipment) or not A.itemAllowed(o.kind,r.item_name) then returnLoan(s,actor,r,true) end
  end
  -- If ox save rolled back after a completed return, remove only demonstrably stale tagged item copies.
  for item in pairs(A.equipment) do if inv:Items(item) then
   for _,slot in pairs(itemSlots(s,item)) do
    local m=slot.metadata
    if type(m)=='table' and m.ubOrgLoan then
     local id=tonumber(m.ubOrgLoan)
     if C.int(id,1,9007199254740991) then
      local r=MySQL.single.await('SELECT * FROM ub_org_equipment_loans WHERE id=?',{id})
      if r and (r.status=='returned' or r.citizenid~=actor or r.item_name~=item or m.ubOrgOwner~=actor or tonumber(m.ubOrgId)~=tonumber(r.org_id)) and cid(s)==actor then
       inv:RemoveItem(s,item,slot.count,slot.metadata,slot.slot)
      end
     end
    end
   end
  end end
  return ok()
 end)
end
CreateThread(function()while true do Wait(30000);for _,s in ipairs(GetPlayers()) do local good,e=pcall(checkPlayer,tonumber(s));if not good then print('[UB G4 reconciliation] '..tostring(e)) end end end end)
AddEventHandler('playerDropped',function()
 local src=source;uniforms[src]=nil
 for _,s in pairs(fleet) do if s.borrower and s.borrower.src==src then local actor=s.borrower.cid;release(s);CreateThread(function()vehicleAudit(s,actor,'vehicle_revoke','disconnect')end) end end
end)
AddEventHandler('onResourceStop',function(n)
 if n~=GetCurrentResourceName() then return end
 for _,s in pairs(fleet) do release(s);erase(s) end
end)

-- Canonical server-side exclusion for any future vehicle theft mechanic.
exports('IsProtectedServiceVehicle',function(vehicle)
 if UBIsAdminSpawnedVehicle and UBIsAdminSpawnedVehicle(vehicle) then return true end
 for _,s in pairs(fleet) do if s.entity==vehicle and owned(s) then return true end end
 local good,yes=pcall(function()return exports.ub_jobs:IsJobServiceVehicle(vehicle) end)
 if good and yes==true then return true end
 -- Dedicated trailer/NPC task registries are also server-owned.
 local ok2,trailer=pcall(function()return exports.ub_jobs:IsFreightServiceTrailer(vehicle) end)
 local ok3,npc=pcall(function()return exports.ub_jobs:IsNpcServiceVehicle(vehicle) end)
 local ok4,illegal=pcall(function()return exports.ub_jobs:IsIllegalNpcVehicle(vehicle)end)
 return (ok2 and trailer==true) or (ok3 and npc==true) or (ok4 and illegal==true) or false
end)

-- G6.2: trust the canonical fleet registry, never an entity plate or public statebag.
exports('IsPoliceTransportVehicle',function(src,expectedCid,orgId,v,checkAccess)
 if GetInvokingResource()~='ub_police' or cid(src)~=expectedCid then return false end
 for _,s in pairs(fleet)do
  if s.entity==v and owned(s) and s.orgId==orgId and s.borrower and s.borrower.src==src and s.borrower.cid==expectedCid then
   local def=A.models[s.model]
   if not def or def.kind~='automobile' then return false end
   if checkAccess then
    local o=member(src,expectedCid)
    local row=MySQL.single.await([[SELECT v.min_rank,v.rank_mask FROM ub_org_vehicle_slots a JOIN ub_org_vehicles_config v ON a.org_id=v.org_id AND a.model=v.model JOIN ub_organizations o ON o.id=a.org_id WHERE a.id=? AND o.kind='police' AND o.enabled=1 AND a.slot_no<=v.quantity]],{s.id})
    if not o or tonumber(o.id)~=orgId or not row or not vehicleAllowed(o,s.model,row.min_rank,row.rank_mask) or not license(src,expectedCid,s.model) then return false end
   end
   return cid(src)==expectedCid and s.borrower and s.borrower.src==src and s.borrower.cid==expectedCid and owned(s) and s.entity==v and not s.retiring and fleet[s.id]==s
  end
 end
 return false
end)

-- G8.1: explicit exception to the registered fleet guard, bounded to one entity and one actor.
local R=A.ransom
local ransomReady=false
local ransomEpoch={}
local function ransomNotify(src,msg,kind)TriggerClientEvent('ox_lib:notify',src,{title='UnitedBalkan | Otkup vozila',description=msg,type=kind or 'inform'})end
local function ransomEnabled()return ransomReady and fleetReady and GetConvarInt('ub_org_ransom_enabled',0)==1 and GetConvarInt('ub_org_fleet_enabled',0)==1 end
local function ransomActor(c)return cid(c.src)==c.actor and (ransomEpoch[c.src] or 0)==c.epoch end
local function ransomGate(c,s)
 if not ransomEnabled() or not ransomActor(c) or s.retiring or not owned(s) or s.netId~=c.net or GetEntityHealth(s.entity)<=0 then return false end
 local g=exports.ub_core:CanRunOrgSpecialMission(c.src,'ransom',s.orgId)
 return g and tonumber(g.org)==c.org and ransomActor(c) and owned(s) and s.netId==c.net
end
local function ransomAt(src)
 for _,s in pairs(fleet)do if s.ransom and s.ransom.src==src and ransomActor(s.ransom) then return s,s.ransom end end
end
local function ransomRow(id)return MySQL.single.await('SELECT * FROM ub_org_ransoms WHERE id=?',{id})end
local function ransomRevoke(s,c)
 if owned(s) then
  if ransomActor(c) then pcall(function()exports.qbx_vehiclekeys:RemoveKeys(c.src,s.entity)end);TriggerClientEvent('ub_core:client:serviceVehiclePermit',c.src,s.netId,false)end
 end
 c.stage='closed';s.ransom=nil;s.returning=true
 if owned(s) then publish(s);unlock(s.entity,false)end
 if erase(s) then s.returning=nil end
 if ransomActor(c) then TriggerClientEvent('ub_core:client:ransomEnd',c.src)end
end
local function ransomClose(s,c,status)
 -- Invalidate the temporary permission even if a database write is unavailable.
 c.stage='revoking';c.closeStatus=status
 if owned(s) then publish(s);unlock(s.entity,false)end
 -- No money here; only settle procedure may move funds.
 local n=MySQL.update.await("UPDATE ub_org_ransoms SET status=?,active_slot=NULL,finished_at=UNIX_TIMESTAMP() WHERE id=? AND status IN('reserved','driving','offered')",{status,c.id})
 if n~=1 then
  local d=ransomRow(c.id)
  if not d or d.active_slot~=nil then return false end
 end
 ransomRevoke(s,c);return true
end
local function ransomLock(fn)
 if vehicleBusy or not ransomReady then return fail('Flota/otkup trenutno nisu dostupni.')end
 vehicleBusy=true;local r=safe(fn);vehicleBusy=false;return r
end
local function ransomDrive(s,c)
 local p=alive(c.src)
 return p and ransomActor(c) and owned(s) and GetVehiclePedIsIn(p,false)==s.entity and GetPedInVehicleSeat(s.entity,-1)==p
end
local function ransomPublic(s,c)
 return {id=c.id,stage=c.stage,net=c.net,price=c.price,drop=c.drop,plate=plate(s),duration=R.takeSeconds*1000}
end
lib.callback.register('ub_core:server:ransomStart',function(src)
 return ransomLock(function()
  local actor=cid(src);if not actor or not ransomEnabled() or ransomAt(src) then return fail('Nemaš pristup ili je misija aktivna.')end
  local p=mapPos(src);if not p then return fail('Dođi pješke do parkiranog vozila.')end
  local s,nearest
  for _,v in pairs(fleet)do
   if not v.retiring and not v.borrower and not v.ransom and not v.returning and owned(v) and not occupied(v.entity) and GetEntityHealth(v.entity)>0 and dist(GetEntityCoords(v.entity),v.pos)<=A.claimRadius then
    local d=dist(p,GetEntityCoords(v.entity));if d<=R.range and (not nearest or d<nearest)then s,nearest=v,d end
   end
  end
  if not s then return fail('Nema raspoloživog službenog vozila u blizini.')end
  local g=exports.ub_core:CanRunOrgSpecialMission(src,'ransom',s.orgId)
  if not g or cid(src)~=actor or not license(src,actor,s.model) then return fail('Potrebna je specijalizacija kradljivca, dužnost u ilegalnoj organizaciji, suparnička meta i odgovarajuća vozačka.')end
  local org=tonumber(g.org);local drop,dropDist
  for _,v in pairs(fleet)do
   local d=dist(v.pos,s.pos)
   if v.orgId==org and not v.retiring and d>=R.minTrip and (not dropDist or d<dropDist)then drop,dropDist=v.pos,d end
  end
  if not drop then return fail('Nema mapiranog parkinga tvoje organizacije najmanje 150m od mete.')end
  local online=false
  for _,v in ipairs(GetPlayers())do
   local n=tonumber(v);local a=cid(n);local o=a and member(n,a)
   if o and tonumber(o.id)==s.orgId then online=true;break end
  end
  if not online then return fail('Potrebno je da bar jedan član suparničke organizacije bude online.')end
  local epoch=ransomEpoch[src] or 0;local c={src=src,actor=actor,epoch=epoch,org=org,net=s.netId,drop=drop,stage='take',price=math.random(R.minPrice,R.maxPrice)}
  if not ransomGate(c,s) or not near(src,GetEntityCoords(s.entity),R.range) or occupied(s.entity) or s.borrower or s.ransom then return fail('Stanje vozila promijenjeno.')end
  local key=MySQL.scalar.await('SELECT UUID()');if type(key)~='string' then return fail()end
  MySQL.query.await('CALL ub_org_ransom_prepare(?,?,?,?,?,?,?)',{key,actor,org,s.orgId,s.id,c.price,R.takeSeconds+30})
  local row=MySQL.single.await('SELECT id,status FROM ub_org_ransoms WHERE request_key=?',{key})
  if not row or row.status~='reserved' then return fail()end
  c.id=tonumber(row.id);c.deadline=GetGameTimer()+(R.takeSeconds+30)*1000;s.ransom=c
  if not ransomGate(c,s) or not near(src,GetEntityCoords(s.entity),R.range) or occupied(s.entity) then ransomClose(s,c,'cancelled');return fail()end
  -- Dispatch server-owned crime reference; no arbitrary client location or report.
  local yes,reported=pcall(function()return exports.ub_police:CreateCrimeDispatch(src,'vehicle_theft','ransom:'..c.id)end)
  if not yes or reported~=true then ransomClose(s,c,'cancelled');return fail('Dojava nije dostupna.')end
  c.finish=GetGameTimer()+R.takeSeconds*1000;c.last=GetGameTimer()
  return {ok=true,message='RP preuzimanje započeto.',task=ransomPublic(s,c)}
 end)
end)
lib.callback.register('ub_core:server:ransomTake',function(src)
 return ransomLock(function()
  local s,c=ransomAt(src);if not s or c.stage~='take' or not c.finish or GetGameTimer()<c.finish then return fail('Radnja nije završena.')end
  local t=GetGameTimer()
  if t-c.finish>5000 or t-c.last>2500 or not ransomGate(c,s) or not near(src,GetEntityCoords(s.entity),R.range) or occupied(s.entity) then ransomClose(s,c,'cancelled');return fail()end
  if MySQL.update.await("UPDATE ub_org_ransoms SET status='driving',expires_at=UNIX_TIMESTAMP()+? WHERE id=? AND status='reserved' AND expires_at>UNIX_TIMESTAMP()",{R.driveSeconds,c.id})~=1 then return fail()end
  if not ransomGate(c,s) or not near(src,GetEntityCoords(s.entity),R.range) or occupied(s.entity) then ransomClose(s,c,'cancelled');return fail()end
  local yes,k=pcall(function()return exports.qbx_vehiclekeys:GiveKeys(src,s.entity)end)
  if not yes or k==false or not ransomActor(c) then ransomClose(s,c,'cancelled');return fail('Ključevi nisu potvrđeni.')end
  c.stage='drive';c.started=GetGameTimer();c.deadline=c.started+R.driveSeconds*1000;c.last=c.started;c.distance=0;c.pos=GetEntityCoords(s.entity)
  publish(s);unlock(s.entity,true);TriggerClientEvent('ub_core:client:serviceVehiclePermit',src,s.netId,true)
  return {ok=true,message='Odvezi vozilo na mapirani parking svoje organizacije.',task=ransomPublic(s,c)}
 end)
end)
lib.callback.register('ub_core:server:ransomOffer',function(src)
 return ransomLock(function()
  local s,c=ransomAt(src);if not s or c.stage~='drive' or not ransomGate(c,s) or not ransomDrive(s,c) or GetEntitySpeed(s.entity)>1.5 or dist(GetEntityCoords(s.entity),c.drop)>R.dropRange or c.distance<R.minDriven or GetGameTimer()-c.started<12000 or GetGameTimer()>c.deadline then return fail('Dovezi dodijeljeno vozilo do parkinga i zaustavi ga.')end
  -- Driver must exit before payment; while secured the vehicle remains locked and no one can claim it.
  c.stage='park';c.deadline=GetGameTimer()+30000;publish(s);unlock(s.entity,false)
  return {ok=true,message='Izađi iz vozila i ponovo potvrdi /otkupvozila potvrdi.',task=ransomPublic(s,c)}
 end)
end)
lib.callback.register('ub_core:server:ransomSecure',function(src)
 return ransomLock(function()
  local s,c=ransomAt(src);if not s or c.stage~='park' or not ransomGate(c,s) or not near(src,GetEntityCoords(s.entity),R.range+2) or occupied(s.entity) or dist(GetEntityCoords(s.entity),c.drop)>R.dropRange or GetEntitySpeed(s.entity)>1.5 or GetGameTimer()>c.deadline then return fail('Izađi i stani uz zaustavljeno vozilo.')end
  if MySQL.update.await("UPDATE ub_org_ransoms SET status='offered',expires_at=UNIX_TIMESTAMP()+? WHERE id=? AND status='driving' AND expires_at>UNIX_TIMESTAMP()",{R.offerSeconds,c.id})~=1 then return fail()end
  if not ransomGate(c,s) or occupied(s.entity) then ransomClose(s,c,'cancelled');return fail()end
  pcall(function()exports.qbx_vehiclekeys:RemoveKeys(src,s.entity)end);TriggerClientEvent('ub_core:client:serviceVehiclePermit',src,s.netId,false)
  c.stage='offered';c.deadline=GetGameTimer()+R.offerSeconds*1000;publish(s);unlock(s.entity,false)
  for _,v in ipairs(GetPlayers())do
   local n=tonumber(v);local a=cid(n);local o=a and member(n,a)
   if o and tonumber(o.id)==s.orgId then ransomNotify(n,('Vozilo %s je zadržano. Otkup $%d. /otkupvozila'):format(plate(s),c.price),'error')end
  end
  return {ok=true,message='Ponuda otkupa poslana suparničkoj organizaciji.',task=ransomPublic(s,c)}
 end)
end)
lib.callback.register('ub_core:server:ransomCancel',function(src)
 return ransomLock(function()local s,c=ransomAt(src);if not s or c.stage=='offered' then return fail('Nema zadatka za otkazivanje.')end;return ransomClose(s,c,'cancelled') and ok('Zadatak otkazan.') or fail()end)
end)
local function ransomPayer(src,actor,id)
 local o=row(id);if not o or not UBIllegalSpecializations.criminalKinds[o.kind] or tonumber(o.enabled)~=1 then return false end
 local m=member(src,actor)
 return cid(src)==actor and (o.authority_cid==actor and (o.authority_mode=='private' or o.authority_mode=='delegate') or m and tonumber(m.id)==id and tonumber(m.rank_no)==10)
end
lib.callback.register('ub_core:server:ransomList',function(src)
 return ransomLock(function()
  local a=cid(src);if not a then return fail()end
  local offers={}
  for _,s in pairs(fleet)do local c=s.ransom
   if c and c.stage=='offered' and ransomPayer(src,a,s.orgId) then offers[#offers+1]={id=c.id,model=s.model,plate=plate(s),amount=c.price,remaining=math.max(0,math.ceil((c.deadline-GetGameTimer())/1000))}end
  end
  local s,c=ransomAt(src)
  return {ok=true,offers=offers,task=s and ransomPublic(s,c) or nil}
 end)
end)
lib.callback.register('ub_core:server:ransomAnswer',function(src,d)
 return ransomLock(function()
  local a=cid(src);if not a or type(d)~='table' or not C.int(d.id,1,9007199254740991) or type(d.pay)~='boolean' then return fail()end
  local s,c
  for _,v in pairs(fleet)do if v.ransom and v.ransom.id==d.id then s,c=v,v.ransom;break end end
  if not s or c.stage~='offered' or not ransomEnabled() or not ransomPayer(src,a,s.orgId) or not owned(s) or s.netId~=c.net or occupied(s.entity) or GetEntityHealth(s.entity)<=0 or GetGameTimer()>=c.deadline then return fail('Ponuda nije dostupna ili nemaš nadležnost.')end
  MySQL.query.await('CALL ub_org_ransom_answer(?,?,?)',{c.id,a,d.pay and 1 or 0})
  local r=ransomRow(c.id)
  if not r or r.status~=(d.pay and 'paid' or 'declined') then return fail()end
  if ransomActor(c) then ransomNotify(c.src,d.pay and ('$%d uplaćeno u ilegalnu kasu organizacije.'):format(c.price) or 'Otkup odbijen. Vozilo se vraća bez isplate.',d.pay and 'success' or 'inform')end
  ransomRevoke(s,c)
  return ok(d.pay and 'Otkup plaćen iz ilegalne kase. Vozilo se vraća na parking.' or 'Otkup odbijen. Vozilo se vraća na parking.')
 end)
end)
-- Durable offers cannot survive loss of the live entity. On full restart cancel open offers,
-- preserve completed payments and let the canonical fleet recreate vehicles at their origin.
CreateThread(function()
 local yes,n=pcall(MySQL.scalar.await,"SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_org_ransom_answer'")
 if not yes or tonumber(n)~=1 then return end
 local success,err=pcall(MySQL.update.await,"UPDATE ub_org_ransoms SET status='cancelled',active_slot=NULL,finished_at=UNIX_TIMESTAMP() WHERE active_slot=1")
 if not success or type(err)~='number' then print('[UB G8.1 ransom startup] '..tostring(err));return end
 ransomReady=true
 while true do
  Wait(750)
  if not vehicleBusy then
   vehicleBusy=true
   for _,s in pairs(fleet)do local c=s.ransom
    if c then
     local good,e=pcall(function()
      local t=GetGameTimer()
      if c.stage=='revoking' then ransomClose(s,c,c.closeStatus or 'cancelled');return end
      if not ransomEnabled() or s.retiring or not owned(s) or s.netId~=c.net or GetEntityHealth(s.entity)<=0 then ransomClose(s,c,'cancelled');return end
      if c.stage=='take' then
       if not c.finish then if t>c.deadline then ransomClose(s,c,'cancelled')end;return end
       if not ransomActor(c) or not near(c.src,GetEntityCoords(s.entity),R.range) or occupied(s.entity) or t-c.last>2500 or t>c.finish+5000 then ransomClose(s,c,'cancelled');return end
       c.last=t
      elseif c.stage=='drive' then
       if not ransomActor(c) or not alive(c.src) or t>=c.deadline then ransomClose(s,c,'expired');return end
       local pos=GetEntityCoords(s.entity);local dt=(t-c.last)/1000;local delta=dist(pos,c.pos)
       if dt<=0 or dt>5 or delta>100*dt+10 then ransomClose(s,c,'cancelled');return end
       if ransomDrive(s,c) then c.distance=c.distance+delta end;c.last=t;c.pos=pos
       if t-(c.checked or c.started)>10000 then c.checked=t;if not ransomGate(c,s) then ransomClose(s,c,'cancelled');return end end
      elseif c.stage=='park' or c.stage=='offered' then
       if t>=c.deadline or dist(GetEntityCoords(s.entity),c.drop)>R.dropRange or c.stage=='park' and not ransomActor(c) then ransomClose(s,c,'expired');return end
      end
     end)
     if not good then print('[UB G8.1 ransom] '..tostring(e))end
    end
   end
   vehicleBusy=false
  end
 end
end)
AddEventHandler('playerDropped',function()local src=source;ransomEpoch[src]=(ransomEpoch[src] or 0)+1 end)
AddEventHandler('onResourceStop',function(n)
 if n~=GetCurrentResourceName() then return end
 for _,s in pairs(fleet)do if s.ransom then ransomRevoke(s,s.ransom)end end
end)

-- /rac uses the same guarded fleet lifecycle as the hourly organization refresh.
function UBOrgFleetReset()
 for _=1,30 do if not vehicleBusy then break end;Wait(100)end
 if vehicleBusy then return false end
 vehicleBusy=true;local good,err=pcall(refreshFleet,true);vehicleBusy=false
 if not good then print('[UB Org RAC] '..tostring(err))end
 return good and fleetReady
end
lib.callback.register('ub_core:server:orgFleetAdminDrive',function(src,id)
 if not UBFleetAdminIdentity or not UBFleetAdminIdentity(src) or not C.int(id,1,A.maxSlotId) or vehicleBusy then return fail('Nedozvoljeno.')end
 local s=fleet[id]
 if not s or s.borrower or s.ransom or s.retiring or s.returning or not owned(s) or occupied(s.entity) then return fail('Vozilo nije slobodno.')end
 vehicleBusy=true;local good,granted=pcall(UBGrantFleetAdminDrive,src,s.entity,true);vehicleBusy=false
 return good and granted and ok('Odobren privremeni pristup.') or fail('Pristup nije potvrđen.')
end)
function UBOrgFleetCurrent(src,v,action)
 local slot
 for _,s in pairs(fleet)do if s.entity==v and owned(s) then slot=s;break end end
 if not slot then return false end
 if not UBFleetAdminIdentity(src) or vehicleBusy or GetPedInVehicleSeat(v,-1)~=GetPlayerPed(src) or slot.ransom or slot.retiring or slot.returning or slot.borrower and slot.borrower.src~=src then return true,fail('Vozilo je u posebnoj operaciji.')end
 if action=='reset' then
  if GetEntitySpeed(v)>0.5 then return true,fail('Zaustavi vozilo.')end
  for _,id in ipairs(GetPlayers())do if tonumber(id)~=src and GetVehiclePedIsIn(GetPlayerPed(tonumber(id)),false)==v then return true,fail('Vozilo ima putnike.')end end
  for seat=0,31 do local good,p=pcall(GetPedInVehicleSeat,v,seat);if good and p and p~=0 then return true,fail('Vozilo ima putnike.')end end
  for _,e in ipairs(GetAllVehicles())do if e~=v and exists(e) and GetEntityRoutingBucket(e)==0 and dist(GetEntityCoords(e),slot.pos)<A.spawnRadius then return true,fail('Parking zauzet.')end end
  SetEntityCoords(v,slot.pos.x,slot.pos.y,slot.pos.z,false,false,false,false);SetEntityHeading(v,slot.pos.w)
  Entity(v).state:set('fuel',100.0,true)
 elseif action~='repair' then return true,fail() end
 local repaired=UBFleetRepairPhysical(src,v)
 return true,repaired and ok(action=='reset' and 'Vozilo vraćeno i popravljeno.' or 'Vozilo popravljeno.') or fail(action=='reset' and 'Vozilo vraćeno; popravka nije potvrđena.' or 'Popravka nije potvrđena.')
end
