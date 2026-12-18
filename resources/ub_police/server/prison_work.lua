-- I: prison service reduces time, never generates pay or items. Real server-created target in the prison bucket.
local C,J=UBPolice.court,UBPolice.justice.jail
local sessions,busy,rates,epochs={},{},{},{}
local ready=false
local function cid(s)local p=exports.qbx_core:GetPlayer(s);return p and p.PlayerData.citizenid end
local function bad(m)return {ok=false,message=m or 'Radnja nije potvrđena.'}end
local function good(m,r)r=r or {};r.ok=true;r.message=m;return r end
local function dist(a,b)if not a or not b then return math.huge end;return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)end
local function pos(s)
 local p=exports.qbx_core:GetPlayer(s);local m=p and p.PlayerData.metadata or {};local ped=GetPlayerPed(s)
 if not p or m.isdead or m.inlaststand or ped==0 or GetEntityHealth(ped)<=0 or GetVehiclePedIsIn(ped,false)~=0 then return nil end
 local v=GetEntityCoords(ped);return dist(v,J.inside)<=J.radius and v or nil
end
local function valid(c)
 return sessions[c.src]==c and cid(c.src)==c.cid and (epochs[c.src] or 0)==c.epoch and UBPoliceIsJailed(c.src) and GetPlayerRoutingBucket(c.src)==J.bucket and pos(c.src)~=nil
end
local function active(c)
 if not valid(c)then return false end
 local r=MySQL.single.await('SELECT id,jail_generation FROM ub_police_cases WHERE subject_cid=? AND id=? AND jail_active=1',{c.cid,c.case})
 return r and tonumber(r.jail_generation)==c.generation and valid(c)
end
local function target(c)
 return c.ent and DoesEntityExist(c.ent) and NetworkGetNetworkIdFromEntity(c.ent)==c.net and GetEntityRoutingBucket(c.ent)==J.bucket and GetEntityModel(c.ent)==joaat(C.workKinds[c.kind].model) and dist(GetEntityCoords(c.ent),c.points[c.step])<=2
end
local function remove(c)if c.ent and DoesEntityExist(c.ent) and NetworkGetNetworkIdFromEntity(c.ent)==c.net then DeleteEntity(c.ent)end;c.ent=nil;c.net=nil end
local function close(c)
 if sessions[c.src]~=c then return end;sessions[c.src]=nil;remove(c)
 if cid(c.src)==c.cid then TriggerClientEvent('ub_police:client:prisonWorkEnd',c.src,c.key)end
end
local function view(c)
 return {key=c.key,step=c.step,total=3,label=C.workKinds[c.kind].steps[c.step],point=c.points[c.step],seconds=C.workSeconds,scenario=C.workKinds[c.kind].scenario,net=c.net,kind=c.kind}
end
local function enabled()return ready and GetConvarInt('ub_court_enabled',0)==1 and GetConvarInt('ub_prison_work_enabled',0)==1 end
local function register(k,fn,admin)
 lib.callback.register('ub_police:server:'..k,function(s,d)
  local a,e=cid(s),epochs[s] or 0;local now=GetGameTimer()
  rates[s]=rates[s] or {};local rk=k..(d==nil and ':read' or ':write')
  if not ready or not a or (not admin and not enabled()) or busy[a] or rates[s][rk] and now-rates[s][rk]<500 then return bad('Sačekaj ili provjeri da li je rad aktiviran.')end
  busy[a]=true;rates[s][rk]=now;local ok,r=pcall(fn,s,a,e,d);busy[a]=nil
  if not ok then print('[UB I prison] '..tostring(r));local c=sessions[s];if c then close(c)end;return bad()end
  return cid(s)==a and (epochs[s] or 0)==e and r or bad()
 end)
end
register('prisonView',function(s)
 if not UBPoliceIsJailed(s) or GetPlayerRoutingBucket(s)~=J.bucket then return bad('Rad je dostupan samo zatvoreniku u zatvoru.')end
 local c=sessions[s];if c and not active(c)then close(c);c=nil end
 return good(nil,{task=c and view(c)})
end)
register('prisonStart',function(s,a,e,k)
 if sessions[s] or not C.workKinds[k] or not UBPoliceIsJailed(s) or GetPlayerRoutingBucket(s)~=J.bucket or not pos(s) then return bad()end
 local r=MySQL.single.await('SELECT id,jail_generation,jail_total,jail_remaining,prison_work_credit FROM ub_police_cases WHERE subject_cid=? AND jail_active=1',{a})
 if not r or tonumber(r.jail_remaining)<=1 or tonumber(r.prison_work_credit)>=math.min(60,math.floor(tonumber(r.jail_total)/5))then return bad('Nema preostale odobrene radne olakšice.')end
 local points=MySQL.query.await('SELECT slot,x,y,z FROM ub_prison_work_points WHERE enabled=1 ORDER BY slot')or{}
 if #points~=3 then return bad('Glavni admin još nije aktivirao sva tri mjesta rada.')end
 for i,p in ipairs(points)do p.x,p.y,p.z=tonumber(p.x),tonumber(p.y),tonumber(p.z);if tonumber(p.slot)~=i or dist(p,J.inside)>J.radius-5 then return bad()end end
 for i=1,3 do for j=i+1,3 do if dist(points[i],points[j])<8 then return bad('Radne tačke moraju biti razdvojene.')end end end
 -- Avoid stacked entities from different workers: one service at a time for each kind, others can choose another kind.
 for _,c in pairs(sessions)do if c.kind==k then return bad('Ovaj radni zadatak se već obavlja.')end end
 local key=MySQL.scalar.await('SELECT UUID()')
 if type(key)~='string' or #key~=36 or cid(s)~=a or sessions[s]then return bad()end
 for _,other in pairs(sessions)do if other.kind==k then return bad()end end
 local c={src=s,cid=a,epoch=e,case=tonumber(r.id),generation=tonumber(r.jail_generation),key=key,kind=k,step=1,points=points,expires=GetGameTimer()+180000}
 sessions[s]=c;if not active(c)then close(c);return bad()end
 return good('Prati označena mjesta rada.',{task=view(c)})
end)
local function match(c,d)return c and type(d)=='table' and d.key==c.key and d.step==c.step end
register('prisonStepStart',function(s,a,e,d)
 local c=sessions[s];if not match(c,d) or c.start or not active(c) or dist(pos(s),c.points[c.step])>C.workRadius then return bad('Priđi ispravnom mjestu rada.')end
 local p=c.points[c.step];local model=joaat(C.workKinds[c.kind].model)
 local offset=({clean=-0.8,laundry=0.8,maintenance=0})[c.kind];local obj=CreateObjectNoOffset(model,p.x+offset,p.y+0.6,p.z,true,true,false)
 if not obj or obj==0 then close(c);return bad('Radni predmet nije učitan.')end
 for _=1,15 do if DoesEntityExist(obj) and NetworkGetNetworkIdFromEntity(obj)~=0 then break end;Wait(100)end
 if not DoesEntityExist(obj) or NetworkGetNetworkIdFromEntity(obj)==0 or not valid(c)then if DoesEntityExist(obj)then DeleteEntity(obj)end;close(c);return bad()end
 c.ent=obj;c.net=NetworkGetNetworkIdFromEntity(obj);SetEntityRoutingBucket(obj,J.bucket);SetEntityOrphanMode(obj,2);FreezeEntityPosition(obj,true)
 if not target(c)then close(c);return bad('Radni predmet nije dostupan.')end
 c.start=GetGameTimer();c.last=c.start;c.finish=c.start+C.workSeconds*1000
 return good(nil,{task=view(c)})
end)
register('prisonStepFinish',function(s,a,e,d)
 local c=sessions[s];if not match(c,d) or not c.start then return bad()end
 local now=GetGameTimer();if now<c.finish then return bad('Radnja je prekratka.')end
 if now>c.finish+5000 or now-c.last>1800 or not active(c) or not target(c) or dist(pos(s),c.points[c.step])>C.workRadius then close(c);return bad('Rad prekinut.')end
 remove(c);c.start=nil;c.step=c.step+1
 if c.step<=3 then return good('Radnja potvrđena.',{task=view(c)})end
 c.settling=true
 pcall(MySQL.query.await,'CALL ub_prison_work_finish(?,?,?,?,?)',{c.key,c.case,c.cid,c.kind,os.time()})
 local r=MySQL.single.await('SELECT reduction FROM ub_prison_work_receipts WHERE request_key=? AND subject_cid=?',{c.key,c.cid})
 close(c);return r and good('Kazna umanjena za '..tostring(r.reduction)..' sekundi.',{done=true}) or good('Rad završen; nema dodatnog umanjenja (provjeri kaznu).',{done=true})
end)
register('prisonCancel',function(s)local c=sessions[s];if not c or c.settling then return bad()end;close(c);return good('Rad otkazan.')end)
register('prisonMap',function(s,a,e,d)
 if not IsPlayerAceAllowed(s,'ub.org.head')then return bad('Samo glavni admin.')end
 if d==nil then return good(nil,{rows=MySQL.query.await('SELECT * FROM ub_prison_work_points ORDER BY slot')or{}})end
 if type(d)~='table' or type(d.slot)~='number' or d.slot%1~=0 or d.slot<1 or d.slot>3 or type(d.rev)~='number' or next(sessions) then return bad('Provjeri tačku ili sačekaj završetak aktivnih zadataka.')end
 local n
 if d.action=='map' then
  local p=pos(s);if not p or dist(p,J.inside)>J.radius-5 then return bad('Stani u zatvorski krug na stvarnu radnu lokaciju.')end
  n=MySQL.update.await('UPDATE ub_prison_work_points SET x=?,y=?,z=?,enabled=0,revision=revision+1 WHERE slot=? AND revision=?',{p.x,p.y,p.z,d.slot,d.rev})
 elseif d.action=='enable' and (d.enabled==0 or d.enabled==1)then
  n=MySQL.update.await('UPDATE ub_prison_work_points SET enabled=?,revision=revision+1 WHERE slot=? AND revision=?',{d.enabled,d.slot,d.rev})
 end
 return n==1 and good('Tačka sačuvana.')or bad()
end,true)
CreateThread(function()
 while not ready do local ok,n=pcall(MySQL.scalar.await,"SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_prison_work_finish'");ready=ok and tonumber(n)==1;if not ready then Wait(5000)end end
 while true do Wait(500);local now=GetGameTimer()
  for _,c in pairs(sessions)do if not c.settling then
   if not enabled() or not valid(c) or now>=c.expires or c.start and (now>c.finish+5000 or now-c.last>1800 or not target(c) or dist(pos(c.src),c.points[c.step])>C.workRadius)then close(c)
   elseif c.start then c.last=now end
  end end
 end
end)
AddEventHandler('playerDropped',function()local s=source;epochs[s]=(epochs[s] or 0)+1;rates[s]=nil;local c=sessions[s];if c and not c.settling then close(c)end end)
AddEventHandler('onResourceStop',function(r)if r==GetCurrentResourceName()then for _,c in pairs(sessions)do close(c)end end end)
