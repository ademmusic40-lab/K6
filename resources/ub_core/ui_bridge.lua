-- F8 client-only compatibility bridge. Existing callbacks remain in the owning resource.
-- No server events, prices or permissions are changed.
UBUI={}
local contexts,pending={},{}
local serial=0
local owner=GetCurrentResourceName()
AddEventHandler('ub_core:client:dialogResult',function(resource,id,result)
 if resource==owner and pending[id] then pending[id]:resolve(result or {action='cancel'});pending[id]=nil end
end)
local function open(data)
 serial=serial+1;local id=owner..':'..serial
 local p=promise.new();pending[id]=p
 local ok,shown=pcall(function()return exports.ub_core:OpenUBDialog(owner,id,data)end)
 if not ok or not shown then pending[id]=nil;return nil end
 local result=Citizen.Await(p);pending[id]=nil;return result
end
function UBUI.registerContext(def)
 if type(def)=='table' and type(def.id)=='string' then contexts[def.id]=def end
end
function UBUI.showContext(id)
 local def=contexts[id];if not def then return end
 CreateThread(function()
  local rows,options={},{}
  for key,o in pairs(def.options or {}) do
   if type(o)=='string' then o={title=o} end
   if type(o)=='table' then
    options[#options+1]={sort=key,option=o}
   end
  end
  table.sort(options,function(a,b)if type(a.sort)==type(b.sort) then return a.sort<b.sort end;return tostring(a.sort)<tostring(b.sort)end)
  for i,r in ipairs(options) do
   local o=r.option
   rows[i]={title=o.title or tostring(r.sort),description=o.description,progress=o.progress,
    disabled=o.disabled==true or o.readOnly==true or not(o.onSelect or o.event or o.serverEvent or o.menu)}
  end
  local result=open({kind='context',title=def.title or 'UnitedBalkan',rows=rows,back=def.menu~=nil,canClose=def.canClose~=false})
  if not result then return end
  if result.action=='back' and def.menu then if def.onBack then def.onBack() end;return UBUI.showContext(def.menu) end
  if result.action~='select' then if def.onExit then def.onExit() end;return end
  local i=tonumber(result.index);local selected=i and options[i] and options[i].option
  if not selected or rows[i].disabled then return end
  if selected.menu then return UBUI.showContext(selected.menu) end
  if selected.onSelect then selected.onSelect(selected.args)
  elseif selected.event then TriggerEvent(selected.event,selected.args)
  elseif selected.serverEvent then TriggerServerEvent(selected.serverEvent,selected.args) end
 end)
end
function UBUI.inputDialog(title,rows,options)
 local fields={}
 for i,r in ipairs(rows or {}) do
  fields[i]={type=r.type or 'input',label=r.label or '',description=r.description,placeholder=r.placeholder,required=r.required==true,
   default=r.default,min=r.min,max=r.max,step=r.step,options=r.options,password=r.password==true}
 end
 local result=open({kind='input',title=title,fields=fields,canClose=not options or options.allowCancel~=false})
 if not result or result.action~='submit' or type(result.values)~='table' then return nil end
 local values={}
 for i,r in ipairs(fields) do
  local v=result.values[i]
  if r.type=='number' or r.type=='slider' then
   v=tonumber(v);if v and (v~=v or v==math.huge or v==-math.huge or r.min and v<r.min or r.max and v>r.max) then return nil end
  elseif r.type=='select' then
   local k=tonumber(v);local choice=k and r.options and r.options[k];v=choice and choice.value or nil
  elseif r.type=='checkbox' then v=v==true
  else
   if type(v)~='string' then v=nil end
   if v and ((r.min and #v<r.min) or (r.max and #v>r.max)) then return nil end
  end
  if r.required and (v==nil or v=='') then return nil end
  values[i]=v
 end
 return values
end
function UBUI.alertDialog(data)
 local result=open({kind='alert',title=data.header or 'UnitedBalkan',content=data.content or '',cancel=data.cancel==true,labels=data.labels,canClose=true})
 return result and result.action=='confirm' and 'confirm' or 'cancel'
end
