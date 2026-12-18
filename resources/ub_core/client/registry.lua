local ubDialog = UBUI or lib
RegisterCommand('registar',function()
    local r=lib.callback.await('ub_core:server:registry',false)
    if not r then return end
    local opts={}
    for _,v in ipairs(r.money or {}) do opts[#opts+1]={title=('%s $%s'):format(v.account,v.amount),description=v.reason} end
    for _,v in ipairs(r.vehicles or {}) do opts[#opts+1]={title=v.vehicle,description=v.plate,icon='car'} end
    for _,v in ipairs(r.properties or {}) do opts[#opts+1]={title=v.label,description=v.slot_cmd,icon='house'} end
    for _,v in ipairs(r.employment or {}) do opts[#opts+1]={title=v.action,icon='briefcase'} end
    if #opts==0 then opts[1]={title='Nema evidentiranih stavki'} end
    ubDialog.registerContext({id='ub_registry',title='UNITEDBALKAN | Registar',options=opts}); ubDialog.showContext('ub_registry')
end,false)
RegisterCommand('tutorial',function()
    local result=ubDialog.alertDialog({header='Dobrodošli u UnitedBalkan',content='Koristi /profil za lične podatke, /poslovi za zaposlenje i /registar za imovinu i transakcije. Payday se obračunava na puni sat. Poštuj RP pravila.',centered=true,cancel=true,labels={confirm='Završeno',cancel='Kasnije'}})
    if result=='confirm' then lib.callback.await('ub_core:server:completeTutorial',false) end
end,false)
