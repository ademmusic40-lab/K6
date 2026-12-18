local rules={red_light=1,minor_speed=1,major_speed=3,dangerous_driving=3,collision=4,dui=5,evading=6}
local locks={}
local function count(cid)
 return tonumber(MySQL.scalar.await("SELECT COUNT(*) FROM ub_payday_runs WHERE citizenid=? AND status='completed'",{cid})) or 0
end
function UBPenaltyStatus(cid,key)
 local row=MySQL.single.await('SELECT * FROM ub_license_penalties WHERE citizenid=? AND category=?',{cid,key})
 local n=count(cid)
 if not row then return {points=0,state='valid',paydays=n,anchor=n} end
 local anchor=tonumber(row.anchor_paydays); local steps=math.max(0,math.floor((n-anchor)/10))
 local points=math.max(0,tonumber(row.points)-steps)
 local untilN=tonumber(row.suspended_until)
 return {points=points,state=untilN and (n<untilN and 'suspended' or 'retake') or 'valid',remaining=untilN and math.max(0,untilN-n) or 0,paydays=n,anchor=points==0 and n or anchor+steps*10,untilN=untilN}
end
exports('GetPenaltyStatus',UBPenaltyStatus)
local function add(cid,key,offence,ref,issuer)
 if type(cid)~='string' or #cid>64 or cid=='' or not UBSchool.categories[key] or not rules[offence] or type(ref)~='string' or #ref>100 or ref=='' then return false,'Neispravni podaci' end
 local lock=cid..':'..key
 if locks[lock] then return false,'Pokušaj ponovo' end
 locks[lock]=true
 local ok,result=pcall(function()
  local col=UBSchool.categories[key].column
  if tonumber(MySQL.scalar.await('SELECT `'..col..'` FROM ub_licenses WHERE citizenid=?',{cid}))~=1 then return false end
  local s=UBPenaltyStatus(cid,key); local points=s.points+rules[offence]
  local untilN=s.untilN or (points>=12 and s.paydays+10 or nil)
  return MySQL.transaction.await({
   {query='INSERT INTO ub_license_offences (reference,citizenid,category,offence,points,issuer) VALUES (?,?,?,?,?,?)',values={ref,cid,key,offence,rules[offence],issuer}},
   {query='INSERT INTO ub_license_penalties (citizenid,category,points,anchor_paydays,suspended_until) VALUES (?,?,?,?,NULLIF(?,0)) ON DUPLICATE KEY UPDATE points=VALUES(points),anchor_paydays=VALUES(anchor_paydays),suspended_until=VALUES(suspended_until)',values={cid,key,points,s.anchor,untilN or 0}}
  })
 end)
 locks[lock]=nil
 return ok and result==true
end
exports('AddLicenseOffence',function(cid,key,offence,ref)
 local caller=GetInvokingResource()
 if caller~='ub_police' then return false,'Nedozvoljen resurs' end
 return add(cid,key,offence,ref,caller)
end)
RegisterCommand('ubkazneni',function(src,args)
 if src~=0 and not IsPlayerAceAllowed(src,'ub.license.admin') then return end
 local ok=add(args[1],args[2],args[3],args[4],src==0 and 'console' or ('admin:'..src))
 print('[D6] Evidencija: '..tostring(ok))
end,true)
