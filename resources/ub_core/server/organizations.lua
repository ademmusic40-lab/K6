-- G3.1: canonical UB membership, internal management and administrative configuration.
local C=UBOrgConfig
local mutations=false
local invites,offerCooldown={},{}
local offerSerial=0
local offerBoot=tostring(os.time())..':'..tostring(math.random(1,2147483647))
local function player(src)
 local p=exports.qbx_core:GetPlayer(src)
 return p and p.PlayerData
end
local function cid(src)
 local p=player(src);return p and C.text(p.citizenid,1,50) and p.citizenid or nil
end
local function head(src)
 return src>0 and IsPlayerAceAllowed(src,C.headAce)
end
local function admin(src)
 return src>0 and (head(src) or IsPlayerAceAllowed(src,C.adminAce)) and cid(src) or nil
end
-- Authority belongs to a character, not membership. Roles: 2=head, 3=authority, 1=ordinary admin.
function UBOrganizationAuthorityRole(src,org,actor)
 if not org or not actor or cid(src)~=actor then return nil end
 if head(src) then return 2 end
 if org.authority_cid==actor and (org.authority_mode=='delegate' or org.authority_mode=='private') then return 3 end
 if not org.authority_cid and admin(src)==actor then return 1 end
end
local function fail(s)return {ok=false,message=s or 'Radnja nije potvrđena. Osvježi stanje.'}end
local function success(s)return {ok=true,message=s or 'Promjena sačuvana.'}end
local function mode(k)return type(k)=='string' and C.types[k]~=nil end
local function int(v,a,b)return C.int(v,a,b)end
local function rowFor(id)
 return MySQL.single.await('SELECT * FROM ub_organizations WHERE id=?',{id})
end
local function safe(fn,...)
 local ok,a=pcall(fn,...);if not ok then print('[UB G2] '..tostring(a));return fail() end;return a
end
local function mutate(fn,...)
 if mutations then return fail('Druga izmjena je u toku; osvježi i pokušaj ponovo.') end
 mutations=true;local r=safe(fn,...);mutations=false;return r
end
function UBOrganizationForCid(id)
 if not C.text(id,1,50) then return nil,false end
 local ok,row=pcall(MySQL.single.await,[[SELECT o.id,o.code,o.label,o.kind,o.enabled,o.member_limit,o.min_level,o.payroll_cap,o.balance,o.illegal_balance,o.revision,o.hq_x,o.hq_y,o.hq_z,m.rank_no,r.label AS rank_label,r.salary,r.permissions FROM ub_org_members m
 JOIN ub_organizations o ON o.id=m.org_id JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no WHERE m.citizenid=?]],{id})
 if not ok then return nil,false end
 return row,true
end
exports('GetOrganizationByCid',UBOrganizationForCid)
local function canTakeIllegalJob(src,requiresGang)
 local p=player(src);if not p or not p.citizenid then return false,'Nema aktivnog karaktera.' end
 if p.job and C.legacyLegalJobs[p.job.name] then return false,'Član legalne službe ne može raditi ilegalne poslove.' end
 for name in pairs(type(p.jobs)=='table' and p.jobs or {}) do if C.legacyLegalJobs[name] then return false,'Član legalne službe ne može raditi ilegalne poslove.' end end
 local org,ok=UBOrganizationForCid(p.citizenid)
 if not ok or cid(src)~=p.citizenid then return false,'Registar organizacija nije dostupan.' end
 if org and C.legal[org.kind] then return false,'Član legalne organizacije ne može raditi ilegalne poslove.' end
 if requiresGang and (not org or org.kind~='gang' or tonumber(org.enabled)~=1) then return false,'Moraš biti član aktivne ulične bande.' end
 return true
end
exports('CanTakeIllegalJob',canTakeIllegalJob)
lib.callback.register('ub_core:server:illegalJobEligibility',function(src)
 local allowed,why=canTakeIllegalJob(src,false)
 return {allowed=allowed==true,reason=why}
end)
local function coords(src)
 local ped=GetPlayerPed(src)
 if ped==0 or GetPlayerRoutingBucket(src)~=0 or GetVehiclePedIsIn(ped,false)~=0 or GetEntityHealth(ped)<=0 then return end
 local p=GetEntityCoords(ped)
 if not p or math.abs(p.x)>10000 or math.abs(p.y)>10000 or math.abs(p.z)>3000 then return end
 return {x=p.x,y=p.y,z=p.z,w=GetEntityHeading(ped)}
end
local function target(d)
 if d.targetMode=='online' then
  local id=tonumber(d.target)
  if not int(id,1,65535) then return end
  return cid(id)
 elseif d.targetMode=='cid' and C.text(d.target,1,50) then return d.target end
end
local function rankExists(id,n)
 return int(n,1,10) and MySQL.scalar.await('SELECT rank_no FROM ub_org_ranks WHERE org_id=? AND rank_no=?',{id,n})~=nil
end
local function configure(d)
 return C.text(d.label,3,80) and mode(d.kind) and int(d.limit,1,C.maxMemberLimit) and int(d.level,0,100) and int(d.cap,0,100000) and int(d.enabled,0,1)
end
local function call(query,params)
 local result=MySQL.query.await(query,params)
 if result==nil or result==false then return fail('SQL nije potvrdio radnju. Osvježi stanje.') end
 return success()
end
lib.callback.register('ub_core:server:orgAdminList',function(src,managedOnly)
 local actor=cid(src);if not actor then return fail('Nemaš aktivnog karaktera.') end
 return safe(function()
  local isHead=head(src);local isAdmin=admin(src)==actor
  if not managedOnly and not isAdmin then return fail('Nemaš administratorsko ovlaštenje.') end
  local sql=[[SELECT o.id,o.code,o.label,o.kind,o.enabled,o.revision,o.member_limit,o.authority_cid,o.authority_mode,
   (SELECT COUNT(*) FROM ub_org_members m WHERE m.org_id=o.id) AS members FROM ub_organizations o]]
  local params={}
  if managedOnly then sql=sql..' WHERE o.authority_cid=?';params={actor}
  elseif not isHead then sql=sql..' WHERE o.authority_cid IS NULL OR o.authority_cid=?';params={actor} end
  local rows=MySQL.query.await(sql..' ORDER BY o.label LIMIT 100',params)
  if not rows or cid(src)~=actor or not managedOnly and (admin(src)~=actor or isHead~=head(src)) then return fail('Sesija prekinuta.') end
  -- Also filter returned rows server-side.
  local out={}
  for _,o in ipairs(rows) do
   if (not managedOnly or o.authority_cid==actor) and UBOrganizationAuthorityRole(src,o,actor) then out[#out+1]=o end
  end
  return {ok=true,rows=out,canCreate=not managedOnly and isAdmin,head=isHead,managedOnly=managedOnly==true}
 end)
end)
lib.callback.register('ub_core:server:orgAdminView',function(src,id)
 local actor=cid(src);if not actor or not int(id,1,2147483647) then return fail('Nema ovlaštenja ili pogrešna organizacija.') end
 return safe(function()
  local org=rowFor(id);local role=UBOrganizationAuthorityRole(src,org,actor);if not role then return fail('Nemaš nadležnost nad organizacijom.') end
  local ranks=MySQL.query.await('SELECT * FROM ub_org_ranks WHERE org_id=? ORDER BY rank_no',{id}) or {}
  local members=MySQL.query.await([[SELECT m.citizenid,m.rank_no,r.label AS rank_label,m.joined_at FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no WHERE m.org_id=? ORDER BY m.rank_no DESC,m.citizenid]],{id}) or {}
  local vehicles=MySQL.query.await('SELECT * FROM ub_org_vehicles_config WHERE org_id=? ORDER BY model',{id}) or {}
  local items=MySQL.query.await('SELECT * FROM ub_org_equipment_config WHERE org_id=? ORDER BY item_name',{id}) or {}
  local audit=MySQL.query.await('SELECT actor,action,detail,created_at FROM ub_org_audit WHERE org_id=? ORDER BY id DESC LIMIT 40',{id}) or {}
  local newer=rowFor(id);if UBOrganizationAuthorityRole(src,newer,actor)~=role or not newer or tonumber(newer.revision)~=tonumber(org.revision) then return fail('Stanje se promijenilo. Osvježi.') end
  return {ok=true,org=org,ranks=ranks,members=members,vehicles=vehicles,items=items,audit=audit,head=role==2,authority=role==3,canLeader=role==2 or role==3,financeMode=role==3 and 'authority' or 'admin'}
 end)
end)
lib.callback.register('ub_core:server:orgAdminAction',function(src,d)
 local actor=cid(src);if not actor or type(d)~='table' or type(d.action)~='string' then return fail('Nema administratorskog ovlaštenja.') end
 return mutate(function()
  local action=d.action
  local org,role
  local function exec(query,params)
   if action=='create' then
    if admin(src)~=actor or d.limit~=C.defaultMemberLimit and not head(src) then return fail('Sesija ili ovlaštenje promijenjeno.') end
   else
    local latest=rowFor(d.id)
    if UBOrganizationAuthorityRole(src,latest,actor)~=role or not latest or tonumber(latest.revision)~=d.revision then return fail('Nadležnost ili stanje promijenjeno.') end
   end
   return call(query,params)
  end
  if action=='create' then
   if admin(src)~=actor then return fail('Samo administrator može kreirati novu organizaciju.') end
   if not head(src) then d.limit=C.defaultMemberLimit elseif d.limit==nil then d.limit=C.defaultMemberLimit end
   if not C.key(d.code,32) or not configure(d) then return fail('Provjeri naziv, kod, tip i granice.') end
   if tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM ub_organizations'))>=C.maxOrganizations then return fail('Limit organizacija.') end
   return exec('CALL ub_org_create(?,?,?,?,?,?,?)',{actor,d.code:lower(),d.label,d.kind,d.limit,d.level,d.cap})
  end
  local id,rev=d.id,d.revision
  if not int(id,1,2147483647) or not int(rev,1,9007199254740991) then return fail('Osvježi organizaciju.') end
  org=rowFor(id);role=UBOrganizationAuthorityRole(src,org,actor)
  if not role then return fail('Nemaš nadležnost nad organizacijom.') end
  if not org or tonumber(org.revision)~=rev then return fail('Stari prikaz; osvježi organizaciju.') end
  if action=='authority_set' or action=='authority_revoke' then
   if role~=2 then return fail('Samo glavni admin dodjeljuje ili oduzima nadležnost.') end
   local who,modeValue
   if action=='authority_set' then
    who=target(d);modeValue=d.authorityMode
    if not who or (modeValue~='private' and modeValue~='delegate') or modeValue=='private' and C.public[org.kind] then return fail('Neispravan karakter ili tip nadležnosti.') end
   end
   return exec('CALL ub_org_authority_set(?,?,?,?,?)',{actor,id,rev,who or '',modeValue or 'none'})
  elseif action=='configure' then
   if role~=2 and tonumber(d.limit)~=tonumber(org.member_limit) then return fail('Samo glavni admin mijenja limit članova.') end
   if role~=2 and d.kind~=org.kind then return fail('Samo glavni admin mijenja tip organizacije.') end
   if org.authority_cid and d.kind~=org.kind then return fail('Prvo ukini nadležnost prije promjene tipa.') end
   if not configure(d) then return fail('Neispravne postavke.') end
   return exec('CALL ub_org_configure(?,?,?,?,?,?,?,?,?)',{actor,id,rev,d.label,d.kind,d.limit,d.level,d.cap,d.enabled})
  elseif action=='hq' then
   local p=coords(src);if not p then return fail('Mapiraj pješke u glavnom svijetu.') end
   return exec('CALL ub_org_hq(?,?,?,?,?,?,?)',{actor,id,rev,p.x,p.y,p.z,p.w})
  elseif action=='rank' or action=='rank_remove' then
   if not int(d.rank,1,10) or action=='rank_remove' and (d.rank==1 or d.rank==10 or org.kind=='police' and d.rank>=2 and d.rank<=5) then return fail('Neispravan čin.') end
   if action=='rank' and (not C.text(d.label,1,60) or not int(d.salary,0,5000) or not int(d.flags,0,31)) then return fail('Provjeri čin, platu i ovlaštenja.') end
   return exec('CALL ub_org_rank(?,?,?,?,?,?,?,?)',{actor,id,rev,d.rank,action=='rank' and d.label or '',action=='rank' and d.salary or 0,action=='rank' and d.flags or 0,action=='rank_remove' and 1 or 0})
  elseif action=='member_add' or action=='member_rank' or action=='member_remove' or action=='leader' or action=='leader_remove' then
   if (action=='leader' or action=='leader_remove') and role==1 then return fail('Samo glavni admin ili nadležna osoba smije imenovati ili smijeniti lidera.') end
   local who=target(d);if not who then return fail('Karakter nije pronađen.') end
   if action=='member_remove' or action=='member_rank' or action=='leader_remove' then
    local m,read=UBOrganizationForCid(who)
    if not read or not m or tonumber(m.id)~=id then return fail('Karakter nije član ove organizacije.') end
    if action=='leader_remove' and tonumber(m.rank_no)~=10 then return fail('Karakter nije lider.') end
    if action~='leader_remove' and tonumber(m.rank_no)==10 then return fail('Lider se smjenjuje isključivo posebnom radnjom.') end
   end
   local rank=action=='leader' and 10 or (action=='member_remove' or action=='leader_remove') and 1 or d.rank
   if not int(rank,1,10) or action~='leader' and rank==10 then return fail('Čin 10 dodjeljuje se samo kroz lidera.') end
   local op=({member_add='add',member_rank='setrank',member_remove='remove',leader='leader',leader_remove='unleader'})[action]
   return exec('CALL ub_org_member(?,?,?,?,?,?,?)',{actor,id,rev,who,rank,op,role})
  elseif action=='vehicle' or action=='vehicle_remove' or action=='vehicle_map' then
   if not C.key(d.model,32) then return fail('Neispravan model.') end
   if action=='vehicle' and (not UBOrgAssets.modelAllowed(org.kind,d.model:lower()) or not int(d.quantity,1,20) or not rankExists(id,d.rank)) then return fail('Provjeri broj i čin.') end
   local p={x=0,y=0,z=0,w=0}
   if action=='vehicle_map' then p=coords(src) end
   if not p then return fail('Mapiraj pješke u glavnom svijetu.') end
   return exec('CALL ub_org_vehicle(?,?,?,?,?,?,?,?,?,?,?,?)',{actor,id,rev,d.model:lower(),action=='vehicle' and d.quantity or 1,action=='vehicle' and d.rank or 1,action=='vehicle_remove' and 1 or 0,action=='vehicle_map' and 1 or 0,p.x,p.y,p.z,p.w})
  elseif action=='equipment' or action=='equipment_remove' then
   if not C.key(d.item,64) then return fail('Neispravan naziv predmeta.') end
   if action=='equipment' then
    if not UBOrgAssets.itemAllowed(org.kind,d.item) or not int(d.quantity,1,1000) or not rankExists(id,d.rank) or not exports.ox_inventory:Items(d.item) then return fail('Predmet ne postoji u ox_inventory ili su granice pogrešne.') end
   end
   return exec('CALL ub_org_equipment(?,?,?,?,?,?,?)',{actor,id,rev,d.item,action=='equipment' and d.quantity or 1,action=='equipment' and d.rank or 1,action=='equipment_remove' and 1 or 0})
  end
  return fail('Nepoznata radnja.')
 end)
end)
-- Only RP name and membership data leave the server. No raw character JSON.
local function rpName(info,fallback)
 if type(info)=='string' then
  local ok,val=pcall(function()return json.decode(info)end);info=ok and val or nil
 end
 if type(info)=='table' and C.text(info.firstname,1,50) and C.text(info.lastname,1,50) then return info.firstname..' '..info.lastname end
 return fallback
end
local function online()
 local rows={}
 for _,v in ipairs(GetPlayers()) do
  local src=tonumber(v);local p=src and player(src)
  if p and C.text(p.citizenid,1,50) then rows[p.citizenid]={src=src,name=rpName(p.charinfo,p.citizenid)} end
 end
 return rows
end
local function findOnline(who)
 for _,v in ipairs(GetPlayers()) do local s=tonumber(v);if s and cid(s)==who then return s end end
end
local function inform(who,description,kind)
 pcall(function()
  local s=findOnline(who)
  if s then TriggerClientEvent('ox_lib:notify',s,{title='Organizacija',description=description,type=kind or 'inform'}) end
 end)
end
local function active(org)return org and tonumber(org.enabled)==1 end
local function sameOrg(a,b)return a and b and tonumber(a.id)==tonumber(b.id) end
local function sameRevision(a,b)return sameOrg(a,b) and tonumber(a.revision)==tonumber(b.revision) end
local function has(org,permission)
 return active(org) and ((tonumber(org.permissions) or 0)&permission)==permission
end
-- For future integration only; this is membership/rank eligibility, not authorization for a concrete financial or police action.
exports('HasOrganizationPermission',function(src,key)
 local p=C.permissions[key];local actor=cid(src)
 if not p or not actor then return false end
 local org,ok=UBOrganizationForCid(actor)
 if not ok or cid(src)~=actor or not has(org,p) then return false end
 return true,org
end)
local function currentOffer(who,src)
 local q=invites[who]
 if q and (q.expire<=os.time() or q.targetSrc~=src or cid(q.actorSrc)~=q.actor) then invites[who]=nil;q=nil end
 return q
end
lib.callback.register('ub_core:server:orgMy',function(src)
 local c=cid(src);if not c then return fail() end
 local row,ok=UBOrganizationForCid(c)
 if not ok or cid(src)~=c then return fail('Registar nedostupan.') end
 local q=currentOffer(c,src)
 return {ok=true,org=row,invite=q and {label=q.label,kind=q.kind,token=q.token,expires=math.max(0,q.expire-os.time())} or nil}
end)
lib.callback.register('ub_core:server:orgMemberView',function(src)
 local actor=cid(src);if not actor then return fail() end
 return safe(function()
  local org,ok=UBOrganizationForCid(actor)
  if not ok or not active(org) then return fail('Nema aktivne organizacije.') end
  local id=tonumber(org.id)
  local members=MySQL.query.await([[SELECT m.citizenid,m.rank_no,r.label AS rank_label,r.permissions,m.joined_at,p.charinfo AS character_info
   FROM ub_org_members m JOIN ub_org_ranks r ON r.org_id=m.org_id AND r.rank_no=m.rank_no LEFT JOIN players p ON p.citizenid=m.citizenid
   WHERE m.org_id=? ORDER BY m.rank_no DESC,m.citizenid]],{id}) or {}
  local ranks=MySQL.query.await('SELECT rank_no,label,permissions FROM ub_org_ranks WHERE org_id=? ORDER BY rank_no',{id}) or {}
  local history={}
  if has(org,C.permissions.members) then
   history=MySQL.query.await([[SELECT actor,action,detail,created_at FROM ub_org_audit WHERE org_id=? AND action IN
    ('member_add','member_invite','member_setrank','member_rank','member_remove','member_leader','member_leave','member_transfer') ORDER BY id DESC LIMIT 40]],{id}) or {}
  end
  local newer,read=UBOrganizationForCid(actor)
  if not read or cid(src)~=actor or not active(newer) or not sameRevision(org,newer) then return fail('Članstvo se promijenilo. Osvježi meni.') end
  local present=online()
  local rows={}
  for _,m in ipairs(members) do
   local on=present[m.citizenid]
   rows[#rows+1]={citizenid=m.citizenid,name=on and on.name or rpName(m.character_info,m.citizenid),rank_no=tonumber(m.rank_no),rank_label=m.rank_label,permissions=tonumber(m.permissions),online=on~=nil,joined_at=m.joined_at}
  end
  return {ok=true,org={id=id,label=org.label,revision=tonumber(org.revision),rank_no=tonumber(org.rank_no),permissions=tonumber(org.permissions),member_limit=tonumber(org.member_limit)},self=actor,members=rows,ranks=ranks,history=history}
 end)
end)
local function issueOffer(src,actor,targetSrc,who,org)
 local now=os.time()
 if cid(src)~=actor or cid(targetSrc)~=who then return fail('Sesija prekinuta.') end
 if currentOffer(who,targetSrc) then return fail('Igrač već ima aktivan poziv.') end
 if (offerCooldown[actor] or 0)>now then return fail('Pričekaj nekoliko sekundi prije novog poziva.') end
 local n=0
 for _,q in pairs(invites) do
  if q.actor==actor and q.expire>now then
   n=n+1
  end
 end
 if n>=C.maxPendingOffers then return fail('Previše aktivnih poziva.') end
 offerSerial=offerSerial+1
 local token=offerBoot..':'..tostring(offerSerial)
 invites[who]={targetSrc=targetSrc,actorSrc=src,actor=actor,org=tonumber(org.id),revision=tonumber(org.revision),label=org.label,kind='join',token=token,expire=now+C.offerSeconds}
 offerCooldown[actor]=now+C.offerCooldown
 inform(who,'Poziv u '..org.label..' • /organizacija ('..C.offerSeconds..' s)')
 return success('Poziv poslan.')
end
lib.callback.register('ub_core:server:orgInvite',function(src,id)
 local actor=cid(src)
 if not actor or not int(id,1,65535) or src==id then return fail('Neispravan ID.') end
 return mutate(function()
  local who=cid(id);if not who then return fail('Igrač nije online.') end
  local org,ok=UBOrganizationForCid(actor)
  if not ok or not has(org,C.permissions.invite) then return fail('Nemaš pravo pozivanja.') end
  local existing,read=UBOrganizationForCid(who)
  if not read or existing or actor==who then return fail('Igrač već ima organizaciju ili registar nije dostupan.') end
  local rank=MySQL.single.await('SELECT permissions FROM ub_org_ranks WHERE org_id=? AND rank_no=1',{org.id})
  local base=rank and tonumber(rank.permissions);local rights=tonumber(org.permissions) or 0
  if not int(base,0,31) or (base & rights)~=base then return fail('Osnovni čin zahtijeva veće ovlasti.') end
  local count=tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM ub_org_members WHERE org_id=?',{org.id}))
  local level=tonumber(MySQL.scalar.await('SELECT level FROM ub_players_meta WHERE citizenid=?',{who})) or 0
  if not count or count>=tonumber(org.member_limit) then return fail('Organizacija je puna.') end
  if level<tonumber(org.min_level) then return fail('Igrač ne ispunjava minimalni level.') end
  local newer,valid=UBOrganizationForCid(actor)
  if not valid or not sameRevision(org,newer) or not has(newer,C.permissions.invite) then return fail('Stanje se promijenilo. Osvježi.') end
  return issueOffer(src,actor,id,who,org)
 end)
end)
lib.callback.register('ub_core:server:orgManageAction',function(src,d)
 local actor=cid(src)
 if not actor or type(d)~='table' or not int(d.id,1,2147483647) or not int(d.revision,1,9007199254740991) then return fail('Neispravan zahtjev.') end
 if d.action~='rank' and d.action~='remove' and d.action~='leave' then return fail('Nepoznata radnja.') end
 return mutate(function()
  local org,ok=UBOrganizationForCid(actor)
  if not ok or not org or tonumber(org.id)~=d.id or tonumber(org.revision)~=d.revision then return fail('Članstvo se promijenilo. Osvježi meni.') end
  if d.action=='leave' then
   if d.target and d.target~=actor then return fail('Možeš napustiti samo vlastito članstvo.') end
   if tonumber(org.rank_no)==10 then return fail('Za smjenu lidera obrati se glavnom adminu ili nadležnoj osobi.') end
   if cid(src)~=actor then return fail('Sesija prekinuta.') end
   local r=call('CALL ub_org_member_manage(?,?,?,?,?,?)',{actor,d.id,d.revision,actor,1,'leave'})
   return r.ok and success('Napustio si organizaciju.') or r
  end
  if not active(org) or not C.text(d.target,1,50) or d.target==actor then return fail('Neispravna radnja nad članom.') end
  local m,read=UBOrganizationForCid(d.target)
  if not read or not sameRevision(org,m) then return fail('Član nije u tvojoj organizaciji ili je stanje promijenjeno.') end
  if not C.canManage(org,m) then return fail('Ovaj čin ili ovlaštenja su zaštićeni.') end
  local rank=1
  if d.action=='rank' then
   if not int(d.rank,1,9) or d.rank==tonumber(m.rank_no) then return fail('Neispravan ili isti čin.') end
   local new=MySQL.single.await('SELECT rank_no,permissions FROM ub_org_ranks WHERE org_id=? AND rank_no=?',{d.id,d.rank})
   if not C.canManage(org,new) then return fail('Ne možeš dodijeliti taj čin.') end
   rank=d.rank
  end
  if cid(src)~=actor then return fail('Sesija prekinuta.') end
  local r=call('CALL ub_org_member_manage(?,?,?,?,?,?)',{actor,d.id,d.revision,d.target,rank,d.action})
  if r.ok then
   inform(d.target,d.action=='rank' and ('Tvoj čin u '..org.label..' je promijenjen. /organizacija') or ('Uklonjen si iz '..org.label..'.'))
   return success(d.action=='rank' and 'Čin promijenjen.' or 'Član uklonjen.')
  end
  return r
 end)
end)
lib.callback.register('ub_core:server:orgInviteAnswer',function(src,d)
 local who=cid(src)
 if not who or type(d)~='table' or type(d.accept)~='boolean' or not C.text(d.token,1,64) then return fail('Neispravan odgovor.') end
 return mutate(function()
  local q=currentOffer(who,src)
  if not q or q.kind~='join' or q.token~=d.token then return fail('Poziv je istekao ili nije isti poziv.') end
  invites[who]=nil -- one use, including on any denied or uncertain SQL operation
  if not d.accept then inform(q.actor,'Ponuda je odbijena.');return success('Ponuda odbijena.') end
  local org=rowFor(q.org)
  if not active(org) or cid(src)~=who or cid(q.actorSrc)~=q.actor then return fail('Poziv više nije važeći.') end
  local rev=tonumber(org.revision)
  local r=call('CALL ub_org_member_manage(?,?,?,?,?,?)',{q.actor,q.org,rev,who,1,'invite'})
  if r.ok then
   inform(q.actor,'Igrač je prihvatio poziv.','success')
   return success('Pristupio si organizaciji.')
  end
  return r
 end)
end)
AddEventHandler('playerDropped',function()
 local src=source
 for k,q in pairs(invites) do if q.targetSrc==src or q.actorSrc==src then invites[k]=nil end end
end)
CreateThread(function()
 while true do
  Wait(30000);local now=os.time()
  for k,q in pairs(invites) do if q.expire<=now then invites[k]=nil end end
  for k,t in pairs(offerCooldown) do if t<=now then offerCooldown[k]=nil end end
 end
end)
