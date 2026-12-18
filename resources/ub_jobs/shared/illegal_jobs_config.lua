-- G8 NPC RP assignments. No real-world instructions. All locations mapped and activated by head admin.
UBIllegalJobs={
 maxSites=100,range=3.0,vehicleDropRange=7.0,timeout=600,requestMs=800,sampleMs=750,
 jobs={
  dzeparos={label='Džeparoš',cmd='kradi',seconds=12,alert=35,crime='theft',entity='ped',model='a_m_m_business_01',scenario='WORLD_HUMAN_STAND_MOBILE',minPay=80,maxPay=160},
  provalnik={label='Provalnik',cmd='provala',seconds=25,alert=60,crime='burglary',scenario='WORLD_HUMAN_STAND_MOBILE',minPay=150,maxPay=275},
  obijac_auta={label='Kradljivac vozila',cmd='obijauto',seconds=20,alert=100,crime='vehicle_theft',entity='vehicle',model='asea',scenario='WORLD_HUMAN_VEHICLE_MECHANIC',minPay=250,maxPay=450},
  diler_droge={label='Ulični diler',cmd='prodajdrogu',seconds=12,alert=25,crime='drugs',entity='ped',model='a_m_m_business_01',scenario='WORLD_HUMAN_STAND_MOBILE',minPay=100,maxPay=180},
  haker={label='Haker',cmd='hakujatm',seconds=30,alert=100,crime='atm',scenario='PROP_HUMAN_ATM',minPay=1200,maxPay=2000}
 },
 drugs={weed_bag=true,weed_pooch=true,coke_bag=true,cocaine_bag=true,coke_pooch=true,meth_bag=true,meth_pooch=true,heroin_bag=true}
}
