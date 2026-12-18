local inv=exports.ox_inventory
local busy={}
local function player(src) return exports.qbx_core:GetPlayer(src) end
local function near(src,other,radius)
 local a=GetPlayerPed(src); if a==0 then return false end
 if other then local b=GetPlayerPed(other); return b~=0 and GetPlayerRoutingBucket(src)==GetPlayerRoutingBucket(other) and #(GetEntityCoords(a)-GetEntityCoords(b))<=radius end
 return #(GetEntityCoords(a)-UBDocs.coords)<=radius
end
local function snapshot(src,kind,doc)
 local p=player(src); if not p then return end
 local d=p.PlayerData; local c=d.charinfo or {}; local out={name=(c.firstname or '')..' '..(c.lastname or ''),birth=c.birthdate or '',kind=kind,label=UBDocs.types[kind].label}
 if kind=='vehicle' then
  if not doc or not doc.vin then return end
  local r=MySQL.single.await('SELECT plate,vehicle,ub_registered_until FROM player_vehicles WHERE ub_vin=? AND citizenid=? AND plate=? AND ub_registration_revision=?',{doc.vin,d.citizenid,doc.vehicle_plate,doc.vehicle_revision})
  if not r or tonumber(r.ub_registered_until)<=os.time() then return end
  out.detail=('VIN: %s\n\nTablice: %s\n\nModel: %s\n\nVaži do: %s'):format(doc.vin,r.plate,r.vehicle,os.date('!%d.%m.%Y',r.ub_registered_until))
 elseif kind=='driving' then
  local list=exports.ub_autoskola:GetLicenses(d.citizenid); local cats={}; for k,v in pairs(list) do if v then cats[#cats+1]=k end end; table.sort(cats); if #cats==0 then return end; out.detail=table.concat(cats,', ')
 elseif kind=='bank' then out.detail=exports.ub_core:GetBankAccount(src); if not out.detail then return end
 elseif kind=='work' then out.detail=MySQL.scalar.await('SELECT job FROM ub_job_work WHERE citizenid=? LIMIT 1',{d.citizenid}) or 'Nezaposlen'
 end
 return out
end
local function issue(src,kind)
 local p=player(src); local cfg=UBDocs.types[kind]; if not p or not cfg or cfg.disabled or not near(src,nil,UBDocs.radius) then return false,'Izdavanje nije dostupno' end
 local cid=p.PlayerData.citizenid
 if busy[cid] then return false,'Zahtjev je u toku' end; busy[cid]=true
 local ok,result,msg=pcall(function()
  local data=snapshot(src,kind); if not data then return false,'Ne ispunjavaš uslove' end
  if MySQL.scalar.await("SELECT id FROM ub_documents WHERE citizenid=? AND kind=? AND status IN ('pending','paid','review') LIMIT 1",{cid,kind}) then return false,'Prethodni zahtjev zahtijeva provjeru administratora' end
  local old=MySQL.scalar.await("SELECT id FROM ub_documents WHERE citizenid=? AND kind=? AND status='active' LIMIT 1",{cid,kind})
  local amount=old and cfg.replace or cfg.first
  if not inv:CanCarryItem(src,'ub_document',1) then return false,'Nema mjesta u inventaru' end
  local id=MySQL.insert.await('INSERT INTO ub_documents (citizenid,kind,amount) VALUES (?,?,?)',{cid,kind,amount})
  if not id then return false,'Greška baze' end
  local current=player(src); if not current or current.PlayerData.citizenid~=cid then return false,'Karakter promijenjen' end
  if amount>0 then
   if (current.PlayerData.money.bank or 0)<amount then MySQL.update.await("UPDATE ub_documents SET status='failed' WHERE id=?",{id}); return false,'Nedovoljno novca u banci' end
   if not exports.ub_core:ChangeMoney(src,'bank',-amount,'Dokument '..id) then return false,'Uplata zahtijeva provjeru' end
   if not exports.ub_core:RecordStateRevenue('license',amount,'document_'..id) then return false,'Uplata zahtijeva provjeru' end
  end
  MySQL.update.await("UPDATE ub_documents SET status='paid' WHERE id=?",{id})
  current=player(src); if not current or current.PlayerData.citizenid~=cid then return false,'Karakter promijenjen' end
  local added=inv:AddItem(src,'ub_document',1,{documentId=id,owner=cid,label=cfg.label,description='UB-DOC-'..id})
  if not added then return false,'Izdavanje zahtijeva provjeru administratora' end
  local committed=MySQL.transaction.await({{query="UPDATE ub_documents SET status='revoked' WHERE citizenid=? AND kind=? AND status='active'",values={cid,kind}},{query="UPDATE ub_documents SET status='active' WHERE id=? AND status='paid'",values={id}}})
  if not committed then return false,'Aktivacija zahtijeva provjeru' end
  return true,'Dokument izdat: UB-DOC-'..id
 end)
 busy[cid]=nil; if not ok then print('[ub_documents] '..tostring(result)); return false,'Greška izdavanja; kontaktiraj administraciju' end; return result,msg
end
lib.callback.register('ub_documents:issue',function(src,kind) if type(kind)~='string' then return false,'Nepoznat dokument' end; return issue(src,kind) end)
local function inspect(src,slot,target)
 local p=player(src); if not p or type(slot)~='number' or slot%1~=0 then return false end
 local cid=p.PlayerData.citizenid; local item=inv:GetSlot(src,slot); local m=item and item.metadata
 if not item or item.name~='ub_document' or not m or m.owner~=cid then return false end
 local row=MySQL.single.await("SELECT * FROM ub_documents WHERE id=? AND citizenid=? AND status='active'",{tonumber(m.documentId) or 0,cid})
 if not row or not UBDocs.types[row.kind] then return false end
 local data=snapshot(src,row.kind,row); if not data then return false end
 local current=player(src); if not current or current.PlayerData.citizenid~=cid then return false end
 data.serial='UB-DOC-'..row.id
 if target then if not near(src,target,3.0) or not player(target) then return false end; TriggerClientEvent('ub_documents:display',target,data) else TriggerClientEvent('ub_documents:display',src,data) end
 return true
end
lib.callback.register('ub_documents:inspect',function(src,slot,target) if target~=nil and (type(target)~='number' or target%1~=0) then return false end; return inspect(src,slot,target) end)
exports('HasPhysicalDocument',function(src,kind)
 local p=player(src); if not p or not UBDocs.types[kind] then return false end
 local slots=inv:Search(src,'slots','ub_document') or {}; for _,s in pairs(slots) do local m=s.metadata or {}; if m.owner==p.PlayerData.citizenid and MySQL.scalar.await("SELECT id FROM ub_documents WHERE id=? AND citizenid=? AND kind=? AND status='active'",{tonumber(m.documentId) or 0,m.owner,kind}) then return snapshot(src,kind)~=nil end end; return false
end)
inv:registerHook('swapItems',function(payload)
 -- Only rearrangement inside the owner's own inventory is allowed.
 local p=player(payload.source); return p~=nil and payload.fromType=='player' and payload.toType=='player' and tonumber(payload.fromInventory)==payload.source and tonumber(payload.toInventory)==payload.source
end,{itemFilter={ub_document=true}})

lib.callback.register('ub_documents:issueVehicle',function(src,vin)
 local p=player(src); if not p or type(vin)~='string' or #vin~=36 or GetPlayerRoutingBucket(src)~=0 or not near(src,nil,UBDocs.radius) then return false,'Posjeti šalter dokumenata.' end
 local cid=p.PlayerData.citizenid
 if busy[cid] then return false,'Zahtjev u toku.' end
 busy[cid]=true
 local ok,result,msg=pcall(function()
  local r=MySQL.single.await('SELECT * FROM player_vehicles WHERE ub_vin=? AND citizenid=?',{vin,cid})
  if not r or tonumber(r.ub_registered_until)<=os.time() then return false,'Registracija nije važeća.' end
  if exports.ub_vehicles:VehicleCommerceBlocked(cid) then return false,'Transakcija u toku.' end
  if MySQL.scalar.await("SELECT id FROM ub_documents WHERE vin=? AND citizenid=? AND status IN ('pending','paid','review') LIMIT 1",{vin,cid}) then return false,'Zahtjev na provjeri.' end
  local old=MySQL.scalar.await("SELECT id FROM ub_documents WHERE vin=? AND citizenid=? AND vehicle_revision=? AND status='active' LIMIT 1",{vin,cid,r.ub_registration_revision})
  local fee=old and 50 or 0
  if not inv:CanCarryItem(src,'ub_document',1) then return false,'Nema mjesta u inventaru.' end
  local current=player(src); if not current or current.PlayerData.citizenid~=cid or (current.PlayerData.money.bank or 0)<fee then return false,'Nedovoljno sredstava ili promjena karaktera.' end
  local id=MySQL.insert.await("INSERT INTO ub_documents(citizenid,kind,amount,vin,vehicle_plate,vehicle_revision) VALUES(?,'vehicle',?,?,?,?)",{cid,fee,vin,r.plate,r.ub_registration_revision})
  if not id then return false,'Greška baze.' end
  current=player(src); if not current or current.PlayerData.citizenid~=cid then return false,'Zahtjev na provjeri.' end
  if fee>0 and (not exports.ub_core:ChangeMoney(src,'bank',-fee,'Saobraćajna '..id) or not exports.ub_core:RecordStateRevenue('registration',fee,'document_'..id)) then return false,'Uplata na provjeri.' end
  MySQL.update.await("UPDATE ub_documents SET status='paid' WHERE id=?",{id})
  current=player(src); if not current or current.PlayerData.citizenid~=cid then return false,'Zahtjev na provjeri.' end
  if not inv:AddItem(src,'ub_document',1,{documentId=id,owner=cid,label='Saobraćajna dozvola',description=r.plate..' | UB-DOC-'..id}) then return false,'Izdavanje na provjeri.' end
  if not MySQL.transaction.await({{query="UPDATE ub_documents SET status='revoked' WHERE vin=? AND citizenid=? AND status='active'",values={vin,cid}},{query="UPDATE ub_documents SET status='active' WHERE id=? AND status='paid'",values={id}}}) then return false,'Aktivacija na provjeri.' end
  return true,'Saobraćajna dozvola izdata.'
 end)
 busy[cid]=nil; if not ok then print(result); return false,'Greška izdavanja.' end; return result,msg
end)
exports('HasVehicleDocument',function(src,vin)
 local p=player(src); if not p then return false end
 for _,s in pairs(inv:Search(src,'slots','ub_document') or {}) do
  local m=s.metadata or {}; if m.owner==p.PlayerData.citizenid then
   local d=MySQL.single.await("SELECT * FROM ub_documents WHERE id=? AND citizenid=? AND vin=? AND kind='vehicle' AND status='active'",{tonumber(m.documentId) or 0,m.owner,vin})
   if d and snapshot(src,'vehicle',d) then return true end
  end
 end; return false
end)

-- G6.1: scoped server-only inspection. Does not open or transfer a player's inventory.
-- Only documents physically carried by the current target and verified in UB SQL are returned.
local policeKinds={id=true,passport=true,driving=true,vehicle=true,weapon=true,work=true}
local function docText(v,max,fallback)
 if type(v)~='string' or #v<1 or #v>max or v:find('%c') or v:find('[<>^]') then return fallback end
 return v
end
local function physicalDocs(src,expected)
 local p=player(src);if not p or p.PlayerData.citizenid~=expected then return nil end
 local slots=inv:GetInventoryItems(src)
 if type(slots)~='table' then return nil end
 local docs,seen,signature={}, {}, {}
 local unverified=0
 for k,item in pairs(slots)do
  if type(item)=='table' and item.name=='ub_document' then
   local m=type(item.metadata)=='table' and item.metadata or {}
   local id=tonumber(m.documentId)
   local slot=tonumber(item.slot or k)
   local valid=id and id%1==0 and id>=1 and id<=9007199254740991 and m.owner==expected and tonumber(item.count)==1 and slot and slot%1==0 and slot>0
   if not valid or seen[id] then unverified=unverified+1
   else
    seen[id]=true;docs[#docs+1]={id=id,slot=slot};signature[#signature+1]=('%d:%d'):format(slot,id)
   end
  end
 end
 if #docs>200 then return nil end
 table.sort(signature)
 return docs,table.concat(signature,',')..'|'..unverified,unverified
end
exports('GetPoliceDocumentSnapshot',function(src,expected,mode)
 if GetInvokingResource()~='ub_police' or type(src)~='number' or type(expected)~='string' or (mode~='identify' and mode~='documents') then return nil end
 local docs,signature,unverified=physicalDocs(src,expected)
 if not docs then return nil end
 local p=player(src);if not p or p.PlayerData.citizenid~=expected then return nil end
 local c=p.PlayerData.charinfo or {}
 local rpName=docText(c.firstname,50,nil) and docText(c.lastname,50,nil) and (c.firstname..' '..c.lastname) or nil
 local birth=docText(c.birthdate,30,'Nepoznat')
 local result={identityVerified=false,documents={},missing={},unverified=0}
 local rows={}
 if #docs>0 then
  local params,marks={expected},{}
  for _,d in ipairs(docs)do params[#params+1]=d.id;marks[#marks+1]='?' end
  local data=MySQL.query.await('SELECT id,kind,status,vin,vehicle_plate,vehicle_revision FROM ub_documents WHERE citizenid=? AND id IN ('..table.concat(marks,',')..')',params)
  if type(data)~='table' then return nil end
  for _,r in ipairs(data)do rows[tonumber(r.id)]=r end
 end
 local found={}
 for _,d in ipairs(docs)do
  local r=rows[d.id]
  if not r then unverified=unverified+1
  elseif policeKinds[r.kind] and (mode=='documents' or r.kind=='id' or r.kind=='passport') then
   local entry={kind=r.kind,label=UBDocs.types[r.kind].label,serial='UB-DOC-'..d.id,state='invalid',detail='Dokument nije aktivan u registru.'}
   found[r.kind]=true
   if r.status=='active' then
    if r.kind=='id' or r.kind=='passport' then
     if rpName then entry.state='valid';entry.detail='Fizički dokument potvrđen.';result.identityVerified=true;result.name=rpName;result.birth=birth
     else entry.detail='Identitet iz registra nije dostupan.' end
    elseif r.kind=='driving' then
     local states=exports.ub_autoskola:GetPoliceLicenseStatus(expected)
     if type(states)~='table' then return nil end
     entry.categories=states;local valid=false
     for _,s in ipairs(states)do if s.state=='valid' then valid=true end end
     entry.state=valid and 'valid' or 'invalid'
     entry.detail=valid and 'Najmanje jedna aktivna kategorija; vidi pojedinačne statuse.' or 'Nema aktivne kategorije.'
    elseif r.kind=='vehicle' then
     local v=r.vin and r.vehicle_plate and r.vehicle_revision and MySQL.single.await('SELECT plate,vehicle,ub_registered_until FROM player_vehicles WHERE ub_vin=? AND citizenid=? AND plate=? AND ub_registration_revision=?',{r.vin,expected,r.vehicle_plate,r.vehicle_revision})
     if v and tonumber(v.ub_registered_until) and tonumber(v.ub_registered_until)>os.time() then
      entry.state='valid';entry.detail=('Tablice: %s | Model: %s | Važi do: %s'):format(docText(v.plate,16,'?'),docText(v.vehicle,60,'?'),os.date('!%d.%m.%Y',tonumber(v.ub_registered_until)))
     else entry.detail='Registracija istekla ili vozilo/izdanje ne odgovara.' end
    elseif r.kind=='work' then
     local job=MySQL.scalar.await('SELECT job FROM ub_job_work WHERE citizenid=? LIMIT 1',{expected})
     entry.state='valid';entry.detail='Radna knjižica: '..docText(job,64,'Nezaposlen')
    elseif r.kind=='weapon' then
     -- Weapon licensing was not activated in D5; an old row is not authority to issue a permit.
     entry.state='unverified';entry.detail='Registar dozvola za oružje još nije aktiviran.'
    end
   end
   result.documents[#result.documents+1]=entry
  end
 end
 for _,kind in ipairs(mode=='identify' and {'id','passport'} or {'id','passport','driving','vehicle','weapon','work'})do
  if not found[kind] then result.missing[#result.missing+1]=UBDocs.types[kind].label end
 end
 result.unverified=mode=='documents' and unverified or 0
 -- Refuse if identity, inventory or physically held document slots changed during asynchronous queries.
 local final,signature2=physicalDocs(src,expected)
 if not final or signature2~=signature then return nil end
 table.sort(result.documents,function(a,b)return a.serial<b.serial end)
 return result
end)
