-- F6: initial settings and reset defaults. Live overrides in ub_job_company_settings.
-- Columns: job key, company name, owner level, state sale price, normal worker cap.
UBJobCompanyConfig={
 rows={
  {'cistac','United Clean',14,100000,400},
  {'farmer','United Agro',14,115000,450},
  {'smecar','Eko Balkan',14,130000,500},
  {'vrtlar','Green Balkan',14,145000,550},
  {'skladistar','United Warehouse',15,165000,600},
  {'dostavljac','Balkan Express',15,185000,700},
  {'mehanicar','Auto Assist',15,195000,700},
  {'gradjevinac','Balkan Gradnja',15,210000,750},
  {'rudar','Balkan Mining',16,235000,800},
  {'ribar','Adriatic Fish',16,260000,1000},
  {'postar','Balkan Pošta',16,275000,1000},
  {'grobar','Memorijal',16,285000,1050},
  {'slepa','United Towing',17,310000,1100},
  {'taxi','UnitedTaxi',17,340000,1200},
  {'bus','Balkan Bus',17,350000,1200},
  {'drvosjeca','Pilana',17,385000,1350},
  {'lovac','Balkan Lov',18,420000,1500},
  {'zastitar','United Security',18,465000,1600},
  {'kamiondzija','Balkan Logistics',19,550000,1850},
  {'bankar_transport','United Secure Transport',19,610000,1900},
  {'deejay','Balkan Entertainment',19,625000,1950},
  {'pilot','United Airlines',20,700000,2000}
 },
 byJob={},byType={},defaultShare=12,defaultWorkers=6
}
for _,r in ipairs(UBJobCompanyConfig.rows) do
 local job,label,level,price,workerCap=table.unpack(r)
 local kind='work_'..job
 local c={job=job,kind=kind,label=label,level=level,price=price,workerCap=workerCap,
  share=UBJobCompanyConfig.defaultShare,cap=math.floor(workerCap*UBJobCompanyConfig.defaultShare/100*UBJobCompanyConfig.defaultWorkers)}
 UBJobCompanyConfig.byJob[job]=c;UBJobCompanyConfig.byType[kind]=c
 UBBusiness.types[kind]={label=label,level=level,price=price,work=true}
end
function UBJobCompanyConfig.is(a) return a and UBBusiness.isBusiness(a) and UBJobCompanyConfig.byType[a.sub_type]~=nil end
function UBJobCompanyConfig.valid(d)
 return type(d)=='table' and UBBusiness.validInt(d.level,14,100) and UBBusiness.validPrice(d.price)
  and UBBusiness.validInt(d.share,0,30) and UBBusiness.validInt(d.cap,0,25000) and type(d.enabled)=='boolean'
end
