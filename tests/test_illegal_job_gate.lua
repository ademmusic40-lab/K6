-- All five illegal job commands share the server gate and remain locked.
local commands,events,checks,notice={},{},{},nil
source=4
local allowed=true
exports={ub_core={CanTakeIllegalJob=function(_,src,requiresGang)
 checks[#checks+1]={src,requiresGang}
 return allowed,allowed and nil or 'Član legalne organizacije ne može raditi ilegalne poslove.'
end}}
function RegisterCommand(n,f)commands[n]=f end
function RegisterNetEvent(n,f)events[n]=f end
function TriggerClientEvent(n,src,data)notice=data.description end
dofile('resources/ub_jobs/server/handlers.lua')
for _,name in ipairs({'sellDrugOnTurf','atmHackStart','atmHackSuccess'})do
 allowed=true;events['ub_jobs:server:'..name]();assert(checks[#checks][2]==(name=='sellDrugOnTurf'));assert(notice:find('zaključan',1,true))
 allowed=false;events['ub_jobs:server:'..name]();assert(notice:find('legalne organizacije',1,true))
end
assert(next(commands)==nil)
print('G8 legacy illegal reward events remain locked; no bypass commands')
