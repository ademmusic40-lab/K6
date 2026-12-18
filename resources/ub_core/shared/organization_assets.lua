-- G4: approved models and loan items. Server validates this list; no arbitrary spawn or weapon issuance.
UBOrgAssets={
 maxSlots=20,maxFleet=200,maxSlotId=999999,spawnRadius=4,claimRadius=6,returnRadius=10,pointRadius=4,maxLoanItems=12,
 models={},equipment={},components={3,4,5,6,7,8,9,10,11},props={0,1,2,6,7}
}
local A=UBOrgAssets
local function kinds(s)local t={};for k in s:gmatch('%S+') do t[k]=true end;return t end
local function add(names,kind,license,allowed)
 for n in names:gmatch('%S+') do A.models[n]={kind=kind,license=license,orgs=kinds(allowed)} end
end
add('police police2 police3 police4 sheriff sheriff2 fbi fbi2 policet','automobile','B','police')
add('policeb','bike','A','police')
add('riot riot2','automobile','C','police')
add('stanier tailgater granger baller buffalo schafter2 bison bobcatxl speedo rumpo burrito3','automobile','B','police justice government legal gang mafia mc')
add('daemon bagger sanchez bati faggio','bike','A','legal gang mafia mc')
local function gear(names,allowed)
 for n in names:gmatch('%S+') do A.equipment[n]=kinds(allowed) end
end
-- Only non-consumable, server-whitelisted loans. Actual ox_inventory definitions must exist.
gear('radio binoculars flashlight WEAPON_FLASHLIGHT','police justice government legal gang mafia mc')
function A.modelAllowed(kind,m)return type(m)=='string' and A.models[m] and A.models[m].orgs[kind]==true end
-- Fixed MUP hierarchy: cadet=1, patrol=2, traffic=3, investigations=4, SWAT=5; higher ranks inherit.
A.policeRankLabels={[1]='Kadet',[2]='Patrola',[3]='Saobraćajac',[4]='Kriminalistička policija',[5]='Specijalna jedinica'}
A.policeModelFloor={policeb=3,police4=4,fbi=4,fbi2=4,riot=5,riot2=5,policet=5}
function A.policeFloor(m)
 if not A.modelAllowed('police',m) then return nil end
 return A.policeModelFloor[m] or 2
end
function A.vehicleRankAllowed(kind,m,rank,flags,minRank,mask)
 if not A.modelAllowed(kind,m) or not UBOrgConfig.int(rank,1,10) then return false end
 if kind=='police' then return rank>=A.policeFloor(m) end
 mask=tonumber(mask)
 if mask~=nil then return UBOrgConfig.int(mask,0,1023) and (mask & (1 << (rank-1)))~=0 end
 if not UBOrgConfig.int(flags,0,31) or (flags & UBOrgConfig.permissions.vehicles)==0 then return false end
 return UBOrgConfig.int(tonumber(minRank),1,10) and rank>=tonumber(minRank)
end
function A.itemAllowed(kind,i)return type(i)=='string' and A.equipment[i] and A.equipment[i][kind]==true end
function A.uniformData(data)
 if type(data)~='table' or type(data.components)~='table' or type(data.props)~='table' or #data.components~=#A.components or #data.props~=#A.props then return end
 local c,p={},{}
 for i,slot in ipairs(A.components) do local r=data.components[i];if type(r)~='table' or r.slot~=slot or not UBOrgConfig.int(r.drawable,0,1000) or not UBOrgConfig.int(r.texture,0,100) then return end;c[i]={slot=slot,drawable=r.drawable,texture=r.texture} end
 for i,slot in ipairs(A.props) do local r=data.props[i];if type(r)~='table' or r.slot~=slot or not UBOrgConfig.int(r.drawable,-1,1000) or not UBOrgConfig.int(r.texture,0,100) then return end;p[i]={slot=slot,drawable=r.drawable,texture=r.texture} end
 return {components=c,props=p}
end

-- G8.1 fictional RP, editable defaults. Payment is strictly organization-to-organization.
A.ransom={minPrice=500,maxPrice=1000,takeSeconds=20,driveSeconds=600,offerSeconds=600,range=3,dropRange=20,minTrip=150,minDriven=100}
