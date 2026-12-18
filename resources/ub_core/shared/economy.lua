Economy = {}

Economy.StartCash = 500
Economy.StartBank = 0
Economy.PayDayMinMinutes = 30
Economy.PayDayRespectReward = 1
Economy.RespectPerLevel = 3
Economy.PropertyAlarmPrice = 1500
Economy.MinRentPrice = 10

Economy.CasinoMaxBetByLevel = {
    [1] = 200,
    [2] = 500,
    [3] = 1500,
    [4] = 5000,
    [5] = 15000
}

Economy.VehicleLimits = {
    MopedModels = { ['faggio'] = true, ['faggio2'] = true, ['faggio3'] = true },
    GetAllowedCounts = function(level, meta)
        meta = meta or {}
        local baseCar = (level >= 10) and 2 or ((level >= 3) and 1 or 0)
        local baseBike = (level >= 10) and 2 or ((level >= 3) and 1 or 0)
        local baseAir = (level >= 8) and 1 or 0
        local baseBoat = (level >= 8) and 1 or 0
        return {
            bicycle = (level >= 1) and 1 or 0,
            moped = (level >= 2) and 1 or 0,
            car = math.min(10, baseCar + math.min(8, meta.extra_car_slots or 0)),
            bike = math.min(5, baseBike + math.min(3, meta.extra_bike_slots or 0)),
            boat = math.min(3, baseBoat + math.min(2, meta.extra_boat_slots or 0)),
            aircraft = math.min(3, baseAir + math.min(2, meta.extra_air_slots or 0))
        }
    end
}

Economy.PropertyLevels = {
    garsonjera    = { slot = 'stan',      minLevel = 4,  label = 'Garsonjera',    interior = vec3(266.0, -1007.4, -101.0) },
    mala_kuca     = { slot = 'kuca',      minLevel = 5,  label = 'Mala kuća',     interior = vec3(266.0, -1007.4, -101.0) },
    trosoban_stan = { slot = 'stan',      minLevel = 7,  label = 'Trosoban stan', interior = vec3(-786.8, 315.7, 217.6) },
    srednja_kuca  = { slot = 'kuca',      minLevel = 8,  label = 'Srednja kuća',  interior = vec3(346.5, -1012.7, -99.2) },
    vikendica     = { slot = 'vikendica', minLevel = 8,  label = 'Vikendica',     interior = vec3(266.0, -1007.4, -101.0) },
    velika_kuca   = { slot = 'kuca',      minLevel = 10, label = 'Velika kuća',   interior = vec3(-174.3, 497.8, 137.6) },
    vila          = { slot = 'kuca',      minLevel = 15, label = 'Vila',          interior = vec3(-682.3, 592.5, 145.3) },
    penthouse     = { slot = 'stan',      minLevel = 18, label = 'Penthouse',     interior = vec3(-774.0, 342.0, 196.6) }
}

Economy.Garages = {
    small_2 = {
        label = 'Mala garaža (2)',
        maxSlots = 2,
        interiorExit = vec3(173.3, -1003.6, -99.0),
        slots = {
            vec4(171.2, -1000.2, -99.0, 180.0),
            vec4(175.4, -1000.2, -99.0, 180.0)
        }
    },
    large_10 = {
        label = 'Velika garaža (10)',
        minLevel = 8,
        maxSlots = 10,
        interiorExit = vec3(228.1, -993.3, -99.0),
        slots = {
            vec4(224.2, -978.5, -99.0, 240.0), vec4(224.2, -982.5, -99.0, 240.0),
            vec4(224.2, -986.5, -99.0, 240.0), vec4(224.2, -990.5, -99.0, 240.0),
            vec4(224.2, -994.5, -99.0, 240.0),
            vec4(232.0, -978.5, -99.0, 120.0), vec4(232.0, -982.5, -99.0, 120.0),
            vec4(232.0, -986.5, -99.0, 120.0), vec4(232.0, -990.5, -99.0, 120.0),
            vec4(232.0, -994.5, -99.0, 120.0)
        }
    }
}

Economy.Jobs = {
    cistac           = { minLevel = 1, payMin = 40,  payMax = 70 },
    farmer           = { minLevel = 1, payMin = 55,  payMax = 95 },
    drvosjeca        = { minLevel = 8, payMin = 60,  payMax = 100 },
    ribar            = { minLevel = 1, payMin = 45,  payMax = 85 },
    gradjevinac      = { minLevel = 1, payMin = 50,  payMax = 90 },
    skladistar       = { minLevel = 1, payMin = 45,  payMax = 80 },
    postar           = { minLevel = 1, payMin = 45,  payMax = 85 },
    smecar           = { minLevel = 1, payMin = 60,  payMax = 105 },
    vrtlar           = { minLevel = 1, payMin = 60,  payMax = 900 },
    rudar            = { minLevel = 2, payMin = 65,  payMax = 110 },
    grobar           = { minLevel = 2, payMin = 70,  payMax = 115 },
    taxi             = { minLevel = 2, payMin = 40,  payMax = 80 },
    bus              = { minLevel = 2, payMin = 65,  payMax = 115 },
    deejay           = { minLevel = 2, payMin = 55,  payMax = 105 },
    lovac            = { minLevel = 2, payMin = 65,  payMax = 120 },
    dostavljac       = { minLevel = 2, payMin = 70,  payMax = 125, bizRestockBonus = 35 },
    mehanicar        = { minLevel = 3, payMin = 50,  payMax = 110, partsCut = 0.75, npcRepairBase = 120, tirePrice = 60, fuelCanPrice = 40 },
    slepa            = { minLevel = 3, payMin = 60,  payMax = 115, npcTowPay = 85, mupImpoundPay = 130 },
    hitna            = { minLevel = 3, payMin = 75,  payMax = 130 },
    vatrogasac       = { minLevel = 3, payMin = 80,  payMax = 135 },
    zastitar         = { minLevel = 4, payMin = 85,  payMax = 145 },
    kamiondzija      = { minLevel = 4, payMin = 110, payMax = 180, damagePenaltyMult = 0.45, fuelDeliveryPay = 160 },
    bankar_transport = { minLevel = 4, payMin = 120, payMax = 175, robLootMin = 250, robLootMax = 550 },
    pilot            = { minLevel = 5, payMin = 140, payMax = 180, requireFlightLicense = true }
}

exports('GetEconomy', function() return Economy end)