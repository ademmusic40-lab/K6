-- All server players (including clients outside local scope), shared cache, SQL chunks and identity.
local callbacks,people={},{}
local clock,queries=1000,0
for i=1,65 do people[i]={citizenid='cid'..i,charinfo={firstname='Ime'..i,lastname='Prezime'}}end
exports={qbx_core={GetPlayer=function(_,s)return people[s] and {PlayerData=people[s]}end}}
lib={callback={register=function(n,f)callbacks[n]=f end}}
function GetPlayers()local a={};for i=65,1,-1 do a[#a+1]=tostring(i)end;return a end
function GetGameTimer()return clock end
function GetPlayerPing(s)return s*2 end
function AddEventHandler()end
UBCoreConfig={StartLevel=0}
MySQL={query={await=function(q,args)
 queries=queries+1;assert(#args<=32 and q:find('WHERE citizenid IN',1,true))
 local t={};for _,c in ipairs(args)do t[#t+1]={citizenid=c,level=tonumber(c:match('%d+'))}end
 return t
end}}
dofile('resources/ub_core/server/scoreboard.lua')
local call=callbacks['ub_core:server:scoreboard']
local r=call(1);assert(#r.rows==65 and r.rows[65].level==65 and r.rows[65].name=='Ime65 Prezime' and r.rows[4].id==4 and r.rows[4].ping==8 and queries==3)
r=call(2);assert(queries==3 and r.count==65)
clock=6500;people[35]=nil;r=call(1);assert(r.count==64 and queries==5)
clock=12000;MySQL.query.await=function()error('SQL unavailable')end
r=call(1);assert(r.rows[1].level==nil and r.count==64)
print('K5.1 scoreboard: 65 players, RP name, sorted ID, ping, level, bounded shared cache, disconnect and missing DB')
