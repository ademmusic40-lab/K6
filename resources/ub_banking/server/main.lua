local bank=vec3(149.9,-1040.5,29.4)
local last,readAt={},{}
local function near(src)
    local ped=GetPlayerPed(src)
    return ped~=0 and GetPlayerRoutingBucket(src)==0 and GetEntityHealth(ped)>0 and #(GetEntityCoords(ped)-bank)<=3.0
end
local function identity(src)
 local p=exports.qbx_core:GetPlayer(src)
 return p and p.PlayerData.citizenid
end
local function read(src,key)
 if not near(src) then return end
 local cid=identity(src);if not cid then return end
 local t=readAt[src] or {};readAt[src]=t
 local now=GetGameTimer()
 if t[key] and now>=t[key] and now-t[key]<1000 then return nil,'rate' end
 t[key]=now;return cid
end
local function same(src,cid)return cid and identity(src)==cid and near(src) end
lib.callback.register('ub_banking:server:getBalances',function(src)
    local cid=read(src,'balances');if not cid then return 0,0 end
    local account=exports.ub_core:GetBankAccount(src);if not same(src,cid) then return 0,0 end
    local p=exports.qbx_core:GetPlayer(src)
    return p.PlayerData.money.cash or 0,p.PlayerData.money.bank or 0,account
end)
RegisterNetEvent('ub_banking:server:transaction',function(action,amount,targetId)
    local src=source
    local now=GetGameTimer()
    if last[src] and now-last[src]<1000 then return end
    last[src]=now
    if not near(src) or type(amount)~='number' or amount~=amount or amount%1~=0 or amount<1 or amount>1000000 then return end
    local ok=false
    if action=='deposit' then
        -- Only classified legal cash can reach the bank.
        ok=exports.ub_core:MoveFunds(src,'cash',src,'bank',amount,0)
    elseif action=='withdraw' then
        ok=exports.ub_core:MoveFunds(src,'bank',src,'cash',amount,0)
    elseif action=='transfer' then
        ok=exports.ub_core:TransferToAccount(src,targetId,amount)
    end
    TriggerClientEvent('ox_lib:notify',src,{title='Banka',description=ok and (action=='transfer' and 'Transfer prihvaćen za isporuku.' or 'Transakcija uspješna.') or 'Transakcija odbijena.',type=ok and 'success' or 'error'})
end)
AddEventHandler('playerDropped',function() last[source]=nil;readAt[source]=nil end)

lib.callback.register('ub_banking:server:history',function(src)
 local cid=read(src,'history');if not cid then return {} end
 local data=exports.ub_core:GetBankHistory(src);return same(src,cid) and data or {}
end)

lib.callback.register('ub_banking:server:products',function(src)
 local cid=read(src,'products');if not cid then return false end
 local data=exports.ub_core:GetFinancialProducts(src);return same(src,cid) and data or false
end)
lib.callback.register('ub_banking:server:productAction',function(src,action,n)
 if not near(src) then return false end
 local now=GetGameTimer(); if last[src] and now-last[src]<1000 then return false end
 last[src]=now
 return exports.ub_core:FinancialProductAction(src,action,n)
end)

lib.callback.register('ub_banking:server:snapshot',function(src)
 local cid,why=read(src,'snapshot');if not cid then return {ok=false,retry=why=='rate'}end
 local origin=exports.ub_core:GetCashOrigin(src);if not same(src,cid) then return {ok=false}end
 local account=exports.ub_core:GetBankAccount(src);if not same(src,cid) then return {ok=false}end
 local history=exports.ub_core:GetBankHistory(src);if not same(src,cid) then return {ok=false}end
 local products=exports.ub_core:GetFinancialProducts(src);if not same(src,cid) then return {ok=false}end
 local p=exports.qbx_core:GetPlayer(src)
 return {ok=true,cash=p.PlayerData.money.cash,bank=p.PlayerData.money.bank,origin=origin,account=account,history=history,products=products,policy=exports.ub_core:GetBankingPolicy()}
end)
lib.callback.register('ub_banking:server:nuiAction',function(src,action,n,target)
 if not near(src) or type(n)~='number' or n~=n or n%1~=0 or n<1 or n>1000000 then return {ok=false,message='Neispravan zahtjev.'} end
 local now=GetGameTimer(); if last[src] and now-last[src]<1000 then return {ok=false,message='Sačekaj trenutak.'} end
 last[src]=now
 local ok=false
 if action=='deposit' then ok=exports.ub_core:MoveFunds(src,'cash',src,'bank',n,0)
 elseif action=='withdraw' then ok=exports.ub_core:MoveFunds(src,'bank',src,'cash',n,0)
 elseif action=='transfer' and type(target)=='string' and #target<=32 then ok=exports.ub_core:TransferToAccount(src,target,n)
 elseif action=='loan' or action=='repay' or action=='save' or action=='withdraw_savings' then ok=exports.ub_core:FinancialProductAction(src,action,n) end
 return {ok=ok==true,message=ok and (action=='transfer' and 'Transfer prihvaćen za isporuku.' or 'Transakcija uspješna.') or 'Odbijeno ili potrebna provjera.'}
end)
