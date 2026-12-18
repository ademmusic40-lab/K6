local dispatch,blip,repairing
local function notify(msg,kind) lib.notify({title='Mehaničar',description=msg,type=kind or 'inform'}) end
RegisterCommand('npckvar',function()
 if dispatch then return notify('Već imaš aktivan poziv.') end
 local q=lib.callback.await('ub_jobs:server:mechanicCall',false)
 if not q then return notify('Uđi kao vozač svog službenog Speeda; provjeri dozvolu, posao i payday limit.','error') end
 dispatch=q
 blip=AddBlipForCoord(q.pos.x,q.pos.y,q.pos.z); SetBlipSprite(blip,446); SetBlipColour(blip,5); SetBlipRoute(blip,true)
 notify('NPC prijavio kvar. Parkiraj Speedo pored auta, izađi i ukucaj /popravi.')
end,false)
RegisterCommand('popravi',function(_,args)
 if args[1] then return ExecuteCommand('servisponuda '..table.concat(args,' ')) end
 if not dispatch or repairing then return notify('Za NPC poziv koristi /npckvar; za igrača /popravi [ID] [cijena].') end
 if not lib.callback.await('ub_jobs:server:mechanicStart',false) then return notify('Priđi vozilu u kvaru, ugasi i parkiraj Speedo u blizini.','error') end
 repairing=true
 local ok=lib.progressCircle({duration=20000,label='Dijagnostika i popravka kvara...',position='bottom',canCancel=true,useWhileDead=false,disable={move=true,car=true,combat=true},anim={scenario='WORLD_HUMAN_VEHICLE_MECHANIC'}})
 if not ok and dispatch then TriggerServerEvent('ub_jobs:server:mechanicCancel') end
end,false)
RegisterCommand('otkazikvar',function() if dispatch then TriggerServerEvent('ub_jobs:server:mechanicCancel') end end,false)
RegisterNetEvent('ub_jobs:client:mechanicEnd',function()
 dispatch=nil
 if blip then RemoveBlip(blip);blip=nil end
 if repairing and lib.progressActive() then lib.cancelProgress() end
 repairing=false
end)
CreateThread(function()
 while true do
  Wait(1000)
  if dispatch and NetworkDoesEntityExistWithNetworkId(dispatch.net) then
   local v=NetToVeh(dispatch.net)
   if v~=0 and Entity(v).state.ubNpcMechanic and NetworkHasControlOfEntity(v) then
    SetVehicleEngineOn(v,false,true,true); SetVehicleUndriveable(v,true); SetVehicleDoorsLocked(v,2)
   end
  end
 end
end)
