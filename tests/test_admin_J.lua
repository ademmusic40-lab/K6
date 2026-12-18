local callbacks,cmds,events,ex,shifts,actions,sanctions,reports={},{},{},{},{},{},{},{}
local role={[1]=5,[2]=2,[3]=0,[4]=1,[5]=3}
local records={}
local now=1000
local serial=0
local drops,notices,freezes={},{},{}
for i=1,5 do records[i]={PlayerData={source=i,citizenid='char'..i,charinfo={firstname='Player',lastname=tostring(i)},metadata={},money={bank=100,cash=10}}}end
local function license(i)return 'license:'..string.rep(tostring(i),40)end
local function byLicense(l)return tonumber(l:sub(9,9))end
function GetPlayerIdentifiers(s)return {license(s)}end
function IsPlayerAceAllowed(s,k)return role[s]==5 and (k=='ub.org.head'or k=='ub.admin.head')end
function GetPlayers()return {'1','2','3','4','5'}end
function GetResourceState()return 'started'end
function GetPlayerPed(s)return s+100 end
function GetPlayerRoutingBucket()return 0 end
function DoesEntityExist()return true end
function GetEntityHealth()return 100 end
function GetVehiclePedIsIn()return 0 end
function GetEntityCoords()return {x=0,y=0,z=30}end
function SetEntityCoords()end
function FreezeEntityPosition(p,v)freezes[p]=v end
function TriggerClientEvent(_,s,d)notices[#notices+1]={s,d}end
function DropPlayer(s,msg)drops[#drops+1]={s,msg}end
function GetConvarInt()return 1 end
function GetGameTimer()return now end
function CreateThread()end
function Wait()end
function AddEventHandler(k,f)events[k]=f end
function RegisterCommand(k,f)cmds[k]=f end
function GetCurrentResourceName()return 'ub_core'end
exports=setmetatable({qbx_core={GetPlayer=function(_,s)return records[s]end},ub_police={IsPoliceJailed=function()return false end,IsPoliceDetainee=function()return false end}},{__call=function(_,k,f)ex[k]=f end})
lib={callback={register=function(k,f)callbacks[k]=f end}}
MySQL={
 ready=function(f)f()end,
 scalar={await=function(q,p)
  if q:find('information_schema.TABLES',1,true)then return 6 elseif q:find('information_schema.ROUTINES',1,true)then return 4
  elseif q=='SELECT UUID()'then serial=serial+1;return ('%036d'):format(serial)
  elseif q:find('SELECT rank_no',1,true)then local r=role[byLicense(p[1])];return r>0 and r<5 and r or nil
  elseif q:find('SELECT status FROM ub_admin_actions',1,true)then return actions[p[1]].status
  elseif q:find('COUNT(*) FROM ub_admin_sanctions',1,true)then local n=0;for _,v in ipairs(sanctions)do if v.license==p[1]and v.kind=='warn'then n=n+1 end end;return n
  elseif q:find('MAX(created_at)',1,true)then return nil end
  return 0
 end},
 update={await=function(q,p)
  if q:find('INSERT INTO ub_admin_duty',1,true)then shifts[p[1]]=p;return 1 end
  if q:find('SET status=?,updated_at=?',1,true)then local r=actions[p[3]];if not r or r.status~=p[4]then return 0 end;r.status=p[1];return 1 end
  return 1
 end},
 insert={await=function(q,p)
  if q:find('INSERT INTO ub_admin_actions',1,true)then actions[#actions+1]={data=p,status='prepared'};return #actions end
  if q:find('INSERT INTO ub_admin_reports',1,true)then reports[#reports+1]={id=#reports+1,reporter_license=p[1],reporter_name=p[3],category=p[4],body=p[5],status='open',revision=1};return #reports end
 end},
 single={await=function(q,p)
  if q:find('SELECT * FROM ub_admin_reports',1,true)then return reports[p[1]]end
  if q:find("kind='ban'",1,true)then for i,s in ipairs(sanctions)do if s.kind=='ban'and s.license==p[1]then return {id=i,reason='Ban reason'}end end end
  return {}
 end},
 query={await=function(q,p)
  if q:find('CALL ub_admin_sanction',1,true)then local a=actions[p[1]];assert(a.status=='prepared');sanctions[#sanctions+1]={license=a.data[8],kind=a.data[7]};a.status='completed'
  elseif q:find('CALL ub_admin_report_action',1,true)then local r=reports[p[1]];assert(r.revision==p[2]);r.revision=r.revision+1;if p[7]=='claim'then r.status='claimed';r.assigned_license=p[3];r.assigned_name=p[4]elseif p[7]=='close'then r.status='closed'end
  end;return {}
 end}
}
dofile('resources/ub_core/shared/admin_config.lua')
dofile('resources/ub_core/server/admin.lua')
local function call(k,s,d)now=now+600;return assert(callbacks['ub_core:server:'..k])(s,d)end
assert(ex.IsUBHeadAdmin(1)and not ex.IsUBHeadAdmin(2))
assert(not call('staffDuty',3,true).ok)
assert(not call('staffPlayers',2).ok)
assert(call('staffDuty',2,true).ok and call('staffDuty',4,true).ok and call('staffDuty',1,true).ok and call('staffDuty',5,true).ok)
local function selected(s,t)local r=call('staffPlayers',s);assert(r.ok);for _,v in ipairs(r.rows)do if v.id==t then return v.token end end end
local token=selected(2,3)
assert(not call('staffAction',2,{action='warn',target=3,token='fake',reason='Valid reason'}).ok)
assert(not call('staffAction',2,{action='warn',target=1,token=selected(2,1),reason='Valid reason'}).ok)
token=selected(2,3)
assert(not call('staffAction',4,{action='warn',target=3,reason='Valid reason'}).ok)
assert(not call('staffAction',2,{action='ban',target=3,token=token,days=1,reason='Valid reason'}).ok)
assert(call('staffAction',2,{action='freeze',target=3,token=token,reason='Valid reason'}).ok and freezes[103]==true)
assert(call('staffDuty',2,false).ok and freezes[103]==false)
assert(not call('staffAction',2,{action='warn',target=3,token=token,reason='Valid reason'}).ok)
assert(call('staffDuty',2,true).ok);token=selected(2,3)
for i=1,3 do assert(call('staffAction',2,{action='warn',target=3,token=token,reason='Valid reason'}).ok)end
assert(#drops==1 and drops[1][1]==3)
local t=selected(5,3)
assert(not call('staffAction',5,{action='ban',target=3,token=t,days=0,reason='Valid reason'}).ok)
assert(call('staffAction',5,{action='ban',target=3,token=t,days=7,reason='Valid reason'}).ok and #drops==2)
source=3;local denied;events.playerConnecting('',nil,{defer=function()end,done=function(m)denied=m end});assert(denied and denied:find('Ban'))
local r=call('reportCreate',3,{category='rule',target=2,body='Valid reason'});assert(r.ok)
assert(not call('reportDetail',2,999).ok) -- no such report
assert(not call('reportDetail',5,r.id+100).ok)
assert(call('reportDetail',3,r.id).ok)
assert(call('reportAction',4,{id=r.id,revision=1,action='claim'}).ok)
assert(not call('reportAction',2,{id=r.id,revision=2,action='message',body='Unauthorized'}).ok)
assert(not call('reportAction',3,{id=r.id,revision=1,action='close',body='Old revision'}).ok)
assert(call('reportAction',3,{id=r.id,revision=2,action='close',body='Resolved'}).ok)
token=selected(2,3);records[3].PlayerData.citizenid='char_changed'
assert(not call('staffAction',2,{action='kick',target=3,token=token,reason='Valid reason'}).ok)
print('J server mock: explicit head, duty/rank, protected target, forged/stale selection, timed freeze teardown, warn kick, ban bounds, connection ban, report ACL/revision passed')
