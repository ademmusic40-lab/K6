GangStyles = {
    grove      = { label = 'Grove Street Families', blipColor = 2,  rgb = { 35, 165, 65 },   vehPrimary = 53, vehSecondary = 53 },
    ballas     = { label = 'Ballas',                blipColor = 27, rgb = { 145, 50, 210 },  vehPrimary = 145, vehSecondary = 145 },
    vagos      = { label = 'Los Santos Vagos',      blipColor = 5,  rgb = { 240, 200, 30 },  vehPrimary = 88, vehSecondary = 88 },
    lcn        = { label = 'La Cosa Nostra',        blipColor = 3,  rgb = { 35, 115, 220 },  vehPrimary = 64, vehSecondary = 64 },
    ndrangheta = { label = "'Ndrangheta",           blipColor = 1,  rgb = { 215, 35, 35 },   vehPrimary = 27, vehSecondary = 27 },
    none       = { label = 'Slobodna teritorija',   blipColor = 0,  rgb = { 200, 200, 200 }, vehPrimary = 111, vehSecondary = 111 }
}

TurfConfig = {
    DurationSeconds = 900,
    MaxAttacksPerPayday = 3,
    AllowedWeapons = {
        [GetHashKey('WEAPON_UNARMED')] = true,
        [GetHashKey('WEAPON_KNIFE')] = true,
        [GetHashKey('WEAPON_BAT')] = true,
        [GetHashKey('WEAPON_PISTOL')] = true,
        [GetHashKey('WEAPON_COMBATPISTOL')] = true,
        [GetHashKey('WEAPON_PISTOL50')] = true,
        [GetHashKey('WEAPON_MICROSMG')] = true,
        [GetHashKey('WEAPON_SMG')] = true,
        [GetHashKey('WEAPON_ASSAULTRIFLE')] = true,
        [GetHashKey('WEAPON_CARBINERIFLE')] = true,
        [GetHashKey('WEAPON_PUMPSHOTGUN')] = true
    }
}

ArmoryConfig = {
    WithdrawCooldown = 450,
    SmugglePickup = vec3(1388.4, 3604.2, 38.9),
    GangArmories = {
        grove      = vec3(106.8, -1942.5, 20.8),
        ballas     = vec3(88.4, -1966.2, 20.7),
        vagos      = vec3(335.1, -2039.8, 21.1),
        lcn        = vec3(-810.2, 178.9, 72.1),
        ndrangheta = vec3(-1522.8, 83.4, 56.5)
    },
    WeaponPrices = {
        { weapon = 'WEAPON_PISTOL',       label = 'Pištolj 9mm',  price = 350 },
        { weapon = 'WEAPON_MICROSMG',     label = 'Micro SMG',    price = 650 },
        { weapon = 'WEAPON_ASSAULTRIFLE', label = 'AK-47',        price = 1100 },
        { weapon = 'WEAPON_PUMPSHOTGUN',  label = 'Sačmara',      price = 850 }
    }
}