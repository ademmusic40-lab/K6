-- Server-only accounting API. No client events. Call only after verified settlement.
local income={vehicle_tax=true,property_tax=true,business_tax=true,private_vehicle_tax=true,fine=true,registration=true,license=true,state_sale=true}
local expense={police_pay=true,medical_pay=true,fire_pay=true,unemployment=true,maintenance=true,vehicle_buyback=true,vehicle_claim=true,property_buyback=true,business_buyback=true}
local essential={police_pay=true,medical_pay=true,fire_pay=true,unemployment=true}
local function valid(n) return type(n)=='number' and n==n and n%1==0 and n>0 and n<=100000000 end
local function tax(kind,price)
 if (UBK4Ready and not UBK4Ready()) or not valid(price) then return nil end
 local t=UBEconomyPolicy.taxes
 local rate=({vehicle=t.vehicle,property=t.property,business=UBEconomyPolicy.business.tax,privateVehicle=t.privateVehicle,salary=t.salary})[kind]
 if rate==nil then return nil end
 if kind=='vehicle' and price>150000 then rate=rate+t.luxury end
 return math.floor(price*rate+0.5)
end
exports('CalculateTax',tax)
local function post(category,n,ref,credit)
 local caller=GetInvokingResource() or GetCurrentResourceName()
 if not valid(n) or type(ref)~='string' or #ref<1 or #ref>80 or not ref:match('^[%w:_%-]+$') then return false end
 if not (credit and income[category] or not credit and expense[category]) then return false end
 ref=caller..':'..ref
 if #ref>120 then return false end
 if (category=='vehicle_buyback' or category=='vehicle_claim' or category=='property_buyback' or category=='business_buyback') and caller~='ub_vehicles' then return false end
 local delta=credit and n or -n
 local ok,err=pcall(function()
  MySQL.query.await('CALL ub_state_post(?,?,?,?,?)',{ref,category,delta,caller,not credit and essential[category]==true and UBEconomyPolicy.state.reserveFunding==true})
 end)
 if not ok then print('[ub_core treasury] '..tostring(err)); return false end
 local row=MySQL.single.await('SELECT category,amount FROM ub_state_ledger WHERE reference=?',{ref})
 return row~=nil and row.category==category and tonumber(row.amount)==delta
end
exports('RecordStateRevenue',function(category,n,ref) return post(category,n,ref,true) end)
exports('RecordStateExpense',function(category,n,ref) return post(category,n,ref,false) end)
exports('GetStateBudget',function() return MySQL.single.await('SELECT balance,reserve_total FROM ub_state_budget WHERE id=1') end)
exports('GetStateLedger',function() return MySQL.query.await('SELECT * FROM ub_state_ledger ORDER BY created_at DESC,reference DESC LIMIT 100') end)
