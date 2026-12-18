UBEconomyPolicy = {
    difficulty='medium', unemployment=25, deathCashLoss=0,
    robbery={minLevel=5,victimMinLevel=3,maxFraction=0.25,duration=15,cooldown=3600,distance=2},
    conversion={minLevel=8,gangRequired=true,fee=0.30,minAmount=500,maxPerPayday=5000,duration=900},
    business={maxOwned=3,offlineNpcMultiplier=0.20,priceVariation=0.20,tax=0.05,stateBuyback=0.60},
    state={initialBudget=500000,reserveFunding=true},
    banking={transferFee=0.01,maxFee=50,maxTransaction=1000000,cardReplacement=50},
    savings={minimum=500,weeklyRate=0.005,interestCap=100000,minPaydays=5},
    credit={minEmploymentPaydays=10,downPayment=0.20,maxMissed=5,repossess=true,blockNew=true,
        tiers={{3,5000,0.05,30},{6,15000,0.07,45},{10,40000,0.09,60},{15,75000,0.10,80},{20,150000,0.12,100}}},
    vipCosmeticOnly=true, taxes={salary=0,vehicle=0.03,property=0.02,privateVehicle=0.01,luxury=0.05},
    prices={water=3,juice=5,energy=8,sandwich=6,burger=9,pizza=15,meal=20,cigarettes=12,bandage=15,firstaid=60,phone=250,radio=150,fuelcan=50,repairkit=100,umbrella=20,petrol=1.5,diesel=1.3}
}
