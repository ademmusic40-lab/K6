JobsConfig = {}

JobsConfig.PoliceJobNames = {
    ['police'] = true, ['mup'] = true, ['saobracajna'] = true, ['krim'] = true, ['specijalna'] = true
}

-- NAPOMENA O KOORDINATAMA:
-- Sve koordinate su okvirne. Provjera na serveru i klijentu gleda samo X/Y udaljenost (Z je tolerantan),
-- pa mala odstupanja po visini ne smetaju. Ako neka tačka završi u zgradi ili vodi, stani na pravo
-- mjesto u igri, upiši /koord i kopiraj koordinate ovdje.
--
-- task = { label, duration (ms), scenario, needsVehicle, radius, points = { vec3(...), ... } }
-- vtype = tip vozila koji server spawnuje: 'automobile' (default), 'boat', 'plane', 'heli'

JobsConfig.List = {
    -- LEVEL 1
    cistac = {
        label = 'Čistač ulica', minLevel = 1, base = vec3(-348.5, -1569.8, 25.2), vehicle = 'utillitruck3',
        vehSpawn = vec4(-342.1, -1562.4, 25.2, 240.0), cmd = 'cisti', blip = 318,
        task = { label = 'Očisti ulicu', duration = 5000, scenario = 'WORLD_HUMAN_JANITOR', needsVehicle = false, radius = 4.0,
            points = { vec3(195.0, -934.0, 30.7), vec3(215.4, -810.2, 30.7), vec3(-50.5, -1100.0, 26.5), vec3(120.0, -1040.0, 29.3) } }
    },
    farmer = {
        label = 'Farmer', minLevel = 1, base = vec3(2016.8, 4987.4, 42.1), vehicle = 'tractor2',
        vehSpawn = vec4(2024.5, 4980.2, 41.8, 135.0), cmd = 'farma', blip = 140,
        task = { label = 'Obradi njivu', duration = 6000, scenario = 'WORLD_HUMAN_GARDENER_PLANT', needsVehicle = false, radius = 5.0,
            points = { vec3(2040.0, 4960.0, 41.0), vec3(2075.0, 4990.0, 41.1), vec3(1990.0, 5020.0, 42.0), vec3(2010.0, 4950.0, 41.5) } }
    },
    drvosjeca = {
        label = 'Drvosječa', minLevel = 8, base = vec3(-567.8, 5253.4, 70.5), vehicle = 'bobcatxl', requireCategoryB = true,
        vehSpawn = vec4(-575.2, 5246.1, 70.4, 70.0), cmd = 'sijeci', blip = 238,
        special = 'drvosjeca' -- koristi namjenski sistem u client/server/drvosjeca.lua
    },
    ribar = {
        label = 'Ribar', minLevel = 1, base = vec3(-1845.2, -1196.4, 19.2), vehicle = 'tug', vtype = 'boat',
        vehSpawn = vec4(-1832.4, -1215.8, 1.5, 140.0), cmd = 'pecaj', blip = 68,
        task = { label = 'Pecaj ribu', duration = 8000, scenario = 'WORLD_HUMAN_STAND_FISHING', needsVehicle = false, radius = 8.0,
            points = { vec3(-1850.0, -1240.0, 8.6), vec3(-1830.0, -1260.0, 8.6), vec3(-1870.0, -1220.0, 8.6) } }
    },
    gradjevinac = {
        label = 'Građevinac', minLevel = 1, base = vec3(-142.4, -1072.8, 21.7), vehicle = nil,
        cmd = 'gradiliste', blip = 566,
        task = { label = 'Radi na gradilištu', duration = 7000, scenario = 'WORLD_HUMAN_CONST_DRILL', needsVehicle = false, radius = 5.0,
            points = { vec3(-160.0, -1070.0, 25.0), vec3(-130.0, -1050.0, 25.0), vec3(-175.0, -1030.0, 26.0) } }
    },
    skladistar = {
        label = 'Skladištar', minLevel = 1, base = vec3(1196.8, -3253.4, 7.1), vehicle = 'forklift',
        vehSpawn = vec4(1204.2, -3248.1, 6.0, 90.0), cmd = 'paleta', blip = 478,
        task = { label = 'Premjesti paletu', duration = 5000, scenario = 'PROP_HUMAN_BUM_BIN', needsVehicle = true, radius = 6.0,
            points = { vec3(1220.0, -3230.0, 6.0), vec3(1190.0, -3200.0, 6.0), vec3(1250.0, -3270.0, 6.0) } }
    },
    postar = {
        label = 'Poštar', minLevel = 1, base = vec3(78.8, 111.9, 81.2), vehicle = 'boxville2',
        vehSpawn = vec4(68.4, 120.5, 79.2, 160.0), cmd = 'posta', blip = 478,
        task = { label = 'Uruči pošiljku', duration = 3500, scenario = 'PROP_HUMAN_BUM_BIN', needsVehicle = false, radius = 5.0,
            points = { vec3(-60.0, 150.0, 82.0), vec3(130.0, 60.0, 77.0), vec3(250.0, -20.0, 73.0), vec3(-30.0, -10.0, 70.0) } }
    },
    smecar = {
        label = 'Smećar', minLevel = 1, base = vec3(-322.2, -1545.8, 31.0), vehicle = 'trash',
        vehSpawn = vec4(-315.4, -1534.2, 27.6, 250.0), cmd = 'smece', blip = 318,
        task = { label = 'Pokupi kontejner', duration = 4500, scenario = 'PROP_HUMAN_BUM_BIN', needsVehicle = true, radius = 7.0,
            points = { vec3(-200.0, -1450.0, 31.0), vec3(-100.0, -1380.0, 30.0), vec3(-30.0, -1500.0, 30.0), vec3(60.0, -1550.0, 29.0) } }
    },
    vrtlar = {
        label = 'Vrtlar', minLevel = 1, base = vec3(-1334.0, 56.0, 54.0), vehicle = 'mower',
        vehSpawn = vec4(-1328.0, 60.0, 54.0, 270.0), cmd = 'kosi', blip = 480, special = 'vrtlar'
        -- Vrtlar nema 'task': koristi vlastiti sistem terena (server/vrtlar.lua, client/vrtlar.lua)
    },

    -- LEVEL 2
    rudar = {
        label = 'Rudar', minLevel = 2, base = vec3(2953.8, 2788.4, 41.5), vehicle = 'tiptruck',
        vehSpawn = vec4(2962.4, 2776.2, 39.2, 20.0), cmd = 'kopaj', blip = 618,
        task = { label = 'Iskopaj rudu', duration = 8000, scenario = 'WORLD_HUMAN_CONST_DRILL', needsVehicle = false, radius = 6.0,
            points = { vec3(2930.0, 2760.0, 45.0), vec3(2975.0, 2800.0, 45.0), vec3(2900.0, 2790.0, 48.0) } }
    },
    grobar = {
        label = 'Grobar', minLevel = 2, base = vec3(-1762.4, -262.8, 48.1), vehicle = 'romero',
        vehSpawn = vec4(-1754.2, -256.4, 48.2, 320.0), cmd = 'sahrana', blip = 303,
        task = { label = 'Iskopaj grob', duration = 9000, scenario = 'WORLD_HUMAN_GARDENER_PLANT', needsVehicle = false, radius = 6.0,
            points = { vec3(-1730.0, -290.0, 50.0), vec3(-1700.0, -270.0, 50.0), vec3(-1760.0, -300.0, 48.0) } }
    },
    taxi = {
        label = 'Taksista', minLevel = 2, base = vec3(895.4, -179.2, 74.7), vehicle = 'taxi',
        vehSpawn = vec4(905.2, -172.4, 74.1, 240.0), cmd = 'npctura', blip = 198,
        task = { label = 'Dovezi putnika', duration = 2500, scenario = nil, needsVehicle = true, radius = 8.0,
            points = { vec3(215.4, -810.2, 30.7), vec3(-1037.0, -2737.0, 13.8), vec3(-60.0, -1000.0, 29.0), vec3(1150.0, -450.0, 66.8) } }
    },
    bus = {
        label = 'Vozač Autobusa', minLevel = 2, base = vec3(462.4, -645.8, 28.5), vehicle = 'bus',
        vehSpawn = vec4(452.1, -638.4, 28.5, 175.0), cmd = 'buslinija', blip = 513,
        task = { label = 'Stanica autobusa', duration = 3000, scenario = nil, needsVehicle = true, radius = 9.0,
            points = { vec3(215.4, -810.2, 30.7), vec3(-520.4, -220.8, 36.8), vec3(300.0, -590.0, 43.0), vec3(-250.0, -980.0, 29.5) } }
    },
    deejay = {
        label = 'DeeJay (Klub)', minLevel = 2, base = vec3(128.4, -1283.2, 29.3), vehicle = nil,
        cmd = 'dj', blip = 136, special = 'dj'
    },
    lovac = {
        label = 'Lovac', minLevel = 2, base = vec3(-679.2, 5834.4, 17.3), vehicle = 'bodhi2',
        vehSpawn = vec4(-688.4, 5828.2, 17.3, 135.0), cmd = 'lov', blip = 141,
        task = { label = 'Prati divljač', duration = 6000, scenario = 'WORLD_HUMAN_BINOCULARS', needsVehicle = false, radius = 8.0,
            points = { vec3(-700.0, 5900.0, 20.0), vec3(-600.0, 5700.0, 30.0), vec3(-780.0, 5780.0, 20.0) } }
    },
    dostavljac = {
        label = 'Dostavljač robe', minLevel = 2, base = vec3(1198.4, -3114.2, 5.5), vehicle = 'mule',
        vehSpawn = vec4(1188.2, -3106.4, 5.5, 90.0), cmd = 'utovarirobu', blip = 477,
        task = { label = 'Utovari robu', duration = 5000, scenario = 'PROP_HUMAN_BUM_BIN', needsVehicle = true, radius = 7.0,
            points = { vec3(1180.0, -3120.0, 6.0), vec3(1210.0, -3090.0, 6.0) } }
    },

    -- LEVEL 3
    mehanicar = {
        label = 'Mehaničar', minLevel = 3, base = vec3(-347.2, -133.4, 39.0), vehicle = 'towtruck2',
        vehSpawn = vec4(-358.4, -124.2, 38.7, 70.0), cmd = 'npckvar', blip = 446, special = 'mehanicar'
    },
    slepa = {
        label = 'Vozač Šlepe', minLevel = 3, base = vec3(408.2, -1625.4, 29.3), vehicle = 'flatbed',
        vehSpawn = vec4(398.4, -1618.2, 29.3, 230.0), cmd = 'natovari', blip = 67, special = 'slepa'
    },
    hitna = {
        label = 'Bolničar (Hitna)', minLevel = 3, base = vec3(307.8, -595.4, 43.3), vehicle = 'ambulance',
        vehSpawn = vec4(294.2, -608.4, 43.3, 70.0), cmd = 'npcpoziv', blip = 61,
        task = { label = 'Pomoć pacijentu', duration = 6000, scenario = 'CODE_HUMAN_MEDIC_TEND_TO_DEAD', needsVehicle = true, radius = 9.0,
            points = { vec3(215.4, -810.2, 30.7), vec3(-60.0, -1000.0, 29.0), vec3(300.0, -200.0, 54.0), vec3(120.0, -1040.0, 29.3) } }
    },
    vatrogasac = {
        label = 'Vatrogasac', minLevel = 3, base = vec3(1193.4, -1474.2, 34.8), vehicle = 'firetruk',
        vehSpawn = vec4(1204.2, -1462.4, 34.8, 0.0), cmd = 'pozari', blip = 436,
        task = { label = 'Gasi požar', duration = 8000, scenario = nil, needsVehicle = true, radius = 10.0,
            points = { vec3(1000.0, -1500.0, 31.0), vec3(850.0, -1700.0, 30.0), vec3(1100.0, -1300.0, 34.0) } }
    },

    -- LEVEL 4
    zastitar = {
        label = 'Zaštitar', minLevel = 4, base = vec3(-1082.4, -248.2, 37.8), vehicle = 'fugitive',
        vehSpawn = vec4(-1074.2, -256.4, 37.8, 205.0), cmd = 'pratnja', blip = 487,
        task = { label = 'Isprati VIP osobu', duration = 3500, scenario = nil, needsVehicle = true, radius = 9.0,
            points = { vec3(-1037.0, -2737.0, 13.8), vec3(-75.0, -818.0, 30.0), vec3(425.0, -979.0, 30.0), vec3(235.0, 216.0, 106.0) } }
    },
    kamiondzija = {
        label = 'Kamiondžija', minLevel = 4, base = vec3(845.2, -2988.4, 5.9), vehicle = 'phantom',
        vehSpawn = vec4(832.4, -2976.2, 5.9, 270.0), cmd = 'tura', blip = 477,
        task = { label = 'Isporuči teret', duration = 4000, scenario = nil, needsVehicle = true, radius = 10.0,
            points = { vec3(1700.0, 4800.0, 42.0), vec3(1950.0, 3720.0, 32.0), vec3(-250.0, 6200.0, 31.0), vec3(590.0, 2750.0, 42.0) } }
    },
    bankar_transport = {
        label = 'Blindirani Transport', minLevel = 4, base = vec3(235.4, 216.8, 106.3), vehicle = 'stockade',
        vehSpawn = vec4(248.2, 206.4, 105.3, 160.0), cmd = 'bankar', blip = 67,
        task = { label = 'Dostavi novac', duration = 4500, scenario = nil, needsVehicle = true, radius = 9.0,
            points = { vec3(-1212.0, -330.0, 37.7), vec3(149.0, -1040.0, 29.3), vec3(-2962.0, 482.0, 15.3), vec3(1175.0, 2706.0, 38.1) } }
    },

    -- LEVEL 5
    pilot = {
        label = 'Pilot (Zračni prevoz)', minLevel = 5, base = vec3(-941.4, -2954.2, 13.9), vehicle = 'mammatus', vtype = 'plane',
        vehSpawn = vec4(-968.2, -2982.4, 13.9, 60.0), cmd = 'let', blip = 307,
        task = { label = 'Slijetanje na odredište', duration = 3000, scenario = nil, needsVehicle = true, radius = 60.0,
            points = { vec3(1750.0, 3250.0, 41.0), vec3(2140.0, 4800.0, 41.0), vec3(-2300.0, 3250.0, 33.0) } }
    }
}

-- Deponija za šlepu (/istovari mora biti u ovom krugu)
JobsConfig.ImpoundYard = { coords = vec3(409.0, -1623.0, 29.3), radius = 60.0 }

JobsConfig.IllegalJobs = {
    { id = 'dzeparos',     label = 'Džeparoš (/kradi)',             desc = 'NPC zadatak ili /kradi [ID] za 25% gotovine igrača (L5)' },
    { id = 'provalnik',    label = 'Provalnik (/provala)',          desc = 'Provale i posebna misija protiv baze suparničke ilegalne organizacije' },
    { id = 'obijac_auta',  label = 'Kradljivac vozila (/obijauto)',          desc = 'Krađa vozila i posebni otkup vozila suparničke ilegalne organizacije' },
    { id = 'diler_droge',  label = 'Ulični diler (/prodajdrogu)',        desc = 'Prodaja paketića na teritoriji tvoje bande' },
    { id = 'haker', label = 'Haker (/hakujatm)',  desc = 'ATM RP zadaci i posebna podrška kriminalnoj organizaciji u pljački banke' }
}

-- Vrtlar: zadani tereni (mogu se dodavati u igri: /vrtlar_dodaj [naziv] [radijus] kad stojiš na travi)
JobsConfig.Vrtlar = {
    CutRadius = 4.0,      -- koliko široko kosilica kosi (m)
    CellSize = 6.0,       -- veličina ćelije mreže za pokrivenost (m)
    TargetCoverage = 0.85,-- koliko terena mora biti pokošeno da se posao može predati
    RatePerM2 = 0.025,    -- $ po m² (množi se sa pokrivenošću)
    MinPay = 60, MaxPay = 900,
    MaxMowerSpeed = 7.0,  -- m/s, koristi se za serversku provjeru minimalnog vremena
    DefaultTerrains = {
        { name = 'Golf klub (veliki teren)', center = vec3(-1290.0, 50.0, 53.5), radius = 70.0 },
        { name = 'Kampus (srednji teren)',   center = vec3(-1640.0, 185.0, 61.5), radius = 40.0 },
        { name = 'Gradski park (mali teren)',center = vec3(195.0, -934.0, 30.7),  radius = 22.0 }
    }
}

-- Dogovorena ekonomija i flota. Parking slotovi zahtijevaju provjeru u igri.
JobsConfig.PersistentFleet = GetConvarInt('ub_jobs_fleet_layout_enabled',0)==1
JobsConfig.FleetEnabled = GetConvarInt('ub_jobs_fleet_enabled',0)==1
JobsConfig.RibarCapacity = 7
do local j=JobsConfig.List.farmer; j.minLevel=0; j.salary=34; j.cap=450; j.quitPaydays=3; j.fleetCount=9; j.vehicle='tractor2'; j.taskPay=45; j.tipChance=0; j.license=nil end
do local j=JobsConfig.List.cistac; j.minLevel=0; j.salary=38; j.cap=400; j.quitPaydays=4; j.fleetCount=0; j.vehicle=nil; j.taskPay=40; j.tipChance=5; j.license=nil end
do local j=JobsConfig.List.smecar; j.minLevel=1; j.salary=43; j.cap=500; j.quitPaydays=4; j.fleetCount=8; j.vehicle='trash'; j.taskPay=100; j.tipChance=5; j.license='cat_c' end
do local j=JobsConfig.List.vrtlar; j.minLevel=1; j.salary=41; j.cap=550; j.quitPaydays=5; j.fleetCount=8; j.vehicle='mower'; j.taskPay=110; j.tipChance=20; j.license=nil end
do local j=JobsConfig.List.skladistar; j.minLevel=2; j.salary=52; j.cap=600; j.quitPaydays=5; j.fleetCount=9; j.vehicle='forklift'; j.taskPay=60; j.tipChance=0; j.license=nil end
do local j=JobsConfig.List.dostavljac; j.minLevel=2; j.salary=47; j.cap=700; j.quitPaydays=5; j.fleetCount=9; j.vehicle='speedo'; j.taskPay=100; j.tipChance=25; j.license='cat_b' end
do local j=JobsConfig.List.gradjevinac; j.minLevel=3; j.salary=61; j.cap=750; j.quitPaydays=5; j.fleetCount=0; j.vehicle=nil; j.taskPay=75; j.tipChance=0; j.license=nil end
do local j=JobsConfig.List.mehanicar; j.minLevel=3; j.salary=49; j.cap=700; j.quitPaydays=6; j.fleetCount=8; j.vehicle='speedo'; j.taskPay=100; j.tipChance=30; j.license='cat_b' end
do local j=JobsConfig.List.rudar; j.minLevel=4; j.salary=67; j.cap=800; j.quitPaydays=6; j.fleetCount=7; j.vehicle='tipper'; j.taskPay=160; j.tipChance=0; j.license='cat_c' end
do local j=JobsConfig.List.ribar; j.minLevel=5; j.salary=72; j.cap=1000; j.quitPaydays=7; j.fleetCount=8; j.vehicle='dinghy'; j.taskPay=40; j.tipChance=0; j.license='boat' end
do local j=JobsConfig.List.slepa; j.minLevel=5; j.salary=69; j.cap=1100; j.quitPaydays=6; j.fleetCount=6; j.vehicle='flatbed'; j.taskPay=220; j.tipChance=25; j.license='cat_c' end
do local j=JobsConfig.List.postar; j.minLevel=6; j.salary=79; j.cap=1000; j.quitPaydays=7; j.fleetCount=7; j.vehicle='boxville2'; j.taskPay=50; j.tipChance=15; j.license='cat_b' end
do local j=JobsConfig.List.grobar; j.minLevel=6; j.salary=73; j.cap=1050; j.quitPaydays=7; j.fleetCount=5; j.vehicle='romero'; j.taskPay=210; j.tipChance=10; j.license='cat_b' end
do local j=JobsConfig.List.taxi; j.minLevel=7; j.salary=76; j.cap=1200; j.quitPaydays=6; j.fleetCount=10; j.vehicle='taxi'; j.taskPay=120; j.tipChance=35; j.license='cat_b' end
do local j=JobsConfig.List.bus; j.minLevel=8; j.salary=83; j.cap=1200; j.quitPaydays=8; j.fleetCount=6; j.vehicle='bus'; j.taskPay=240; j.tipChance=10; j.license='cat_c' end
do local j=JobsConfig.List.drvosjeca; j.minLevel=8; j.salary=81; j.cap=1350; j.quitPaydays=8; j.fleetCount=7; j.vehicle='bobcatxl'; j.taskPay=150; j.tipChance=0; j.license='cat_b' end
do local j=JobsConfig.List.lovac; j.minLevel=8; j.salary=67; j.cap=1500; j.quitPaydays=8; j.fleetCount=6; j.vehicle='bodhi2'; j.taskPay=100; j.tipChance=0; j.license='cat_b' end
do local j=JobsConfig.List.hitna; j.minLevel=9; j.salary=98; j.cap=1600; j.quitPaydays=10; j.fleetCount=7; j.vehicle='ambulance'; j.taskPay=200; j.tipChance=15; j.license='cat_c' end
do local j=JobsConfig.List.vatrogasac; j.minLevel=9; j.salary=101; j.cap=1450; j.quitPaydays=9; j.fleetCount=5; j.vehicle='firetruk'; j.taskPay=290; j.tipChance=0; j.license='cat_c' end
do local j=JobsConfig.List.zastitar; j.minLevel=10; j.salary=113; j.cap=1600; j.quitPaydays=10; j.fleetCount=6; j.vehicle='granger'; j.taskPay=200; j.tipChance=20; j.license='cat_b' end
do local j=JobsConfig.List.kamiondzija; j.minLevel=12; j.salary=106; j.cap=1850; j.quitPaydays=11; j.fleetCount=7; j.vehicle='packer'; j.taskPay=350; j.tipChance=0; j.license='cat_c' end
do local j=JobsConfig.List.bankar_transport; j.minLevel=14; j.salary=117; j.cap=1900; j.quitPaydays=12; j.fleetCount=5; j.vehicle='stockade'; j.taskPay=350; j.tipChance=0; j.license='cat_c' end
do local j=JobsConfig.List.deejay; j.minLevel=14; j.salary=129; j.cap=1950; j.quitPaydays=11; j.fleetCount=0; j.vehicle=nil; j.taskPay=390; j.tipChance=30; j.license=nil end
do local j=JobsConfig.List.pilot; j.minLevel=17; j.salary=147; j.cap=2000; j.quitPaydays=13; j.fleetCount=5; j.vehicle='cuban800'; j.taskPay=450; j.tipChance=15; j.license='flight' end
JobsConfig.FleetSlots = {} -- ručno potvrđeni vec4 slotovi imaju prednost
JobsConfig.IllegalLimits = { dzeparos={level=4,cap=2000}, provalnik={level=6,cap=2500}, obijac_auta={level=8,cap=3500}, diler_droge={level=6,cap=2500}, haker={level=10,cap=4000,count=2} }

-- F7: actual trailer contracts replace generic checkpoints.
JobsConfig.List.kamiondzija.task=nil

-- D7: authoritative category requirements
JobsConfig.List.farmer.licenses={'F'}; JobsConfig.List.farmer.license='F'; JobsConfig.List.farmer.requireCategoryB=nil
JobsConfig.List.smecar.licenses={'C'}; JobsConfig.List.smecar.license='C'; JobsConfig.List.smecar.requireCategoryB=nil
JobsConfig.List.dostavljac.licenses={'B'}; JobsConfig.List.dostavljac.license='B'; JobsConfig.List.dostavljac.requireCategoryB=nil
JobsConfig.List.mehanicar.licenses={'B'}; JobsConfig.List.mehanicar.license='B'; JobsConfig.List.mehanicar.requireCategoryB=nil
JobsConfig.List.rudar.licenses={'C'}; JobsConfig.List.rudar.license='C'; JobsConfig.List.rudar.requireCategoryB=nil
JobsConfig.List.ribar.licenses={'BOAT'}; JobsConfig.List.ribar.license='BOAT'; JobsConfig.List.ribar.requireCategoryB=nil
JobsConfig.List.slepa.licenses={'C'}; JobsConfig.List.slepa.license='C'; JobsConfig.List.slepa.requireCategoryB=nil
JobsConfig.List.postar.licenses={'B'}; JobsConfig.List.postar.license='B'; JobsConfig.List.postar.requireCategoryB=nil
JobsConfig.List.grobar.licenses={'B'}; JobsConfig.List.grobar.license='B'; JobsConfig.List.grobar.requireCategoryB=nil
JobsConfig.List.taxi.licenses={'B'}; JobsConfig.List.taxi.license='B'; JobsConfig.List.taxi.requireCategoryB=nil
JobsConfig.List.bus.licenses={'D'}; JobsConfig.List.bus.license='D'; JobsConfig.List.bus.requireCategoryB=nil
JobsConfig.List.drvosjeca.licenses={'B'}; JobsConfig.List.drvosjeca.license='B'; JobsConfig.List.drvosjeca.requireCategoryB=nil
JobsConfig.List.lovac.licenses={'B'}; JobsConfig.List.lovac.license='B'; JobsConfig.List.lovac.requireCategoryB=nil
JobsConfig.List.hitna.licenses={'C'}; JobsConfig.List.hitna.license='C'; JobsConfig.List.hitna.requireCategoryB=nil
JobsConfig.List.vatrogasac.licenses={'C'}; JobsConfig.List.vatrogasac.license='C'; JobsConfig.List.vatrogasac.requireCategoryB=nil
JobsConfig.List.zastitar.licenses={'B'}; JobsConfig.List.zastitar.license='B'; JobsConfig.List.zastitar.requireCategoryB=nil
JobsConfig.List.kamiondzija.licenses={'C','CE'}; JobsConfig.List.kamiondzija.license='C + CE'; JobsConfig.List.kamiondzija.requireCategoryB=nil
JobsConfig.List.bankar_transport.licenses={'C'}; JobsConfig.List.bankar_transport.license='C'; JobsConfig.List.bankar_transport.requireCategoryB=nil
JobsConfig.List.pilot.licenses={'FLIGHT'}; JobsConfig.List.pilot.license='FLIGHT'; JobsConfig.List.pilot.requireCategoryB=nil

-- E5.3: initial layout is deliberately opt-in; locations still require mapping verification.
JobsConfig.DraftFleet = GetConvarInt('ub_jobs_draft_slots',0)==1
if JobsConfig.DraftFleet then
 for key,j in pairs(JobsConfig.List) do
  if j.vehicle and j.vehSpawn and not JobsConfig.FleetSlots[key] then
   local p=j.vehSpawn; local heading=math.rad(p.w); local slots={}
   local spacing=(j.vtype=='plane' and 18) or (j.vtype=='boat' and 10) or 6.5
   for i=1,j.fleetCount do
    local x=((i-1)%3)*spacing; local y=math.floor((i-1)/3)*spacing*1.7
    slots[i]=vec4(p.x+math.cos(heading)*x-math.sin(heading)*y,p.y+math.sin(heading)*x+math.cos(heading)*y,p.z,p.w)
   end
   JobsConfig.FleetSlots[key]=slots
  end
 end
end
JobsConfig.LockedSpecialJobs={slepa=GetConvarInt('ub_police_tow_enabled',0)~=1,deejay=true}

-- G9: no generic checkpoint fallback for armored transport.
JobsConfig.LockedSpecialJobs.bankar_transport=GetConvarInt('ub_armored_enabled',0)~=1

-- H: route jobs use dedicated workflow (no generic checkpoint fallback).
JobsConfig.HJobs={cistac=true,farmer=true,smecar=true,skladistar=true,dostavljac=true,gradjevinac=true,rudar=true,ribar=true,postar=true,grobar=true,taxi=true,bus=true,lovac=true,hitna=true,vatrogasac=true,zastitar=true,pilot=true,deejay=true,slepa=true}
for key in pairs(JobsConfig.HJobs) do JobsConfig.List[key].task=nil end
local hOn=GetConvarInt('ub_civil_work_enabled',0)==1
for key in pairs(JobsConfig.HJobs) do
 if key=='slepa' then JobsConfig.LockedSpecialJobs[key]=not hOn and GetConvarInt('ub_police_tow_enabled',0)~=1
 else JobsConfig.LockedSpecialJobs[key]=not hOn end
end
JobsConfig.List.slepa.cmd='slep'

-- K3: canonical NPC call positions, overridden on server boot.
JobsConfig.MechanicPoints={
 vec4(-539.5,-886.7,25.1,180.0),vec4(285.6,-1269.5,29.2,90.0),
 vec4(823.0,-1053.4,27.8,0.0),vec4(-708.1,-918.5,19.0,90.0),
 vec4(1155.0,-323.9,69.2,100.0),vec4(1181.7,2654.6,37.8,0.0),
 -- K3.1: six more NPC dispatch positions (7–12), approximate until verified.
 vec4(-1176.9,-891.0,13.8,125.0),vec4(-293.9,-1008.9,30.4,340.0),
 vec4(1211.3,-470.2,66.2,165.0),vec4(-255.6,6233.4,31.5,45.0),
 vec4(1705.1,3761.7,34.4,35.0),vec4(-2508.8,2315.4,33.2,95.0)
}
