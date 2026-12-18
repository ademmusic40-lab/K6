local commands,context,dialog,last,role={},nil,nil,nil,'head'
local org={id=7,code='taxi',label='Organizacija',kind='legal',enabled=1,revision=20,member_limit=20,min_level=0,payroll_cap=100,balance=0,authority_cid='OWNER',authority_mode='private'}
local members={{citizenid='LEADER',rank_no=10,rank_label='Lider'}}
local confirmChoice='confirm'
UBUI={registerContext=function(x)context=x end,showContext=function()end,inputDialog=function()return dialog end,alertDialog=function()return confirmChoice end}
lib={notify=function()end,callback={await=function(n,_,arg)
 if n=='ub_core:server:orgAdminList' then return {ok=true,canCreate=role=='head',rows={{id=7,label=org.label,kind=org.kind,members=1,member_limit=20,enabled=1}}} end
 if n=='ub_core:server:orgAdminView' then return {ok=true,head=role=='head',authority=role=='owner',canLeader=role~='admin',org=org,members=members,ranks={{rank_no=1,label='Član',permissions=0},{rank_no=10,label='Lider',permissions=31}},items={},vehicles={},audit={}} end
 if n=='ub_core:server:orgAdminAction' then last=arg;return {ok=true} end
 error(n)
end}}
function RegisterCommand(n,f)commands[n]=f end
dofile('resources/ub_core/shared/organizations.lua')
dofile('resources/ub_core/shared/organization_assets.lua')
dofile('resources/ub_core/client/organizations.lua')
local function opt(t)for _,o in ipairs(context.options)do if o.title==t then return o end end end
local function click(t)assert(opt(t),t).onSelect()end
commands.orgadmin();click(org.label);click('Nadležnost i vlasništvo')
dialog={'private','cid','OTHER'};confirmChoice='cancel';click('Dodijeli ili zamijeni nadležnost');assert(not last)
confirmChoice='confirm';click('Nadležnost i vlasništvo');click('Dodijeli ili zamijeni nadležnost');assert(last.action=='authority_set' and last.target=='OTHER' and last.id==7 and last.revision==20)
click('Nadležnost i vlasništvo');click('Oduzmi nadležnost');assert(last.action=='authority_revoke')
role='owner';commands.mojaorg();assert(not opt('Kreiraj organizaciju'));click(org.label);assert(not opt('Nadležnost i vlasništvo'))
click('Članovi');assert(opt('Postavi lidera'));click('LEADER');assert(opt('Smijeni lidera') and not opt('Ukloni člana'))
commands.skinilider(0,{'7'});assert(last.action=='leader_remove' and last.target=='LEADER')
dialog={'cid','NEXT'};commands.postavilider(0,{'7'});assert(last.action=='leader' and last.target=='NEXT')
role='admin';commands.orgadmin();click(org.label);click('Članovi');assert(not opt('Postavi lidera'));click('LEADER');assert(not opt('Smijeni lidera') and not opt('Ukloni člana'))
local previous=last;commands.postavilider(0,{'7'});assert(last==previous)
print('G3.1 NUI mock: main admin delegation/revoke with confirmation, owner commands, regular admin leader options hidden')
