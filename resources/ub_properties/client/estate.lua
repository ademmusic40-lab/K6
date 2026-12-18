local ubDialog = UBUI or lib
local opened,view,items,working,scope=false,nil,nil,false,nil
local supplyWaypoint=nil
function UBPropertiesEstateBusy() return opened or working end
local function notify(text,kind) lib.notify({title='UB Nekretnine',description=text,type=kind or 'inform'}) end
local function close()
 opened=false;view=nil;items=nil;scope=nil;supplyWaypoint=nil;SetNuiFocus(false,false);SendNUIMessage({action='estateHide'})
end
local function render(v,list)
 view=v;items=list or items or {};opened=true;supplyWaypoint=nil;SetNuiFocus(true,true)
 SendNUIMessage({action='estateOpen',view=view,items=items,scope=scope})
end
RegisterNetEvent('ub_properties:client:openEstate',function(kind,id)
 if working or IsNuiFocused() and not opened then return end
 local v=lib.callback.await('ub_vehicles:server:estateView',false,kind,id)
 if IsNuiFocused() and not opened then return end
 if v then scope=v.business and 'bizz' or nil;render(v,{}) else notify('Nekretnina nije dostupna.','error') end
end)
RegisterNetEvent('ub_properties:client:estateList',function(slot)
 if working or IsNuiFocused() and not opened then return end
 local rows=lib.callback.await('ub_vehicles:server:estateList',false,slot) or {}
 if IsNuiFocused() and not opened then return end
 scope=slot;render(nil,rows)
end)
RegisterNUICallback('estateClose',function(_,cb) if opened and not working then close() end;cb({ok=not opened}) end)
RegisterNUICallback('estateSelect',function(d,cb)
 if not opened or working then cb({ok=false});return end
 local v=lib.callback.await('ub_vehicles:server:estateView',false,d.kind,tonumber(d.id))
 if v then render(v,items) end;cb({ok=v~=nil})
end)
RegisterNUICallback('estateGPS',function(_,cb)
 if view then SetNewWaypoint(view.x,view.y) end;cb({ok=view~=nil})
end)
RegisterNUICallback('estateVisit',function(_,cb)
 if not view or not view.near or view.business then cb({ok=false});return end
 local v=view;close();cb({ok=true})
 if v.kind=='garage' then TriggerEvent('ub_vehicles:client:garageVehicles',v.id)
 elseif v.type=='juvelirnica' or v.type=='optika' or v.type=='butik' then TriggerEvent('ub_properties:client:openAccessoryShop',v.id,v.label,v.type)
 else TriggerServerEvent('ub_properties:server:enterProperty',v.id) end
end)
RegisterNUICallback('estateAction',function(d,cb)
 if not opened or working or not view then cb({ok=false});return end
 working=true
 local ok,r=pcall(lib.callback.await,'ub_vehicles:server:estateAction',false,d.action,view.kind,view.id,d.data)
 working=false
 if not ok or not r then cb({ok=false,message='Server trenutno nije dostupan.'});return end
 if r.view then view=r.view end
 if r.ok and d.action=='confirm' and not r.view then notify(view and view.business and 'Transakcija firme završena.' or 'Transakcija nekretnine završena.','success');close() end
 cb(r)
end)
-- F2 owner management lives inside the estate panel; never trust a UI-supplied property ID.
local function businessRequest(route,d,cb)
 if not opened or working or not view or not view.business or not view.owner then cb({ok=false,message='Nisi vlasnik firme.'});return end
 working=true
 local ok,r
 if route=='businessView' then ok,r=pcall(lib.callback.await,'ub_vehicles:server:businessView',false,view.id)
 else ok,r=pcall(lib.callback.await,'ub_vehicles:server:businessAction',false,view.id,d.action,d.data) end
 if ok and r and r.work then
  -- NUI gives focus to the actual in-game progress interaction while the server timer runs.
  local w=r.work
  SetNuiFocus(false,false);SendNUIMessage({action='estateWork',active=true})
  local progressed=false
  local ran,value=pcall(lib.progressBar,{duration=w.duration,label=w.label,canCancel=true,useWhileDead=false,disable={move=true,car=true,combat=true,sprint=true}})
  progressed=ran and value==true
  ok,r=pcall(lib.callback.await,'ub_vehicles:server:businessAction',false,view.id,progressed and 'supplyFinish' or 'supplyAbort',{revision=d.data.revision,token=w.token})
  if opened then SetNuiFocus(true,true);SendNUIMessage({action='estateWork',active=false}) end
 end
 working=false
 if not ok or not r then cb({ok=false,message='Server nije potvrdio zahtjev. Provjeri kasu prije ponavljanja.'});return end
 if r.snapshot then
  view.businessOpen=r.snapshot.open;view.businessBalance=r.snapshot.balance
  view.locked=r.snapshot.locked;view.pending=r.snapshot.pending;view.near=r.snapshot.near
  local supply=r.snapshot.supply
  view.saleBlocked=r.snapshot.open or r.snapshot.balance>0 or (supply and supply.blocked)==true or r.snapshot.workPending==true
  supplyWaypoint=supply and supply.active or nil
 end
 cb(r)
end
RegisterNUICallback('estateBusiness',function(d,cb) businessRequest('businessView',d,cb) end)
RegisterNUICallback('businessAction',function(d,cb) businessRequest('businessAction',d,cb) end)
RegisterNUICallback('supplyGPS',function(_,cb)
 if not opened or working or not view or not view.owner or not supplyWaypoint then cb({ok=false});return end
 if supplyWaypoint.status=='ordered' then SetNewWaypoint(supplyWaypoint.x,supplyWaypoint.y)
 elseif supplyWaypoint.status=='in_transit' then SetNewWaypoint(view.x,view.y)
 else cb({ok=false});return end
 cb({ok=true})
end)
-- F4 shopping uses the currently selected business ID; NUI cannot choose another ID.
local function retailRequest(route,d,cb)
 if not opened or working or not view or not view.business or not view.owned or view.owner then cb({ok=false,message='Trgovina nije dostupna.'});return end
 working=true
 local ok,r
 if route=='retailView' then ok,r=pcall(lib.callback.await,'ub_vehicles:server:retailView',false,view.id)
 else ok,r=pcall(lib.callback.await,'ub_vehicles:server:retailAction',false,view.id,d.action,d.data) end
 working=false
 if not ok or not r then cb({ok=false,message='Server nije potvrdio kupovinu. Provjeri račun i inventar prije ponavljanja.'});return end
 if r.receipt and r.ok then notify(r.message or 'Kupovina završena.','success')
 elseif r.review then notify(r.message or 'Kupovina čeka provjeru.','error') end
 if r.snapshot then view.businessOpen=r.snapshot.open;view.pending=r.snapshot.blocked end
 cb(r)
end
RegisterNUICallback('retailView',function(d,cb) retailRequest('retailView',d,cb) end)
RegisterNUICallback('retailAction',function(d,cb) retailRequest('retailAction',d,cb) end)
RegisterNetEvent('ub_properties:client:estateOffer',function(q)
 if working or opened or IsNuiFocused() then return notify('Ponuda za nekretninu primljena, zatvori meni i zatraži novu ponudu.') end
 if ubDialog.alertDialog({header=q.business and 'Ponuda za kupovinu firme' or 'Ponuda za kupovinu',content=('%s\nCijena $%d + porez $%d = $%d.'):format(q.label,q.amount,q.tax,q.amount+q.tax),cancel=true})~='confirm' then return end
 local r=lib.callback.await('ub_vehicles:server:estateAction',false,'confirm',q.kind,q.id,{token=q.token})
 notify(r and r.ok and (q.business and 'Firma kupljena.' or 'Nekretnina kupljena.') or 'Kupovina nije potvrđena. Provjeri račun prije ponavljanja.',r and r.ok and 'success' or 'error')
end)
RegisterCommand('najamnina',function()
 if working then return end
 local r=lib.callback.await('ub_vehicles:server:estateAction',false,'claim','property',0,{})
 notify(r and r.ok and 'Najamnina isplaćena na bankovni račun.' or 'Nema dostupne najamnine ili isplata čeka provjeru.',r and r.ok and 'success' or 'error')
end,false)
AddEventHandler('onResourceStop',function(r) if r==GetCurrentResourceName() and opened then close() end end)
