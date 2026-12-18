-- G7.1: UnitedBalkan fictional RPG specialization policy; G8/G9 missions consume it.
UBIllegalSpecializations={
 order={'dzeparos','provalnik','obijac_auta','diler_droge','haker'},
 roles={
  dzeparos={label='Džeparoš',level=4,cap=2000,description='NPC krađa od levela 4; 25% gotovine igrača od levela 5, uz zajednički limit.'},
  provalnik={label='Provalnik',level=6,cap=2500,description='Samostalne provale i posebna provala u bazu suparničke ilegalne organizacije.'},
  obijac_auta={label='Kradljivac vozila',level=8,cap=3500,description='Krađa vozila i posebna misija otkupa vozila suparničke ilegalne organizacije.'},
  diler_droge={label='Ulični diler',level=6,cap=2500,gang=true,description='Samo član aktivne ulične bande.'},
  haker={label='Haker',level=10,cap=4000,count=2,minATM=1200,maxATM=2000,description='ATM RP zadaci ili podrška organizaciji kod bankovne pljačke.'}
 },
 criminalKinds={gang=true,mafia=true,mc=true},
 switchSeconds=3600,
 orgMissions={
  bank={role='haker',alertDefault='entry',alertWithConfirmedHack='vault_cash_collected'},
  ransom={role='obijac_auta',rivalOnly=true,allowCivilFleet=false,allowLegalOrgFleet=false,proceeds='org_illegal'},
  burglary={role='provalnik',rivalOnly=true,weaponPercent=5,minWeaponIfPresent=1,cashPercent=5,cashBucket='illegal',proceeds='org_illegal'}
 },
 stash={prefix='ub_org_shared_',slots=50,maxWeight=120000,pointRadius=4,reservedGroup='ub_vault_direct_disabled',maxSession=120,
  -- Weapon/ammunition/components installed by ox_inventory are detected server-side.
  ordinary={water=true,juice=true,energy=true,sandwich=true,burger=true,pizza=true,meal=true,bandage=true,firstaid=true,
   cigarettes=true,umbrella=true,phone=true,radio=true,binoculars=true,flashlight=true,holster=true,lockpick=true,advancedlockpick=true}}
}
local S=UBIllegalSpecializations
-- K5.1: known consumables and fictional packets may be stored in authorized org storage.
for name in pairs(UBConsumables and UBConsumables.items or {})do S.stash.ordinary[name]=true end
function S.role(id)return type(id)=='string' and S.roles[id] or nil end
function S.rival(a,b)
 return type(a)=='table' and type(b)=='table' and tonumber(a.enabled)==1 and tonumber(b.enabled)==1
  and S.criminalKinds[a.kind]==true and S.criminalKinds[b.kind]==true and tonumber(a.id) and tonumber(b.id) and tonumber(a.id)~=tonumber(b.id)
end
-- Future G8 raid executor uses the server-counted eligible weapon units and unsecured illegal treasury.
function S.raidShare(weapons,cash)
 if type(weapons)~='number' or weapons<0 or weapons%1~=0 or weapons>1000000 or type(cash)~='number' or cash<0 or cash%1~=0 or cash>1000000 then return nil end
 return weapons>0 and math.max(1,math.floor(weapons*5/100)) or 0,math.floor(cash*5/100)
end
-- These are fictional gameplay milestones; no automatic police event is suppressed here.
function S.bankAlertPhase(confirmedHack)
 return confirmedHack==true and S.orgMissions.bank.alertWithConfirmedHack or S.orgMissions.bank.alertDefault
end
