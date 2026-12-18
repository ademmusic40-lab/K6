-- F6 SQL-backed administration and passive worker commissions.
UBJobCompany={}
local cfg=UBJobCompanyConfig
function UBJobCompany.settings(job)
 return MySQL.single.await('SELECT * FROM ub_job_company_settings WHERE job=?',{job})
end
function UBJobCompany.mapped(a)
 local def=cfg.byType[a.sub_type];if not def then return false end
 local s=UBJobCompany.settings(def.job)
 return s and tonumber(s.property_id)==tonumber(a.id)
end
function UBJobCompany.blocksSale(a)
 return cfg.is(a) and MySQL.scalar.await("SELECT id FROM ub_job_company_work WHERE property_id=? AND status='pending' LIMIT 1",{a.id})~=nil or false
end
function UBJobCompany.list()
 local rows=MySQL.query.await('SELECT * FROM ub_job_company_settings ORDER BY min_level,price,job') or {}
 for _,r in ipairs(rows) do
  local d=cfg.byJob[r.job];r.defaults=d and {level=d.level,price=d.price,share=d.share,cap=d.cap,enabled=true} or nil
  r.enabled=tonumber(r.enabled)==1;r.mapped=r.property_id~=nil
 end
 return rows
end
function UBJobCompany.configure(job,data)
 if not cfg.byJob[job] or not cfg.valid(data) or not UBBusiness.validInt(data.revision,1,9007199254740991) then return false end
 local before=UBJobCompany.settings(job)
 if not before or tonumber(before.revision)~=data.revision then return false end
 MySQL.query.await('CALL ub_job_company_configure(?,?,?,?,?,?,?)',{job,data.revision,data.level,data.price,data.share,data.cap,data.enabled and 1 or 0})
 local r=UBJobCompany.settings(job)
 return r and tonumber(r.revision)==data.revision+1 and tonumber(r.min_level)==data.level and tonumber(r.price)==data.price
  and tonumber(r.share_percent)==data.share and tonumber(r.hourly_cap)==data.cap and (tonumber(r.enabled)==1)==data.enabled or false
end
function UBJobCompany.map(job,x,y,z,h)
 if not cfg.byJob[job] or type(x)~='number' or type(y)~='number' or type(z)~='number' or type(h)~='number'
 or x~=x or y~=y or z~=z or h~=h or math.abs(x)>10000 or math.abs(y)>10000 or z< -200 or z>1500 or h<0 or h>360 then return false end
 local b=UBJobCompany.settings(job);if not b or b.property_id then return false end
 MySQL.query.await('CALL ub_job_company_map(?,?,?,?,?)',{job,x,y,z,h})
 local r=UBJobCompany.settings(job)
 return r and r.property_id~=nil or false
end
function UBJobCompany.public(a)
 local def=cfg.byType[a.sub_type];if not def then return end
 local s=UBJobCompany.settings(def.job)
 if not s or tonumber(s.property_id)~=tonumber(a.id) then return end
 return {job=def.job,share=tonumber(s.share_percent),cap=tonumber(s.hourly_cap),enabled=tonumber(s.enabled)==1}
end
function UBJobCompany.snapshot(a,cid)
 local public=UBJobCompany.public(a);if not public then return nil end
 local args={a.id,a.ub_business_revision,cid}
 local stats=MySQL.single.await([[SELECT COUNT(DISTINCT worker) AS workers,COUNT(*) AS tasks,COALESCE(SUM(amount),0) AS workPay,
 COALESCE(SUM(credited),0) AS income,COALESCE(SUM(tax),0) AS taxes,COALESCE(SUM(status='pending'),0) AS pending
 FROM ub_job_company_work WHERE property_id=? AND ownership_revision=? AND owner=?]],args) or {}
 public.workers=tonumber(stats.workers) or 0;public.tasks=tonumber(stats.tasks) or 0;public.workPay=tonumber(stats.workPay) or 0
 public.income=tonumber(stats.income) or 0;public.taxes=tonumber(stats.taxes) or 0;public.pending=tonumber(stats.pending) or 0
 public.currentHour=tonumber(MySQL.scalar.await([[SELECT COALESCE(SUM(credited),0) FROM ub_job_company_work
 WHERE property_id=? AND hour_id=FLOOR(UNIX_TIMESTAMP()/3600) AND status='complete']],{a.id})) or 0
 public.rows=MySQL.query.await([[SELECT id,amount,credited,tax,status,created_at FROM ub_job_company_work
 WHERE property_id=? AND ownership_revision=? AND owner=? ORDER BY id DESC LIMIT 20]],args) or {}
 return public
end
function UBJobCompany.pendingBatch(cursor)
 -- Bounded page of oldest events per company; blocked companies cannot starve others.
 return MySQL.query.await([[SELECT w.id,w.property_id FROM ub_job_company_work w
 JOIN (SELECT id,ROW_NUMBER() OVER(PARTITION BY property_id ORDER BY id) AS rn FROM ub_job_company_work WHERE status='pending') q ON q.id=w.id AND q.rn<=20
 WHERE w.id>? ORDER BY w.id LIMIT 50]],{cursor}) or {}
end
function UBJobCompany.settle(row)
 MySQL.query.await('CALL ub_job_company_settle(?,?)',{row.id,row.property_id})
end
