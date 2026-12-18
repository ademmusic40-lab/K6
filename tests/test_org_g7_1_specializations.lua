-- Actual selection callbacks and server mission scope; mocked SQL.
local cb,thread,exp={},{},{}
local clock,now=10000,1700000000
os.time=function()return now end
local p={[1]={citizenid='A',metadata={}},[2]={citizenid='B',metadata={}},[3]={citizenid='C',metadata={}},[4]={citizenid='D',metadata={}}}
local org={A={id=1,kind='gang',enabled=1,revision=1,permissions=31},B={id=2,kind='mafia',enabled=1,revision=1,permissions=31},C={id=3,kind='police',enabled=1,revision=1,permissions=31}}
local level={A=10,B=8,C=30,D=6}
local roles={}
local jail=false
function GetGameTimer()return clock end
function GetPlayerPed(src)return src end
function GetEntityHealth()return 100 end
function GetPlayerRoutingBucket()return 0 end
function GetResourceState()return 'started'end
function CreateThread(f)thread[#thread+1]=f end
function AddEventHandler()end
function UBOrganizationForCid(a)return org[a],true end
exports=setmetatable({
 qbx_core={GetPlayer=function(_,s)return p[s] and {PlayerData=p[s]}end},
 ub_core={CanTakeIllegalJob=function(_,s,gang)local o=org[p[s].citizenid];return (not o or o.kind~='police') and (not gang or o and o.kind=='gang')==true end,
 IsOrganizationOnDuty=function(_,src,id)return org[p[src].citizenid] and org[p[src].citizenid].id==id end},
 ub_police={IsPoliceJailed=function()return jail end,IsPoliceDetainee=function()return false end}
},{__call=function(_,n,f)exp[n]=f end})
lib={callback={register=function(n,f)cb[n]=f end}}
local function copy(v)if not v then return end;local t={};for k,x in pairs(v)do t[k]=x end;return t end
MySQL={
 scalar={await=function(q,params)if q:find('information_schema')then return 1 end;return level[params[1]]end},
 single={await=function(q,params)
  if q:find('ub_illegal_specializations')then return copy(roles[params[1]])end
  if q:find('ub_organizations')then for _,v in pairs(org)do if v.id==params[1] then return v end end end
 end},
 query={await=function(q,params)
  assert(q:find('CALL ub_illegal_role_choose',1,true))
  local a,r,rev=table.unpack(params);local old=roles[a]
  assert((old and old.revision or 0)==rev)
  roles[a]={role=r~='' and r or nil,selected_at=r~='' and now or old.selected_at,revision=rev+1};return {}
 end}
}
dofile('resources/ub_core/shared/organizations.lua');dofile('resources/ub_core/shared/illegal_specializations.lua')
dofile('resources/ub_core/server/illegal_specializations.lua')
local S=UBIllegalSpecializations
local w,m=S.raidShare(1,101);assert(w==1 and m==5)
w,m=S.raidShare(0,10);assert(w==0 and m==0)
w,m=S.raidShare(39,1000);assert(w==1 and m==50)
w,m=S.raidShare(40,1000);assert(w==2 and m==50)
assert(S.bankAlertPhase(true)=='vault_cash_collected' and S.bankAlertPhase(false)=='entry')
local function c(s,n,d)clock=clock+600;return cb['ub_core:server:'..n](s,d)end
assert(not c(1,'illegalRoleView').ok);thread[1]()
assert(c(1,'illegalRoleView').ok)
assert(not c(3,'illegalRoleChoose',{role='haker',revision=0}).ok)
assert(not c(4,'illegalRoleChoose',{role='diler_droge',revision=0}).ok)
assert(not c(2,'illegalRoleChoose',{role='haker',revision=0}).ok)
assert(c(1,'illegalRoleChoose',{role='haker',revision=0}).ok)
assert(exp.GetIllegalSpecialization(1,'haker',true).org==1)
assert(exp.CanRunOrgSpecialMission(1,'bank').org==1 and not exp.CanRunOrgSpecialMission(1,'ransom',2))
assert(not c(1,'illegalRoleChoose',{role='provalnik',revision=1}).ok)
assert(c(1,'illegalRoleChoose',{role='',revision=1}).ok)
assert(not exp.GetIllegalSpecialization(1,'haker',true))
now=now+3600
assert(c(1,'illegalRoleChoose',{role='provalnik',revision=2}).ok)
assert(exp.CanRunOrgSpecialMission(1,'burglary',2).target==2)
assert(not exp.CanRunOrgSpecialMission(1,'burglary',1) and not exp.CanRunOrgSpecialMission(1,'burglary',3))
jail=true;assert(not exp.CanRunOrgSpecialMission(1,'burglary',2));jail=false
org.B.enabled=0;assert(not exp.CanRunOrgSpecialMission(1,'burglary',2));org.B.enabled=1
org.A.kind='police';assert(not exp.GetIllegalSpecialization(1,'provalnik',true))
print('G7.1 specializations mock: named hacker, level/role/cooldown, gang-only dealer, police rejection, same/rival criminal target gate, custody and exact 5%/minimum-one policy')
