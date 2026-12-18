dofile('../ub_core/shared/business.lua');dofile('../ub_core/shared/job_companies.lua')
local commands,inserted={},{}
local allowed=false;local duplicate=false;local bucket=0;local vehicle=0;local sync=0
local V={};V.__index=V;function V.__sub(a,b)return setmetatable({x=a.x-b.x,y=a.y-b.y,z=a.z-b.z},V)end;function V.__len(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
function RegisterCommand(n,f)commands[n]=f end
function IsPlayerAceAllowed(_,ace)return allowed and ace=='ub.business.admin'end
function GetPlayerPed()return 7 end
function GetEntityHealth()return 100 end
function GetPlayerRoutingBucket()return bucket end
function GetVehiclePedIsIn()return vehicle end
function GetEntityCoords()return setmetatable({x=100,y=200,z=30},V)end
function GetEntityHeading()return 90 end
function TriggerClientEvent()end
function SyncProperties()sync=sync+1 end
MySQL={scalar={await=function()return duplicate and 9 or nil end},insert={await=function(_,params)inserted[#inserted+1]=params;return 33 end}}
dofile('server/business_admin.lua')
commands.kreirajfirmu(7,{'market','Market 1'});assert(#inserted==0)
allowed=true
commands.kreirajfirmu(7,{'unknown','Market 1'});assert(#inserted==0)
commands.kreirajbizz(7,{'market','1','50000','Market 1'});assert(#inserted==0)
commands.kreirajbizz(7,{'market','8','-5','Market 1'});assert(#inserted==0)
bucket=12;commands.kreirajfirmu(7,{'market','Market 1'});assert(#inserted==0);bucket=0
vehicle=2;commands.kreirajfirmu(7,{'market','Market 1'});assert(#inserted==0);vehicle=0
duplicate=true;commands.kreirajfirmu(7,{'market','Market 1'});assert(#inserted==0);duplicate=false
commands.kreirajfirmu(7,{'market','Market 1'});assert(#inserted==1 and inserted[1][1]=='market' and inserted[1][2]=='Market 1' and inserted[1][3]==8 and inserted[1][4]==65000)
commands.kreirajbizz(7,{'pump','18','300000','Pump 2'});assert(#inserted==2 and inserted[2][3]==18 and inserted[2][4]==300000)
commands.kreirajrent(7,{'12','100000','Rent 3'});assert(#inserted==3 and inserted[3][1]=='rentacar' and sync==3)
print('F1 company admin mock: ACE, type/level/price, routing, vehicle, duplicate location, defaults, overrides passed')

commands.kreirajfirmu(7,{'work_drvosjeca','Duplicate'});assert(#inserted==3)
