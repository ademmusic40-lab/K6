-- Pure projection of server-owned inventory slots. No SQL, client amounts, or writes.
local C=UBCarryConfig
UBCarryPolicy={}
local P=UBCarryPolicy
local function number(n)return type(n)=='number' and n==n and n>=0 and n<1000000000 end
function P.int(n,a,b)return number(n) and n%1==0 and n>=a and n<=b end
local function empty()return {food=0,drink=0,drugs=0,firstaid=0}end
local function equal(a,b,level)
 if a==b then return true end
 if type(a)~=type(b) or type(a)~='table' or level>=8 then return false end
 for k,v in pairs(a)do if not equal(v,b[k],level+1)then return false end end
 for k in pairs(b)do if a[k]==nil then return false end end
 return true
end
function P.equal(a,b)return equal(a or {},b or {},0)end
local function gram(row,definition)
 if type(definition)~='table' or not number(definition.weight) then return end
 local m=type(row.metadata)=='table' and row.metadata or {};local extra=m.weight or 0
 if not number(extra) then return end
 local unit=definition.weight+extra
 if number(row.unitWeight) then unit=math.max(unit,row.unitWeight)
 elseif number(row.weight) and P.int(row.count,1,1000000) then unit=math.max(unit,row.weight/row.count)end
 if unit<=0 then return end
 return unit
end
function P.copy(row,count,definition)
 if not row or not P.int(count,1,1000000)then return end
 local r={name=row.name,count=count,metadata=row.metadata or {},slot=row.slot}
 if C.kind(row.name)=='drugs' then
  r.unitWeight=gram(row,definition);if not r.unitWeight then return end
 end
 return r
end
function P.usage(items,lookup)
 local n=empty()
 if type(items)~='table'then return end
 for _,r in pairs(items)do
  if type(r)=='table' then
   local k=C.kind(r.name)
   if k then
    if not P.int(r.count,1,1000000)then return end
    if k=='food' or k=='drink'then n[k]=n[k]+1
    elseif k=='firstaid'then n[k]=n[k]+r.count
    else
     local w=gram(r,lookup(r.name));if not w then return end
     n[k]=n[k]+math.ceil(w*r.count)
    end
   end
  end
 end
 return n
end
local messages={food=('Najviše %d slotova hrane.'):format(C.limits.food),drink=('Najviše %d slotova pića.'):format(C.limits.drink),drugs=('Najviše %d g droge u ličnom inventaru.'):format(C.limits.drugs),firstaid=('Najviše %d kompleta prve pomoći.'):format(C.limits.firstaid)}
function P.increases(before,after)
 if not before or not after then return false end
 for k in pairs(C.limits)do if after[k]>before[k]then return true end end
 return false
end
function P.compare(before,after)
 if not before or not after then return false,'Stanje inventara nije potvrđeno.'end
 for _,k in ipairs({'food','drink','drugs','firstaid'})do
  -- Legacy excess: allow spending, moving out and non-worsening changes.
  if after[k]>C.limits[k] and after[k]>before[k]then return false,messages[k]end
 end
 return true
end
function P.clone(items)
 local t={}
 for k,r in pairs(items or {})do
  if type(r)=='table' and P.int(r.slot or k,1,1000000) and P.int(r.count,1,1000000)then t[r.slot or k]=r end
 end
 return t
end
-- Project a normal AddItem (or give/shop). No known stack = conservatively allocate a new slot.
function P.add(items,name,count,metadata,slot,lookup,incoming)
 local before=P.usage(items,lookup)
 if not before then return false,'Stanje inventara nije potvrđeno.'end
 local kind=C.kind(name);if not kind then return true end
 local def=lookup(name)
 if not def or not P.int(count,1,1000000)then return false,'Neispravan predmet.'end
 local t=P.clone(items);local base=incoming or {name=name,count=count,metadata=metadata or {}}
 local add=P.copy(base,count,def);if not add then return false,'Težina predmeta nije potvrđena.'end
 local target
 if slot then
  if not P.int(slot,1,1000000)then return false,'Neispravan slot.'end
  target=t[slot]
  if target and (target.name~=name or def.stack==false or not P.equal(target.metadata,metadata)) then return false,'Slot nije dostupan.'end
 elseif def.stack~=false then
  for i,r in pairs(t)do if r.name==name and P.equal(r.metadata,metadata) then slot=i;target=r;break end end
 end
 if target then
  local combined=P.copy(target,target.count+count,def);if not combined then return false,'Neispravan slot.'end
  if kind=='drugs' then combined.unitWeight=math.max(combined.unitWeight,add.unitWeight)end
  t[slot]=combined
 else
  -- Fake slot keys purely for projected category counts; physical space is Ox's concern.
  local units=def.stack==false and (kind=='food' or kind=='drink') and count or 1
  if units>1 then
   local after=P.usage(t,lookup);if not after then return false end
   after[kind]=after[kind]+units;local ok,msg=P.compare(before,after);return ok,msg,after,before
  end
  t[slot or -1]=add
 end
 local after=P.usage(t,lookup);local ok,msg=P.compare(before,after);return ok,msg,after,before
end
return P
