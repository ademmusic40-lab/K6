local rec={[1]={PlayerData={source=1,citizenid='head',money={bank=1000,cash=0}}},[2]={PlayerData={source=2,citizenid='target',money={bank=1000,cash=0}}}}
local action={delta_amount=200,actor_license='head-license',actor_cid='head',status='prepared'}
local calls,logs=0,0
local function actorLicense(s)return s==1 and 'head-license'or 'target-license'end
function UBAdminLicense(s)return actorLicense(s)end
function GetPlayers()return {'1','2'}end
function IsPlayerAceAllowed(s)return s==1 end
function AddEventHandler()end
function RegisterNetEvent()end
function RegisterCommand()end
function GetConvarInt()return 1 end
function CreateThread()end
function GetInvokingResource()return 'ub_core'end
function GetCurrentResourceName()return 'ub_core'end
exports=setmetatable({qbx_core={
 GetPlayer=function(_,s)return rec[s]end,
 Save=function()return true end,
 AddMoney=function(_,s,a,n)calls=calls+1;rec[s].PlayerData.money[a]=rec[s].PlayerData.money[a]+n;return true end,
 RemoveMoney=function(_,s,a,n)calls=calls+1;rec[s].PlayerData.money[a]=rec[s].PlayerData.money[a]-n;return true end
}},{__call=function()end})
lib={callback={register=function()end}}
MySQL={
 single={await=function(q,p)if action.status=='prepared'and p[2]=='target'and p[3]=='target-license'then return action end end},
 update={await=function(q,p)
 if q:find("SET status='executing'",1,true)then if action.status~='prepared'then return 0 end;action.status='executing';return 1 end
 if q:find("SET status='completed'",1,true)then if action.status~='executing'then return 0 end;action.status='completed';return 1 end
 if q:find('SET status=?,updated_at=?',1,true)then if action.status~=p[4]then return 0 end;action.status=p[1];return 1 end
 return 0 end},
 insert={await=function()logs=logs+1;return 1 end},query={await=function()return {}end}
}
dofile('resources/ub_core/server/finance.lua')
assert(not UBAdminBankCorrection(2,'wrong','target-license',1))
assert(UBAdminBankCorrection(2,'target','target-license',1)and rec[2].PlayerData.money.bank==1200 and calls==1 and logs==1)
assert(not UBAdminBankCorrection(2,'target','target-license',1)and calls==1)
action.status='prepared';action.delta_amount=-5001;assert(not UBAdminBankCorrection(2,'target','target-license',2)and calls==1)
action.status='prepared';action.delta_amount=-2000;assert(not UBAdminBankCorrection(2,'target','target-license',2)and calls==1 and action.status=='failed')
action.status='prepared';action.delta_amount=-200;assert(UBAdminBankCorrection(2,'target','target-license',3)and rec[2].PlayerData.money.bank==1000 and calls==2)
print('J wallet mock: expected session, head-only audit, amount bounds, insufficient balance, negative correction and no replay passed')
