-- F2 price templates, in cents. These are product/service SKUs for future stock/sales, not inventory grants.
UBBusinessCatalog={
 maxBalance=1000000,maxTransfer=100000,
 groups={
  trafika={{'cigarettes','Cigarete',1200},{'phone','Mobitel',25000},{'radio','Radio',15000},{'umbrella','Kišobran',2000},{'phone_credit','Kredit za mobitel',3000}},
  market={{'water','Voda',300},{'juice','Sok',500},{'energy','Energetsko piće',800},{'sandwich','Sendvič',600},{'bandage','Zavoj',1500},{'firstaid','Prva pomoć',6000}},
  fastfood={{'burger','Burger',900},{'pizza','Pizza',1500},{'meal','Obrok',2000},{'juice','Sok',500},{'water','Voda',300}},
  butik={{'shirt','Majica',2500},{'jacket','Jakna',6500},{'trousers','Hlače',4000},{'cap','Kapa',1500},{'shoes','Obuća',5000}},
  optika={{'glasses','Naočale',4500},{'sunglasses','Sunčane naočale',6500},{'premium_glasses','Premium naočale',12000}},
  rentacar={{'compact_rent','Najam kompakta / payday',4000},{'sedan_rent','Najam limuzine / payday',6500},{'van_rent','Najam kombija / payday',9000}},
  mehanicar={{'diagnostics','Dijagnostika',4500},{'minor_repair','Manji popravak',12000},{'service','Redovni servis',25000},{'major_repair','Veći popravak',55000}},
  juvelirnica={{'watch','Sat',18000},{'necklace','Ogrlica',25000},{'ring','Prsten',15000}},
  tuning={{'engine1','Motor • nivo 1',55000},{'brakes1','Kočnice • nivo 1',25000},{'transmission1','Mjenjač • nivo 1',40000},{'turbo','Turbo',150000},{'paint','Primarna boja',28000},{'wheels','Felge',30000}},
  gunshop={{'ammunition','Municija (RP kategorija)',5000},{'licensed_equipment','Licencirana oprema (RP)',20000},{'holster','Futrola',3500}},
  pump={{'petrol','Benzin / l',150},{'diesel','Dizel / l',130},{'electric','Struja / kWh',80},{'fuelcan','Kanister',5000}}
 }
}
function UBBusinessCatalog.range(base,variation)
 if type(base)~='number' or base%1~=0 or base<1 then return nil end
 if type(variation)~='number' or variation~=variation or variation<0 or variation>0.5 then return nil end
 -- epsilon avoids floating rounding around exact integer endpoints
 return math.max(1,math.ceil(base*(1-variation)-1e-8)),math.floor(base*(1+variation)+1e-8)
end
function UBBusinessCatalog.item(kind,sku)
 for _,r in ipairs(UBBusinessCatalog.groups[kind] or {}) do if r[1]==sku then return r end end
end

-- F3 wholesaler stock templates. Physical goods and consumable service materials only.
-- Rental fleet, fuel tanks and grid electricity are integrated with their own systems later.
UBBusinessCatalog.supply={
 pickupMs=12000,unloadMs=10000,wholesaleRatio=0.60,maxDepots=12,radius=4.0,minRoute=80.0,
 limits={
  trafika={cigarettes={200,60},phone={30,10},radio={30,10},umbrella={60,20},phone_credit={100,30}},
  market={water={300,100},juice={300,100},energy={200,60},sandwich={120,40},bandage={100,30},firstaid={60,20}},
  fastfood={burger={150,50},pizza={100,30},meal={100,30},juice={200,60},water={200,60}},
  butik={shirt={100,30},jacket={50,20},trousers={60,20},cap={80,30},shoes={60,20}},
  optika={glasses={40,15},sunglasses={40,15},premium_glasses={20,8}},
  mehanicar={minor_repair={50,15,'paket'},service={40,15,'paket'},major_repair={20,8,'paket'}},
  juvelirnica={watch={30,10},necklace={30,10},ring={30,10}},
  tuning={engine1={20,5,'paket'},brakes1={30,8,'paket'},transmission1={20,5,'paket'},turbo={10,3,'paket'},paint={40,15,'paket'},wheels={30,8,'paket'}},
  gunshop={ammunition={80,20,'paket'},licensed_equipment={30,10,'paket'},holster={40,15}},
  pump={fuelcan={60,20}}
 }
}
function UBBusinessCatalog.stockItem(kind,sku)
 if type(sku)~='string' then return end
 local base=UBBusinessCatalog.item(kind,sku)
 local rule=(UBBusinessCatalog.supply.limits[kind] or {})[sku]
 if not base or not rule then return end
 return {sku=sku,label=base[2],wholesaleCents=math.max(1,math.floor(base[3]*UBBusinessCatalog.supply.wholesaleRatio+0.5)),capacity=rule[1],maxOrder=rule[2],unit=rule[3] or 'kom'}
end
function UBBusinessCatalog.orderCost(item,qty)
 if not item or not UBBusiness.validInt(qty,1,item.maxOrder) then return end
 return math.ceil(item.wholesaleCents*qty/100)
end

-- F4: whitelist of actual retail inventory objects. No services, vehicle parts,
-- firearms/ammunition, phone functions or pump fuel are issued by generic checkout.
UBBusinessCatalog.retail={
 water={max=10,weight=500,need='thirst',effect=35},
 juice={max=10,weight=330,need='thirst',effect=30},
 energy={max=10,weight=250,need='thirst',effect=20},
 sandwich={max=10,weight=250,need='hunger',effect=30},
 burger={max=10,weight=300,need='hunger',effect=35},
 pizza={max=10,weight=350,need='hunger',effect=40},
 meal={max=10,weight=500,need='hunger',effect=50},
 bandage={max=5,weight=100,heal=15},
 firstaid={max=3,weight=600,heal=40},
 cigarettes={max=5,weight=40,rp=true},
 umbrella={max=2,weight=500,rp=true},
 shirt={max=3,weight=250,rp=true},jacket={max=3,weight=700,rp=true},
 trousers={max=3,weight=400,rp=true},cap={max=3,weight=120,rp=true},shoes={max=3,weight=650,rp=true},
 glasses={max=3,weight=100,rp=true},sunglasses={max=3,weight=100,rp=true},premium_glasses={max=3,weight=120,rp=true},
 watch={max=3,weight=120,rp=true},necklace={max=3,weight=80,rp=true},ring={max=3,weight=30,rp=true},
 holster={max=2,weight=200,rp=true}
}
function UBBusinessCatalog.retailItem(kind,sku)
 if type(sku)~='string' then return end
 local base=UBBusinessCatalog.item(kind,sku);local def=UBBusinessCatalog.retail[sku]
 if not base or not def or not UBBusinessCatalog.stockItem(kind,sku) then return end
 return {sku=sku,label=base[2],baseCents=base[3],item='ub_shop_'..sku,max=def.max,rp=def.rp==true,need=def.need,effect=def.effect,heal=def.heal}
end
function UBBusinessCatalog.retailSupported(kind)
 for _,r in ipairs(UBBusinessCatalog.groups[kind] or {}) do if UBBusinessCatalog.retailItem(kind,r[1]) then return true end end
 return false
end
function UBBusinessCatalog.retailCost(unit,qty)
 if not UBBusiness.validInt(unit,1,1000000) or not UBBusiness.validInt(qty,1,10) then return end
 return math.ceil(unit*qty/100)
end

-- F5: one bounded NPC transaction per 12-min server-clock period.
-- These caps are full-price revenue before tax. SQL enforces the same ceilings.
UBBusinessCatalog.npc={
 slotSeconds=720,slotsPerHour=5,
 limits={market=75,fastfood=45,trafika=35,butik=80,optika=150,juvelirnica=300,gunshop=45},
 single={optika=true,juvelirnica=true,gunshop=true}
}
