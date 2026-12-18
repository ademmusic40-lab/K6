-- Coordinates are draft GTA map locations; verify in-game before enabling each route.
UBPractical={}
local road={vec3(-267,-985,31),vec3(-307,-1035,30),vec3(-365,-1100,29),vec3(-435,-1065,29),vec3(-380,-990,30),vec3(-300,-970,31)}
local function route(model,kind,spawn,points,min,max,speed,trailer)
 return {enabled=false,model=model,kind=kind,spawn=spawn,points=points,min=min,max=max,speed=speed,trailer=trailer}
end
for k,v in pairs({AM={'faggio','bike',120,180,45},A={'sanchez','bike',180,240,65},B={'asea','automobile',240,300,60},C={'benson','automobile',300,360,50},CE={'packer','automobile',360,480,45,'trailers'},D={'bus','automobile',300,420,50}}) do
 UBPractical[k]=route(v[1],v[2],vec4(-267,-985,31,160),road,v[3],v[4],v[5],v[6])
end
UBPractical.F=route('tractor2','automobile',vec4(2300,5000,42,45),{vec3(2340,5030,44),vec3(2390,5060,46),vec3(2340,5100,46),vec3(2300,5000,42)},120,180,25)
UBPractical.BOAT=route('dinghy','boat',vec4(-800,-1500,0,180),{vec3(-850,-1600,0),vec3(-950,-1700,0),vec3(-1100,-1650,0),vec3(-800,-1500,0)},180,300,65)
UBPractical.FLIGHT=route('mammatus','plane',vec4(-1330,-3040,14,60),{vec3(-1050,-2900,100),vec3(-600,-3200,160),vec3(-1200,-3700,180),vec3(-1600,-3200,100),vec3(-1330,-3040,14)},360,480,220)
UBPractical.HELI=route('frogger','heli',vec4(-745,-1468,5,140),{vec3(-850,-1600,80),vec3(-1100,-1800,120),vec3(-900,-1300,90),vec3(-745,-1468,5)},300,420,160)

-- Use replicated convar on a TEST server only; all routes require ingame verification.
if GetConvarInt('ub_school_draft_routes',0)==1 then
 for _,route in pairs(UBPractical) do route.enabled=true end
end
