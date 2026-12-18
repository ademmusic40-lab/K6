-- F6 configuration in the same UnitedBalkan estate NUI, not an ox_lib context.
-- The server independently validates ACE, job, revision, fields and coordinates.
local opened,working=false,false
local known={}
local function notify(message,kind) lib.notify({title='Radna preduzeća',description=message,type=kind or 'inform'}) end
local function close()
 if not opened then return end
 opened=false;known={};SetNuiFocus(false,false);SendNUIMessage({action='jobCompanyAdminHide'})
end
local function getRows()
 local ok,r=pcall(lib.callback.await,'ub_vehicles:server:jobCompanyConfig',false)
 if not ok or type(r)~='table' then return {ok=false,message='Server nije dostupan.'} end
 if r.ok and type(r.rows)=='table' then
  known={};for _,row in ipairs(r.rows) do known[row.job]=true end
 end
 return r
end
local function otherMenu()
 return IsNuiFocused() or (UBPropertiesEstateBusy and UBPropertiesEstateBusy()) or (UBPropertiesDealersBusy and UBPropertiesDealersBusy())
end
RegisterCommand('firmakonfig',function()
 if opened or working or otherMenu() then return end
 working=true;local r=getRows();working=false
 if not r.ok then return notify(r.message or 'Meni nije dostupan.','error') end
 if otherMenu() then return end
 opened=true;SetNuiFocus(true,true);SendNUIMessage({action='jobCompanyAdminOpen',rows=r.rows})
end,false)
RegisterNUICallback('jobCompanyAdminClose',function(_,cb)
 if opened and not working then close() end
 cb({ok=not opened})
end)
RegisterNUICallback('jobCompanyAdminRefresh',function(_,cb)
 if not opened or working then return cb({ok=false,message='Meni nije dostupan.'}) end
 working=true;local r=getRows();working=false
 if not r.ok then close();notify(r.message or 'Meni nije dostupan.','error') end
 cb(r)
end)
RegisterNUICallback('jobCompanyAdminAction',function(d,cb)
 if not opened or working or type(d)~='table' or not known[d.job] or (d.action~='configure' and d.action~='map') then
  return cb({ok=false,message='Zahtjev nije dostupan.'})
 end
 if d.action=='configure' and type(d.data)~='table' then return cb({ok=false,message='Neispravne postavke.'}) end
 working=true
 local ok,r=pcall(lib.callback.await,'ub_vehicles:server:jobCompanyAdmin',false,d.action,d.job,d.data or {})
 if not ok or type(r)~='table' then r={ok=false,message='Promjena nije potvrđena. Osvježi postavke.'} end
 local fresh=getRows();working=false
 if not fresh.ok then
  close();notify(fresh.message or 'Meni nije dostupan.','error')
  return cb({ok=false,message='Stanje nije potvrđeno. Ponovo otvori meni.'})
 end
 r.rows=fresh.rows;cb(r)
end)
AddEventHandler('onResourceStop',function(r) if r==GetCurrentResourceName() then close() end end)
