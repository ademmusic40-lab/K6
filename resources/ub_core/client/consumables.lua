-- Same UBUI context menu as the rest of UnitedBalkan. No custom inventory.
local C,U=UBConsumables,UBUI
local busy,last,sequence=false,0,0
local function say(message,kind)lib.notify({title='UnitedBalkan | Koristi',description=message,type=kind or 'error'})end
local function allowed()
 local s=LocalPlayer.state
 return s.isLoggedIn and not s.invBusy and not s.invOpen and not IsNuiFocused() and not IsEntityDead(PlayerPedId())
end
local function request(name,...)
 local ok,r=pcall(lib.callback.await,'ub_core:server:'..name,false,...)
 if not ok or type(r)~='table' or not r.ok then say(ok and type(r)=='table' and r.message or 'Inventar nije dostupan.');return end
 return r
end
local function use(row,generation)
 if busy or generation~=sequence or not allowed() then return say('Trenutno ne možeš koristiti predmet.')end
 busy=true
 local ok,err=pcall(function()
  if not request('consumableCheck',row.slot,row.name) or generation~=sequence or not allowed() then return end
  local items=exports.ox_inventory:GetPlayerItems()
  local matching
  if type(items)=='table'then for _,r in pairs(items)do
   if r.slot==row.slot and r.name==row.name and type(r.count)=='number' and r.count>=1 and not C.protected(r.metadata) then matching=true;break end
  end end
  if not matching then return say('Predmet je premješten ili potrošen.') end
  -- Documented native Ox use path: progress, animation, slot ownership, consumption.
  exports.ox_inventory:useSlot(row.slot)
 end)
 busy=false
 if not ok then say('Upotreba nije potvrđena. Provjeri inventar prije ponavljanja.')end
end
local function show()
 if busy or not allowed() then return say('Zatvori meni ili završi trenutnu radnju.')end
 local now=GetGameTimer()
 if last~=0 and now>=last and now-last<400 then return end
 last=now;busy=true
 local r=request('consumableList')
 busy=false
 if not r or not allowed() then return end
 sequence=sequence+1;local g=sequence;local root={}
 for _,cat in ipairs(C.categories)do
  local list,total={},0
  for _,row in ipairs(r.items or {})do
   if row.kind==cat.id then
    local x=row;total=total+x.count
    list[#list+1]={title=x.label..' ×'..x.count,description='Upotrijebi 1 • slot '..x.slot,onSelect=function()use(x,g)end}
   end
  end
  if #list>0 then
   local id='ub_consume_'..cat.id
   U.registerContext({id=id,title='UnitedBalkan | '..cat.label,menu='ub_consume_root',options=list})
   local desc=('%d komada u inventaru'):format(total)
   local u=r.usage;local l=u and u.limits
   if l and (cat.id=='food' or cat.id=='drink') then desc=desc..(' · %d/%d slotova'):format(u[cat.id],l[cat.id])
   elseif l and cat.id=='drugs' then desc=desc..(' · %d/%d g'):format(u.drugs,l.drugs)
   elseif l and cat.id=='medicine' then desc=desc..(' · Prva pomoć %d/%d'):format(u.firstaid,l.firstaid)end
   root[#root+1]={title=cat.label,description=desc,menu=id}
  end
 end
 if #root==0 then root[1]={title='Nemaš upotrebljivih predmeta.',description='Predmete možeš nabaviti u prodavnici ili drugim RP sistemima.',disabled=true}end
 U.registerContext({id='ub_consume_root',title='UnitedBalkan | Koristi',options=root})
 U.showContext('ub_consume_root')
end
RegisterCommand('koristi',show,false)
-- Local visual feedback only, server-triggered; stops on unload/death/restart.
local effect='DrugsMichaelAliensFight'
local effectId,active=0,false
local function stop()
 effectId=effectId+1
 if active then AnimpostfxStop(effect);active=false end
end
RegisterNetEvent('ub_core:client:rpConsumption',function(seconds)
 if source~=65535 or not LocalPlayer.state.isLoggedIn or IsEntityDead(PlayerPedId()) or type(seconds)~='number' or seconds<1 or seconds>30 then return end
 stop();active=true;local id=effectId
 AnimpostfxPlay(effect,0,true)
 CreateThread(function()
  local untilAt=GetGameTimer()+seconds*1000
  while effectId==id and GetGameTimer()<untilAt and LocalPlayer.state.isLoggedIn and not IsEntityDead(PlayerPedId())do Wait(250)end
  if effectId==id then stop() end
 end)
end)
RegisterNetEvent('QBCore:Client:OnPlayerUnload',function()sequence=sequence+1;busy=false;stop()end)
AddEventHandler('onResourceStop',function(r)if r==GetCurrentResourceName() then stop()end end)
