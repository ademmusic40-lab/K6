-- G2 Lua-side authorization. Mock DB verifies the exact routine arguments; live SQL fixture separately tests actual transactions.
local callbacks,ex,events={}, {}, {}
local clock=1700000000;os.time=function()return clock end
local people={
 [1]={citizenid='LEADER',charinfo={firstname='Lider',lastname='Prvi'}},
 [2]={citizenid='OFFICER',charinfo={firstname='Oficir',lastname='Drugi'}},
 [3]={citizenid='MEMBER',charinfo={firstname='Clan',lastname='Treci'}},
 [4]={citizenid='OUTSIDE'},[5]={citizenid='OTHER'},[6]={citizenid='PEER'},[7]={citizenid='POWER'},[8]={citizenid='JOINER'}
}
local orgs={[1]={id=1,label='MUP',kind='police',enabled=1,revision=1,member_limit=10,min_level=2},[2]={id=2,label='MC',kind='mc',enabled=1,revision=1,member_limit=10,min_level=0}}
local ranks={[1]={rank_no=1,label='Član',permissions=0},[2]={rank_no=2,label='Stariji član',permissions=1},[3]={rank_no=3,label='Skladiste',permissions=8},[5]={rank_no=5,label='Oficir',permissions=3},[10]={rank_no=10,label='Lider',permissions=31}}
local members={LEADER={id=1,rank=10},OFFICER={id=1,rank=5},MEMBER={id=1,rank=1},OFFLINE={id=1,rank=1},PEER={id=1,rank=5},POWER={id=1,rank=3},OTHER={id=2,rank=10}}
local writes,queries,notices=0,{},{}
local last,dbFailure,changeView
local function copy(t)local a={};for k,v in pairs(t) do a[k]=v end;return a end
local function membership(c)
 local m=members[c];if not m then return end
 local o=copy(orgs[m.id]);o.rank_no=m.rank;o.rank_label=ranks[m.rank].label;o.permissions=ranks[m.rank].permissions;return o
end
exports=setmetatable({qbx_core={GetPlayer=function(_,s)return people[s] and {PlayerData=people[s]}end}},{__call=function(_,n,f)ex[n]=f end})
lib={callback={register=function(n,f)callbacks[n]=f end}}
function IsPlayerAceAllowed()return false end
function GetPlayers()local a={};for s in pairs(people) do a[#a+1]=tostring(s) end;return a end
function TriggerClientEvent(n,s,d)notices[#notices+1]={s,d.description}end
function AddEventHandler(n,f)events[n]=f end
function CreateThread()end
local function sqlMutation(q,p)
 assert(q=='CALL ub_org_member_manage(?,?,?,?,?,?)')
 local actor,id,rev,target,rank,action=table.unpack(p)
 assert(orgs[id].revision==rev)
 if dbFailure then error('SQL refused') end
 writes=writes+1;last=p
 if action=='rank' then members[target].rank=rank
 elseif action=='remove' or action=='leave' then members[target]=nil
 elseif action=='transfer' then members[actor].rank=1;members[target].rank=10
 elseif action=='invite' then members[target]={id=id,rank=1}
 else error(action) end
 orgs[id].revision=rev+1
 return {}
end
MySQL={
 single={await=function(q,p)
  if q:find('ub_org_members m',1,true) then return membership(p[1]) end
  if q:find('SELECT rank_no,permissions FROM ub_org_ranks',1,true) then return ranks[p[2]] end
  if q:find('SELECT permissions FROM ub_org_ranks',1,true) then return ranks[1] end
  if q:find('SELECT * FROM ub_organizations',1,true) then return copy(orgs[p[1]]) end
  error(q)
 end},
 scalar={await=function(q,p)
  if q:find('SELECT COUNT',1,true) then local c=0;for _,v in pairs(members) do if v.id==p[1] then c=c+1 end end;return c end
  if q:find('SELECT level',1,true) then return p[1]=='OUTSIDE' and 1 or 3 end
  error(q)
 end},
 query={await=function(q,p)
  queries[#queries+1]=q
  if q:find('^CALL') then return sqlMutation(q,p) end
  if q:find('p.charinfo AS character_info',1,true) then
   local a={};for c,m in pairs(members) do if m.id==p[1] then a[#a+1]={citizenid=c,rank_no=m.rank,rank_label=ranks[m.rank].label,permissions=ranks[m.rank].permissions,character_info={firstname='Offline',lastname=c,phone='SECRET'}} end end
   if changeView then orgs[p[1]].revision=orgs[p[1]].revision+1 end
   return a
  end
  if q:find('SELECT rank_no,label,permissions',1,true) then local a={};for _,r in pairs(ranks) do a[#a+1]=r end;return a end
  if q:find('ub_org_audit',1,true) then return {{actor='LEADER',action='member_rank',detail='MEMBER',created_at='test'}} end
  error(q)
 end}
}
dofile('resources/ub_core/shared/organizations.lua')
dofile('resources/ub_core/shared/organization_assets.lua')
dofile('resources/ub_core/server/organizations.lua')
local function c(n,s,d)return callbacks['ub_core:server:'..n](s,d)end
local function manage(s,op,target,rank,id,rev)
 id=id or 1
 return c('orgManageAction',s,{id=id,revision=rev or orgs[id].revision,action=op,target=target,rank=rank,admin=true})
end
local function offer(s)return c('orgMy',s).invite end
local function answer(s,token,accept)return c('orgInviteAnswer',s,{token=token,accept=accept})end
assert(not c('orgMemberView',4).ok and not manage(4,'remove','MEMBER').ok)
local r=c('orgMemberView',3);assert(r.ok and #r.members==6 and #r.history==0)
for _,m in ipairs(r.members) do
 assert(not m.character_info and not m.phone and not m.serverId)
 if m.citizenid=='OFFLINE' then assert(not m.online and m.name=='Offline OFFLINE') end
end
assert(#c('orgMemberView',2).history==1)
changeView=true;assert(not c('orgMemberView',2).ok);changeView=false
assert(ex.HasOrganizationPermission(2,'members') and not ex.HasOrganizationPermission(3,'members'))
assert(not manage(3,'rank','OFFLINE',2).ok and not manage(2,'rank','OFFICER',2).ok)
assert(not manage(2,'remove','LEADER').ok and not manage(2,'remove','PEER').ok)
assert(not manage(2,'remove','POWER').ok and not manage(2,'rank','MEMBER',3).ok)
assert(not manage(2,'rank','MEMBER',5).ok and not manage(1,'rank','MEMBER',10).ok)
assert(not manage(1,'remove','OTHER').ok and not manage(1,'remove','MEMBER',nil,2).ok)
assert(not manage(2,'rank','MEMBER',2,1,orgs[1].revision-1).ok and writes==0)
assert(manage(2,'rank','MEMBER',2).ok and members.MEMBER.rank==2)
assert(manage(2,'remove','OFFLINE').ok and not members.OFFLINE and writes==2)
dbFailure=true;assert(not manage(2,'remove','MEMBER').ok and members.MEMBER.rank==2);dbFailure=false
assert(not manage(2,'transfer','MEMBER').ok and not manage(1,'leave').ok)
assert(not manage(1,'transfer','OTHER').ok)
assert(not manage(1,'transfer','MEMBER').ok and members.LEADER.rank==10)
assert(not offer(3))
assert(not c('orgInvite',1,4).ok) -- level 1, minimum 2
assert(c('orgInvite',1,8).ok);q=offer(8);assert(q.kind=='join' and not members.JOINER)
assert(answer(8,q.token,true).ok and members.JOINER.rank==1 and last[6]=='invite')
assert(not ex.CanTakeIllegalJob(8,false)) -- new MUP member blocked
orgs[1].enabled=0;orgs[1].revision=orgs[1].revision+1
assert(not c('orgMemberView',8).ok and not manage(3,'remove','JOINER').ok)
assert(not manage(8,'leave','LEADER').ok and manage(8,'leave').ok and not members.JOINER)
assert(ex.CanTakeIllegalJob(8,false))
assert(not manage(1,'leave').ok) -- leader may not orphan org
print('G2 server mock: private roster, stale revision, offline actions, hierarchy/permission subset, leader transfer denied, SQL rejection, eligible invite, inactive self-leave')
