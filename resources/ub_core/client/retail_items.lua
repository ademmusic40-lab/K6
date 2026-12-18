-- Server-to-client effect only for FXServer builds without server SetEntityHealth.
-- Never a network event from a player to the server.
RegisterNetEvent('ub_core:client:retailHeal',function(amount)
 if source~=65535 or (amount~=15 and amount~=40) then return end
 local ped=PlayerPedId();local hp=GetEntityHealth(ped)
 if IsEntityDead(ped) or hp<=0 then return end
 SetEntityHealth(ped,math.min(200,GetEntityMaxHealth(ped),hp+amount))
end)
