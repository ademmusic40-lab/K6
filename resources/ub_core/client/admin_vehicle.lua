-- Model classification for the server's CreateVehicleServerSetter, no client spawn.
lib.callback.register('ub_core:client:adminVehicleModel',function(model,requested)
 if type(model)~='string' or #model>64 then return nil end
 local hash=joaat(model)
 if not IsModelInCdimage(hash) or not IsModelValid(hash) or not IsModelAVehicle(hash) then return nil end
 if requested then return requested end
 local c=GetVehicleClassFromName(hash)
 if IsThisModelATrailer and IsThisModelATrailer(hash) then return 'trailer' end
 if IsThisModelABicycle(hash) or IsThisModelABike(hash) or c==8 or c==13 then return 'bike' end
 if IsThisModelABoat(hash) or c==14 then
  if model=='submersible' or model=='submersible2' or model=='kosatka' then return 'submarine' end
  return 'boat'
 end
 if IsThisModelAHeli(hash) or c==15 then return 'heli' end
 if IsThisModelAPlane(hash) or c==16 then return 'plane' end
 if c==21 then return 'train' end
 return 'automobile'
end)
RegisterNetEvent('ub_core:client:adminVehicleDenied',function(net)
 if source~=65535 then return end
 local v=NetToVeh(net);local ped=PlayerPedId()
 if v~=0 and GetPedInVehicleSeat(v,-1)==ped then
  SetVehicleEngineOn(v,false,true,true);TaskLeaveVehicle(ped,v,0)
 end
 lib.notify({title='Admin vozilo',description='Ovo je Admin vozilo. Nemaš dozvolu za upravljanje.',type='error'})
end)
