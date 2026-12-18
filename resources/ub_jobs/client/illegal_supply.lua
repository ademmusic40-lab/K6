-- G8.4 shared UBUI. All packets are fictional in-game inventory items.
local C,U=UBIllegalJobs,UBUI
local busy=false
local function api(n,d)return lib.callback.await('ub_jobs:server:'..n,false,d)end
local function say(r)lib.notify({title='UnitedBalkan | Nabavka',description=r and r.message or 'Radnja nije potvrđena.',type=r and r.ok and 'success' or 'error'})end
local function opt(t,d,f)return {title=t,description=d,onSelect=f}end
local function menu(id,t,rows)U.registerContext({id=id,title='UnitedBalkan | '..t,options=rows});U.showContext(id)end
local function confirm(t,d)return U.alertDialog({header=t,content=d,cancel=true,labels={confirm='Potvrdi',cancel='Odustani'}})=='confirm'end
local function supplier()
 local r=api('supplyView');if not r or not r.ok then say(r);return end
 local rows={}
 for _,s in ipairs(r.rows or {})do
  rows[#rows+1]=opt(s.label,('$%d po RP paketu | preostalo %d/15'):format(s.unit_price,r.remaining),function()
   menu('ub_supply_choice',s.label,{
    opt('GPS',nil,function()SetNewWaypoint(s.x,s.y)end),
    opt('Nabavi pakete','Dođi pješke na lokaciju.',function()
     if busy or r.remaining<=0 then return end
     local a=U.inputDialog('Količina',{{type='number',label='Broj RP paketa',min=1,max=math.min(5,r.remaining),default=1,required=true}})
     local n=a and tonumber(a[1]);if not n or n<1 or n>5 or n%1~=0 then return end
     if not confirm('Nabavka',('Plati $%d gotovinom?'):format(s.unit_price*n))then return end
     busy=true;local p=api('supplyStart',{id=s.id,qty=n})
     if p and p.ok then
      local done=lib.progressBar({duration=p.duration,label='RP nabavka',canCancel=true,useWhileDead=false,disable={move=true,car=true,combat=true}})
      p=api(done and 'supplyFinish' or 'supplyCancel')
     end;say(p);busy=false
    end),opt('Nazad',nil,supplier)})
  end)
 end
 if #rows==0 then rows[1]=opt('Nema aktivnog dobavljača na tvojoj teritoriji',nil,nil)end
 menu('ub_supply','Nabavka RP robe',rows)
end
RegisterCommand('nabavidrogu',supplier,false)
local function admin()
 local r=api('supplyMapList');if not r or not r.ok then say(r);return end
 local function write(d)say(api('supplyMapWrite',d));admin()end
 local rows={opt('Mapiraj dobavljača','Nova lokacija neaktivna.',function()
  local items={};for k in pairs(C.drugs)do items[#items+1]={label=k,value=k}end;table.sort(items,function(a,b)return a.label<b.label end)
  local a=U.inputDialog('RP dobavljač',{{type='input',label='Naziv',min=3,max=80,required=true},{type='select',label='Postojeći RP predmet',options=items,required=true},{type='number',label='Cijena po paketu',min=1,max=99,default=55,required=true}})
  if a and confirm('Mapiranje','Sačuvaj trenutnu lokaciju?')then write({action='create',label=a[1],item=a[2],price=tonumber(a[3])})else admin()end
 end)}
 for _,z in ipairs(r.rows or {})do rows[#rows+1]=opt(z.label,('$%d | %s'):format(z.unit_price,tonumber(z.enabled)==1 and 'Aktivna' or 'Neaktivna'),function()
  menu('ub_supply_map_detail',z.label,{opt('GPS',nil,function()SetNewWaypoint(z.x,z.y)end),opt(tonumber(z.enabled)==1 and 'Deaktiviraj' or 'Aktiviraj',nil,function()if confirm('Potvrda','Lokacija provjerena u igri?')then write({action='enabled',id=z.id,revision=z.revision,enabled=tonumber(z.enabled)==1 and 0 or 1})end end),opt('Nazad',nil,admin)})
 end)end
 menu('ub_supply_map','RP dobavljači',rows)
end
RegisterCommand('dilerkonfig',admin,false)
