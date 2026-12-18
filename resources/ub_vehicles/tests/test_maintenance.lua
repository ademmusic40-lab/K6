function vector3(x,y,z) return {x=x,y=y,z=z} end
dofile('shared_maintenance.lua')
local r={domain='road',class='standard'}
local m=UBMaintenance
assert(m.interval(r)==120)
assert(m.interval({class='motorcycle'})==90)
assert(m.distance(r,300,5)==0.3)
assert(m.distance(r,10000,5)==0)
assert(m.distance(r,100,20)==0)
assert(m.distance(r,0,5)==0)
local wear,i,fail,warn=m.condition(r,100,4);assert(wear==96 and i==120 and not fail and warn)
local _,_,fail2=m.condition(r,181,1); assert(fail2)
assert(m.validMask(255) and m.validMask(0) and not m.validMask(-1) and not m.validMask(256) and not m.validMask(1.5))
assert(m.count(5)==2 and m.count(255)==8)
assert(m.price(r,1,3)==135)
assert(m.price(r,0,0,500,500)==185)
print('E6 maintenance calculations passed')
