dofile('../ub_core/shared/business.lua');dofile('../ub_core/shared/job_companies.lua')
local config=UBJobCompanyConfig
assert(#config.rows==22 and config.byJob.cistac.level==14 and config.byJob.pilot.level==20 and config.byJob.drvosjeca.level==17)
assert(config.byJob.drvosjeca.cap==972 and config.byJob.taxi.cap==864)
assert(not config.byJob.hitna and not config.byJob.vatrogasac and not config.byJob.dzeparos)
local state={job='drvosjeca',label='Pilana',min_level=17,price=385000,share_percent=12,hourly_cap=972,enabled=1,revision=1}
local a={kind='property',slot_cmd='bizz',sub_type='work_drvosjeca',id=8,ub_business_revision=2,owner='owner'}
local function copy(t)local r={};for k,v in pairs(t)do r[k]=v end;return r end
local pending=true;local seen={}
MySQL={
 single={await=function(q,args)
  if q:find('ub_job_company_settings',1,true)then return args[1]=='drvosjeca'and copy(state)or nil end
  assert(args[1]==8 and args[2]==2 and args[3]=='owner');return {workers=2,tasks=3,workPay=450,income=54,taxes=3,pending=1}
 end},
 scalar={await=function(q,args)if q:find('status=\'pending\'',1,true)then return pending and 1 or nil end;return 54 end},
 query={await=function(q,args)
  seen[#seen+1]=q
  if q=='CALL ub_job_company_map(?,?,?,?,?)' then assert(args[1]=='drvosjeca');state.property_id=8;state.revision=state.revision+1
  elseif q=='CALL ub_job_company_configure(?,?,?,?,?,?,?)' then
   if args[2]==state.revision then state.min_level=args[3];state.price=args[4];state.share_percent=args[5];state.hourly_cap=args[6];state.enabled=args[7];state.revision=state.revision+1 end
  elseif q:find('SELECT * FROM ub_job_company_settings',1,true)then return {copy(state)}
  elseif q:find('FROM ub_job_company_work',1,true)then return {{id=1,amount=150,credited=18,tax=1,status='complete'}}
  elseif q=='CALL ub_job_company_settle(?,?)' then assert(args[1]==1 and args[2]==8)
  else error(q) end
  return {}
 end}
}
dofile('server/job_companies.lua')
assert(not UBJobCompany.map('hitna',0,0,0,0)and not UBJobCompany.map('drvosjeca',0,0,0/0,0))
assert(not UBJobCompany.mapped(a))
assert(UBJobCompany.map('drvosjeca',1,2,3,90) and UBJobCompany.mapped(a))
assert(not UBJobCompany.map('drvosjeca',1,2,3,90))
assert(UBJobCompany.list()[1].mapped and UBJobCompany.list()[1].defaults.share==12)
local d={revision=2,level=18,price=500000,share=15,cap=2000,enabled=true}
assert(UBJobCompany.configure('drvosjeca',d))
assert(not UBJobCompany.configure('drvosjeca',d)) -- stale revision
d.revision=3;d.share=31;assert(not UBJobCompany.configure('drvosjeca',d));d.share=15
d.level=13;assert(not UBJobCompany.configure('drvosjeca',d));d.level=18
d.cap=25001;assert(not UBJobCompany.configure('drvosjeca',d));d.cap=2000
d.enabled=false;assert(UBJobCompany.configure('drvosjeca',d))
-- restart module, DB settings survive
dofile('server/job_companies.lua')
local s=UBJobCompany.snapshot(a,'owner')
assert(s.share==15 and s.cap==2000 and not s.enabled and s.income==54 and s.pending==1 and s.currentHour==54)
assert(UBJobCompany.blocksSale(a));pending=false;assert(not UBJobCompany.blocksSale(a))
UBJobCompany.settle({id=1,property_id=8})
print('F6 job company mock: 22 defaults, one mapping, configuration bounds and revision, persistence, owner snapshot, pending transfer guard passed')
