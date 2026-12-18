-- E1: server authoritative base prices; no purchase endpoint.
local groups = {
 scooter={'AM','road','petrol',5,2.5,{{'faggio',800},{'faggio2',1200},{'faggio3',2200}}},
 motorcycle={'A','road','petrol',15,4.5,{{'sanchez',3500},{'bati',12000},{'akuma',14000},{'double',18000},{'hakuchou',26000}}},
 starter={'B','road','petrol',45,7,{{'asea',4000},{'blista',4800},{'panto',5200},{'issi2',6500},{'primo',7000},{'emperor',8500},{'dilettante',9000}}},
 standard={'B','road','petrol',60,9,{{'sultan',18000},{'tailgater',22000},{'oracle',24000},{'fugitive',14000},{'intruder',10000},{'schafter2',28000},{'premier',12000}}},
 suv={'B','road','petrol',75,12,{{'granger',28000},{'baller',30000},{'seminole',16000},{'dubsta',35000},{'rocoto',24000}}},
 sport={'B','road','petrol',70,13,{{'elegy2',45000},{'comet2',60000},{'jester',75000},{'massacro',85000},{'feltzer2',55000},{'rapidgt',95000}}},
 super={'B','road','petrol',85,18,{{'adder',180000},{'zentorno',250000},{'t20',350000},{'osiris',300000},{'entityxf',150000},{'turismor',220000},{'reaper',400000},{'vagner',500000}}},
 van={'B','road','diesel',80,11,{{'speedo',18000},{'burrito3',16000},{'rumpo',22000},{'bobcatxl',19000},{'bison',24000}}},
 truck={'C','road','diesel',180,28,{{'benson',65000},{'mule',55000},{'tipper',85000},{'flatbed',90000},{'packer',120000},{'phantom',140000}}},
 bus={'D','road','diesel',220,32,{{'bus',95000},{'coach',125000}}},
 farm={'F','road','diesel',65,14,{{'tractor2',18000},{'tractor3',24000}}},
 boat={'BOAT','water','petrol',100,24,{{'dinghy',22000},{'jetmax',45000},{'speeder',70000},{'tropic',35000}}},
 plane={'FLIGHT','air','aviation',180,45,{{'mammatus',120000},{'cuban800',150000},{'duster',90000}}},
 helicopter={'HELI','air','aviation',250,75,{{'frogger',220000},{'maverick',300000}}},
}
local catalog = {}
for class,g in pairs(groups) do
 for _,v in ipairs(g[6]) do
  assert(not catalog[v[1]], 'Duplicate vehicle: '..v[1])
  catalog[v[1]]={model=v[1],class=class,license=g[1],domain=g[2],fuel=g[3],tankLitres=g[4],consumptionPer100Km=g[2]=='road' and g[5] or nil,consumptionPerHour=g[2]~='road' and g[5] or nil,price=v[2]}
 end
end
-- Electric models use the existing standard-car registration/insurance class.
for _,v in ipairs({{'voltic',65000,55,18},{'surge',26000,48,17},{'raiden',78000,75,22}}) do
 catalog[v[1]]={model=v[1],class='standard',license='B',domain='road',fuel='electric',tankLitres=v[3],consumptionPer100Km=v[4],idlePerHour=0.25,price=v[2]}
end
for _,v in pairs(catalog) do
 if not v.idlePerHour then v.idlePerHour=v.fuel=='diesel' and (v.license=='C' or v.license=='D') and 2.5 or 0.8 end
end
local function copy(v)
 local out={} for k,x in pairs(v) do out[k]=x end
 if type(GetConvarInt)=='function' and GetConvarInt('ub_k4_enabled',0)==1 then
  local price=exports.ub_core:GetK4Active('vehicle.'..v.model)
  if type(price)~='number' then return nil end
  out.price=price
 end
 return out
end
local function get(model) if type(model)~='string' then return nil end local v=catalog[model:lower()] return v and copy(v) or nil end
local function list(class) local out={} for _,v in pairs(catalog) do if class==nil or class==v.class then local entry=copy(v);if entry then out[#out+1]=entry end end end table.sort(out,function(a,b) return a.price==b.price and a.model<b.model or a.price<b.price end) return out end
exports('GetVehicleCatalogEntry',get)
exports('GetVehicleCatalog',list)
exports('GetVehicleBasePrice',function(model) local v=get(model) return v and v.price end)
lib.callback.register('ub_vehicles:server:getCatalog',function(_,class) return list(class) end)
