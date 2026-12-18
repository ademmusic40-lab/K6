local opened = false
local BankCoords = vec3(149.9, -1040.5, 29.4)

CreateThread(function()
    local b = AddBlipForCoord(BankCoords.x, BankCoords.y, BankCoords.z)
    SetBlipSprite(b, 108) SetBlipScale(b, 0.80) SetBlipColour(b, 2) SetBlipAsShortRange(b, true)
    BeginTextCommandSetBlipName('STRING') AddTextComponentString('Glavna Banka') EndTextCommandSetBlipName(b)

    while true do
        local sleep = 1000
        local c = GetEntityCoords(PlayerPedId())
        if #(c - BankCoords) < 12.0 then
            sleep = 0
            DrawMarker(27, BankCoords.x, BankCoords.y, BankCoords.z - 0.95, 0,0,0, 0,0,0, 1.4,1.4,1.0, 40,200,80,180, false,true,2,false,nil,nil,false)
            if #(c - BankCoords) < 1.8 and not opened then
                lib.showTextUI('[E] Šalter Banke')
                if IsControlJustReleased(0, 38) then OpenBankMenu() end
            else lib.hideTextUI() end
        end
        if opened and #(c - BankCoords) > 3.0 then CloseBank() end
        Wait(sleep)
    end
end)

RegisterCommand('bankomat', function() if #(GetEntityCoords(PlayerPedId()) - BankCoords) < 2.0 then OpenBankMenu() end end, false)

function CloseBank()
 if not opened then return end
 opened=false; SetNuiFocus(false,false); SendNUIMessage({type='close'})
end
function OpenBankMenu()
 if opened or IsNuiFocused() then return end
 opened=true; lib.hideTextUI(); SetNuiFocus(true,true); SendNUIMessage({type='open'})
end
RegisterNUICallback('close',function(_,cb) CloseBank(); cb(true) end)
RegisterNUICallback('snapshot',function(_,cb)
 if not opened then cb({ok=false}); return end
 local ok,data=pcall(lib.callback.await,'ub_banking:server:snapshot',false)
 cb(ok and data or {ok=false})
end)
RegisterNUICallback('action',function(data,cb)
 if not opened then cb({ok=false}); return end
 local ok,result=pcall(lib.callback.await,'ub_banking:server:nuiAction',false,data.action,data.amount,data.target)
 cb(ok and result or {ok=false,message='Greška servera.'})
end)
AddEventHandler('onResourceStop',function(name) if name==GetCurrentResourceName() then CloseBank() end end)
