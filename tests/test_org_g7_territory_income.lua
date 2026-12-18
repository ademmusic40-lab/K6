-- Exercises actual scheduler with SQL fixture. Real trigger/transaction needs MariaDB test.
local thread
local now=10000
local flags={ub_crime_enabled=1,ub_crime_income_enabled=1}
local zones={
 [1]={id=1,income_epoch=1,next_income_at=now,owner=11,active=true},
 [2]={id=2,income_epoch=1,next_income_at=now+3600,owner=11,active=true},
 [3]={id=3,income_epoch=2,next_income_at=now-7200,owner=12,active=true},
 [4]={id=4,income_epoch=1,next_income_at=now,owner=13,active=false}
}
local credits={[11]=0,[12]=0,[13]=0}
local receipts,calls={},0
function GetConvarInt(k)return flags[k] or 0 end
function CreateThread(f)thread=f end
function Wait(ms)assert(ms==60000);coroutine.yield()end
MySQL={
 scalar={await=function(q)assert(q:find('ub_crime_income_settle',1,true));return 1 end},
 query={await=function(q,p)
  if q:find('SELECT id,income_epoch',1,true)then
   local rows={}
   for _,z in pairs(zones)do if z.active and z.owner and z.next_income_at<=now then rows[#rows+1]={id=z.id,income_epoch=z.income_epoch,next_income_at=z.next_income_at}end end
   return rows
  elseif q:find('CALL ub_crime_income_settle',1,true)then
   assert(#p==3);calls=calls+1;local z=zones[p[1]]
   if not z.active or z.income_epoch~=p[2] or z.next_income_at~=p[3] or z.next_income_at>now then return {}end
   local key=table.concat(p,':');assert(not receipts[key]);receipts[key]=250
   credits[z.owner]=credits[z.owner]+250;z.next_income_at=now+3600
   return {}
  else error(q)end
 end}
}
dofile('resources/ub_core/server/organization_crime_income.lua')
local function run(co)local ok,e=coroutine.resume(co);assert(ok,e)end
local co=coroutine.create(thread);run(co)
assert(credits[11]==250 and credits[12]==250 and credits[13]==0 and calls==2)
assert(zones[3].next_income_at==now+3600) -- two overdue hours do not backpay.
local restarted=coroutine.create(thread);run(restarted);assert(calls==2)
now=now+3599;run(restarted);assert(calls==2)
now=now+1;flags.ub_crime_income_enabled=0;run(restarted);assert(calls==2)
flags.ub_crime_income_enabled=1;run(restarted);assert(credits[11]==750 and credits[12]==500 and calls==5)
zones[1].owner=13;zones[1].income_epoch=2;zones[1].next_income_at=now+3600
run(restarted);assert(credits[13]==0)
flags.ub_crime_enabled=0;now=now+3600;run(restarted);assert(calls==5)
print('G7.0.1 actual scheduler mock: due-only calls, no client amount/recipient input, multiple territories, restart, missed-hours non-backfill, disabled payout and transfer clock')
