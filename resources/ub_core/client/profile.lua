local ubDialog = UBUI or lib
RegisterCommand(UBCoreConfig.ProfileCommand,function()
    local p=lib.callback.await('ub_core:server:getProfile',false)
    if not p then return lib.notify({title='Profil',description='Profil trenutno nije dostupan.',type='error'}) end
    local e=p.employment or {}
    local opts={
        {title=(p.firstName or '')..' '..(p.lastName or ''),description='Broj karaktera: '..tostring(p.profileId or p.citizenid),icon='id-card'},
        {title='Level '..p.level,description='Respekt: '..p.respect,icon='chart-line'},
        {title='Vrijeme igranja',description=('%dh %02dm'):format(math.floor(p.playSeconds/3600),math.floor(p.playSeconds/60)%60),icon='clock'},
        {title='Finansije',description=('Gotovina $%s | Banka $%s'):format(p.cash or 0,p.bank or 0),icon='wallet'},
        {title='Zaposlenje',description=('%s | Zarada $%s | Paydaya %s'):format(e.job or 'Nezaposlen',e.earnings or 0,e.paydays or 0),icon='briefcase'},
        {title='Dokumenti',description='Datum rođenja: '..tostring(p.birthdate or '-'),icon='address-card'}
    }
    ubDialog.registerContext({id='ub_character_profile',title='UNITEDBALKAN | Lični profil',options=opts})
    ubDialog.showContext('ub_character_profile')
end,false)
