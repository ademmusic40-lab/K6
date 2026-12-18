local callback
local role,job,org,admin,rank,duty,level,owner,jailed=nil,nil,nil,false,0,false,12,false,0
local p={PlayerData={citizenid='CHAR1',job={name='unemployed'}}}
local timer=0
function GetGameTimer()timer=timer+2000;return timer end
function GetResourceState()return 'started'end
function GetConvarInt()return 1 end
function GetConvar(_,v)return v end
function IsPlayerAceAllowed()return false end
function AddEventHandler()end
lib={callback={register=function(_,f)callback=f end}}
exports={qbx_core={GetPlayer=function()return p end},ub_jobs={GetJobSuggestionScope=function()return job end},ub_core={IsUBHeadAdmin=function()return admin end}}
MySQL={single={await=function(sql)
 if sql:find('SELECT level')then return {level=level,vip_tier=0,vip_expires=0,has_phonebook=0,jail_seconds=jailed,illegal_role=role,authority=owner and 1 or 0}end
 return {}
end},query={await=function()return {{slot_cmd='v2'}}end}}
function UBOrganizationForCid()return org,true end
function UBCommandStaffScope()return rank,duty end
function UBCommandOrgFeatures()return {identify=true,radio=true}end
dofile('resources/ub_core/shared/organizations.lua')
dofile('resources/ub_core/shared/organization_ops.lua')
dofile('resources/ub_core/shared/illegal_specializations.lua')
dofile('resources/ub_core/server/command_suggestions.lua')
local function get()return callback(1)end
local a=get();assert(a.rever and a.koristi and a.zaposlise and a.v2 and not a.v and not a.aveh and not a.sijeci and not a.legitimisi and not a.kradi and not a.salonizlog)
job={job='drvosjeca',cmd='sijeci',work=true,vehicle=true};a=get();assert(a.sijeci and a.sjekira and a.utovaridrva and a.sluzbenovozilo and not a.npckvar and not a.zaposlise)
role='dzeparos';a=get();assert(a.kradi and not a.hakujatm)
org={id=2,enabled=1,kind='police',rank_no=2};a=get();assert(a.mup and a.legitimisi and not a.uhapsi and not a.kradi)
org={id=2,enabled=1,kind='gang',rank_no=2,permissions=16};role='provalnik';a=get();assert(a.provalibazu and a.pranjenovca and not a.ukradivozilo and not a.legitimisi)
rank=2;duty=false;a=get();assert(a.admin and a.aduty and not a.warn and not a.aveh)
duty=true;a=get();assert(a.warn and not a.ban and not a.aveh)
admin=true;a=get();assert(a.aveh and a.adveh and a.rac and a.orgadmin)
jailed=10;a=get();assert(a.zatvorskirad and not a.aveh and not a.kradi)
print('K5.3 suggestion ACL mock: job, slot, gang specialization, police features, staff duty/rank, jail, head')
