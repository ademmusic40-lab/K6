-- E6: RP service intervals in real map kilometres, configurable.
UBMaintenance = {
 intervals={scooter=90,motorcycle=90,van=150,truck=180,bus=180,farm=100,boat=160,plane=200,helicopter=200},
 defaultInterval=120, warnAt=0.8, failAt=1.5, duration=20,
 minimumMechanicFee=20, maximumMechanicFee=2000, partsShare=0.25,
 tyreIndices={0,1,2,3,4,5,45,47}, windowIndices={0,1,2,3,4,5,6,7},
 workshops={
  {name='Burton servis',domain='road',pos=vector3(-337.0,-136.0,39.0),radius=22},
  {name='La Mesa servis',domain='road',pos=vector3(731.0,-1088.0,22.2),radius=25},
  {name='Harmony servis',domain='road',pos=vector3(1174.0,2640.0,37.8),radius=25},
  {name='Puerto Del Sol servis',domain='water',pos=vector3(-800.0,-1495.0,1.0),radius=40},
  {name='LSIA avio servis',domain='air',pos=vector3(-1034.0,-2733.0,20.0),radius=45}
 }
}
function UBMaintenance.interval(entry) return math.max(1,math.floor((UBMaintenance.intervals[entry.class] or UBMaintenance.defaultInterval)*(entry.serviceMultiplier or 1)+0.5)) end
function UBMaintenance.validMask(n) return type(n)=='number' and n>=0 and n<=255 and n%1==0 end
function UBMaintenance.count(n)
 local count=0; for i=0,7 do if n & (1<<i) ~=0 then count=count+1 end end; return count
end
function UBMaintenance.distance(entry,dist,seconds)
 if type(dist)~='number' or dist~=dist or dist<0 or seconds<=0 or seconds>15 then return 0 end
 local maxSpeed=entry.domain=='air' and 150 or (entry.domain=='water' and 65 or 100)
 if dist>maxSpeed*seconds+10 then return 0 end
 return dist/1000
end
function UBMaintenance.condition(entry,mileage,last)
 local interval=UBMaintenance.interval(entry)
 local wear=math.max(0,mileage-last)
 return wear,interval,wear>=interval*UBMaintenance.failAt,wear>=interval*UBMaintenance.warnAt
end
function UBMaintenance.price(entry,tyres,windows,engine,body)
 local base=entry.domain=='air' and 220 or (entry.domain=='water' and 150 or 85)
 return base+UBMaintenance.count(tyres)*20+UBMaintenance.count(windows)*15+
  math.ceil(math.max(0,1000-(engine or 1000))*0.12+math.max(0,1000-(body or 1000))*0.08)
end
