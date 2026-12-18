local commands,context,dialog,requests,action={},nil,nil,{},nil
local org={id=1,label='MUP',kind='police',enabled=0,revision=2,member_limit=20,min_level=0,payroll_cap=0,balance=0}
local v={ok=true,head=true,canLeader=true,org=org,ranks={{rank_no=1,label='Član',salary=0,permissions=0},{rank_no=10,label='Lider',salary=0,permissions=31}},members={},vehicles={},items={},audit={}}
UBUI={registerContext=function(x)context=x end,showContext=function()end,inputDialog=function()return dialog end,alertDialog=function()return 'confirm'end}
lib={notify=function()end,callback={await=function(name,_,arg)
 requests[#requests+1]=name
 if name:find('orgAdminList',1,true) then return {ok=true,canCreate=true,rows={{id=1,label='MUP',kind='police',enabled=0,members=0,member_limit=20}}} end
 if name:find('orgAdminView',1,true) then return v end
 if name:find('orgAdminAction',1,true) then action=arg;return {ok=true} end
 if name:find('orgMy',1,true) then return {ok=true,org=nil} end
 error(name)
end}}
function RegisterCommand(n,f)commands[n]=f end
dofile('resources/ub_core/shared/organizations.lua')
dofile('resources/ub_core/shared/organization_assets.lua')
dofile('resources/ub_core/client/organizations.lua')
commands.orgadmin();assert(context.id=='ub_org_admin')
context.options[1].onSelect();assert(not action) -- cancel
dialog={'new','Nova org','gang',20,6,0};context.options[1].onSelect()
assert(action.action=='create' and action.enabled==0 and action.code=='new')
context.options[2].onSelect();assert(context.id=='ub_org_view')
context.options[2].onSelect();assert(action.action=='hq' and action.id==1 and action.revision==2)
context.options[3].onSelect();assert(context.id=='ub_org_members')
dialog=nil;context.options[1].onSelect();assert(action.action=='hq') -- cancelled, no mutation
dialog={'cid','ABC',1};context.options[1].onSelect();assert(action.action=='member_add' and action.target=='ABC')
dialog=nil;context.options[4].onSelect();context.options[1].onSelect();assert(context.id=='ub_org_ranks')
commands.organizacija();assert(context.id=='ub_org_my')
print('G1 client menu mock: shared context, creation, server mapping, cancel, member addition and member command passed')
