-- G7: FiveM RP territory challenge + SQL-only conversion of classified organization funds.
local C,G=UBOrgConfig,UBOrgCrime
local ready=false
local busy,rate,epoch,active,orgActive,quotes={},{},{},{},{},{}
local adminBusy=false
local attempts={}
local function int(v,a,b)return C.int(v,a,b)end
local function ID(v)return int(v,1,2147483647)end
local function rev(v)return int(v,1,9007199254740991)end
local function clean(v,min,max)return C.text(v,min,max) and not v:find('[<>^]') and #v:match('^%s*(.-)%s*$')>=min and v:match('^%s*(.-)%s*$') or nil end
local function fail(m)return {ok=false,message=m or 'Radnja nije potvrđena. Osvježi meni.'}end
local function ok(m,r)r=r or {};r.ok=true;r.message=m;return r end
local function player(src)local p=exports.qbx_core:GetPlayer(src);return p and p.PlayerData end
local function cid(src)local p=player(src);return p and C.text(p.citizenid,1,50) and p.citizenid or nil end
local function session(src,a,e)return a and cid(src)==a and (epoch[src] or 0)==e end
local function enabled()return ready and GetConvarInt('ub_crime_enabled',0)==1 end
local function position(src,foot)
 local d=player(src);local m=d and d.metadata or {};local p=GetPlayerPed(src)
 if not d or not p or p==0 or m.isdead==true or m.inlaststand==true or GetEntityHealth(p)<=0 or GetPlayerRoutingBucket(src)~=0 or foot and GetVehiclePedIsIn(p,false)~=0 then return end
 local v=GetEntityCoords(p)
 if v and math.abs(v.x)<10000 and math.abs(v.y)<10000 and math.abs(v.z)<3000 then return v end
end
local function policeClear(src)
 if GetResourceState('ub_police')~='started' then return false end
 local success,a,b=pcall(function()return exports.ub_police:IsPoliceJailed(src),exports.ub_police:IsPoliceDetainee(src)end)
 return success and a==false and b==false
end
local function member(src,a,e,needDuty,foot)
 if not session(src,a,e) then return end
 local r,read=UBOrganizationForCid(a)
 if not read or not r or not G.kinds[r.kind] or tonumber(r.enabled)~=1 or not ID(tonumber(r.id)) then return end
 if needDuty then
  if not position(src,foot) or not policeClear(src) then return end
  local good,on=pcall(function()return exports.ub_core:IsOrganizationOnDuty(src,tonumber(r.id),'duty')end)
  if not good or on~=true then return end
  local eligibility,allow=pcall(function()return exports.ub_core:CanTakeIllegalJob(src,false)end)
  if not eligibility or allow~=true then return end
 end
 if session(src,a,e) then return r end
end
local function isHead(src,a,e)return session(src,a,e) and IsPlayerAceAllowed(src,C.headAce) end
local zoneSelect=[[SELECT z.id,z.label,z.x,z.y,z.z,z.radius,z.enabled,z.owner_org,z.captured_at,z.revision,z.next_income_at,o.label AS owner_label,o.enabled AS owner_enabled,o.kind AS owner_kind FROM ub_crime_zones z LEFT JOIN ub_organizations o ON o.id=z.owner_org]]
local function zone(id)return MySQL.single.await(zoneSelect..' WHERE z.id=?',{id})end
local function within(v,z)
 return v and z and math.abs(v.z-tonumber(z.z))<=G.zoneHeight and (v.x-tonumber(z.x))^2+(v.y-tonumber(z.y))^2<=tonumber(z.radius)^2
end
local function hq(src,r)
 local p=position(src,true);local x,y,z=tonumber(r.hq_x),tonumber(r.hq_y),tonumber(r.hq_z)
 return p and x and y and z and (p.x-x)^2+(p.y-y)^2+(p.z-z)^2<=G.hqRadius^2
end
local function capCount()local n=0;for _ in pairs(active)do n=n+1 end;return n end
local function public(z)
 local now=os.time();local c=active[tonumber(z.id)]
 return {id=tonumber(z.id),label=z.label,x=tonumber(z.x),y=tonumber(z.y),z=tonumber(z.z),radius=tonumber(z.radius),enabled=tonumber(z.enabled)==1,
  owner=tonumber(z.owner_org),ownerLabel=z.owner_label,ownerEnabled=tonumber(z.owner_enabled)==1,revision=tonumber(z.revision),
  cooldown=math.max(0,(tonumber(z.captured_at) or 0)+G.holdCooldown-now),challenged=c~=nil,nextIncome=tonumber(z.next_income_at) and math.max(0,tonumber(z.next_income_at)-now) or nil}
end
local function notify(s,m,typ)TriggerClientEvent('ox_lib:notify',s,{title='UnitedBalkan | Teritorije',description=m,type=typ or 'inform'})end
local function release(c,message,typ)
 if active[c.zone]~=c then return end
 active[c.zone]=nil;if orgActive[c.org]==c then orgActive[c.org]=nil end
 if session(c.src,c.actor,c.epoch) then notify(c.src,message,typ) end
end
-- One snapshot per capture tick; never sends player locations, identities or membership lists to clients.
local function participants(z,actorOrg,owner,actorSrc)
 local rivalCount,blocked,defenders=0,false,{}
 local ownerMembers={}
 if owner then
  local rows=MySQL.query.await('SELECT citizenid FROM ub_org_members WHERE org_id=?',{owner})
  if type(rows)~='table' then return 0,true,{} end
  for _,r in ipairs(rows)do ownerMembers[r.citizenid]=true end
 end
 for _,v in ipairs(GetPlayers())do
  local s=tonumber(v)
  if s and s~=actorSrc then
   local p=position(s,false);local a=p and cid(s)
   if a and (ownerMembers[a] or within(p,z)) then
    local o=member(s,a,epoch[s] or 0,true,false)
    if o then
     local id=tonumber(o.id)
     if id==owner and id~=actorOrg then rivalCount=rivalCount+1;defenders[#defenders+1]={src=s,cid=a,epoch=epoch[s] or 0} end
     if id~=actorOrg and within(position(s,false),z) then blocked=true end
    end
   end
  end
 end
 return rivalCount,blocked,defenders
end
local function canStart(z,r,src)
 if not z or tonumber(z.enabled)~=1 or tonumber(z.owner_org)==tonumber(r.id) or tonumber(r.rank_no)<G.minCaptureRank or not within(position(src,true),z) then return false,'Dođi pješke u aktivnu teritoriju koju ne posjeduješ; potreban je odgovarajući čin.' end
 if (tonumber(z.captured_at) or 0)+G.holdCooldown>os.time() then return false,'Teritorija je privremeno zaštićena.' end
 local owner=tonumber(z.owner_org)
 if owner and (tonumber(z.owner_enabled)~=1 or not G.kinds[z.owner_kind]) then return false,'Vlasnik je neaktivan; glavni admin može neutralizirati teritoriju.' end
 local n,blocked,defenders=participants(z,tonumber(r.id),owner,src)
 if blocked then return false,'Suparnička organizacija je prisutna u zoni.' end
 if owner and n<G.minRivalOnline then return false,'Ne možeš preuzeti teritoriju dok su članovi vlasnika van dužnosti ili offline.' end
 return true,nil,defenders
end
local function register(name,fn,admin)
 lib.callback.register('ub_core:server:'..name,function(src,d)
  if not enabled() then return fail('G7 nije uključen ili baza nije spremna.')end
  local a,e=cid(src),epoch[src] or 0;local t=GetGameTimer()
  if not a or busy[a] or rate[src] and t-rate[src]<G.requestMs or admin and adminBusy then return fail('Sačekaj prije sljedeće radnje.')end
  busy[a]=true;rate[src]=t;if admin then adminBusy=true end
  local success,r=pcall(fn,src,a,e,d)
  busy[a]=nil;if admin then adminBusy=false end
  if not success then print('[UB G7] '..tostring(r));return fail() end
  if not session(src,a,e) then return fail('Sesija prekinuta.')end
  return r
 end)
end
register('crimeView',function(src,a,e)
 local r=member(src,a,e,false);if not r then return fail('Nisi član aktivne kriminalne organizacije.')end
 local rows=MySQL.query.await(zoneSelect..' WHERE z.enabled=1 ORDER BY z.id LIMIT 40')
 if type(rows)~='table' then return fail()end
 local cur=member(src,a,e,false);if not cur or tonumber(cur.id)~=tonumber(r.id) then return fail('Članstvo promijenjeno.')end
 local on=member(src,a,e,true,false)
 local result={};for _,z in ipairs(rows)do result[#result+1]=public(z)end
 local c=orgActive[tonumber(cur.id)]
 return ok(nil,{org=tonumber(cur.id),label=cur.label,kind=cur.kind,rows=result,
  canStart=on~=nil and tonumber(cur.rank_no)>=G.minCaptureRank,canWash=cur.kind=='gang' and ((tonumber(cur.permissions) or 0)&C.permissions.finance)~=0,
  onDuty=on~=nil,challenge=c and {zone=c.zone,seconds=math.max(0,math.ceil((c.ends-GetGameTimer())/1000)),mine=c.actor==a} or nil})
end)
register('crimeIncome',function(src,a,e)
 local r=member(src,a,e,false)
 if not r then return fail('Pristup prihodima je samo za članove aktivne kriminalne organizacije.')end
 local rows=MySQL.query.await('SELECT zone_label,amount,status,settled_at FROM ub_crime_zone_income WHERE org_id=? ORDER BY id DESC LIMIT 25',{r.id})
 local current=member(src,a,e,false)
 if type(rows)~='table' or not current or tonumber(current.id)~=tonumber(r.id) then return fail('Registar prihoda nije dostupan.')end
 return ok(nil,{rows=rows,enabled=GetConvarInt('ub_crime_income_enabled',0)==1})
end)
register('crimeStart',function(src,a,e,d)
 if type(d)~='table' or not ID(d.id) or not rev(d.revision) then return fail()end
 local r=member(src,a,e,true,true);if not r then return fail('Potrebni su aktivno članstvo, dužnost i slobodan karakter.')end
 local org=tonumber(r.id)
 if active[d.id] or orgActive[org] or capCount()>=G.maxChallenges then return fail('Već postoji izazov za teritoriju ili organizaciju.')end
 if attempts[org] and os.time()-attempts[org]<G.attemptCooldown then return fail('Sačekaj prije novog izazova.')end
 local z=zone(d.id)
 if not z or tonumber(z.revision)~=d.revision then return fail('Teritorija je promijenjena.')end
 local allowed,why,defenders=canStart(z,r,src);if not allowed then return fail(why)end
 local current=member(src,a,e,true,true)
 if not current or tonumber(current.id)~=org or tonumber(current.rank_no)<G.minCaptureRank or not within(position(src,true),z) or active[d.id] or orgActive[org] or capCount()>=G.maxChallenges then return fail('Stanje se promijenilo.')end
 local seconds=tonumber(z.owner_org) and G.rivalSeconds or G.neutralSeconds
 local t=GetGameTimer()
 local c={zone=d.id,revision=d.revision,org=org,actor=a,src=src,epoch=e,ends=t+seconds*1000,last=t}
 active[d.id]=c;orgActive[org]=c;attempts[org]=os.time()
 for _,d in ipairs(defenders or {})do if session(d.src,d.cid,d.epoch) then notify(d.src,"Izazov za teritoriju: "..z.label..". Prisustvo vaše aktivne jedinice unutar zone može prekinuti izazov.","warning")end end
 return ok(('Izazov započet: ostani pješke u zoni %d sekundi. Suparnička prisutnost prekida izazov.'):format(seconds),{seconds=seconds})
end)
register('crimeCancel',function(src,a,e)
 local r=member(src,a,e,false);local c=r and orgActive[tonumber(r.id)]
 if not c or c.actor~=a or c.src~=src or c.epoch~=e or c.committing then return fail('Nemaš svoj aktivni izazov.')end
 release(c,'Izazov otkazan.','inform');return ok('Izazov otkazan.')
end)
local function tick(c)
 if active[c.zone]~=c or c.committing then return end
 local t=GetGameTimer()
 if not enabled() or t<c.last or t-c.last>G.maxTickGap then return release(c,'Izazov prekinut (sesija ili zastoj servera).','error')end
 local r=member(c.src,c.actor,c.epoch,true,true);local z=zone(c.zone)
 if not r or tonumber(r.id)~=c.org or not z or tonumber(z.revision)~=c.revision then return release(c,'Članstvo ili teritorija promijenjeni.','error')end
 local allowed,why=canStart(z,r,c.src)
 if not allowed then return release(c,why,'error')end
 if active[c.zone]~=c then return end
 if GetGameTimer()-t>G.maxTickGap then return release(c,'Izazov prekinut zbog zastoja provjere.','error')end
 c.last=t
 if t<c.ends then return end
 local current=member(c.src,c.actor,c.epoch,true,true)
 if not current or tonumber(current.id)~=c.org or tonumber(current.rank_no)<G.minCaptureRank or not within(position(c.src,true),z) or not session(c.src,c.actor,c.epoch) or active[c.zone]~=c then return release(c,'Preuzimanje nije potvrđeno.','error')end
 c.committing=true
 local result=MySQL.query.await('CALL ub_crime_zone_capture(?,?,?,?,?,?)',{c.zone,c.revision,c.org,c.actor,G.holdCooldown,G.minCaptureRank})
 local audit=result and MySQL.scalar.await([[SELECT id FROM ub_crime_zone_history WHERE zone_id=? AND revision=? AND action='capture' AND new_org=? AND actor=?]],{c.zone,c.revision+1,c.org,c.actor})
 if tonumber(audit) then release(c,'Teritorija je osvojena! Prihod od $200–300 po satu ide u ilegalnu kasu organizacije kad je isplata uključena.','success')
 else release(c,'Preuzimanje nije potvrđeno. Osvježi registar.','error')end
end
CreateThread(function()
 while true do
  Wait(G.tickMs)
  for _,c in pairs(active)do local success,why=pcall(tick,c);if not success then print('[UB G7 challenge] '..tostring(why));release(c,'Izazov prekinut radi provjere stanja.','error')end end
 end
end)
register('crimeAdminView',function(src,a,e)
 if not isHead(src,a,e) then return fail('Samo glavni administrator uređuje teritorije.')end
 local rows=MySQL.query.await(zoneSelect..' ORDER BY z.id LIMIT 40')
 if not isHead(src,a,e) or type(rows)~='table' then return fail()end
 local out={};for _,z in ipairs(rows)do out[#out+1]=public(z)end
 return ok(nil,{rows=out})
end)
register('crimeAdminWrite',function(src,a,e,d)
 if not isHead(src,a,e) or type(d)~='table' or not ({create=true,map=true,configure=true,neutralize=true})[d.action] then return fail()end
 local action=d.action;local why=clean(d.reason,5,160)
 if not why or action~='create' and (not ID(d.id) or not rev(d.revision)) then return fail('Unesi razlog i osvježi teritoriju.')end
 local z=action~='create' and zone(d.id) or nil
 if action~='create' and (not z or tonumber(z.revision)~=d.revision or active[d.id]) then return fail('Osvježi prikaz; ne uređuj za vrijeme izazova.')end
 local label='';local x,y,h,radius,flag=0,0,0,0,0
 if action=='create' or action=='configure' then label=clean(d.label,3,80);if not label then return fail('Neispravan naziv.')end end
 if action=='configure' then if not int(d.enabled,0,1) then return fail()end;flag=d.enabled end
 if action=='create' or action=='map' then
  local p=position(src,true);if not p or not int(d.radius,G.minRadius,G.maxRadius) then return fail('Mapiraj pješke u glavnom svijetu; provjeri radijus.')end
  x,y,h,radius=p.x,p.y,p.z,d.radius
 end
 if not isHead(src,a,e) then return fail()end
 local result=MySQL.query.await('CALL ub_crime_zone_admin(?,?,?,?,?,?,?,?,?,?,?)',{a,action=='create' and 0 or d.id,action=='create' and 0 or d.revision,action,label,x,y,h,radius,flag,why})
 if not result then return fail()end
 return ok('Teritorija evidentirana.')
end,true)
local function washScope(src,a,e)
 local r=member(src,a,e,true,true)
 if not r or r.kind~='gang' or ((tonumber(r.permissions) or 0)&C.permissions.finance)==0 or not hq(src,r) then return end
 local lvl=tonumber(MySQL.scalar.await('SELECT level FROM ub_players_meta WHERE citizenid=?',{a}))
 if not lvl or lvl<G.washLevel or not session(src,a,e) or not hq(src,r) or not policeClear(src) then return end
 return r
end
local function washUsed(org)
 return tonumber(MySQL.scalar.await('SELECT COALESCE(SUM(amount),0) FROM ub_crime_wash WHERE org_id=? AND hour_id=FLOOR(UNIX_TIMESTAMP()/3600)',{org}))
end
register('crimeWashView',function(src,a,e)
 local r=washScope(src,a,e)
 if not r then return fail('Samo aktivan član bande levela 8+ s pravom finansija, pješke na dužnosti kod sjedišta.')end
 local n=washUsed(r.id);if not n then return fail()end
 local rows=MySQL.query.await('SELECT id,amount,fee,net,created_at FROM ub_crime_wash WHERE org_id=? ORDER BY id DESC LIMIT 25',{r.id})
 local current=washScope(src,a,e);if not current or tonumber(current.id)~=tonumber(r.id) or tonumber(current.revision)~=tonumber(r.revision) then return fail('Stanje promijenjeno.')end
 return ok(nil,{org=tonumber(r.id),revision=tonumber(r.revision),illegal=tonumber(r.illegal_balance),legal=tonumber(r.balance),remaining=math.max(0,G.washHourly-n),minimum=G.washMin,maximum=G.washMax,fee=G.washFeePercent,rows=rows or {}})
end)
register('crimeWashQuote',function(src,a,e,d)
 if type(d)~='table' or not int(d.amount,G.washMin,G.washMax) or not rev(d.revision) then return fail()end
 local r=washScope(src,a,e)
 if not r or tonumber(r.revision)~=d.revision or tonumber(r.illegal_balance)<d.amount then return fail('Pristup ili iznos nije potvrđen.')end
 local n=washUsed(r.id);if not n or n+d.amount>G.washHourly then return fail('Dosegnut satni limit organizacije.')end
 local fee=math.ceil(d.amount*G.washFeePercent/100)
 if tonumber(r.balance)+d.amount-fee>1000000 then return fail('Legalna kasa nema dovoljno prostora.')end
 local token=MySQL.scalar.await('SELECT UUID()')
 if not C.text(token,1,100) then return fail()end
 local current=washScope(src,a,e)
 if not current or tonumber(current.revision)~=d.revision or tonumber(current.id)~=tonumber(r.id) then return fail('Stanje promijenjeno.')end
 quotes[a]={token=token,src=src,epoch=e,org=tonumber(r.id),revision=d.revision,amount=d.amount,fee=fee,expires=os.time()+25}
 return ok(nil,{token=token,amount=d.amount,fee=fee,net=d.amount-fee})
end)
register('crimeWashConfirm',function(src,a,e,token)
 local q=quotes[a]
 if not q or q.token~=token or q.src~=src or q.epoch~=e or q.expires<=os.time() then return fail('Potvrda istekla ili nevažeća.')end
 quotes[a]=nil
 local r=washScope(src,a,e)
 if not r or tonumber(r.id)~=q.org or tonumber(r.revision)~=q.revision then return fail('Stanje ili ovlaštenje promijenjeno.')end
 local result=MySQL.query.await('CALL ub_crime_wash_funds(?,?,?,?,?,?)',{q.token,q.org,q.revision,a,q.amount,G.washHourly})
 local receipt=result and MySQL.single.await('SELECT id,net,fee FROM ub_crime_wash WHERE request_key=? AND org_id=? AND citizenid=?',{q.token,q.org,a})
 if not receipt then return fail('Prijenos nije potvrđen. Provjeri evidenciju prije ponavljanja.')end
 return ok(('U legalnu kasu prebačeno $%d; naknada $%d.'):format(receipt.net,receipt.fee))
end)
-- Trusted server export for later RP job integration; no client-controlled position or payouts.
exports('GetCriminalTerritoryAt',function(src)
 if not enabled() then return nil end
 local a,e=cid(src),epoch[src] or 0;local r=member(src,a,e,true,false);local p=position(src,false)
 if not r or not p then return nil end
 local rows=MySQL.query.await(zoneSelect..' WHERE z.enabled=1 ORDER BY z.id LIMIT 40')
 local current=member(src,a,e,true,false);p=position(src,false)
 if not current or tonumber(current.id)~=tonumber(r.id) or not p then return nil end
 for _,z in ipairs(rows or {})do
  if within(p,z) then local owner=tonumber(z.owner_enabled)==1 and G.kinds[z.owner_kind] and tonumber(z.owner_org) or nil
   return {id=tonumber(z.id),owner=owner,isOwn=owner==tonumber(current.id),contested=active[tonumber(z.id)]~=nil}
  end
 end
end)
AddEventHandler('playerDropped',function()
 local src=source;epoch[src]=(epoch[src] or 0)+1;rate[src]=nil
 for a,q in pairs(quotes)do if q.src==src then quotes[a]=nil end end
 for _,c in pairs(active)do if c.src==src and not c.committing then release(c,'Sesija prekinuta.')end end
end)
CreateThread(function()
 local success,r=pcall(MySQL.scalar.await,'SELECT id FROM ub_crime_zone_mutex WHERE id=1')
 ready=success and tonumber(r)==1
 if not ready then print('[UB G7] SQL migracija nedostaje; modul zaključan.')end
end)
