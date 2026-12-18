local calls,commands,menu={}, {}, {}
local inputs={}
local confirmation=true
UBUI={registerContext=function(d)menu=d.options end,showContext=function()end,inputDialog=function()return table.remove(inputs,1)end,alertDialog=function()return confirmation and 'confirm' or 'cancel'end}
lib={notify=function()end,callback={await=function(n,_,d)
 calls[#calls+1]={n,d}
 if n=='ub_core:server:staffHome' then return {ok=true,rank=5}end
 if n=='ub_vehicles:server:fleetAdminList' then return {ok=true,rows={{id=17,model='asea',plate='UA001',cid='OWNER',spawned=true}}}end
 if n=='ub_vehicles:server:fleetAdminAction' then assert(d.id==17 and d.cid=='OWNER' and d.plate=='UA001');return {ok=true}end
 if n=='ub_vehicles:server:fleetAdminAdd' then assert(d.owner==12 and d.model=='sultan');return {ok=true}end
 error(n)
end}}
function RegisterCommand(n,f)commands[n]=f end
function ExecuteCommand()end
dofile('resources/ub_vehicles/client/fleet_admin.lua')
local function select(t)for _,r in ipairs(menu)do if r.title==t then return r.onSelect()end end;error(t)end
commands.flotaprivatna();inputs={{'17'}};select('Pronađi vozilo');select('#17 | asea | UA001')
local before=#calls;inputs={{'test','WRONG'}};select('Obriši vozilo');assert(#calls==before)
confirmation=false;inputs={{'test','UA001'}};select('Obriši vozilo');assert(#calls==before)
confirmation=true;inputs={{'test','UA001'}};select('Obriši vozilo');assert(calls[#calls][2].confirm=='UA001')
commands.flotaprivatna();inputs={{12,'sultan','Test dodavanja'}};select('Dodaj novo vozilo');assert(calls[#calls][1]=='ub_vehicles:server:fleetAdminAdd')
print('K5.2 private NUI search, ID/plate/CID binding, typed confirmation, cancel, owner server ID add')
