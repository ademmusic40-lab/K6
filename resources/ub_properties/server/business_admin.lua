-- F1: only trusted in-world administrators create actual mapped companies.
local creating=false
local function notify(src,msg,kind)
 TriggerClientEvent('ox_lib:notify',src,{title='UB Firme',description=msg,type=kind or 'error'})
end
local function create(src,kind,level,price,label)
 if src==0 or not IsPlayerAceAllowed(src,'ub.business.admin') then return end
 if creating then return notify(src,'Kreiranje već u toku.') end
 local cfg=UBBusiness.types[kind or '']
 if not cfg then return notify(src,'Nepoznata vrsta firme. /tipovifirmi') end
 if cfg.work then return notify(src,'Radna preduzeća mapiraj kroz /firmakonfig.') end
 if not UBBusiness.validInt(level,UBBusiness.minLevel,UBBusiness.maxLevel) or not UBBusiness.validPrice(price) or type(label)~='string' or #label<2 or #label>100 or label:find('%c') then
  return notify(src,'Level 8–20, cijena $1–950000, naziv 2–100 znakova.')
 end
 local ped=GetPlayerPed(src);if ped==0 or GetEntityHealth(ped)<=0 or GetPlayerRoutingBucket(src)~=0 or GetVehiclePedIsIn(ped,false)~=0 then return notify(src,'Stani pješke na ulaz firme u glavnom svijetu.') end
 local c=GetEntityCoords(ped);local h=GetEntityHeading(ped)
 if c.x~=c.x or c.y~=c.y or c.z~=c.z or math.abs(c.x)>10000 or math.abs(c.y)>10000 or c.z< -200 or c.z>1500 then return end
 creating=true
 local ok,err=xpcall(function()
  local exists=MySQL.scalar.await([[SELECT id FROM ub_properties WHERE POW(enter_x-?,2)+POW(enter_y-?,2)+POW(enter_z-?,2)<16 LIMIT 1]],{c.x,c.y,c.z})
  if exists then return notify(src,'Već postoji nekretnina na ovoj lokaciji (4 m).') end
  if not IsPlayerAceAllowed(src,'ub.business.admin') or GetPlayerPed(src)~=ped or GetPlayerRoutingBucket(src)~=0 or #(GetEntityCoords(ped)-c)>2 then return end
  local id=MySQL.insert.await("INSERT INTO ub_properties(slot_cmd,sub_type,label,min_level,price,enter_x,enter_y,enter_z,enter_w) VALUES ('bizz',?,?,?,?,?,?,?,?)",{kind,label,level,price,c.x,c.y,c.z,h})
  if not id then return notify(src,'Firma nije kreirana.') end
  notify(src,('%s • %s • level %d • $%d'):format(UBBusiness.registration(id),label,level,price),'success')
  SyncProperties()
 end,debug.traceback)
 creating=false
 if not ok then print('[UB F1] '..tostring(err));notify(src,'Kreiranje nije potvrđeno; provjeri bazu prije ponavljanja.') end
end
RegisterCommand('kreirajbizz',function(src,args)
 create(src,args[1] and args[1]:lower(),tonumber(args[2]),tonumber(args[3]),table.concat(args,' ',4))
end,false)
RegisterCommand('kreirajfirmu',function(src,args)
 local kind=args[1] and args[1]:lower();local cfg=UBBusiness.types[kind or '']
 if cfg then create(src,kind,cfg.level,cfg.price,table.concat(args,' ',2))
 elseif src>0 and IsPlayerAceAllowed(src,'ub.business.admin') then notify(src,'/kreirajfirmu [tip] [naziv] • /tipovifirmi') end
end,false)
for cmd,kind in pairs({kreirajjuvelirnicu='juvelirnica',kreirajoptiku='optika',kreirajrent='rentacar'}) do
 RegisterCommand(cmd,function(src,args)
  create(src,kind,tonumber(args[1]),tonumber(args[2]),table.concat(args,' ',3))
 end,false)
end
RegisterCommand('tipovifirmi',function(src)
 if src~=0 and not IsPlayerAceAllowed(src,'ub.business.admin') then return end
 local a={};for key,v in pairs(UBBusiness.types) do a[#a+1]=('%s — level %d, $%d'):format(key,v.level,v.price) end;table.sort(a)
 print('[UB F1] '..table.concat(a,' | '))
 if src>0 then notify(src,'Podrazumijevani tipovi, leveli i cijene su u serverskoj konzoli.','inform') end
end,false)
