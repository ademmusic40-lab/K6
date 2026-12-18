-- Server snapshot ACL/rate/character continuity, real exported banking config.
local C,ex,events={},{},{}
local clock=10000;local cid='A';local calls=0;local changeAt=nil;local inRange=true
local V={};V.__index=V;function vec3(x,y,z)return setmetatable({x=x,y=y,z=z},V)end
function V.__sub(a,b)return vec3(a.x-b.x,a.y-b.y,a.z-b.z)end
function V.__len(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
function GetPlayerPed()return 1 end
function GetEntityHealth()return 100 end
function GetPlayerRoutingBucket()return 0 end
function GetEntityCoords()return inRange and vec3(149.9,-1040.5,29.4) or vec3(0,0,0)end
function GetGameTimer()return clock end
function RegisterNetEvent(n,f)events[n]=f end
function AddEventHandler(n,f)events[n]=f end
lib={callback={register=function(n,f)C[n]=f end}}
local function step(which,value)calls=calls+1;if changeAt==which then cid='B'end;return value end
exports=setmetatable({qbx_core={GetPlayer=function()return {PlayerData={citizenid=cid,money={bank=100,cash=20}}}end},ub_core={
 GetCashOrigin=function()return step('origin',{legal=20})end,GetBankAccount=function()return step('account','UB-1')end,
 GetBankHistory=function()return step('history',{{amount=10}})end,GetFinancialProducts=function()return step('products',{pending=false})end,
 GetBankingPolicy=function()return ex.GetBankingPolicy()end
}},{__call=function(_,n,f)ex[n]=f end})
dofile('resources/ub_core/shared/economy_policy.lua')
dofile('resources/ub_core/server/credit.lua')
dofile('resources/ub_banking/server/main.lua')
UBEconomyPolicy.banking.transferFee=.023;UBEconomyPolicy.banking.maxFee=35
UBEconomyPolicy.credit.tiers[2][3]=.12;UBEconomyPolicy.savings.weeklyRate=.009
local snap=C['ub_banking:server:snapshot']
local r=snap(1);assert(r.ok and r.policy.maxFee==35 and r.policy.transferFee==.023 and r.policy.tiers[2][3]==.12 and r.policy.weeklyRate==.009)
assert(calls==4 and snap(1).retry and calls==4)
for _,which in ipairs({'origin','account','history','products'})do
 clock=clock+1001;cid='A';changeAt=which;assert(not snap(1).ok)
end
clock=clock+1001;inRange=false;assert(not snap(1).ok)
print('K5 bank snapshot: active policy, read rate and source/character continuity passed')
