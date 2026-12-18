-- No client event or payout export. SQL decides recipient, eligibility, time and random amount.
local ready=false
local function enabled()return ready and GetConvarInt('ub_crime_enabled',0)==1 and GetConvarInt('ub_crime_income_enabled',0)==1 end
local function settleDue()
 if not enabled() then return end
 local rows=MySQL.query.await([[SELECT id,income_epoch,next_income_at FROM ub_crime_zones WHERE enabled=1 AND owner_org IS NOT NULL AND next_income_at<=UNIX_TIMESTAMP() ORDER BY next_income_at,id LIMIT 40]])
 if type(rows)~='table' then return end
 for _,r in ipairs(rows)do
  if not enabled() then return end
  local success,err=pcall(MySQL.query.await,'CALL ub_crime_income_settle(?,?,?)',{r.id,r.income_epoch,r.next_income_at})
  if not success then print('[UB G7 territory income] '..tostring(err)) end
 end
end
CreateThread(function()
 local success,result=pcall(MySQL.scalar.await,[[SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='ub_crime_income_settle']])
 ready=success and tonumber(result)==1
 if not ready then print('[UB G7 territory income] Migration 52 missing; payments disabled.')end
 -- SQL persisted eligibility prevents duplicate payouts following a process restart.
 while true do
  local success,err=pcall(settleDue)
  if not success then print('[UB G7 territory income] Scan failed: '..tostring(err))end
  Wait(60000)
 end
end)
