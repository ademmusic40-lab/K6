local U=UBUI
local busy=false
local function notify(r)lib.notify({title='UnitedBalkan | Šlep služba',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})end
local function call(name,id)
 if busy then return nil end
 local p=PlayerPedId();local v=GetVehiclePedIsIn(p,false)
 if v==0 or GetPedInVehicleSeat(v,-1)~=p or GetCurrentUbJob()~='slepa' then notify({message='Sjedni za volan službenog flatbeda.'});return nil end
 busy=true;local ok,r=pcall(lib.callback.await,'ub_vehicles:server:'..name,false,NetworkGetNetworkIdFromEntity(v),id);busy=false
 if not ok or not r or not r.ok then notify(ok and r or nil);return nil end
 return r
end
local function gps(r)
 if r and r.position then SetNewWaypoint(tonumber(r.position.x),tonumber(r.position.y));notify(r)end
end
local function opt(title,desc,fn)return {title=title,description=desc,onSelect=fn}end
local function load(id)
 local r=call('towLoadBegin',id);if not r then return end
 if lib.progressCircle({duration=r.duration,label='Utovar vozila na šlep',position='bottom',canCancel=true,disable={move=true,car=true,combat=true}}) then gps(call('towLoadFinish',id))end
end
local function delivery(id)local r=call('towDeliver',id);if r then notify(r)end end
local function list(action)
 local r=call('towList');if not r then return end
 local rows={};for _,q in ipairs(r.rows or {})do
  local id=tonumber(q.id)
  if action=='load' and q.status=='assigned' then Wait(850);return load(id)end
  if action=='deliver' and q.status=='loaded' then Wait(850);return delivery(id)end
  rows[#rows+1]=opt(('#%s | %s | %s'):format(id,q.plate,({open='Slobodna',assigned='Preuzeta',loaded='U transportu',review='Na provjeri'})[q.status] or q.status),q.reason,function()
   if q.status=='open' then gps(call('towClaim',id))
   elseif q.status=='assigned' then
    U.registerContext({id='ub_tow_action',title='Šlep #'..id,options={opt('GPS do vozila',nil,function()gps(call('towGPS',id))end),opt('Utovari vozilo',nil,function()load(id)end),opt('Vrati zahtjev',nil,function()local x=call('towAbandon',id);if x then notify(x)end end)}});U.showContext('ub_tow_action')
   elseif q.status=='loaded' then
    U.registerContext({id='ub_tow_delivery',title='Transport #'..id,options={opt('GPS do depoa',nil,function()gps(call('towGPS',id))end),opt('Predaj vozilo',nil,function()delivery(id)end)}});U.showContext('ub_tow_delivery')
   end
  end)
 end
 if #rows==0 then rows[1]=opt('Nema dostupnih policijskih zahtjeva.',nil,nil)end
 U.registerContext({id='ub_tow_list',title='Policijski šlep zahtjevi',options=rows});U.showContext('ub_tow_list')
end
RegisterCommand('slepdojave',function()list()end,false)
RegisterCommand('natovari',function()list('load')end,false)
RegisterCommand('istovari',function()list('deliver')end,false)
