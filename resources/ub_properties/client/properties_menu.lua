local AllProperties={}
local inside
RegisterNetEvent('ub_properties:client:syncProperties',function(list) AllProperties=list or {} end)
CreateThread(function()
 Wait(2500)
 while true do TriggerServerEvent('ub_properties:server:requestProperties');Wait(30000) end
end)
for _,cmd in ipairs({'kuca','stan','vikendica','bizz'}) do
 RegisterCommand(cmd,function() TriggerEvent('ub_properties:client:estateList',cmd) end,false)
end
RegisterCommand('firme',function() TriggerEvent('ub_properties:client:estateList','bizz') end,false)
RegisterCommand('nekretnine',function() TriggerEvent('ub_properties:client:estateList','all') end,false)
RegisterCommand('garaze',function() TriggerEvent('ub_properties:client:estateList','garage') end,false)
RegisterCommand('otkazirent',function() TriggerEvent('ub_properties:client:estateList','all') end,false)
CreateThread(function()
 while true do
  local sleep=1000;local c=GetEntityCoords(PlayerPedId())
  if inside then
   local cfg=exports.ub_core:GetEconomy().PropertyLevels[inside.sub_type]
   local pos=cfg and cfg.interior or vec3(266,-1007.4,-101)
   if #(c-pos)<2 then
    sleep=0;BeginTextCommandDisplayHelp('STRING');AddTextComponentSubstringPlayerName('~INPUT_CONTEXT~ Izađi | ~INPUT_DETONATE~ Sef / skladište');EndTextCommandDisplayHelp(0,false,true,-1)
    if not IsNuiFocused() then
     if IsControlJustReleased(0,38) then TriggerServerEvent('ub_properties:server:exitProperty');Wait(500)
     elseif IsControlJustReleased(0,47) then OpenHouseSafeFullMenu(tonumber(inside.id),inside.label);Wait(500) end
    end
   end
  else
   for _,p in ipairs(AllProperties) do
    local d=#(c-vector3(p.enter_x,p.enter_y,p.enter_z))
    if d<15 then
     sleep=0;DrawMarker(27,p.enter_x,p.enter_y,p.enter_z-0.95,0,0,0,0,0,0,1.3,1.3,1.0,50,180,255,180,false,true,2,false,nil,nil,false)
     if d<2 then
      BeginTextCommandDisplayHelp('STRING');AddTextComponentSubstringPlayerName('~INPUT_CONTEXT~ '..p.label..(p.slot_cmd=='bizz' and ' | Trgovina / upravljanje' or ' | Upravljanje'));EndTextCommandDisplayHelp(0,false,true,-1)
      if IsControlJustReleased(0,38) and not IsNuiFocused() then TriggerEvent('ub_properties:client:openEstate','property',p.id);Wait(500) end
     end
    end
   end
  end
  Wait(sleep)
 end
end)
RegisterNetEvent('ub_properties:client:teleportedInside',function(p,c)
 if source~=65535 then return end
 inside=p;SetEntityCoords(PlayerPedId(),c.x,c.y,c.z,false,false,false,false)
end)
RegisterNetEvent('ub_properties:client:teleportedOutside',function(c)
 if source~=65535 then return end
 inside=nil;SetEntityCoords(PlayerPedId(),c.x,c.y,c.z,false,false,false,false)
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload',function()inside=nil end)
