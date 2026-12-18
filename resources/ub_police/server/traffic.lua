-- G6.5: server-owned proximity/vehicle identity and read-only inspection.
local C=UBPolice.traffic
local ready=false
local busy,last,epochs,searches={},{},{},{}
local function int(v,min,max)return type(v)=='number' and v==v and v%1==0 and v>=min and v<=max end
local function clean(s,min,max)
 if type(s)~='string' or #s>max or s:find('[<>^%c]') then return nil end
 s=s:match('^%s*(.-)%s*$');return #s>=min and s or nil
end
local function plateKey(s)return type(s)=='string' and s:gsub('%s+',''):upper() or '' end
local function pdata(s)local p=exports.qbx_core:GetPlayer(s);return p and p.PlayerData end
local function cid(s)local p=pdata(s);return p and type(p.citizenid)=='string' and p.citizenid or nil end
local function same(s,a,e)return a and cid(s)==a and (epochs[s] or 0)==e end
local function alive(s)
 local p=pdata(s);local m=p and p.metadata or {};local ped=GetPlayerPed(s)
 return p and m.isdead~=true and m.inlaststand~=true and ped~=0 and GetEntityHealth(ped)>0 and GetPlayerRoutingBucket(s)==0 and ped or nil
end
local function auth(s,a,e,feature,expected)
 if not same(s,a,e) or not alive(s) or UBPoliceIsJailed(s) or UBPoliceCustodyRestrained(s) then return nil end
 local yes,o=exports.ub_core:IsOrganizationOnDuty(s,expected,feature)
 if yes==true and type(o)=='table' and o.kind=='police' and tonumber(o.enabled)==1 and int(tonumber(o.id),1,2147483647) and same(s,a,e) and (not expected or expected==tonumber(o.id)) then return tonumber(o.id)end
end
-- Reuse G5 authorization in the existing vehicle commerce mutex. No legacy qbx job fallback.
exports('CanPoliceImpound',function(src,expected)
 if GetInvokingResource()~='ub_vehicles' or not ready or cid(src)~=expected then return false end
 local ok,org=pcall(auth,src,expected,epochs[src] or 0,'impound')
 return ok and org or false
end)
function UBPoliceTrafficPermissions(src)
 local out={};local a=cid(src);local e=epochs[src] or 0
 if not ready or not a then return out end
 for _,f in ipairs({'traffic','vehicle_search','radar','impound'})do local ok,org=pcall(auth,src,a,e,f);if ok and org then out[#out+1]=f end end
 return out
end
local function bad(m)return {ok=false,message=m or 'Radnja nije potvrđena.'}end
local function good(m,r)r=r or {};r.ok=true;r.message=m;return r end
local function register(n,fn)
 lib.callback.register('ub_police:server:'..n,function(src,d)
  if not ready then return bad('Saobraćajna evidencija nije spremna.')end
  local a=cid(src);local e=epochs[src] or 0;local t=GetGameTimer()
  if not a or busy[a] or last[src] and t-last[src]<C.requestCooldownMs then return bad('Sačekaj prije nove radnje.')end
  busy[a]=true;last[src]=t;local ok,r=pcall(fn,src,a,e,d);busy[a]=nil
  if not ok then print('[UB G6.5] '..tostring(r));return bad('Evidencija ili provider nisu potvrdili radnju.')end
  return same(src,a,e) and r or bad('Sesija promijenjena.')
 end)
end
local function dist(a,b)local x,y=GetEntityCoords(a),GetEntityCoords(b);return math.sqrt((x.x-y.x)^2+(x.y-y.y)^2+(x.z-y.z)^2)end
local function scene(src,net,range,moving)
 local p=alive(src);if not p or not int(net,1,65535) or GetVehiclePedIsIn(p,false)~=0 then return nil end
 local v=NetworkGetEntityFromNetworkId(net)
 if v==0 or not DoesEntityExist(v) or GetEntityType(v)~=2 or GetEntityRoutingBucket(v)~=0 or NetworkGetNetworkIdFromEntity(v)~=net or dist(p,v)>range or (not moving and GetEntitySpeed(v)>0.5) then return nil end
 local plate=clean((GetVehicleNumberPlateText(v) or ''):match('^%s*(.-)%s*$'),1,32)
 return plate and v,plate
end
local function sameScene(src,net,range,moving,v,plate)
 local vv,pp=scene(src,net,range,moving);return vv==v and pp==plate
end
local function canonical(src,net,v,plate)
 local r=exports.ub_vehicles:GetPoliceTrackedVehicle(src,net)
 if type(r)=='table' and r.entity==v and plateKey(r.plate)==plateKey(plate) then return r end
end
local function audit(org,a,vin,plate,action,why,summary,driver,speed,limit)
 return MySQL.insert.await([[INSERT INTO ub_police_traffic_log(org_id,officer_cid,vin,plate,action,reason,summary,created_at,driver_cid,speed_kmh,posted_kmh)
 VALUES(?,?,NULLIF(?,''),?,?,?,?,?,NULLIF(?,''),NULLIF(?,-1),NULLIF(?,-1))]],{org,a,vin or '',plate,action,why,summary,os.time(),driver or '',speed or -1,limit or -1})
end
local function name(s)
 local ok,r=pcall(function()return type(s)=='table' and s or json.decode(s or '{}')end)
 if ok and type(r)=='table' then return clean(tostring(r.firstname or '')..' '..tostring(r.lastname or ''),2,100)end
end
register('trafficPlate',function(src,a,e,d)
 if type(d)~='table' then return bad()end
 local org=auth(src,a,e,'traffic');local why=clean(d.reason,5,120);local v,plate=scene(src,d.net,C.range,false)
 if not org or not why or not v then return bad('Potrebna je dužnost, RP razlog i zaustavljeno vozilo u blizini.')end
 local r=canonical(src,d.net,v,plate)
 local data={plate=plate,verified=false,service=exports.ub_core:IsProtectedServiceVehicle(v)==true}
 local vin
 if r then
  local t=os.time()
  local row=MySQL.single.await([[SELECT v.citizenid,v.vehicle,v.ub_registered_until,p.charinfo,
 (SELECT MAX(expires_at) FROM ub_vehicle_policies i WHERE i.vin=v.ub_vin AND i.citizenid=v.citizenid AND i.status='active' AND i.expires_at>?) AS insured_until,
 (SELECT id FROM ub_police_vehicle_reports s WHERE s.vin=v.ub_vin AND s.owner_cid=v.citizenid AND s.status='active' LIMIT 1) AS stolen_id
 FROM player_vehicles v LEFT JOIN players p ON p.citizenid=v.citizenid WHERE v.ub_vin=? AND v.id=? AND v.ub_plate_key=? AND v.citizenid=?]],{t,r.vin,r.id,plateKey(plate),r.owner})
  if not row then return bad('Registar se promijenio; ponovi provjeru.')end
  vin=r.vin;data.verified=true;data.ownerName=name(row.charinfo) or 'RP ime nije dostupno';data.model=row.vehicle
  data.registered=tonumber(row.ub_registered_until or 0)>t;data.insured=tonumber(row.insured_until or 0)>t;data.stolenId=row.stolen_id
 end
 if not auth(src,a,e,'traffic',org) or not sameScene(src,d.net,C.range,false,v,plate) or (r and not canonical(src,d.net,v,plate)) then return bad('Uslovi promijenjeni.')end
 local summary=data.verified and ('registered=%s; insured=%s; reported=%s'):format(tostring(data.registered),tostring(data.insured),tostring(data.stolenId~=nil)) or 'unverified_entity'
 if not audit(org,a,vin,plate,'plate',why,summary) then return bad('Audit nije potvrđen.')end
 if not auth(src,a,e,'traffic',org) or not sameScene(src,d.net,C.range,false,v,plate) then return bad('Ovlaštenje ili lokacija promijenjeni.')end
 return good('Provjera evidentirana.',{vehicle=data})
end)
register('trafficSearchStart',function(src,a,e,d)
 if type(d)~='table' or d.kind~='trunk' and d.kind~='glovebox' then return bad()end
 local org=auth(src,a,e,'vehicle_search');local why=clean(d.reason,5,120);local v,plate=scene(src,d.net,C.range,false)
 if not org or not why or not v or not UBPoliceInventoryReady() then return bad('Pretres nije dostupan.')end
 local r=canonical(src,d.net,v,plate)
 if not r or exports.ub_core:IsProtectedServiceVehicle(v) then return bad('Samo potvrđeno privatno vozilo.')end
 searches[a]={org=org,src=src,epoch=e,net=d.net,v=v,plate=plate,r=r,why=why,kind=d.kind,at=GetGameTimer()}
 return good(nil,{duration=C.searchSeconds*1000})
end)
local function matchSearch(src,a,e,s)
 if not s or s.src~=src or s.epoch~=e or not auth(src,a,e,'vehicle_search',s.org) or not sameScene(src,s.net,C.range,false,s.v,s.plate) or not UBPoliceInventoryReady() then return nil end
 local r=canonical(src,s.net,s.v,s.plate)
 return r and r.vin==s.r.vin and r.owner==s.r.owner and r.id==s.r.id
end
register('trafficSearchFinish',function(src,a,e)
 local s=searches[a];searches[a]=nil
 if not s or GetGameTimer()-s.at<C.searchSeconds*1000 or GetGameTimer()-s.at>(C.searchSeconds+15)*1000 or not matchSearch(src,a,e,s) then return bad('Pretres prekinut ili nije završen.')end
 -- ox_inventory canonical IDs, Qbox vehicle DB id; no live inventory open and no metadata.
 local key=(s.kind=='trunk' and 'trunk' or 'glove')..s.plate
 local inventory=exports.ox_inventory:GetInventory({id=key,type=s.kind,netid=s.net})
 if type(inventory)~='table' or inventory.type~=s.kind or tonumber(inventory.dbId)~=tonumber(s.r.id) or type(inventory.items)~='table' then return bad('Provider nije potvrdio inventar vozila; ne prikazujem lažno prazan gepek.')end
 local items={}
 for slot,item in pairs(inventory.items)do
  if #items>=C.maxSlots then return bad('Previše slotova za siguran prikaz.')end
  if type(item)=='table' and type(item.name)=='string' and int(tonumber(item.count),1,1000000) then
   items[#items+1]={label=clean(item.label or item.name,1,100) or 'Predmet',count=tonumber(item.count),slot=tonumber(item.slot or slot),flagged=UBPolice.flaggedItems[item.name]==true}
  end
 end
 if s.kind=='glovebox' then
  local legacy=MySQL.query.await([[SELECT item_name FROM ub_player_accessories WHERE citizenid=? AND location='glovebox' AND UPPER(REPLACE(location_id,' ',''))=? LIMIT ?]],{s.r.owner,plateKey(s.plate),C.maxSlots})
  if type(legacy)~='table' then return bad('Pretinac nije potvrđen.')end
  for _,x in ipairs(legacy)do if #items>=C.maxSlots then return bad('Previše predmeta za prikaz.')end;items[#items+1]={label=clean(x.item_name,1,100) or 'Dodatak',count=1,accessory=true}end
 end
 if not matchSearch(src,a,e,s) then return bad('Vozilo ili ovlaštenje promijenjeni.')end
 local id=audit(s.org,a,s.r.vin,s.plate,'search',s.why,s.kind..'; items='..#items)
 if not id or not matchSearch(src,a,e,s) then return bad('Pretres nije potvrđen.')end
 return good('Pretres evidentiran; ništa nije oduzeto.',{id=id,items=items,kind=s.kind})
end)
register('trafficSearchCancel',function(src,a)searches[a]=nil;return good('Pretres otkazan.')end)
local function driver(v)
 local ped=GetPedInVehicleSeat(v,-1)
 if ped==0 then return nil end
 for _,x in ipairs(GetPlayers())do local s=tonumber(x);if GetPlayerPed(s)==ped then return cid(s),s,ped end end
 return nil,nil,ped
end
register('trafficRadar',function(src,a,e,d)
 if type(d)~='table' then return bad()end
 local limit;for _,l in ipairs(C.speedLimits)do if l==d.limit then limit=l end end
 local org=auth(src,a,e,'radar');local v,plate=scene(src,d.net,C.radarRange,true)
 if not org or not limit or not v then return bad('Radar zahtijeva dužnost, vozilo u dometu i limit sa znaka.')end
 local dc,ds,ped=driver(v);if not ped or ds==src then return bad('Nema odgovarajućeg vozača.')end
 local first=GetEntitySpeed(v);Wait(C.radarSampleMs)
 local dc2,ds2,ped2=driver(v)
 local last=GetEntitySpeed(v)
 if not auth(src,a,e,'radar',org) or not sameScene(src,d.net,C.radarRange,true,v,plate) or dc~=dc2 or ds~=ds2 or ped~=ped2 or not first or not last or first<0 or last<0 then return bad('Mjerenje prekinuto.')end
 local speed=math.floor(math.min(first,last)*3.6+0.5);if not int(speed,0,500) then return bad('Nevaljano mjerenje.')end
 local r=canonical(src,d.net,v,plate)
 local dc3,ds3,ped3=driver(v)
 if not auth(src,a,e,'radar',org) or not sameScene(src,d.net,C.radarRange,true,v,plate) or dc3~=dc or ds3~=ds or ped3~=ped then return bad('Mjerenje prekinuto.')end
 local excess=math.max(0,speed-limit)
 local code=excess>C.radarTolerance and (excess>=C.radarMajorOver and 'major_speed' or 'minor_speed') or 'none'
 local id=audit(org,a,r and r.vin,plate,'radar','Ručni limit prema RP znaku',code,dc,speed,limit)
 if not id or not auth(src,a,e,'radar',org) then return bad('Mjerenje nije potvrđeno.')end
 return good('Mjerenje evidentirano. Kazna nije automatska.',{id=id,plate=plate,speed=speed,limit=limit,excess=excess,suggested=code})
end)
-- Only the owner may file/withdraw; reports are allegations, not proof of a crime.
register('vehicleTheftReport',function(src,a,e,d)
 if type(d)~='table' or not alive(src) or UBPoliceIsJailed(src) or UBPoliceCustodyRestrained(src) then return bad()end
 local key=plateKey(clean(d.plate,1,32));local why=clean(d.reason,5,120)
 if #key<1 or #key>32 or not why then return bad('Unesi svoje tablice i RP razlog.')end
 local row=MySQL.single.await('SELECT ub_vin,plate FROM player_vehicles WHERE ub_plate_key=? AND citizenid=? AND state=0 AND stored_garage_id IS NULL AND ub_impound_id IS NULL',{key,a})
 if not row then return bad('Vozilo nije tvoje ili nije izvan garaže/depoa.')end
 local t=os.time();local prev=MySQL.scalar.await('SELECT MAX(created_at) FROM ub_police_vehicle_reports WHERE owner_cid=?',{a})
 if tonumber(prev) and t-tonumber(prev)<C.reportCooldown then return bad('Sačekaj prije nove prijave.')end
 if not same(src,a,e) then return bad()end
 local n=MySQL.update.await([[INSERT IGNORE INTO ub_police_vehicle_reports(vin,owner_cid,plate,reason,created_at)
 SELECT ub_vin,citizenid,plate,?,? FROM player_vehicles WHERE ub_vin=? AND citizenid=? AND ub_plate_key=? AND state=0 AND stored_garage_id IS NULL AND ub_impound_id IS NULL]],{why,t,row.ub_vin,a,key})
 return n==1 and good('Vozilo označeno kao prijavljeno ukradeno.') or bad('Prijava već postoji ili stanje nije potvrđeno.')
end)
register('vehicleTheftMine',function(src,a)
 local rows=MySQL.query.await("SELECT s.id,v.plate,s.reason FROM ub_police_vehicle_reports s JOIN player_vehicles v ON v.ub_vin=s.vin AND v.citizenid=s.owner_cid WHERE s.owner_cid=? AND s.status='active' ORDER BY s.id DESC LIMIT ?",{a,C.historyLimit})
 return good(nil,{rows=rows})
end)
register('vehicleTheftWithdraw',function(src,a,e,id)
 if not int(id,1,9007199254740991) then return bad()end
 local n=MySQL.update.await([[UPDATE ub_police_vehicle_reports SET status='withdrawn',active_slot=NULL,closed_at=GREATEST(created_at,?),closed_by=?,close_reason='Vlasnik povukao prijavu' WHERE id=? AND owner_cid=? AND status='active']],{os.time(),a,id,a})
 return n==1 and good('Prijava povučena.') or bad('Prijava nije dostupna.')
end)
register('vehicleTheftList',function(src,a,e)
 local org=auth(src,a,e,'traffic');if not org then return bad('Nemaš ovlaštenje.')end
 local rows=MySQL.query.await([[SELECT s.id,v.plate,s.reason FROM ub_police_vehicle_reports s JOIN player_vehicles v ON v.ub_vin=s.vin AND v.citizenid=s.owner_cid WHERE s.status='active' ORDER BY s.id DESC LIMIT ?]],{C.historyLimit})
 if not auth(src,a,e,'traffic',org) then return bad()end
 return good(nil,{rows=rows})
end)
AddEventHandler('playerDropped',function()local src=source;epochs[src]=(epochs[src] or 0)+1;last[src]=nil;for a,s in pairs(searches)do if s.src==src then searches[a]=nil end end end)
CreateThread(function()
 while not ready do
  local ok,r=pcall(MySQL.scalar.await,'SELECT COUNT(*) FROM ub_police_traffic_log')
  ready=ok and r~=nil
  if not ready then Wait(5000)end
 end
 while true do Wait(500);for a,s in pairs(searches)do
  if GetGameTimer()-s.at>(C.searchSeconds+15)*1000 or not same(s.src,a,s.epoch) or not sameScene(s.src,s.net,C.range,false,s.v,s.plate) then searches[a]=nil end
 end end
end)
