-- E8: server-owned catalogue. Level 0 = remove upgrade / factory.
UBTuning = {
 maxChanges=12,duration=15,workerShare=0.20,
 shops={
  {id='burton',name='Burton Tuning',pos=vector3(-337.0,-136.0,39.0),radius=22},
  {id='lamesa',name='La Mesa Tuning',pos=vector3(731.0,-1088.0,22.2),radius=25},
  {id='harmony',name='Harmony Tuning',pos=vector3(1174.0,2640.0,37.8),radius=25}
 },
 palette={
  {label='Grafit',rgb={28,32,38}},{label='Bijela',rgb={233,235,237}},
  {label='Crvena',rgb={170,24,32}},{label='Bordo',rgb={86,18,38}},
  {label='Kraljevska plava',rgb={27,64,138}},{label='Tirkizna',rgb={17,143,139}},
  {label='Tamno zelena',rgb={37,84,54}},{label='Žuta',rgb={238,189,28}},
  {label='Narandžasta',rgb={225,103,30}},{label='Srebrna',rgb={167,173,181}},
  {label='Ljubičasta',rgb={114,52,148}},{label='Pješčana',rgb={171,144,108}},
  {label='VIP Čisto zlato',color=158,pearl=158,vip=2},{label='VIP Krom',color=120,pearl=0,vip=2},
  {label='VIP Brušeni aluminij',color=119,pearl=111,vip=2},{label='VIP Ljubičasto-zelena',color=145,pearl=53,vip=2},
  {label='VIP Crveno-zlatna',color=27,pearl=88,vip=2},{label='VIP Plavo-tirkizna',color=64,pearl=140,vip=2},
  {label='VIP Mat crna',color=12,pearl=27,vip=2},{label='VIP Bijela perla',color=111,pearl=70,vip=2}
 },
 neonColors={
  {label='Bijela',rgb={255,255,255}},{label='Plava',rgb={30,100,255}},
  {label='Crvena',rgb={255,35,35}},{label='Zelena',rgb={50,255,130}},
  {label='Ljubičasta',rgb={185,50,255}},{label='Cijan',rgb={0,220,255}},
  {label='VIP Mint',rgb={0,255,140},vip=1},{label='VIP Zlatna',rgb={255,150,0},vip=1},
  {label='VIP Lime',rgb={94,255,1},vip=1},{label='VIP Hot Pink',rgb={255,5,190},vip=1}
 },
 categories={
  {key='engine',label='Motor',group='Mehanika',slot=11,max=4,base=550,step=350,kind='mod',levels=true},
  {key='brakes',label='Kočnice',group='Mehanika',slot=12,max=3,base=250,step=200,kind='mod',levels=true},
  {key='transmission',label='Mjenjač',group='Mehanika',slot=13,max=3,base=400,step=275,kind='mod',levels=true},
  {key='suspension',label='Ovjes',group='Mehanika',slot=15,max=4,base=220,step=130,kind='mod',levels=true},
  {key='turbo',label='Turbo',group='Mehanika',slot=18,max=1,base=1500,step=0,kind='toggle'},
  {key='primary',label='Primarna boja',group='Boja i svjetla',max=20,base=280,step=0,kind='paint'},
  {key='secondary',label='Sekundarna boja',group='Boja i svjetla',max=20,base=180,step=0,kind='paint'},
  {key='tint',label='Zatamnjivanje stakala',group='Boja i svjetla',max=3,base=140,step=60,kind='tint',carOnly=true,labels={'Svijetlo','Tamno','Vrlo tamno'}},
  {key='neon',label='Neon',group='Boja i svjetla',max=10,base=350,step=0,kind='neon',carOnly=true},
  {key='xenon',label='Ksenon',group='Boja i svjetla',max=13,base=220,step=0,kind='xenon',slot=22,labels={'Bijela','VIP Plava','VIP Električno plava','VIP Mint','VIP Lime','VIP Žuta','VIP Zlatna','VIP Narandžasta','VIP Crvena','VIP Roza','VIP Hot Pink','VIP Ljubičasta','VIP UV'}},
  {key='wheels',label='Felge',group='Karoserija',slot=23,max=50,base=300,step=0,kind='wheels'},
  {key='spoiler',label='Spojler',group='Karoserija',slot=0,max=40,base=210,step=0,kind='mod',carOnly=true},
  {key='front',label='Prednji branik',group='Karoserija',slot=1,max=40,base=230,step=0,kind='mod',carOnly=true},
  {key='rear',label='Zadnji branik',group='Karoserija',slot=2,max=40,base=230,step=0,kind='mod',carOnly=true},
  {key='skirts',label='Pragovi',group='Karoserija',slot=3,max=40,base=180,step=0,kind='mod',carOnly=true},
  {key='exhaust',label='Auspuh',group='Karoserija',slot=4,max=40,base=200,step=0,kind='mod'},
  {key='grille',label='Maska',group='Karoserija',slot=6,max=40,base=180,step=0,kind='mod',carOnly=true},
  {key='hood',label='Hauba',group='Karoserija',slot=7,max=40,base=230,step=0,kind='mod',carOnly=true},
  {key='trim',label='Obloge',group='Enterijer',slot=27,max=40,base=180,step=0,kind='mod',carOnly=true},
  {key='dash',label='Instrument tabla',group='Enterijer',slot=29,max=40,base=240,step=0,kind='mod',carOnly=true},
  {key='seats',label='Sjedala',group='Enterijer',slot=32,max=40,base=300,step=0,kind='mod',carOnly=true},
  {key='steering',label='Volan',group='Enterijer',slot=33,max=40,base=180,step=0,kind='mod',carOnly=true},
  {key='livery',label='Grafika karoserije',group='Karoserija',slot=48,max=40,base=280,step=0,kind='mod',carOnly=true}
 }
}
UBTuning.byKey={}
for _,d in ipairs(UBTuning.categories) do UBTuning.byKey[d.key]=d end
function UBTuning.isBike(entry) return entry.class=='motorcycle' or entry.class=='scooter' end
function UBTuning.allowed(entry,d)
 return entry and entry.domain=='road' and d and (not d.carOnly or not UBTuning.isBike(entry))
end
function UBTuning.valid(entry,key,value)
 local d=UBTuning.byKey[key]
 return UBTuning.allowed(entry,d) and type(value)=='number' and value>=0 and value<=d.max and value%1==0
end
function UBTuning.vipAllowed(d,value,tier)
 if value==0 then return true end
 local required=0
 if d.kind=='paint' then required=UBTuning.palette[value].vip or 0
 elseif d.kind=='neon' then required=UBTuning.neonColors[value].vip or 0
 elseif d.kind=='xenon' and value>1 then required=1 end
 return (tier or 0)>=required
end
function UBTuning.cost(d,value)
 if value==0 then return 50 end
 return d.base+(value-1)*d.step
end
function UBTuning.label(d,value)
 if value==0 then return 'Fabrički / ukloni' end
 if d.kind=='paint' then return UBTuning.palette[value].label end
 if d.kind=='neon' then return UBTuning.neonColors[value].label end
 if d.labels then return d.labels[value] end
 if d.kind=='toggle' then return 'Ugrađeno' end
 return (d.levels and 'Nivo ' or 'Varijanta ')..value
end
function UBTuning.plan(entry,current,changes)
 if type(changes)~='table' then return end
 current=current or {}
 local result,items,total,count={}, {},0,0
 for k,v in pairs(current or {}) do if not UBTuning.valid(entry,k,v) then return end;result[k]=v end
 for k,v in pairs(changes) do
  count=count+1
  if count>UBTuning.maxChanges or type(k)~='string' or not UBTuning.valid(entry,k,v) then return end
  if (current[k] or 0)~=v then
   local d=UBTuning.byKey[k];local n=UBTuning.cost(d,v)
   total=total+n;items[#items+1]={key=k,value=v,label=d.label,option=UBTuning.label(d,v),price=n};result[k]=v
  end
 end
 if total<=0 then return end
 table.sort(items,function(a,b)return a.key<b.key end)
 return result,items,total
end
function UBTuning.effects(mods)
 mods=mods or {}
 -- Approximation for RP balance, not GTA handling/physics telemetry.
 local engine=mods.engine or 0;local turbo=mods.turbo or 0;local trans=mods.transmission or 0
 return 1+0.05*engine+0.12*turbo+0.02*trans, math.max(0.6,1-0.055*engine-0.12*turbo-0.02*trans)
end
