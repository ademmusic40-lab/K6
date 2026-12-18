local ubDialog = UBUI or lib
local exam,blip,npc
local function clear()
 if blip then RemoveBlip(blip); blip=nil end
 if npc and DoesEntityExist(npc) then DeleteEntity(npc) end
 npc=nil; exam=nil; UBPracticalActive=false
end
local function target(pos)
 if blip then RemoveBlip(blip) end
 blip=AddBlipForCoord(pos.x,pos.y,pos.z); SetBlipRoute(blip,true)
end
function UBStartPractical(key)
 if UBPracticalActive then return end
 local c=UBSchool.categories[key]
 if ubDialog.alertDialog({header='Praktični ispit',content=('Prvi pokušaj $%d, ponovni $%d. Naplata s banke.'):format(c.price,math.ceil(c.price*.3)),cancel=true})~='confirm' then return end
 local data,msg=lib.callback.await('ub_autoskola:server:startPractical',false,key)
 if not data then lib.notify({description=msg or 'Ispit nije dostupan',type='error'}); return end
 exam=data; exam.index=0; exam.score=100; UBPracticalActive=true; target(data.spawn)
 lib.notify({description='Dođi do označenog vozila i sjedni za volan. Imaš 120 sekundi.',type='inform'})
end
RegisterNetEvent('ub_autoskola:practicalProgress',function(index,score,remaining)
 if not exam then return end
 if exam.index~=index then exam.index=index; target(exam.points[index]) end
 exam.score=score; exam.remaining=remaining
end)
RegisterNetEvent('ub_autoskola:practicalEnd',function(passed,msg)
 clear(); lib.notify({description=msg,type=passed and 'success' or 'error'})
end)
CreateThread(function()
 while true do
  if exam then
   local p=exam.index>0 and exam.points[exam.index] or exam.spawn
   DrawMarker(1,p.x,p.y,p.z-1,0,0,0,0,0,0,5.0,5.0,2.0,60,165,250,140,false,false,2,false,nil,nil,false)
   SetTextFont(4); SetTextScale(.4,.4); SetTextColour(255,255,255,255); SetTextOutline(); BeginTextCommandDisplayText('STRING'); AddTextComponentSubstringPlayerName(('AUTOŠKOLA | %d/100 | %d km/h | %d/%d | %ds'):format(exam.score,exam.speed,exam.index,#exam.points,exam.remaining or 0)); EndTextCommandDisplayText(.35,.08)
   local v=NetToVeh(exam.vehicle)
   if v~=0 and DoesEntityExist(v) and GetPedInVehicleSeat(v,-1)==PlayerPedId() then
    if exam.trailer then local t=NetToVeh(exam.trailer); if t~=0 and DoesEntityExist(t) and not IsVehicleAttachedToTrailer(v) and #(GetEntityCoords(v)-GetEntityCoords(t))<15 then AttachVehicleToTrailer(v,t,1.0) end end
    if not npc and IsVehicleSeatFree(v,0) then
     local model=joaat(UBSchool.registration.instructor); RequestModel(model)
     if HasModelLoaded(model) then npc=CreatePedInsideVehicle(v,4,model,0,false,false); SetBlockingOfNonTemporaryEvents(npc,true); SetModelAsNoLongerNeeded(model) end
    end
   end
   Wait(0)
  else Wait(300) end
 end
end)
AddEventHandler('onResourceStop',function(name) if name==GetCurrentResourceName() then clear() end end)
