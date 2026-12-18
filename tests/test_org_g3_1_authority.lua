-- Authority must work for an owner who is an ordinary member of another org.
local callbacks,ex={},{}
local people={[1]={citizenid='HEAD'},[2]={citizenid='ADMIN'},[3]={citizenid='OWNER'},[4]={citizenid='LEADER'},[5]={citizenid='TARGET'},[6]={citizenid='OUTSIDER'}}
local orgs={
 [1]={id=1,kind='police',label='MUP',enabled=1,revision=1},
 [2]={id=2,kind='gang',label='Privatna',enabled=1,revision=1,member_limit=30},
 [3]={id=3,kind='legal',label='Druga',enabled=1,revision=1}}
local memberships={OWNER={id=1,rank=1},LEADER={id=2,rank=10}}
local last,headAce=true,true
local calls=0
function GetPlayers()return {'1','2','3','4','5','6'}end
function IsPlayerAceAllowed(s,k)return s==1 and k=='ub.org.head' and headAce or s==2 and k=='ub.org.admin'end
function CreateThread()end
function AddEventHandler()end
function TriggerClientEvent()end
exports=setmetatable({qbx_core={GetPlayer=function(_,s)return people[s] and {PlayerData=people[s]}end},ox_inventory={Items=function()return true end}},{__call=function(_,n,f)ex[n]=f end})
lib={callback={register=function(n,f)callbacks[n]=f end}}
local function copy(t)if not t then return end;local a={};for k,v in pairs(t)do a[k]=v end;return a end
MySQL={single={await=function(q,p)
 if q:find('ub_org_members m',1,true) then
  local m=memberships[p[1]];if not m then return end
  local o=copy(orgs[m.id]);o.rank_no=m.rank;o.permissions=m.rank==10 and 31 or 0;return o
 end
 return copy(orgs[p[1]])
end},scalar={await=function()return 1 end},query={await=function(q,p)
 if q:find('^CALL') then
  calls=calls+1;last={q,p};local o=assert(orgs[p[2]])
  if q:find('ub_org_authority_set',1,true) then
   if p[5]=='none' then o.authority_cid=nil;o.authority_mode='none' else o.authority_cid=p[4];o.authority_mode=p[5] end
  elseif q:find('ub_org_member(',1,true) then
   assert(p[7]==2 or p[7]==3 or p[7]==1)
   if p[6]=='leader' then
    assert(p[7]==2 or p[7]==3 and o.authority_cid==p[1])
    for _,m in pairs(memberships) do if m.id==o.id and m.rank==10 then m.rank=1 end end
    memberships[p[4]]={id=o.id,rank=10}
   elseif p[6]=='unleader' then
    assert(p[7]==2 or p[7]==3 and o.authority_cid==p[1]);memberships[p[4]].rank=1
   end
  end
  o.revision=o.revision+1;return {}
 end
 if q:find('FROM ub_organizations o',1,true) then
  local a={};for _,o in pairs(orgs)do a[#a+1]=copy(o)end;return a
 end
 return {}
end}}
dofile('resources/ub_core/shared/organizations.lua')
dofile('resources/ub_core/shared/organization_assets.lua')
dofile('resources/ub_core/server/organizations.lua')
local function c(n,s,d)return callbacks['ub_core:server:'..n](s,d)end
local function a(s,id,action,d)
 d=d or {};d.id=id;d.action=action;d.revision=d.revision or orgs[id].revision;return c('orgAdminAction',s,d)
end
local function target(who)return {targetMode='cid',target=who}end
local function grant(s,id,who,mode)local d=target(who);d.authorityMode=mode;return a(s,id,'authority_set',d)end
assert(not a(2,2,'leader',target('TARGET')).ok and not a(4,2,'leader',target('TARGET')).ok)
assert(not a(2,2,'member_remove',target('LEADER')).ok and not a(2,2,'member_rank',{targetMode='cid',target='LEADER',rank=1}).ok)
assert(not c('orgManageAction',4,{id=2,revision=1,action='transfer',target='TARGET'}).ok)
assert(not grant(2,2,'OWNER','private').ok and not grant(1,1,'OWNER','private').ok and calls==0)
assert(a(1,2,'leader',target('TARGET')).ok and last[2][7]==2 and memberships.TARGET.rank==10 and memberships.LEADER.rank==1)
assert(grant(1,2,'OWNER','private').ok and orgs[2].authority_cid=='OWNER' and memberships.OWNER.id==1)
local r=c('orgAdminList',3,true);assert(r.ok and #r.rows==1 and r.rows[1].id==2 and not r.canCreate)
assert(not c('orgAdminList',3,false).ok)
assert(not c('orgAdminView',3,1).ok and not c('orgAdminView',3,3).ok)
assert(not c('orgAdminView',2,2).ok)
r=c('orgAdminView',3,2);assert(r.ok and r.canLeader and r.authority and not r.head and r.financeMode=='authority')
assert(not grant(3,2,'OUTSIDER','private').ok and not a(3,2,'authority_revoke').ok)
assert(not a(3,2,'configure',{kind='police',label='Lažni MUP',limit=20,level=0,cap=100,enabled=1}).ok)
assert(not a(3,2,'configure',{kind='gang',label='Nova banda',limit=31,level=0,cap=100,enabled=1}).ok)
assert(a(3,2,'configure',{kind='gang',label='Nova banda',limit=30,level=0,cap=100,enabled=1}).ok)
assert(a(1,2,'configure',{kind='gang',label='Nova banda',limit=45,level=0,cap=100,enabled=1}).ok)
assert(a(3,2,'leader_remove',target('TARGET')).ok and last[2][7]==3 and memberships.TARGET.rank==1)
assert(a(3,2,'leader',target('LEADER')).ok and memberships.LEADER.rank==10 and last[2][7]==3)
assert(not a(3,3,'leader',target('OUTSIDER')).ok)
assert(not ex.CanTakeIllegalJob(3,false)) -- ownership does not change actual legal membership
assert(not ex.HasOrganizationPermission(3,'finance')) -- no operational rank via ownership
local rev=orgs[2].revision
assert(a(1,2,'authority_revoke').ok and not orgs[2].authority_cid and memberships.LEADER.rank==10)
assert(not a(3,2,'leader',{targetMode='cid',target='TARGET',revision=rev}).ok)
assert(not a(3,2,'leader',target('TARGET')).ok)
assert(grant(1,1,'OWNER','delegate').ok and orgs[1].authority_mode=='delegate')
assert(grant(1,2,'OWNER','private').ok and #c('orgAdminList',3,true).rows==2)
headAce=false;assert(not a(1,2,'authority_revoke').ok);headAce=true
people[3].citizenid='OTHER_CHARACTER';assert(not c('orgAdminView',3,2).ok and #c('orgAdminList',3,true).rows==0)
print('G3.1 authority mock: head-only grant, leader appointment and removal, scoped owner outside membership, protected leader, multiple organizations, revocation, private treasury boundary, character identity')
