local ubDialog = UBUI or lib
local function notify(ok,msg) lib.notify({type=ok and 'success' or 'error',description=msg or 'Dokument nije važeći'}) end
local function menu()
 local options={}; for key,cfg in pairs(UBDocs.types) do local kind=key; options[#options+1]={title=cfg.label,description=('$%d / zamjena $%d'):format(cfg.first,cfg.replace),disabled=cfg.disabled==true,onSelect=function() local confirm=ubDialog.alertDialog({header=cfg.label,content='Potvrdi izdavanje ili zamjenu dokumenta. Cijena se naplaćuje iz banke.',cancel=true}); if confirm=='confirm' then local ok,msg=lib.callback.await('ub_documents:issue',false,kind); notify(ok,msg) end end} end
 ubDialog.registerContext({id='ub_docs',title='UnitedBalkan | Dokumenti',options=options}); ubDialog.showContext('ub_docs')
end
RegisterCommand('dokumenti',function() if #(GetEntityCoords(PlayerPedId())-UBDocs.coords)<=UBDocs.radius then menu() else lib.notify({description='Posjeti šalter dokumenata',type='error'}) end end,false)
CreateThread(function() local b=AddBlipForCoord(UBDocs.coords.x,UBDocs.coords.y,UBDocs.coords.z); SetBlipSprite(b,498); SetBlipAsShortRange(b,true); BeginTextCommandSetBlipName('STRING'); AddTextComponentString('Dokumenti'); EndTextCommandSetBlipName(b) end)
exports('useDocument',function(data,slot)
 local index=type(slot)=='table' and slot.slot or slot; if type(index)~='number' then return end
 local options={{title='Pogledaj dokument',onSelect=function() if not lib.callback.await('ub_documents:inspect',false,index) then notify(false) end end},{title='Pokaži najbližem igraču',onSelect=function() local closest=lib.getClosestPlayer(GetEntityCoords(PlayerPedId()),3.0,false); if not closest then return notify(false,'Nema igrača u blizini') end; if not lib.callback.await('ub_documents:inspect',false,index,GetPlayerServerId(closest)) then notify(false) end end}}
 ubDialog.registerContext({id='ub_doc_use',title='Dokument',options=options}); ubDialog.showContext('ub_doc_use')
end)
RegisterNetEvent('ub_documents:display',function(d) ubDialog.alertDialog({header=d.label,content=('**%s**\n\nIme: %s\n\nDatum rođenja: %s\n\n%s'):format(d.serial,d.name,d.birth,d.detail or ''),centered=true}) end)
