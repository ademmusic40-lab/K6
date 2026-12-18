-- K4: settings are immutable for a server boot. Only the full host restart applies staged changes.
local C=UBK4Catalog
local active,ready={},false
SetConvarReplicated('ub_k4_enabled','1')
local function int(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function read()
 local rows=MySQL.query.await('SELECT * FROM ub_k4_settings')
 if type(rows)~='table' then error('K4 settings unavailable')end
 local map={}
 for _,r in ipairs(rows)do
  local k=r.config_key;local c=C[k];local a,d,rev,ar=tonumber(r.active_value),tonumber(r.desired_value),tonumber(r.revision),tonumber(r.active_revision)
  if not c or map[k] or tonumber(r.default_value)~=c.default or tonumber(r.min_value)~=c.min or tonumber(r.max_value)~=c.max or not int(a,c.min,c.max) or not int(d,c.min,c.max) or not int(rev,0,9007199254740990) or not int(ar,0,rev) then error('Invalid K4 setting: '..tostring(k))end
  map[k]={active=a,desired=d,revision=rev,activeRevision=ar}
 end
 for k in pairs(C)do if not map[k] then error('Missing K4 setting: '..k)end end
 return map
end
function UBK4Ready()return ready end
local function value(k)return ready and active[k] or nil end
exports('GetK4Active',value)
exports('IsK4Ready',UBK4Ready)
exports('GetK4JobRules',function()
 if not ready then return nil end
 local out={}
 for k,v in pairs(active)do local j,field=k:match('^job%.([%w_]+)%.([%w_]+)$');if j then out[j]=out[j] or {};out[j][field]=v end end
 return out
end)
local function apply(rows)
 local p=UBEconomyPolicy
 local function e(k)return rows['eco.'..k].active end
 p.unemployment=e('unemployment')
 p.taxes.vehicle=e('vehicleTax')/10000;p.taxes.luxury=e('luxuryTax')/10000;p.taxes.property=e('propertyTax')/10000;p.taxes.privateVehicle=e('privateVehicleTax')/10000
 p.savings.weeklyRate=e('savingsRate')/10000
 p.banking.transferFee=e('transferRate')/10000;p.banking.maxFee=e('transferMax')
 for i,t in ipairs(p.credit.tiers)do t[3]=e('credit'..i)/10000 end
 for k,r in pairs(rows)do active[k]=r.active end
 ready=true
end
MySQL.ready(function()
 local ok,err=pcall(function()
  local saved=read()
  if GetConvarInt('ub_k4_boot_applied',0)==0 and #GetPlayers()==0 then
   -- Mark before issuing SQL: if the request is ambiguous, no partial restart retries it.
   SetConvar('ub_k4_boot_applied','1')
   MySQL.update.await('UPDATE ub_k4_settings SET active_value=desired_value,active_revision=revision WHERE active_revision<>revision')
   saved=read()
   for k,r in pairs(saved)do if r.activeRevision~=r.revision or r.active~=r.desired then error('K4 activation not confirmed: '..k)end end
  else
   SetConvar('ub_k4_boot_applied','1')
  end
  apply(saved)
  print('[UB K4] Active settings loaded. Staged edits require a full server restart.')
 end)
 if not ok then print('[UB K4] Configuration unavailable; dependent operations blocked: '..tostring(err))end
end)
local function answer(ok,message,data)local a=data or {};a.ok=ok;a.message=message;return a end
local function admin(src)
 if not int(src,1,65535) or not exports.ub_core:IsUBHeadAdmin(src) then return end
 local p=exports.qbx_core:GetPlayer(src);local cid=p and p.PlayerData.citizenid
 local lic=GetPlayerIdentifierByType(src,'license')
 if type(cid)=='string' and #cid>0 and #cid<=50 and type(lic)=='string' and #lic<=100 and #lic>0 then return lic,cid end
end
local function same(src,lic,cid)local a,b=admin(src);return a==lic and b==cid end
local busy=false
lib.callback.register('ub_core:server:k4View',function(src)
 local a,c=admin(src);if not a or not ready then return answer(false,'Konfiguracija nije dostupna.')end
 local ok,rows=pcall(read);if not ok or not same(src,a,c) then return answer(false,'Baza ili sesija nije potvrđena.')end
 local out={}
 for k,r in pairs(rows)do
  local m=C[k];out[#out+1]={key=k,group=m.group,label=m.label,unit=m.unit,min=m.min,max=m.max,default=m.default,active=active[k],desired=r.desired,revision=r.revision}
 end
 table.sort(out,function(x,y)return x.key<y.key end)
 return answer(true,nil,{rows=out})
end)
lib.callback.register('ub_core:server:k4Save',function(src,d)
 local a,c=admin(src)
 if not a or not ready or busy or type(d)~='table' or type(d.key)~='string' or not C[d.key] or not int(d.revision,0,9007199254740989) then return answer(false,'Nedozvoljena ili neispravna izmjena.')end
 local m=C[d.key];local n=d.value;local why=d.reason
 if not int(n,m.min,m.max) or type(why)~='string' or #why<3 or #why>180 or why:find('[<>^%c]') or #why:match('^%s*(.-)%s*$')<3 then return answer(false,'Neispravna vrijednost ili razlog.')end
 busy=true
 local ok,r=pcall(function()
  local old=read()[d.key]
  if old.revision~=d.revision or not same(src,a,c) then return answer(false,'Zastario prikaz. Osvježi meni.')end
  if old.desired==n then return answer(false,'Vrijednost je već sačuvana.')end
  MySQL.query.await('CALL ub_k4_save(?,?,?,?,?)',{d.key,d.revision,n,a,why})
  local updated=read()[d.key]
  if updated.revision~=d.revision+1 or updated.desired~=n then return answer(false,'Spremanje nije potvrđeno. Osvježi meni.')end
  return answer(true,'Sačuvano za sljedeći potpuni restart servera.')
 end)
 busy=false
 if not ok then print('[UB K4] Save failed: '..tostring(r));return answer(false,'Spremanje nije potvrđeno. Osvježi meni.')end
 if not same(src,a,c) then return answer(false,'Sesija administratora je promijenjena.')end
 return r
end)
lib.callback.register('ub_core:server:k4History',function(src)
 local a,c=admin(src);if not a or not ready then return answer(false,'Nedostupno.')end
 local ok,rows=pcall(MySQL.query.await,'SELECT config_key,revision,old_value,new_value,actor,reason,created_at FROM ub_k4_history ORDER BY id DESC LIMIT 50')
 if not ok or type(rows)~='table' or not same(src,a,c) then return answer(false,'Historija nije potvrđena.')end
 return answer(true,nil,{rows=rows})
end)
