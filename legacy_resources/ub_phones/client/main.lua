RegisterCommand('mobitel', function()
    lib.registerContext({
        id = 'ub_phone_main',
        title = '📱 United Balkan Mobitel',
        options = {
            {
                title = '✉️ Pošalji SMS poruku (2 kredita)',
                icon = 'message',
                onSelect = function()
                    local inp = lib.inputDialog('Pošalji SMS', {
                        { type = 'number', label = 'ID primaoca', min = 1, required = true },
                        { type = 'input', label = 'Tekst poruke', required = true }
                    })
                    if inp then TriggerServerEvent('ub_phones:server:sendSms', inp[1], inp[2]) end
                end
            },
            { title = '🚓 Pozovi MUP (122)', icon = 'shield', onSelect = function() TriggerServerEvent('ub_phones:server:callService', 'mup', GetEntityCoords(PlayerPedId())) end },
            { title = '🚑 Pozovi Hitnu Pomoć (124)', icon = 'truck-medical', onSelect = function() TriggerServerEvent('ub_phones:server:callService', 'hitna', GetEntityCoords(PlayerPedId())) end },
            { title = '🔧 Pozovi Mehaničara / Šlepu', icon = 'wrench', onSelect = function() TriggerServerEvent('ub_phones:server:callService', 'mehanicar', GetEntityCoords(PlayerPedId())) end },
            { title = '🚕 Pozovi Taksi', icon = 'taxi', onSelect = function() TriggerServerEvent('ub_phones:server:callService', 'taxi', GetEntityCoords(PlayerPedId())) end }
        }
    })
    lib.showContext('ub_phone_main')
end, false)

RegisterKeyMapping('mobitel', 'Otvori Mobitel', 'keyboard', 'M')