-- F8: one overlay owner; no cross-resource callbacks stored in the central renderer.
local active
local allowed={ub_core=true,ub_autoskola=true,ub_documents=true,ub_jobs=true,ub_properties=true,ub_vehicles=true,ub_vip=true,ub_hud=true,ub_banking=true}
local function finish(result)
 local a=active;if not a then return end
 active=nil
 SendNUIMessage({action='ubDialogClose',id=a.id});SetNuiFocus(false,false)
 TriggerEvent('ub_core:client:dialogResult',a.owner,a.id,result)
end
exports('OpenUBDialog',function(owner,id,data)
 local invoking=GetInvokingResource()
 if not allowed[owner] or invoking and invoking~=owner or type(id)~='string' or #id>100 or type(data)~='table' then return false end
 if active or IsNuiFocused() then
  lib.notify({title='UnitedBalkan',description='Zatvori trenutno otvoreni meni.',type='inform'});return false
 end
 active={owner=owner,id=id,kind=data.kind,canClose=data.canClose~=false}
 SetNuiFocus(true,true);SendNUIMessage({action='ubDialogOpen',id=id,data=data})
 return true
end)
RegisterNUICallback('ubDialogResult',function(d,cb)
 cb({ok=true})
 if not active or not d or d.id~=active.id or type(d.action)~='string' then return end
 local action=d.action
 if action=='cancel' and not active.canClose then return end
 if active.kind=='context' and (action=='select' or action=='back' or action=='cancel')
 or active.kind=='input' and (action=='submit' or action=='cancel')
 or active.kind=='alert' and (action=='confirm' or action=='cancel') then finish(d) end
end)
AddEventHandler('onClientResourceStop',function(name)
 if active and (name==active.owner or name==GetCurrentResourceName()) then finish({action='cancel'}) end
end)
