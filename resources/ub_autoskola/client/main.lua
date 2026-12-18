local ubDialog = UBUI or lib
local coords=UBSchool.coords
local showing=false
local examOpen=false
local function openMenu()
    if IsNuiFocused() or examOpen then return end
    local status=lib.callback.await('ub_autoskola:server:getCatalog',false)
    if not status then return end
    local applications=lib.callback.await('ub_autoskola:server:applications',false)
    if not applications then return end
    local reserved={}
    for _,r in ipairs(applications) do reserved[r.category]=r.status end
    local opts={}
    for _,key in ipairs(UBSchool.order) do
        local category=key
        local c=UBSchool.categories[category]
        local s=status[category]
        local state=reserved[category]
        local booked=state=='reserved' or state=='theory_running'
        if s.owned and s.penalty and s.penalty.state=='suspended' then
            opts[#opts+1]={title=category..' | Suspendovana',description=('Preostalo paydaya: %d | Bodovi: %d'):format(s.penalty.remaining,s.penalty.points),disabled=true}
        elseif s.owned and s.penalty and s.penalty.state=='retake' then
            opts[#opts+1]={title=category..' | Ponovni praktični ispit',description='Suspenzija istekla; dozvola još ne važi.',disabled=not UBPractical[category].enabled,onSelect=function() UBStartPractical(category) end}
        elseif s.owned then
            opts[#opts+1]={title=category..' | Položeno',description='Kazneni bodovi: '..(s.penalty and s.penalty.points or 0),disabled=true}
        elseif state=='theory_passed' then
            opts[#opts+1]={title=category..' | Teorija položena',description='Praktični ispit | naplata s banke',disabled=not UBPractical[category].enabled,onSelect=function() UBStartPractical(category) end}
        else
        opts[#opts+1]={title=category..' | '..c.label,description=('$%d | Level %d | %s'):format(c.price,c.level,booked and 'Prijavljen — započni teoriju' or s.reason),icon=booked and 'clipboard-check' or (s.owned and 'check' or 'id-card'),disabled=not booked and not s.eligible,onSelect=function()
            if booked then
                if IsNuiFocused() then return end
                local exam,msg=lib.callback.await('ub_autoskola:server:startTheory',false,category)
                if not exam then lib.notify({description=msg or 'Greška',type='error'}); return end
                examOpen=true; SetNuiFocus(true,true); SendNUIMessage({action='open',exam=exam}); return
            end
            local answer=ubDialog.alertDialog({header=booked and 'Otkaži prijavu?' or 'Besplatna prijava',content=booked and 'Otkazivanje rezervacije.' or ('Kategorija '..category..' | buduća cijena $'..c.price..'. Trenutno nema naplate.'),cancel=true})
            if answer~='confirm' then return end
            local ok,msg
            if booked then ok=lib.callback.await('ub_autoskola:server:cancel',false,category); msg=ok and 'Prijava otkazana' or 'Otkazivanje nije uspjelo'
            else ok,msg=lib.callback.await('ub_autoskola:server:reserve',false,category) end
            lib.notify({description=msg or 'Greška',type=ok and 'success' or 'error'})
            openMenu()
        end}
        end
    end
    opts[#opts+1]={title='Prijave su besplatne',description='Teorija je besplatna u razvojnoj verziji.',disabled=true}
    ubDialog.registerContext({id='ub_autoskola_menu',title='UnitedBalkan | Autoškola',options=opts})
    ubDialog.showContext('ub_autoskola_menu')
end
CreateThread(function()
    local b=AddBlipForCoord(coords.x,coords.y,coords.z)
    SetBlipSprite(b,498) SetBlipScale(b,0.8) SetBlipColour(b,5) SetBlipAsShortRange(b,true)
    BeginTextCommandSetBlipName('STRING') AddTextComponentString('Autoškola i dozvole') EndTextCommandSetBlipName(b)
    while true do
        local d=#(GetEntityCoords(PlayerPedId())-coords)
        if d<12 then DrawMarker(27,coords.x,coords.y,coords.z-0.95,0,0,0,0,0,0,1.4,1.4,1.0,255,215,0,180,false,true,2,false,nil,nil,false) end
        if d<1.8 then
            if not showing then lib.showTextUI('[E] Autoškola') showing=true end
            if not examOpen and not UBPracticalActive and IsControlJustReleased(0,38) then openMenu() end
        elseif showing then lib.hideTextUI() showing=false end
        Wait(d<12 and 0 or 500)
    end
end)
AddEventHandler('onResourceStop',function(name) if name==GetCurrentResourceName() and showing then lib.hideTextUI() end end)

local instructor
CreateThread(function()
    local model=joaat(UBSchool.registration.instructor)
    if not IsModelInCdimage(model) or not IsModelValid(model) then return end
    RequestModel(model)
    local deadline=GetGameTimer()+5000
    while not HasModelLoaded(model) and GetGameTimer()<deadline do Wait(50) end
    if not HasModelLoaded(model) then return end
    instructor=CreatePed(4,model,coords.x+1.0,coords.y,coords.z-1.0,UBSchool.registration.heading,false,false)
    SetEntityInvincible(instructor,true)
    FreezeEntityPosition(instructor,true)
    SetBlockingOfNonTemporaryEvents(instructor,true)
    SetModelAsNoLongerNeeded(model)
end)
AddEventHandler('onResourceStop',function(name)
    if name==GetCurrentResourceName() and instructor and DoesEntityExist(instructor) then DeleteEntity(instructor) end
end)

RegisterNUICallback('submit',function(data,cb)
    if not examOpen then cb({error='Nema ispita'}); return end
    local result,msg=lib.callback.await('ub_autoskola:server:submitTheory',false,data.answers or {})
    examOpen=false; SetNuiFocus(false,false)
    cb(result or {error=msg or 'Ispit istekao'})
    lib.notify({description=result and (('Rezultat: %d/10 — %s'):format(result.score,result.passed and 'Položeno' or 'Nije položeno')) or (msg or 'Ispit istekao'),type=result and result.passed and 'success' or 'error'})
end)
AddEventHandler('onResourceStop',function(name) if name==GetCurrentResourceName() and examOpen then SetNuiFocus(false,false) end end)
