-- H private security: voluntary player-funded bank payment, no NPC cap or server-created money.
local bySrc,epochs,rates,busy={},{},{},{}
local function player(s)local p=exports.qbx_core:GetPlayer(s);return p and p.PlayerData end
local function cid(s)local p=player(s);return p and p.citizenid end
local function same(s,c,e)return c and cid(s)==c and (epochs[s] or 0)==e end
local function pos(s)local p=player(s);local ped=GetPlayerPed(s);if not p or ped==0 or GetEntityHealth(ped)<=0 or (p.metadata or {}).isdead or (p.metadata or {}).inlaststand or GetPlayerRoutingBucket(s)~=0 then return nil end;return GetEntityCoords(ped)end
local function distance(a,b)if not a or not b then return math.huge end;return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)end
local function int(v,l,h)return type(v)=='number' and v%1==0 and v>=l and v<=h end
local function bad(m)return {ok=false,message=m or 'Radnja nije potvrđena.'}end
local function good(m,r)r=r or {};r.ok=true;r.message=m;return r end
local function free(s)return GetResourceState('ub_police')=='started' and exports.ub_police:IsPoliceJailed(s)==false and exports.ub_police:IsPoliceDetainee(s)==false end
local function guardValid(s)return GetConvarInt('ub_civil_work_enabled',0)==1 and IsCurrentJobSession(s,'zastitar') and not IsServerPolice(s) and not HasCivilWork(s) and CheckJobLicense(s,'zastitar')==true and free(s) end
function HasSecurityContract(s)return bySrc[s]~=nil end
local function notify(s,c,e,m)if same(s,c,e) then TriggerClientEvent('ox_lib:notify',s,{title='UnitedBalkan | Privatna pratnja',description=m})end end
local function close(c,msg)
 if bySrc[c.guard]==c then bySrc[c.guard]=nil end
 if bySrc[c.customer]==c then bySrc[c.customer]=nil end
 if msg then notify(c.guard,c.gcid,c.ge,msg);notify(c.customer,c.ccid,c.ce,msg)end
end
local function valid(c)
 return bySrc[c.guard]==c and bySrc[c.customer]==c and same(c.guard,c.gcid,c.ge) and same(c.customer,c.ccid,c.ce)
 and IsCurrentJobSession(c.guard,'zastitar') and not IsServerPolice(c.guard) and not HasCivilWork(c.guard) and distance(pos(c.guard),pos(c.customer))<=25
end
local function register(k,f)
 lib.callback.register('ub_jobs:server:'..k,function(s,d)
  local a,e=cid(s),epochs[s] or 0;local now=GetGameTimer();rates[s]=rates[s] or {}
  if not a or busy[a] or rates[s][k] and now-rates[s][k]<500 or GetConvarInt('ub_civil_work_enabled',0)~=1 then return bad()end
  rates[s][k]=now;busy[a]=true;local ok,r=pcall(f,s,a,e,d);busy[a]=nil
  if not ok then print('[UB H security] '..tostring(r));local c=bySrc[s];if c then close(c,'Ishod nije potvrđen. Ne ponavljaj plaćanje naslijepo.')end;return bad()end
  return same(s,a,e) and r or bad('Sesija promijenjena.')
 end)
end
register('securityView',function(s)
 local c=bySrc[s]
 if not c then return good(nil,{canOffer=IsCurrentJobSession(s,'zastitar') and not IsServerPolice(s) and not HasCivilWork(s)})end
 if not valid(c) then close(c);return bad('Ugovor istekao ili je pratnja prekinuta.')end
 return good(nil,{contract={role=s==c.guard and 'guard' or 'customer',fee=c.fee,stage=c.stage,other=s==c.guard and c.customer or c.guard,elapsed=math.floor((GetGameTimer()-(c.started or GetGameTimer()))/1000),distance=math.floor(c.distance or 0)}})
end)
register('securityOffer',function(s,a,e,d)
 if type(d)~='table' or not int(d.target,1,65535) or d.target==s or not int(d.fee,1,5000) or bySrc[s] or bySrc[d.target] or not guardValid(s) then return bad('Provjeri posao i ponudu.')end
 local target=d.target;local b,be=cid(target),epochs[target] or 0
 if not b or b==a or distance(pos(s),pos(target))>8 or not free(target) or not same(s,a,e) or not same(target,b,be) or bySrc[s] or bySrc[target] then return bad('Klijent mora biti u blizini.')end
 local c={guard=s,gcid=a,ge=e,customer=target,ccid=b,ce=be,fee=d.fee,stage='offered',deadline=GetGameTimer()+30000}
 bySrc[s]=c;bySrc[target]=c;notify(target,b,be,('Ponuda privatne pratnje: $%d iz banke. Otvori /pratnjaigraca.'):format(c.fee));return good('Ponuda poslana.')
end)
register('securityAccept',function(s)
 local c=bySrc[s];if not c or c.customer~=s or c.stage~='offered' or not valid(c) or distance(pos(c.guard),pos(s))>8 or GetGameTimer()>c.deadline or not guardValid(c.guard) or not free(s) or not valid(c) then return bad()end
 c.stage='active';c.started=GetGameTimer();c.deadline=c.started+600000;c.distance=0;c.prev=pos(c.guard)
 notify(c.guard,c.gcid,c.ge,'Klijent je prihvatio. Pratnja traje najmanje 60 s i mora napredovati.');return good('Pratnja prihvaćena.')
end)
register('securityFinish',function(s)
 local c=bySrc[s]
 if not c or c.customer~=s or c.stage~='active' or not valid(c) or GetGameTimer()-c.started<60000 or c.distance<50 or distance(pos(c.guard),pos(s))>8 or not guardValid(c.guard) or not free(s) or not valid(c) then return bad('Pratnja nije dovršena ili zaštitar nije kod tebe.')end
 c.stage='settling'
 local ok,result=pcall(function()return exports.ub_core:MoveFunds(c.customer,'bank',c.guard,'bank',c.fee,0)end)
 close(c,ok and result==true and ('$%d plaćeno direktno iz banke klijenta.'):format(c.fee) or 'Uplata nije potvrđena. Provjeri bankovnu evidenciju.')
 return ok and result==true and good('Pratnja plaćena.') or bad('Uplata nije potvrđena.')
end)
register('securityCancel',function(s)local c=bySrc[s];if not c or c.stage=='settling' then return bad()end;close(c,'Privatna pratnja otkazana, bez naplate.');return good('Ugovor prekinut.')end)
CreateThread(function()
 while true do Wait(1000);local now=GetGameTimer()
  for s,c in pairs(bySrc)do if s==c.guard and c.stage~='settling' then
   if not valid(c) or now>c.deadline then close(c,'Pratnja prekinuta ili istekla.')
   elseif c.stage=='active' then local p=pos(c.guard);local d=distance(p,c.prev);if d<=40 then c.distance=c.distance+d end;c.prev=p end
  end end
 end
end)
local function drop(s)local c=bySrc[s];if c and c.stage~='settling' then close(c,'Pratnja prekinuta.')end end
AddEventHandler('playerDropped',function()epochs[source]=(epochs[source] or 0)+1;rates[source]=nil;drop(source)end)
AddEventHandler('ub_jobs:server:jobEnded',drop)
