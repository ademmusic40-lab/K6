-- G8.4: server-authoritative in-game NPC packet supply, not a real-world process.
local C=UBIllegalJobs
local active,sitesBusy,rates,busy,epochs={},{},{},{},{}
local ready=false
local function enabled()return ready and GetConvarInt('ub_illegal_supply_enabled',0)==1 and GetConvarInt('ub_illegal_jobs_enabled',0)==1 end
local function bad(m)return {ok=false,message=m or 'Nabavka nije potvrđena.'}end
local function ok(m,r)r=r or {};r.ok=true;r.message=m;return r end
local function player(s)local p=exports.qbx_core:GetPlayer(s);return p and p.PlayerData end
local function cid(s)local p=player(s);return p and p.citizenid end
local function same(s,a,e)return a and cid(s)==a and (epochs[s] or 0)==e end
local function canCarry(s,name,n,meta)
 return exports.ub_inventory_limits:CanAdd(s,name,n,meta)==true and exports.ox_inventory:CanCarryItem(s,name,n,meta)==true
end
local function integer(v,min,max)return type(v)=='number' and v%1==0 and v>=min and v<=max end
local function pos(s)
 local p=player(s);local m=p and p.metadata or {};local ped=GetPlayerPed(s)
 if not p or not ped or ped==0 or m.isdead or m.inlaststand or GetEntityHealth(ped)<=0 or GetPlayerRoutingBucket(s)~=0 or GetVehiclePedIsIn(ped,false)~=0 then return nil end
 return GetEntityCoords(ped)
end
local function dist(p,q)if not p or not q then return math.huge end;return math.sqrt((p.x-q.x)^2+(p.y-q.y)^2+(p.z-q.z)^2)end
local function point(r)return {x=tonumber(r.x),y=tonumber(r.y),z=tonumber(r.z)}end
local function gate(s,a,e)
 if not same(s,a,e) or not enabled() or not pos(s) or GetResourceState('ub_police')~='started' or exports.ub_police:IsPoliceJailed(s)~=false or exports.ub_police:IsPoliceDetainee(s)~=false then return nil end
 local g=exports.ub_core:GetIllegalSpecialization(s,'diler_droge',false)
 return g and tonumber(g.org) or nil
end
local function ownZone(s)
 local z=exports.ub_core:GetCriminalTerritoryAt(s);return z and z.isOwn==true
end
local function site(id)return MySQL.single.await('SELECT * FROM ub_illegal_supply_sites WHERE id=?',{id})end
local function clean(c)
 if active[c.src]==c then active[c.src]=nil end;if sitesBusy[c.site.id]==c then sitesBusy[c.site.id]=nil end
 if c.entity and DoesEntityExist(c.entity)then DeleteEntity(c.entity)end
end
local function live(c)
 local r=site(c.site.id)
 return active[c.src]==c and gate(c.src,c.actor,c.epoch)==c.org and ownZone(c.src) and r and tonumber(r.enabled)==1 and tonumber(r.revision)==tonumber(c.site.revision)
 and c.entity and DoesEntityExist(c.entity) and GetEntityHealth(c.entity)>0 and dist(GetEntityCoords(c.entity),point(c.site))<=4 and dist(pos(c.src),GetEntityCoords(c.entity))<=3
end
local function guard(n,f,admin)
 lib.callback.register('ub_jobs:server:'..n,function(s,d)
  local a,e=cid(s),epochs[s] or 0;local t=GetGameTimer()
  if not ready or not a or not admin and not enabled() or busy[a] or rates[s] and t-rates[s]<800 then return bad('Sačekaj ili provjeri konfiguraciju.')end
  busy[a]=true;rates[s]=t;local yes,r=pcall(f,s,a,e,d);busy[a]=nil
  if not yes then
   local c=active[s];if c and c.paying then
    if c.key then pcall(MySQL.update.await,"UPDATE ub_illegal_supply_receipts SET status='review' WHERE request_key=? AND status IN('reserved','debiting','debited','granting')",{c.key})end;clean(c)
   elseif c then clean(c)end
   print('[UB G8.4] '..tostring(r));return bad()
  end
  return same(s,a,e) and r or bad('Sesija promijenjena.')
 end)
end
guard('supplyView',function(s,a,e)
 local o=gate(s,a,e);if not o then return bad('Samo ulični diler u aktivnoj bandi.')end
 local rows=MySQL.query.await([[SELECT DISTINCT s.* FROM ub_illegal_supply_sites s JOIN ub_crime_zones z ON z.enabled=1 AND z.owner_org=? AND POW(s.x-z.x,2)+POW(s.y-z.y,2)<=POW(z.radius,2) AND ABS(s.z-z.z)<=12 WHERE s.enabled=1 ORDER BY s.id LIMIT 30]],{o})
 local used=tonumber(MySQL.scalar.await([[SELECT COALESCE(SUM(quantity),0) FROM ub_illegal_supply_receipts WHERE citizenid=? AND status<>'rejected' AND payday_key=COALESCE((SELECT MAX(hour_id) FROM ub_payday_runs WHERE citizenid=? AND status='completed'),-1)]],{a,a})) or 15
 return ok(nil,{rows=rows or {},remaining=math.max(0,15-used)})
end)
guard('supplyStart',function(s,a,e,d)
 local o=gate(s,a,e)
 if not o or type(d)~='table' or not integer(d.id,1,2147483647) or not integer(d.qty,1,5) or active[s] or sitesBusy[d.id] then return bad()end
 local r=site(d.id)
 if not r or tonumber(r.enabled)~=1 or dist(pos(s),point(r))>2 or not ownZone(s) or not C.drugs[r.item_name] or not exports.ox_inventory:Items(r.item_name) then return bad('Dođi do označene lokacije na vlastitoj teritoriji; provjeri RP predmet.')end
 if not canCarry(s,r.item_name,d.qty,{ubSupplyId='preview'}) then return bad('Nema dovoljno prostora u inventaru.')end
 local key=MySQL.scalar.await('SELECT UUID()')
 if type(key)~='string' or active[s] or sitesBusy[d.id] or gate(s,a,e)~=o or not ownZone(s) or dist(pos(s),point(r))>2 or active[s] or sitesBusy[d.id] then return bad()end
 local c={src=s,actor=a,epoch=e,org=o,site=r,qty=d.qty,key=key};active[s]=c;sitesBusy[d.id]=c
 local v=CreatePed(4,joaat('a_m_m_business_01'),r.x,r.y,r.z,r.w,true,true)
 if not v or v==0 or not DoesEntityExist(v) then clean(c);return bad('NPC nije kreiran.')end
 c.entity=v;SetEntityOrphanMode(v,2);pcall(FreezeEntityPosition,v,true)
 if not live(c) then clean(c);return bad()end
 c.finish=GetGameTimer()+10000;c.last=GetGameTimer()
 return ok('Potvrdi RP nabavku.',{duration=10000})
end)
guard('supplyFinish',function(s,a,e)
 local c=active[s];local t=GetGameTimer()
 if not c or c.actor~=a or c.epoch~=e or not c.finish or t<c.finish then return bad()end
 if t>c.finish+5000 or t-c.last>2500 or not live(c) then clean(c);return bad('Nabavka prekinuta.')end
 c.paying=true
 MySQL.query.await('CALL ub_illegal_supply_prepare(?,?,?,?,?,?)',{c.key,a,c.org,c.site.id,c.site.revision,c.qty})
 local r=MySQL.single.await('SELECT id,item_name,quantity,amount,status FROM ub_illegal_supply_receipts WHERE request_key=? AND citizenid=?',{c.key,a})
 if not r or r.status~='reserved' or r.item_name~=c.site.item_name or tonumber(r.quantity)~=c.qty then clean(c);return bad()end
 local id=tonumber(r.id);local meta={ubSupplyId=tostring(id)}
 local function review()
  pcall(MySQL.update.await,"UPDATE ub_illegal_supply_receipts SET status='review' WHERE id=? AND status IN('reserved','debiting','debited','granting')",{id});clean(c);return bad('Nabavka zahtijeva provjeru administratora.')
 end
 if not live(c) or not canCarry(s,r.item_name,c.qty,meta) then
  MySQL.update.await("UPDATE ub_illegal_supply_receipts SET status='rejected' WHERE id=? AND status='reserved'",{id});clean(c);return bad()
 end
 if exports.ub_core:DebitIllegalSupply(s,a,id)~=true then
  local state=MySQL.scalar.await('SELECT status FROM ub_illegal_supply_receipts WHERE id=?',{id})
  if state=='rejected'then clean(c);return bad('Nema dovoljno gotovine.')end
  return review()
 end
 if not live(c) or not canCarry(s,r.item_name,c.qty,meta) then return review()end
 if MySQL.update.await("UPDATE ub_illegal_supply_receipts SET status='granting' WHERE id=? AND status='debited'",{id})~=1 then return review()end
 if not same(s,a,e) or tonumber(exports.ox_inventory:GetItemCount(s,r.item_name,meta,true))~=0 then return review()end
 local given=exports.ub_inventory_limits:AddItem(s,r.item_name,c.qty,meta)
 if given~=true or not same(s,a,e) or tonumber(exports.ox_inventory:GetItemCount(s,r.item_name,meta,true))~=c.qty then return review()end
 if MySQL.update.await("UPDATE ub_illegal_supply_receipts SET status='completed',completed_at=UNIX_TIMESTAMP() WHERE id=? AND status='granting'",{id})~=1 then return review()end
 clean(c);return ok(('Nabavio si %d RP paketa za $%d. Prodaja: /prodajdrogu.'):format(c.qty,r.amount))
end)
guard('supplyCancel',function(s,a,e)local c=active[s];if not c or c.actor~=a or c.paying then return bad()end;clean(c);return ok('Nabavka otkazana.')end)
local function head(s,a,e)return same(s,a,e) and (IsPlayerAceAllowed(s,'ub.org.head') or IsPlayerAceAllowed(s,'ub.admin.head'))end
guard('supplyMapList',function(s,a,e)if not head(s,a,e) then return bad()end;return ok(nil,{rows=MySQL.query.await('SELECT * FROM ub_illegal_supply_sites ORDER BY id LIMIT 30') or {}})end,true)
guard('supplyMapWrite',function(s,a,e,d)
 if not head(s,a,e) or type(d)~='table' then return bad()end
 if d.action=='create' then
  local p=pos(s)
  if not p or type(d.label)~='string' or #d.label<3 or #d.label>80 or d.label:find('[<>^%c]') or not C.drugs[d.item] or not integer(d.price,1,99) or not exports.ox_inventory:Items(d.item) or tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM ub_illegal_supply_sites'))>=30 then return bad('Provjeri naziv, cijenu i postoji li RP predmet.')end
  local id=MySQL.insert.await('INSERT INTO ub_illegal_supply_sites(label,x,y,z,w,item_name,unit_price) VALUES(?,?,?,?,?,?,?)',{d.label,p.x,p.y,p.z,GetEntityHeading(GetPlayerPed(s)),d.item,d.price})
  return id and ok('Lokacija nabavke kreirana neaktivna.') or bad()
 end
 if d.action~='enabled' or not integer(d.id,1,2147483647) or not integer(d.revision,1,9007199254740991) or not integer(d.enabled,0,1) or sitesBusy[d.id]then return bad()end
 local n=MySQL.update.await('UPDATE ub_illegal_supply_sites SET enabled=?,revision=revision+1 WHERE id=? AND revision=?',{d.enabled,d.id,d.revision})
 return n==1 and ok('Lokacija ažurirana.') or bad()
end,true)
CreateThread(function()
 local yes,n=pcall(MySQL.scalar.await,"SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_illegal_supply_prepare'")
 ready=yes and tonumber(n)==1
 while true do Wait(750)
  for _,c in pairs(active)do
   if c.finish and not c.paying then local t=GetGameTimer();if not enabled() or not same(c.src,c.actor,c.epoch) or not c.entity or not DoesEntityExist(c.entity) or GetEntityHealth(c.entity)<=0 or dist(pos(c.src),GetEntityCoords(c.entity))>3 or t-c.last>2500 or t>c.finish+5000 then clean(c)else c.last=t end end
  end
 end
end)
AddEventHandler('playerDropped',function()local s=source;epochs[s]=(epochs[s] or 0)+1;rates[s]=nil;local c=active[s];if c and not c.paying then clean(c)end end)
AddEventHandler('onResourceStop',function(n)if n==GetCurrentResourceName()then for _,c in pairs(active)do clean(c)end end end)
