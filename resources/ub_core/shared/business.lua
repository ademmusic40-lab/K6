-- F1: one canonical company catalogue. Amounts are draft economic presets, configurable by admin.
UBBusiness={
 maxPrice=950000,minLevel=8,maxLevel=20,
 types={
  trafika={label='Trafika',level=8,price=25000},
  market={label='Market',level=8,price=65000},
  fastfood={label='Fast food',level=9,price=85000},
  butik={label='Butik',level=10,price=95000},
  optika={label='Optika',level=10,price=85000},
  rentacar={label='Rent-a-Car',level=12,price=120000},
  mehanicar={label='Mehaničarska radionica',level=12,price=130000},
  juvelirnica={label='Juvelirnica',level=12,price=160000},
  tuning={label='Tuning radionica',level=14,price=180000},
  gunshop={label='Prodavnica oružja',level=15,price=250000},
  pump={label='Benzinska pumpa',level=16,price=250000}
 }
}
function UBBusiness.validInt(n,min,max) return type(n)=='number' and n==n and n%1==0 and n>=min and n<=max end
function UBBusiness.validPrice(n) return UBBusiness.validInt(n,1,UBBusiness.maxPrice) end
function UBBusiness.isBusiness(a) return a and a.kind=='property' and a.slot_cmd=='bizz' end
function UBBusiness.label(t) local b=UBBusiness.types[t];return b and b.label or 'Nestandardna firma' end
function UBBusiness.registration(id) return ('UB-BIZ-%06d'):format(id) end
