-- G6.1: in-game RP inspection and evidence flags only. No arrests, fines or seizure.
UBPolice={
 distance=3.0,maxSecondsAfterStart=25,minReason=5,maxReason=120,requestCooldownMs=1400,
 targetCooldownMs=7000,maxInventorySlots=200,
 actions={
  identify={label='Legitimisanje',duration=3000,command='legitimisi',permission='identify'},
  documents={label='Pregled dokumenata',duration=5000,command='provjeridokumente',permission='documents'},
  search={label='Potpuni pretres',duration=8000,command='pretres',permission='search'}
 },
 -- Classification only; these items do not exist automatically or become confiscatable.
 -- Replace/extend with the exact configured item keys when G9/G10 introduce illegal items.
 flaggedItems={weed_bag=true,weed_pooch=true,coke_bag=true,cocaine_bag=true,coke_pooch=true,meth_bag=true,meth_pooch=true,heroin_bag=true,joint=true,cokebaggy=true,crack_baggy=true,meth=true,oxy=true,black_money=true,markedbills=true,dirty_money=true}
}

-- G6.2: only expressly configured contraband; no weapons, documents or unknown cash.
UBPolice.custody={
 maxSeconds=600,range=3.0,escortBreakDistance=9.0,vehicleRange=5.0,vehicleSpeed=0.5,
 confiscateItems={weed_bag=true,weed_pooch=true,coke_bag=true,cocaine_bag=true,coke_pooch=true,meth_bag=true,meth_pooch=true,heroin_bag=true,joint=true,cokebaggy=true,crack_baggy=true,meth=true,oxy=true},
 maxItems=200,actionCooldownMs=850
}

-- G6.3 initial RP tariff; all amounts/times are server-defined, editable.
UBPolice.justice={
 checkAge=180,issueCooldown=180,range=3.0,tickSeconds=5,
 jail={bucket=990001,intake={x=1845.1,y=2585.9,z=45.6},intakeRadius=9.0,inside={x=1690.2,y=2565.4,z=45.5},radius=65.0,exit={x=1846.5,y=2585.8,z=45.6}},
 -- Draft prison coordinates must be validated on actual map; set false to disable intake until confirmed.
 jailEnabled=true,
 categories={'AM','A','B','C','CE','D','F'},
 fines={
  parking={label='Nepropisno parkiranje',fine=60},
  disturbance={label='Narušavanje javnog reda',fine=80},
  minor_speed={label='Manje prekoračenje brzine',fine=100,points='minor_speed'},
  red_light={label='Prolazak kroz crveno',fine=120,points='red_light'},
  unregistered={label='Neregistrovano vozilo',fine=150},
  no_license={label='Vožnja bez važeće dozvole',fine=180},
  major_speed={label='Veliko prekoračenje brzine',fine=250,points='major_speed'},
  dangerous_driving={label='Opasna vožnja',fine=300,points='dangerous_driving'},
  collision={label='Izazivanje saobraćajne nezgode',fine=400,points='collision'},
  dui={label='Vožnja pod uticajem',fine=450,points='dui'},
  evading={label='Bijeg od policijske kontrole',fine=500,points='evading'}
 },
 crimes={
  theft={label='Krađa / džeparenje',fine=250,seconds=180},
  assault={label='Napad',fine=400,seconds=300},
  burglary={label='Provala',fine=450,seconds=300},
  drugs={label='Nedozvoljena trgovina drogom',fine=550,seconds=360},
  vehicle_theft={label='Krađa vozila',fine=650,seconds=420},
  atm={label='Kriminalitet bankomata',fine=800,seconds=480},
  robbery={label='Pljačka',fine=850,seconds=600},
  severe={label='Teško krivično djelo',fine=1500,seconds=900}
 }
}

-- G6.4: server-wide RP dispatch and arrest warrants; all clocks use server real time.
UBPolice.dispatch={
 warrantSeconds={1800,3600,7200,10800,14400},checkAge=86400,
 callSeconds=900,callCooldown=60,resolveRange=35.0,requestCooldownMs=700,
 maxRows=50,sweepSeconds=10,
 -- Only the validated G8 NPC contract resource may send automatic crime dispatches.
 crimeResources={ub_jobs=true,ub_core=true},crimeTypes={armored_robbery='Dojava o pljački blindiranog transporta',bank_robbery='Dojava o pljački banke',drugs='Dojava o ilegalnoj RP prodaji',theft='Dojava o krađi',burglary='Dojava o provali',vehicle_theft='Dojava o krađi vozila',atm='Dojava o incidentu na bankomatu',robbery='Dojava o pljački'}
}

-- G6.5: in-game traffic work. Radar is an observation, not an automatic ticket.
UBPolice.traffic={
 range=6.0,searchSeconds=8,radarRange=65.0,radarSampleMs=750,radarTolerance=5,
 speedLimits={30,50,60,80,100,120},radarMajorOver=30,radarEvidenceAge=600,historyLimit=30,requestCooldownMs=900,
 reportCooldown=60,maxSlots=200
}

-- G6.6: persistent RP investigations. Existing criminal tariffs are the category catalogue,
-- not automatic charges. Evidence archive tracks already seized property, never creates items.
UBPolice.investigations={
 requestCooldownMs=900,createCooldown=30,verifiedCheckAge=86400,
 listLimit=50,detailLimit=100,evidenceLimit=200,
 priorities={{value='1',label='Redovan'},{value='2',label='Povišen'},{value='3',label='Hitan'}},
 roles={suspect='Osumnjičeni',witness='Svjedok',victim='Oštećeni',interest='Lice od interesa'},
 noteKinds={observation='Službena bilješka',interview='Bilješka o razgovoru',scene='Zapisnik s lokacije',lead='Istražni trag'},
 linkKinds={check='Policijska provjera',custody='Potvrđeno hapšenje',sentence='Kazneni zapis',warrant='Potjernica',dispatch='Završena dojava',traffic='Saobraćajna evidencija',tow='Završen policijski šlep'},
 outcomes={resolved='Istraga završena',insufficient='Nedovoljno dokaza',referred='Upućeno na dalji RP postupak'}
}

-- I court. Appointed judge/lawyer must be a member of an active justice organization and on duty.
UBPolice.court={
 cooldownMs=600,appealDays=7,hearingMissSeconds=180,probationPaydays=3,
 bondMin=200,bondMax=1500,bondFactor=1,
 -- Virtual hearing is available from the prison instance; test/replace this optional courthouse GPS.
 courthouse={x=234.5,y=-410.2,z=48.1},
 -- DB map is authoritative, draft points below are also in migration 63; all three must be activated by head admin.
 workSeconds=8,workCredit=15,workRadius=3.5,
 workPoints={{x=1680.5,y=2560.5,z=45.5},{x=1690.5,y=2575.5,z=45.5},{x=1705.5,y=2565.5,z=45.5}},
 workKinds={
  clean={label='Čišćenje zatvorskog kruga',model='prop_rub_binbag_01',steps={'Pokupi otpad','Očisti označeno mjesto','Odloži otpad'},scenario='WORLD_HUMAN_JANITOR'},
  laundry={label='Zatvorska praonica',model='prop_cs_cardbox_01',steps={'Preuzmi rublje','Razvrstaj rublje','Predaj čisto rublje'},scenario='WORLD_HUMAN_CLIPBOARD'},
  maintenance={label='Održavanje zatvora',model='prop_tool_box_04',steps={'Preuzmi alat','Obavi održavanje','Vrati alat'},scenario='WORLD_HUMAN_HAMMERING'}
 }
}
