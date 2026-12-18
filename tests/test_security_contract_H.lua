local cb,threads={},{}
local t,x,paid=0,0,0
local chars={[7]='guard',[8]='customer',[9]='other'}
function GetConvarInt()return 1 end
function GetGameTimer()return t end
function GetPlayerPed(s)return s end
function GetEntityHealth()return 100 end
function GetPlayerRoutingBucket()return 0 end
function GetResourceState()return 'started' end
function GetEntityCoords(s)return {x=x+(s==7 and 0 or 2),y=0,z=0}end
function IsCurrentJobSession(s,j)return s==7 and j=='zastitar'end
function IsServerPolice()return false end
function HasCivilWork()return false end
function CheckJobLicense()return true end
function AddEventHandler()end
function TriggerClientEvent()end
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()coroutine.yield()end
lib={callback={register=function(n,f)cb[n]=f end}}
exports={qbx_core={GetPlayer=function(_,s)return {PlayerData={citizenid=chars[s]}}end},ub_police={IsPoliceJailed=function()return false end,IsPoliceDetainee=function()return false end},ub_core={MoveFunds=function(_,s,a,g,b,n,fee)assert(s==8 and g==7 and a=='bank' and b=='bank' and n==225 and fee==0);paid=paid+n;return true end}}
dofile('resources/ub_jobs/server/security_contracts.lua')
assert(coroutine.resume(threads[1]))
local function advance(n)for i=1,n do t=t+1000;x=x+1;assert(coroutine.resume(threads[1]))end end
local function api(k,s,d)return cb['ub_jobs:server:'..k](s,d)end
assert(not api('securityOffer',8,{target=7,fee=225}).ok)
assert(api('securityOffer',7,{target=8,fee=225}).ok)
assert(not api('securityAccept',7).ok)
assert(not api('securityAccept',9).ok)
assert(api('securityAccept',8).ok)
assert(not api('securityFinish',8).ok)
advance(61)
assert(not api('securityFinish',7).ok)
assert(api('securityFinish',8).ok and paid==225)
advance(1);assert(not api('securityFinish',8).ok and paid==225 and not HasSecurityContract(7))
print('H private escort: consent, valid role, duration, movement, customer bank transfer and no replay passed')
