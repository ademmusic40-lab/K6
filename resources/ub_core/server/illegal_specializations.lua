-- G7.1 real role selection. No rewards or illegal mission events are registered.
local C,S=UBOrgConfig,UBIllegalSpecializations
local ready=false
local locks,epochs,rates={},{},{}
local function player(s)local p=exports.qbx_core:GetPlayer(s);return p and p.PlayerData end
local function cid(s)local p=player(s);return p and C.text(p.citizenid,1,50) and p.citizenid or nil end
local function same(s,a,e)return a and cid(s)==a and (epochs[s] or 0)==e end
local function bad(m)return {ok=false,message=m or 'Izbor nije potvrđen.'}end
local function gate(s,gang)
 local good,r=pcall(function()return exports.ub_core:CanTakeIllegalJob(s,gang==true)end)
 return good and r==true
end
local last=function(a)return MySQL.single.await('SELECT role,selected_at,revision FROM ub_illegal_specializations WHERE citizenid=?',{a})end
local function level(a)return tonumber(MySQL.scalar.await('SELECT level FROM ub_players_meta WHERE citizenid=?',{a}))end
local function eligible(s,a,e,role,needOrg)
 local d=S.role(role)
 if not ready or not d or not same(s,a,e) or not gate(s,d.gang) then return nil end
 local l=level(a);if not l or l<d.level then return nil end
 local org,read=UBOrganizationForCid(a);if not read then return nil end
 if org and C.legal[org.kind] then return nil end
 if needOrg and (not org or not S.criminalKinds[org.kind] or tonumber(org.enabled)~=1) then return nil end
 if d.gang and (not org or org.kind~='gang' or tonumber(org.enabled)~=1) then return nil end
 if not same(s,a,e) then return nil end
 return {role=role,level=l,org=org and tonumber(org.id) or nil,orgKind=org and org.kind or nil}
end
-- Server-only validation for future RP mission resources. Selection is not mission completion.
local function getSpecialization(s,role,needOrg)
 local a,e=cid(s),epochs[s] or 0
 if not a or not ready or type(role)~='string' or not S.role(role) then return nil end
 local success,r=pcall(function()
  local selected=last(a)
  if not selected or selected.role~=role then return nil end
  local result=eligible(s,a,e,role,needOrg==true)
  local final=last(a)
  if not result or not final or selected.revision~=final.revision or final.role~=role or not same(s,a,e) then return nil end
  return result
 end)
 return success and r or nil
end
exports('GetIllegalSpecialization',getSpecialization)

-- Shared gate for future heist/vehicle/raid executors; no mission or reward occurs here.
exports('CanRunOrgSpecialMission',function(src,mission,targetId)
 local rule=type(mission)=='string' and S.orgMissions[mission]
 if not rule then return nil end
 local good,r=pcall(function()
  local d=getSpecialization(src,rule.role,true);local a=cid(src)
  if not d or not a or not C.int(d.org,1,2147483647) then return nil end
  local p=player(src);local m=p and p.metadata or {};local ped=GetPlayerPed(src)
  if ped==0 or GetEntityHealth(ped)<=0 or GetPlayerRoutingBucket(src)~=0 or m.isdead or m.inlaststand or GetResourceState('ub_police')~='started' then return nil end
  if exports.ub_police:IsPoliceJailed(src)~=false or exports.ub_police:IsPoliceDetainee(src)~=false or exports.ub_core:IsOrganizationOnDuty(src,d.org,'duty')~=true then return nil end
  if rule.rivalOnly then
   if not C.int(targetId,1,2147483647) or targetId==d.org then return nil end
   local target=MySQL.single.await('SELECT id,kind,enabled FROM ub_organizations WHERE id=?',{targetId})
   local own,read=UBOrganizationForCid(a)
   if not read or not S.rival(own,target) or tonumber(own.id)~=d.org then return nil end
   d.target=targetId
  elseif targetId~=nil then return nil end
  local final=getSpecialization(src,rule.role,true)
  if not final or final.org~=d.org or cid(src)~=a then return nil end
  return d
 end)
 return good and r or nil
end)
local function register(n,fn)
 lib.callback.register('ub_core:server:'..n,function(src,d)
  local a,e=cid(src),epochs[src] or 0;local t=GetGameTimer()
  if not ready or not a or locks[a] or rates[src] and t-rates[src]<500 then return bad('Registar nije spreman ili je zahtjev prebrz.')end
  locks[a]=true;rates[src]=t;local success,r=pcall(fn,src,a,e,d);locks[a]=nil
  if not success then print('[UB G7.1 roles] '..tostring(r));return bad()end
  return same(src,a,e) and r or bad('Sesija promijenjena.')
 end)
end
register('illegalRoleView',function(s,a,e)
 local r=last(a);local l=level(a);if not l then return bad()end
 local allow=gate(s,false);local gang=allow and gate(s,true)
 local rows={}
 for _,id in ipairs(S.order)do local d=S.roles[id]
  rows[#rows+1]={id=id,label=d.label,level=d.level,cap=d.cap,count=d.count,desc=d.description,allowed=allow and l>=d.level and (not d.gang or gang)}
 end
 return {ok=true,rows=rows,role=r and r.role or nil,revision=r and tonumber(r.revision) or 0,remaining=r and math.max(0,tonumber(r.selected_at)+S.switchSeconds-os.time()) or 0,allowed=allow,level=l}
end)
register('illegalRoleChoose',function(s,a,e,d)
 if type(d)~='table' or not C.int(d.revision,0,9007199254740991) or type(d.role)~='string' or (d.role~='' and not S.role(d.role))then return bad()end
 local before=last(a);if (before and tonumber(before.revision) or 0)~=d.revision then return bad('Osvježi meni.')end
 if d.role~='' then
  if not eligible(s,a,e,d.role,false) then return bad('Ne ispunjavaš uslove za specijalizaciju.')end
  if before and tonumber(before.selected_at)+S.switchSeconds>os.time() then return bad('Promjena specijalizacije još nije dostupna.')end
 elseif not before or not before.role then return bad('Nemaš izabranu specijalizaciju.')end
 if not same(s,a,e) then return bad()end
 local result=MySQL.query.await('CALL ub_illegal_role_choose(?,?,?)',{a,d.role,d.revision})
 local after=result and last(a)
 if not after or tonumber(after.revision)~=d.revision+1 or (after.role or '')~=d.role then return bad('Izbor nije potvrđen; osvježi meni.')end
 return {ok=true,message=d.role=='' and 'Specijalizacija napuštena.' or 'Specijalizacija izabrana. NPC zadaci i posebne misije dostupni su uz odgovarajuće uslove i aktivne mapirane lokacije.'}
end)
AddEventHandler('playerDropped',function()local s=source;epochs[s]=(epochs[s] or 0)+1;rates[s]=nil end)
CreateThread(function()
 local good,r=pcall(MySQL.scalar.await,"SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_illegal_role_choose'")
 ready=good and tonumber(r)==1
end)
