function vector3(x,y,z)return {x=x,y=y,z=z}end
dofile('shared_tuning.lua');dofile('shared_maintenance.lua')
local e={class='starter',domain='road'}
local t=UBTuning
local m,items,total=t.plan(e,{}, {engine=4,turbo=1,primary=2})
assert(m.engine==4 and #items==3 and total==3380)
assert(not t.plan(e,{}, {engine=5}))
assert(not t.plan(e,{}, {amount=0}))
assert(not t.plan(e,{}, {primary=0}))
assert(not t.plan({class='boat',domain='water'},{},{engine=1}))
assert(not t.plan({class='motorcycle',domain='road'},{},{tint=1}))
assert(t.plan(e,{engine=4},{engine=0}) and select(3,t.plan(e,{engine=4},{engine=0}))==50)
local fuel,service=t.effects({engine=4,turbo=1,transmission=3})
assert(math.abs(fuel-1.38)<0.000001 and math.abs(service-0.60)<0.000001)
assert(UBMaintenance.interval({class='starter',serviceMultiplier=service})==72)
assert(UBMaintenance.interval(e)==120)
assert(not t.vipAllowed(t.byKey.primary,13,0) and t.vipAllowed(t.byKey.primary,13,2))
assert(not t.vipAllowed(t.byKey.xenon,2,0) and t.vipAllowed(t.byKey.xenon,2,1))
print('E8 tuning catalogue/effects tests passed')
