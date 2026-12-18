-- K5.3: suggestions are discoverability only; each command retains its own server authorization.
-- Unknown/external commands are hidden unless explicitly allowed by the server operator.
local public='profil stats vodic tutorial registar poslovi bankomat dokumenti hud hudscale hudpostavke novac rever koristi vip report pitaj prijavi oglas garaze nekretnine firme kuca stan vikendica bizz garaza depo gepek pretinac gorivo punjenje kanister stanjevozila servis servisponuda tuning najamnina otkazirent pozovipoliciju mojadojava prijavikradju mojeprijave kazne platikaznu sud advokat kaucija sudpredmet pozovislep odjeca trafika vlasnik zavrsiprobu'
local staff={ [1]='reporti odgovori hc', [2]='a goto idido freeze unfreeze warn kick spectate specoff', [3]='gethere portajdosebe ban unban tpm portajmarker' }
local jobSpecial={
 drvosjeca='sjekira testera sijeci utovaridrva istovaridrva',
 vrtlar='kosi otkazikosenje', mehanicar='npckvar popravi otkazikvar tuningrad',
 kamiondzija='tura preuzmiteret isporuciteret otkaziteret',
 bankar_transport='bankar', slepa='slepdojave natovari istovari',
 ribar='predajribu', zastitar='pratnjaigraca'
}
local civilWork={farmer=true,cistac=true,smecar=true,skladistar=true,dostavljac=true,gradjevinac=true,rudar=true,ribar=true,postar=true,grobar=true,taxi=true,bus=true,lovac=true,slepa=true,hitna=true,vatrogasac=true,zastitar=true,pilot=true}
local illegal={dzeparos='kradi',provalnik='provala',obijac_auta='obijauto',diler_droge='prodajdrogu nabavidrogu',haker='hakujatm'}
local police={identify='legitimisi',documents='provjeridokumente',search='pretres pretresirever',detain='lisice skinilisice privodjenje',transport='sprovedi uauto izauta',arrest='uhapsi',fine='kazna',sentence='zatvor',record='dosje',warrant='potjernica potjernice',dispatch='dojave',traffic='tablice ukradenavozila',vehicle_search='pretresgepeka pretrespretinca',radar='radar',impound='zaplijeni',investigate='istrage predmet',case_manage='novipredmet',evidence='dokazi',panic='panic'}
local last={}
local function scope(src)
 local p=exports.qbx_core:GetPlayer(src);local d=p and p.PlayerData
 if not d or not d.citizenid then return {} end
 local cid=d.citizenid
 local out={}
 local function add(s)for n in (s or ''):gmatch('[%w_%-]+')do out[n:lower()]=true end end
 local meta=MySQL.single.await([[SELECT level,vip_tier,vip_expires,jail_seconds,has_phonebook,
  (SELECT role FROM ub_illegal_specializations WHERE citizenid=?) AS illegal_role,
  EXISTS(SELECT 1 FROM ub_organizations WHERE authority_cid=? AND authority_mode IN ('delegate','private')) AS authority
  FROM ub_players_meta WHERE citizenid=?]],{cid,cid,cid})
 if not meta then return {} end
 local org,read=UBOrganizationForCid(cid);if not read then return {} end
 local criminal=org and tonumber(org.enabled)==1 and UBIllegalSpecializations.criminalKinds[org.kind]
 local active=org and tonumber(org.enabled)==1
 local lvl=tonumber(meta.level) or 0
 local jailed=(tonumber(meta.jail_seconds) or 0)>0
 add(public)
 if jailed then
  out={};add('rever koristi stats profil vodic kazne platikaznu sud advokat kaucija report pitaj prijavi zatvorskirad zatvorradnja');return out
 end
 if (tonumber(meta.vip_tier) or 0)>=2 and (tonumber(meta.vip_expires) or 0)>os.time()then add('viphod')end
 if tonumber(meta.has_phonebook)==1 then add('broj')end
 local j
 if GetResourceState('ub_jobs')=='started' then j=exports.ub_jobs:GetJobSuggestionScope(src)end
 if not j then add('zaposlise')elseif j.work then
  add(j.cmd);add(jobSpecial[j.job]);if civilWork[j.job] then add('radni radnja otkazirada')else add('otkazizadatak')end
  if j.vehicle then add('sluzbenovozilo vrativozilo')end
  if j.job=='hitna' or j.job=='vatrogasac' then add('sluzba duznost orgradio')end
 end
 local slots=MySQL.query.await('SELECT slot_cmd FROM player_vehicles WHERE citizenid=? LIMIT 64',{cid}) or {}
 for _,row in ipairs(slots)do
  local s=row.slot_cmd
  if type(s)=='string' and (s:match('^v%d*$') or s:match('^mo%d*$') or s:match('^plovilo%d*$') or s:match('^letjelica%d*$') or s=='biciklo')then add(s);add('parkiraj spremivozilo')end
 end
 if active then
  add('f organizacija orgvozila orgoprema uniformaskini')
  local settings=MySQL.single.await('SELECT * FROM ub_org_ops WHERE org_id=?',{org.id}) or {}
  if UBOrgOps.allowed(org,settings,'duty') then add('sluzba duznost')end
  local f=UBCommandOrgFeatures(src,tonumber(org.id))
  if f.radio or f.shared then add('orgradio')end
  if org.kind=='police' then
   add('mup');for k,n in pairs(police)do if f[k]then add(n)end end
  end
  if criminal then
   if GetConvarInt('ub_crime_enabled',0)==1 then add('teritorije')end
   if GetConvarInt('ub_org_stash_enabled',0)==1 then add('orgskladiste')end
   if GetConvarInt('ub_org_ransom_enabled',0)==1 then add('otkupvozila')end
   if GetConvarInt('ub_bank_heist_enabled',0)==1 then add('pljackabanke')end
   if GetConvarInt('ub_armored_enabled',0)==1 then add('opljackajtransport')end
   if GetConvarInt('ub_crime_income_enabled',0)==1 and org.kind=='gang' and lvl>=8 and ((tonumber(org.permissions) or 0)&UBOrgConfig.permissions.finance)~=0 then add('pranjenovca')end
  end
 end
 local canIllegal=not(org and UBOrgConfig.legal[org.kind]) and not(d.job and UBOrgConfig.legacyLegalJobs[d.job.name])
 if canIllegal and lvl>=4 then
  add('ilegalniposlovi')
  local r=meta.illegal_role;local cfg=UBIllegalSpecializations.roles[r]
  if r and cfg then
   add('otkaziilegalni')
   if GetConvarInt('ub_illegal_jobs_enabled',0)==1 and lvl>=cfg.level and (not cfg.gang or criminal and org.kind=='gang') then
    add('ilegalni');add(illegal[r])
    if criminal and r=='provalnik' and GetConvarInt('ub_org_raid_enabled',0)==1 then add('provalibazu')end
    if criminal and r=='obijac_auta' and GetConvarInt('ub_org_ransom_enabled',0)==1 then add('ukradivozilo')end
   end
  end
 end
 local head=exports.ub_core:IsUBHeadAdmin(src)
 if head or tonumber(meta.authority)==1 then add('mojaorg postavilider skinilider')end
 if head or IsPlayerAceAllowed(src,UBOrgConfig.adminAce) then add('orgadmin adminorg')end
 if head then add('kreirajnekretninu kreirajgarazu garazaspawn kreirajsalon salonizlog salonspawn salondodaj aveh adveh rac rtc vr flotaadmin flotaposlovi flotaprivatna serverkonfig mapaposlova radnekonfig transportkonfig bankamap ilegalnomap dilerkonfig teritorijeadmin pravosudjekonfig zatvorkonfig')end
 if IsPlayerAceAllowed(src,'ub.business.admin')then add('firmakonfig kreirajbizz kreirajfirmu kreirajveleprodaju tipovifirmi')end
 local rank,duty=UBCommandStaffScope(src)
 if rank>0 then add('admin aduty');if duty then for n=1,rank do add(staff[n])end end end
 -- Optional trusted operator list (e.g. custom /me or /do). Never populated by the client.
 add(GetConvar('ub_public_chat_commands',''))
 local now=exports.qbx_core:GetPlayer(src)
 if not now or now.PlayerData.citizenid~=cid then return {} end
 return out
end
lib.callback.register('ub_core:server:commandSuggestions',function(src)
 local t=GetGameTimer()
 if src<=0 or last[src] and t-last[src]<1200 then return nil end
 last[src]=t
 local ok,result=pcall(scope,src)
 if not ok then print('[UB command suggestions] '..tostring(result));return {} end
 return result
end)
AddEventHandler('playerDropped',function()last[source]=nil end)
