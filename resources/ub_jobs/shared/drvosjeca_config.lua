-- UnitedBalkan / Drvosjeca - zasebna, stvarna mehanika sjece.
-- Lokacije su okvirne i treba ih finalno potvrditi u igri komandom /koord.
DrvosjecaConfig = {
    base = vec3(-567.8, 5253.4, 70.5),
    -- Centar male sume je priblizno 450-550 m od baze (zavisno od odabrane tacke).
    forest = {
        vec4(-150.0, 5460.0, 32.0, 35.0),
        vec4(-168.0, 5478.0, 32.0, 110.0),
        vec4(-130.0, 5488.0, 32.0, 220.0),
        vec4(-190.0, 5450.0, 32.0, 300.0),
        vec4(-112.0, 5442.0, 32.0, 75.0),
        vec4(-205.0, 5495.0, 32.0, 160.0),
        vec4(-92.0, 5480.0, 32.0, 260.0),
        vec4(-145.0, 5510.0, 32.0, 15.0),
        -- K3.1: six additional editable tree slots (9–14).
        -- Approximate positions; confirm ground and free space in-game.
        vec4(-225.0, 5470.0, 32.0, 55.0),
        vec4(-175.0, 5520.0, 32.0, 145.0),
        vec4(-108.0, 5518.0, 32.0, 245.0),
        vec4(-70.0, 5457.0, 32.0, 325.0),
        vec4(-160.0, 5425.0, 32.0, 95.0),
        vec4(-215.0, 5428.0, 32.0, 185.0)
    },
    standingModel = `prop_tree_pine_01`,
    fallenModel = `prop_tree_fallen_pine_01`,
    chopSeconds = 30,
    loadSeconds = 20,
    respawnSeconds = 600,
    interactDistance = 3.0,
    vehicleDistance = 7.0,
    logItem = 'wood',
    logsPerTree = 3,
    maxLogs = 6,
    cargo = { model = `prop_log_01`, y = -1.35, z = 0.65, spacing = 0.42, layerHeight = 0.35, strapY = 0.55 }
}
