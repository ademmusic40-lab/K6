local ex,events,commands={},{},{}
local p={PlayerData={source=9,citizenid='alpha'}}
local record={vip_tier=2,vip_expires=os.time()+300}
local current,updates=0,0
local authorized=false
exports=setmetatable({qbx_core={GetPlayer=function()return p end},ub_core={IsUBHeadAdmin=function()return authorized end,GetPlayerMetaByCid=function()return {}end}},
 {__call=function(_,n,f)ex[n]=f end})
function RegisterCommand(n,f)commands[n]=f end
function RegisterNetEvent(n,f)events[n]=f end
function AddEventHandler(n,f)events[n]=f end
function CreateThread()end
function IsPlayerAceAllowed()return authorized end
function Player()return {state={set=function(_,key,tier)assert(key=='ubVipTier');current=tier end}}end
function TriggerClientEvent()end
MySQL={single={await=function()return record end},update={await=function(_,a)updates=updates+1;record.vip_tier=a[1];record.vip_expires=a[2];return 1 end}}
dofile('resources/ub_vip/server/main.lua')
assert(ex.GetPlayerVipTier(9)==2 and current==2)
record.vip_expires=os.time()-10
assert(ex.GetPlayerVipTier(9)==0 and current==0)
commands.dajvip(9,{'9','2','30'});assert(updates==0)
authorized=true;commands.dajvip(9,{'9','9','30'});assert(updates==0)
commands.dajvip(9,{'9','1','30'});assert(updates==1 and current==1)
commands.dajvip(0,{'9','0','0'});assert(updates==2 and current==0)
record={vip_tier=2,vip_expires=0};p.PlayerData.citizenid='beta'
assert(ex.GetPlayerVipTier(9)==2 and current==2)
record.vip_tier=55;assert(ex.GetPlayerVipTier(9)==0 and current==0)
print('E9 VIP expiry, invalid tier, authorization, revoke, character change tests passed')
