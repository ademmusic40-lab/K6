-- Pure Lua 5.4 unit tests, no FXServer required.
local V={}
V.__index=V
function vector3(x,y,z) return setmetatable({x=x,y=y,z=z},V) end
function V.__sub(a,b) return vector3(a.x-b.x,a.y-b.y,a.z-b.z) end
function V.__len(a) return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z) end
dofile('shared_fuel.lua')
assert(UBFuel.stationAt(vector3(49.4,2778.8,58),'road','petrol').id=='route68')
assert(not UBFuel.stationAt(vector3(49.4,2778.8,58),'air','aviation'))
assert(UBFuel.stationAt(vector3(-800,-1495,1),'water','petrol').id=='puerto')
assert(UBFuel.stationAt(vector3(-1034,-2733,20),'air','aviation').id=='lsia')
assert(UBFuel.maxUnits(60,59.91,100)==0)
assert(UBFuel.maxUnits(60,59.9,100)==0.1)
assert(UBFuel.maxUnits(60,0,1.27)==1.2)
assert(UBFuel.maxUnits(60,61,100)==0)
assert(UBFuel.cost('petrol',10)==15)
assert(UBFuel.cost('diesel',1)==2)
assert(UBFuel.cost('electric',20)==8)
assert(UBFuel.cost('aviation',10)==25)
assert(UBFuel.validUnits(1.1) and not UBFuel.validUnits(1.01))
assert(not UBFuel.validUnits(0/0) and not UBFuel.validUnits(math.huge) and not UBFuel.validUnits('10'))
assert(not UBFuel.validUnits(-1) and not UBFuel.validUnits(251))
assert(UBFuel.duration('petrol',10,'vehicle')==5)
assert(UBFuel.duration('petrol',10,'transfer')==15)
assert(UBFuel.calculateUse({consumptionPer100Km=10},1000,10,false)==0.1)
assert(UBFuel.calculateUse({consumptionPer100Km=10},0,10,false)==0)
assert(UBFuel.calculateUse({consumptionPer100Km=10,idlePerHour=1},0,10,true)>0)
assert(UBFuel.calculateUse({consumptionPerHour=24},0,10,false)==0)
assert(UBFuel.calculateUse({consumptionPerHour=24},10,3600,false)==24)
local exportsMap={}
exports=function(name,fn) exportsMap[name]=fn end
lib={callback={register=function() end}}
dofile('server/catalog.lua')
assert(exportsMap.GetVehicleCatalogEntry('voltic').fuel=='electric')
assert(exportsMap.GetVehicleCatalogEntry('voltic').class=='standard')
assert(exportsMap.GetVehicleCatalogEntry('mammatus').fuel=='aviation')
assert(exportsMap.GetVehicleCatalogEntry('bobcatxl').fuel=='diesel')
print('E5.2 fuel unit tests passed')
