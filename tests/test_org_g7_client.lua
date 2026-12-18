local context,cmd,inputs,requests,notices={},{},{},{},{}
local visible,yes,gps=false,true,nil
local clock=0
function GetGameTimer()return clock end
function Wait(ms)clock=clock+ms end
function RegisterCommand(n,f)cmd[n]=f end
function SetNewWaypoint(x,y)gps={x,y}end
UBUI={
 registerContext=function(d)context[d.id]=d end,showContext=function(id)visible=id end,
 inputDialog=function(title,fields) return table.remove(inputs,1) end,
 alertDialog=function()return yes and 'confirm' or 'cancel' end
}
local z={id=7,label='Test teritorija',x=20,y=30,z=40,radius=40,enabled=true,revision=3,owner=nil,ownerLabel=nil,ownerEnabled=false,cooldown=0}
local function cp(r)local t={};for k,v in pairs(r)do t[k]=v end;return t end
local challenge=nil
lib={notify=function(d)notices[#notices+1]=d end,callback={await=function(n,_,d)
 requests[#requests+1]={n=n,d=d}
 if n:match('crimeView$')then return {ok=true,org=1,label='Test Gang',rows={cp(z)},canStart=true,canWash=true,onDuty=true,challenge=challenge}
 elseif n:match('crimeIncome$')then return {ok=true,enabled=true,rows={{zone_label='Test teritorija',amount=241,status='paid'}}}
 elseif n:match('crimeStart$')then assert(d.id==7 and d.revision==3);challenge={zone=7,seconds=500,mine=true};return {ok=true,message='Start'}
 elseif n:match('crimeCancel$')then challenge=nil;return {ok=true}
 elseif n:match('crimeAdminView$')then return {ok=true,rows={cp(z)}}
 elseif n:match('crimeAdminWrite$')then
  assert(d.reason and d.action=='create' and d.label=='New' and d.radius==45);assert(d.id==nil and d.x==nil);return {ok=true}
 elseif n:match('crimeWashView$')then return {ok=true,revision=9,illegal=3000,legal=100,remaining=5000,maximum=5000,minimum=100,fee=30,rows={}}
 elseif n:match('crimeWashQuote$')then assert(d.revision==9 and d.amount==101);return {ok=true,token='server-token',amount=101,fee=31,net=70}
 elseif n:match('crimeWashConfirm$')then assert(d=='server-token');return {ok=true}
 else error(n)end
end}}
dofile('resources/ub_core/shared/organization_crime.lua');dofile('resources/ub_core/client/organization_crime.lua')
local function choose(title)
 for _,o in ipairs(context[visible].options)do if o.title:find(title,1,true) then assert(o.onSelect,title);o.onSelect();return end end
 error('not found '..title)
end
cmd.teritorije();choose('Test teritorija');choose('GPS do teritorije');assert(gps[1]==20 and gps[2]==30)
choose('Test teritorija');yes=false;choose('Započni izazov');assert(not challenge)
choose('Test teritorija');yes=true;choose('Započni izazov');assert(challenge)
choose('Odustani od izazova');assert(not challenge)
choose('Prihod teritorija');assert(context[visible].options[2].title:find('241'));cmd.pranjenovca();inputs[1]={101};choose('Pranje novca');assert(requests[#requests-1].n:match('crimeWashConfirm$'))
cmd.teritorijeadmin();inputs[1]={'New',45,'Test mapping'};choose('Mapiraj novu');assert(requests[#requests-1].n:match('crimeAdminWrite$'))
print('G7 shared NUI mock: territory selection/GPS, confirm/cancel, server revision, wash quote/confirm, head mapping without client coordinates')
