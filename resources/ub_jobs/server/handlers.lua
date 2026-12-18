-- E5.3: legacy unverified rewards and arbitrary entity mutations are not registered.
local function blocked(src,requiresGang)
 local ok,allowed,why=pcall(function()return exports.ub_core:CanTakeIllegalJob(src,requiresGang==true)end)
 TriggerClientEvent('ox_lib:notify',src,{type='error',description=not ok and 'Registar organizacija nije dostupan.' or not allowed and (why or 'Ilegalni posao zabranjen.') or 'Ilegalni posao je zaključan do integracije policije i porijekla novca.'})
end
for _,id in ipairs({'mechanicOfferRepair','mechanicAcceptRepair','mechNpcRepairDone','savePermanentRepair','towDelivered','restockNearestBiz','sellDrugOnTurf','atmHackStart','atmHackSuccess'}) do
 RegisterNetEvent('ub_jobs:server:'..id,function() if id=='sellDrugOnTurf' or id=='atmHackStart' or id=='atmHackSuccess' then return blocked(source,id=='sellDrugOnTurf') end; TriggerClientEvent('ox_lib:notify',source,{type='error',description='Ovaj poseban zadatak je zaključan do integracije serverske validacije.'}) end)
end
-- G8 commands are client UX calling validated G8 callbacks, not these obsolete events.
