-- Category caps apply ONLY to a player's personal inventory.
-- Physical slot/weight capacities in vehicles and stashes remain owned by Ox.
UBCarryConfig={limits={food=5,drink=5,drugs=2000,firstaid=3},
 firstaid={ub_shop_firstaid=true,firstaid=true,firstaidkit=true,medikit=true,medkit=true},
 extraDrugs={joint=true,cokebaggy=true,crack_baggy=true,meth=true,oxy=true},
 -- Portable containers are not a replacement for a player's category-limited inventory.
 blockPortableConsumables=true}
function UBCarryConfig.kind(name)
 if UBCarryConfig.firstaid[name]then return 'firstaid'end
 if UBCarryConfig.extraDrugs[name]then return 'drugs'end
 local d=UBConsumables.items[name]
 if d and UBCarryConfig.limits[d.kind]then return d.kind end
end
