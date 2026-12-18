local U=UBUI or lib
local function notify(r)
 lib.notify({title='UnitedBalkan | Kućni sef',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})
end
local busy=false
function OpenHouseSafeFullMenu(id,label)
 if busy then return end
 busy=true;local ok,data=pcall(lib.callback.await,'ub_properties:server:getHouseSafeData',false,id);busy=false
 if not ok or not data or not data.ok then return notify(ok and data or nil)end
 local function move(kind,action,value)
  if busy then return end
  busy=true;local success,r=pcall(lib.callback.await,'ub_properties:server:houseSafeMove',false,id,kind,action,value);busy=false;notify(success and r or nil)
 end
 local function value(kind,title,selfAmount,stored)
  return {title=title..' | '..stored,description='Kod tebe: '..selfAmount,disabled=kind=='cash' and data.pending,onSelect=function()
   local a=U.inputDialog(title,{{type='select',label='Radnja',required=true,options={{label='Ostavi u sef',value='deposit'},{label='Uzmi iz sefa',value='withdraw'}}},{type='number',label='Količina',min=1,max=1000000,required=true}})
   if a then if U.alertDialog({header='Potvrdi prijenos',content=tostring(a[2])..' | '..title,cancel=true})=='confirm'then move(kind,a[1],tonumber(a[2]))end end
  end}
 end
 local p=data.prop
 local rows={
  {title='Inventar nekretnine',description='100 slotova, bez posebnog limita droge u skladištu.',disabled=not data.stash,onSelect=function()
   local success,r=pcall(lib.callback.await,'ub_properties:server:houseStorageOpen',false,id);if not success or not r or not r.ok then notify(success and r or nil)end
  end},
  value('cash','Gotovina ($)',data.myCash,p.safe_cash or 0),
  value('gold','Zlato (g)',data.myGold,p.safe_gold or 0),
  value('diamonds','Dijamanti (karat)',data.myDiamonds,p.safe_diamonds or 0),
 }
 if data.pending then rows[#rows+1]={title='Gotovina čeka provjeru',description='Kontaktiraj administraciju; ne ponavljaj transakciju.',disabled=true}end
 for _,a in ipairs(data.myJewelry or {})do rows[#rows+1]={title='Ostavi: '..a.item_name,onSelect=function()move('jewelry','deposit',tonumber(a.id))end}end
 for _,a in ipairs(data.safeJewelry or {})do rows[#rows+1]={title='Uzmi: '..a.item_name,onSelect=function()move('jewelry','withdraw',tonumber(a.id))end}end
 U.registerContext({id='ub_estate_safe',title='SEF | '..(label or p.label or 'Nekretnina'),options=rows})
 U.showContext('ub_estate_safe')
end
