-- E5.2: server and client share the same station definitions. All prices are cents/unit.
UBFuel = {
 prices={petrol=150,diesel=130,aviation=250,electric=40},
 labels={petrol='Benzin',diesel='Dizel',aviation='Avio gorivo',electric='Struja'},
 rate={petrol=2,diesel=2,aviation=3,electric=1},
 unit={petrol='L',diesel='L',aviation='L',electric='kWh'},
 canCapacity=20,
 stations={
  {id='route68',name='Route 68',pos=vector3(49.4,2778.8,58.0),radius=18,domain='road',types={petrol=true,diesel=true,electric=true}},
  {id='davis',name='Davis',pos=vector3(265.6,-1261.3,29.3),radius=25,domain='road',types={petrol=true,diesel=true,electric=true}},
  {id='little_seoul',name='Little Seoul',pos=vector3(-724.6,-935.2,19.2),radius=25,domain='road',types={petrol=true,diesel=true,electric=true}},
  {id='el_rancho',name='El Rancho',pos=vector3(1208.9,-1402.6,35.2),radius=22,domain='road',types={petrol=true,diesel=true}},
  {id='sandy',name='Sandy Shores',pos=vector3(2005.1,3773.9,32.4),radius=22,domain='road',types={petrol=true,diesel=true,electric=true}},
  -- Draft service zones; verify the exact shoreline/airfield access in game.
  {id='puerto',name='Puerto Del Sol – marina',pos=vector3(-800.0,-1495.0,1.0),radius=40,domain='water',types={petrol=true,diesel=true}},
  {id='alamo',name='Alamo Sea – marina',pos=vector3(1334.0,4266.0,30.0),radius=40,domain='water',types={petrol=true,diesel=true}},
  {id='lsia',name='LSIA – avio servis',pos=vector3(-1034.0,-2733.0,20.0),radius=45,domain='air',types={aviation=true}},
  {id='sandy_air',name='Sandy – aerodrom',pos=vector3(1744.0,3271.0,41.0),radius=45,domain='air',types={aviation=true}},
 }
}
function UBFuel.stationAt(pos,domain,kind)
 local chosen,best
 for _,s in ipairs(UBFuel.stations) do
  local d=#(pos-s.pos)
  if d<=s.radius and (not domain or s.domain==domain) and (not kind or s.types[kind]) and (not best or d<best) then chosen,best=s,d end
 end
 return chosen
end
function UBFuel.near(pos) return UBFuel.stationAt(pos)~=nil end
function UBFuel.maxUnits(capacity,current,stock)
 return math.max(0,math.floor(math.min(capacity-current,stock or capacity)*10+0.00001)/10)
end
function UBFuel.validUnits(n)
 return type(n)=='number' and n==n and n>=0.1 and n<=250 and math.abs(n*10-math.floor(n*10+0.5))<0.00001
end
function UBFuel.cost(kind,units)
 return math.ceil((math.floor(units*10+0.5)*UBFuel.prices[kind])/1000)
end
function UBFuel.duration(kind,units,mode)
 return math.max(4,math.ceil(units/(mode=='transfer' and 0.7 or UBFuel.rate[kind])))
end
-- Server measured distance; idle rates are an approximation, not RPM simulation.
function UBFuel.calculateUse(entry,dist,dt,running)
 if dt<=0 then return 0 end
 if entry.consumptionPer100Km then
  local moving=dist*entry.consumptionPer100Km/100000
  return moving+(running and dist<0.5 and dt*(entry.idlePerHour or 0.8)/3600 or 0)
 end
 return (dist>=0.5 or running) and dt*(entry.consumptionPerHour or 0)/3600 or 0
end
