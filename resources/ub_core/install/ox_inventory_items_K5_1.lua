-- K5.1: merge these entries if absent. For existing keys, keep identification/weight/stack
-- and review/replace ONLY the behavior fields (close, consume, client, server).
-- These are fictitious RP inventory units; no real-world consumption instructions.
return {
 ['ub_shop_cigarettes']={label='Cigarete',weight=40,stack=true,close=true,consume=1,description='Jedna inventarska jedinica predstavlja jednu RP upotrebu.',client={usetime=5000,cancel=true,disable={combat=true,car=true,sprint=true},anim={dict='amb@world_human_smoking@male@male_a@idle_a',clip='idle_c'},prop={model='prop_cs_ciggy_01',bone=28422,pos={x=0.01,y=0.0,z=0.0},rot={x=0.0,y=0.0,z=0.0}}},server={export='ub_core.useRPConsumable'}},
 ['weed_bag']={label='Marihuana (RP)',weight=10,stack=true,close=true,consume=1,description='Ilegalni RP predmet.',client={usetime=4000,cancel=true,disable={move=true,combat=true,car=true,sprint=true}},server={export='ub_core.useRPConsumable'}},
 ['weed_pooch']={label='Marihuana – paket (RP)',weight=10,stack=true,close=true,consume=1,description='Ilegalni RP predmet.',client={usetime=4000,cancel=true,disable={move=true,combat=true,car=true,sprint=true}},server={export='ub_core.useRPConsumable'}},
 ['coke_bag']={label='Kokain (RP)',weight=10,stack=true,close=true,consume=1,description='Ilegalni RP predmet.',client={usetime=4000,cancel=true,disable={move=true,combat=true,car=true,sprint=true}},server={export='ub_core.useRPConsumable'}},
 ['cocaine_bag']={label='Kokain (RP)',weight=10,stack=true,close=true,consume=1,description='Ilegalni RP predmet.',client={usetime=4000,cancel=true,disable={move=true,combat=true,car=true,sprint=true}},server={export='ub_core.useRPConsumable'}},
 ['coke_pooch']={label='Kokain – paket (RP)',weight=10,stack=true,close=true,consume=1,description='Ilegalni RP predmet.',client={usetime=4000,cancel=true,disable={move=true,combat=true,car=true,sprint=true}},server={export='ub_core.useRPConsumable'}},
 ['meth_bag']={label='Metamfetamin (RP)',weight=10,stack=true,close=true,consume=1,description='Ilegalni RP predmet.',client={usetime=4000,cancel=true,disable={move=true,combat=true,car=true,sprint=true}},server={export='ub_core.useRPConsumable'}},
 ['meth_pooch']={label='Metamfetamin – paket (RP)',weight=10,stack=true,close=true,consume=1,description='Ilegalni RP predmet.',client={usetime=4000,cancel=true,disable={move=true,combat=true,car=true,sprint=true}},server={export='ub_core.useRPConsumable'}},
 ['heroin_bag']={label='Heroin (RP)',weight=10,stack=true,close=true,consume=1,description='Ilegalni RP predmet.',client={usetime=4000,cancel=true,disable={move=true,combat=true,car=true,sprint=true}},server={export='ub_core.useRPConsumable'}},
}
