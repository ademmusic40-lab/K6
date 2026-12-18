-- K5.1: explicit display whitelist. UB items use UB server effects; native aliases
-- keep the installed provider's original behavior (no second needs update).
UBConsumables={
 categories={
  {id='food',label='Hrana'},{id='drink',label='Piće'},{id='tobacco',label='Cigarete'},
  {id='drugs',label='Ilegalni RP predmeti'},{id='medicine',label='Prva pomoć'}
 },
 items={},
 -- Disable aliases or add exact item names from your installed inventory here.
 nativeAliases={
  food={'burger','sandwich','pizza','meal','bread','tosti','taco','donut','chocolate','chips'},
  drink={'water','water_bottle','juice','cola','sprunk','coffee','energy_drink','beer','whiskey','vodka'},
  medicine={'bandage','firstaid','firstaidkit','medikit','medkit'},
  drugs={'joint','cokebaggy','crack_baggy','meth','oxy'},
  tobacco={'cigarette','cigarettes','cigar'}
 },
 rp={
  ub_shop_cigarettes={kind='tobacco',label='Cigareta',cooldown=5,visual=0},
  weed_bag={kind='drugs',label='Marihuana (RP)',cooldown=30,visual=15},
  weed_pooch={kind='drugs',label='Marihuana – paket (RP)',cooldown=30,visual=15},
  coke_bag={kind='drugs',label='Kokain (RP)',cooldown=30,visual=15},
  cocaine_bag={kind='drugs',label='Kokain (RP)',cooldown=30,visual=15},
  coke_pooch={kind='drugs',label='Kokain – paket (RP)',cooldown=30,visual=15},
  meth_bag={kind='drugs',label='Metamfetamin (RP)',cooldown=30,visual=15},
  meth_pooch={kind='drugs',label='Metamfetamin – paket (RP)',cooldown=30,visual=15},
  heroin_bag={kind='drugs',label='Heroin (RP)',cooldown=30,visual=15}
 }
}
local C=UBConsumables
for sku,def in pairs(UBBusinessCatalog.retail)do
 if def.need or def.heal then
  C.items['ub_shop_'..sku]={kind=def.heal and 'medicine' or def.need=='hunger' and 'food' or 'drink',retail=sku}
 end
end
for name,def in pairs(C.rp)do C.items[name]={kind=def.kind,rp=def}end
for kind,names in pairs(C.nativeAliases)do
 for _,name in ipairs(names)do if not C.items[name] then C.items[name]={kind=kind,native=true}end end
end
-- Never offer evidence, service loans, physical documents or containers.
function C.protected(m)
 return type(m)=='table' and (m.ubOrgLoan~=nil or m.ubEvidence~=nil or m.documentId~=nil or m.container~=nil or m.owner~=nil)
end
