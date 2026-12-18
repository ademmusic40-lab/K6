local commands,context,dialog,request,answer,confirmNext={},nil,nil,nil,nil,'confirm'
local C
local org={id=1,label='MUP',kind='police',enabled=1,revision=4,member_limit=20,rank_no=10,rank_label='Lider',permissions=31}
local members={
 {citizenid='ME',name='Lider',rank_no=10,rank_label='Lider',permissions=31,online=true},
 {citizenid='OFFLINE',name='Stari Član',rank_no=1,rank_label='Član',permissions=0,online=false},
 {citizenid='ONLINE',name='Aktivni Član',rank_no=2,rank_label='Stariji član',permissions=1,online=true}}
local v={ok=true,org=org,self='ME',members=members,ranks={{rank_no=1,label='Član',permissions=0},{rank_no=2,label='Stariji član',permissions=1},{rank_no=10,label='Lider',permissions=31}},history={}}
local invite
UBUI={registerContext=function(x)context=x end,showContext=function()end,inputDialog=function()return dialog end,alertDialog=function()return confirmNext end}
lib={notify=function()end,callback={await=function(n,_,d)
 if n=='ub_core:server:orgMy' then return {ok=true,org=org,invite=invite} end
 if n=='ub_core:server:orgMemberView' then return v end
 if n=='ub_core:server:orgManageAction' then request=d;return {ok=true} end
 if n=='ub_core:server:orgInviteAnswer' then answer=d;return {ok=true} end
 error(n)
end}}
function RegisterCommand(n,f)commands[n]=f end
dofile('resources/ub_core/shared/organizations.lua')
dofile('resources/ub_core/shared/organization_assets.lua')
dofile('resources/ub_core/client/organizations.lua')
local function option(title)
 for _,o in ipairs(context.options) do if o.title==title then return o end end
end
local function click(title)local o=assert(option(title),'Missing option: '..title);assert(o.onSelect);o.onSelect()end
commands.organizacija();click('Članovi i upravljanje');assert(context.id=='ub_org_member_roster')
click('Stari Član');assert(option('Promijeni čin') and option('Ukloni člana') and not option('Ponudi liderstvo'))
dialog={2};click('Promijeni čin');assert(request.action=='rank' and request.target=='OFFLINE' and request.rank==2 and request.revision==4)
click('Aktivni Član');assert(not option('Ponudi liderstvo'));click('Nazad')
click('Nazad');assert(not option('Napusti organizaciju'))
org.rank_no=1;org.rank_label='Član';org.permissions=0
commands.organizacija();click('Članovi i upravljanje');assert(not option('Historija članstva'))
click('Stari Član');assert(not option('Promijeni čin') and not option('Ukloni člana'))
click('Nazad');click('Nazad');assert(option('Napusti organizaciju') and not option('Pozovi člana'))
invite={label='MUP',kind='join',token='server-token',expires=52}
commands.organizacija();click('Poziv: MUP');click('Nazad');assert(not answer)
click('Poziv: MUP');confirmNext='cancel';click('Prihvati');assert(not answer)
confirmNext='confirm';click('Poziv: MUP');click('Prihvati');assert(answer.accept==true and answer.token=='server-token')
org.enabled=0;commands.organizacija();assert(not option('Članovi i upravljanje') and option('Napusti organizaciju'))
click('Napusti organizaciju');assert(request.action=='leave' and request.target==nil)
print('G2 NUI mock: roster, offline actions, permission-based controls, explicit promotion, no leader transfer, token confirmation, cancel and inactive exit')
