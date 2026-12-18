-- E7: default economy, all monetary values in dollars.
UBGarage={
 capacity={small_2=2,large_10=10,public=12},
 fee={scooter=150,motorcycle=180,truck=400,bus=400,van=300,farm=300},
 defaultImpoundFee=250, maxGaragePrice=1000000,
 radius=9, releaseKey='impound_release',
 police={police=true,mup=true,saobracajna=true,krim=true,specijalna=true}
}
function UBGarage.allowed(g,cid)
 return g and ((g.garage_type=='small_2' and g.property_owner and (g.property_owner==cid or g.tenant==cid or tonumber(g.ub_locked)==0)) or (g.garage_type=='large_10' and g.owner and (g.owner==cid or g.tenant==cid or tonumber(g.ub_locked)==0))) or false
end
function UBGarage.feeFor(e) return UBGarage.fee[e.class] or UBGarage.defaultImpoundFee end
function UBGarage.validId(n) return type(n)=='number' and n>0 and n<=2147483647 and n%1==0 end
function UBGarage.matches(g,e) return g and e and g.ub_domain==e.domain end

-- G6.5 police tow handoff. Actual flatbed attachment is intentionally not simulated by untrusted clients.
UBGarage.tow={enabled=GetConvarInt('ub_police_tow_enabled',0)==1,requestSeconds=1200,loadSeconds=10,transportSeconds=900,loadRange=12.0,deliveryRange=12.0,listLimit=30}
