dofile('resources/ub_core/shared/organizations.lua')
dofile('resources/ub_core/shared/organization_assets.lua')
local a=UBOrgAssets
assert(UBOrgConfig.defaultMemberLimit==30 and UBOrgConfig.maxMemberLimit==100)
for rank=1,10 do
 assert(a.vehicleRankAllowed('police','police',rank,0,10,0)==(rank>=2))
 assert(a.vehicleRankAllowed('police','policeb',rank,0,10,0)==(rank>=3))
 assert(a.vehicleRankAllowed('police','fbi2',rank,0,10,0)==(rank>=4))
 assert(a.vehicleRankAllowed('police','riot',rank,0,10,0)==(rank>=5))
 assert(a.vehicleRankAllowed('gang','bison',rank,0,1,2|16)==(rank==2 or rank==5))
end
assert(not a.vehicleRankAllowed('gang','police',10,31,1,1023))
assert(not a.vehicleRankAllowed('legal','bison',10,31,1,0))
assert(not a.vehicleRankAllowed('legal','bison',3,0,2,nil))
assert(a.vehicleRankAllowed('legal','bison',3,4,2,nil))
assert(not a.vehicleRankAllowed('legal','bison',1,31,2,nil))
print('G4.1 automatic MUP floors, inheritance, exact allowlist, empty mask, legacy rank/permission fallback and model restriction')
