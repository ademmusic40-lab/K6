-- G5 operational permissions are independent of the original five rank flags.
UBOrgOps={
 features={'duty','radio','shared','gps','panic','notice','history','identify','documents','search','detain','transport','arrest','fine','sentence','record','warrant','dispatch','traffic','vehicle_search','radar','impound','investigate','case_manage','evidence'},
 labels={duty='Službena dužnost',radio='Interni radio',shared='Zajednički radio službi',gps='MUP GPS',panic='Panic dugme',notice='Objava obavijesti',history='Operativna evidencija',identify='MUP legitimisanje',documents='MUP pregled dokumenata',search='MUP pretres',detain='MUP lisice',transport='MUP sprovođenje i prevoz',arrest='MUP hapšenje i zapljena',fine='MUP novčane kazne',sentence='MUP zatvorski prijem',record='MUP kazneni dosje',warrant='MUP izdavanje potjernica',dispatch='MUP policijske dojave',traffic='MUP provjera vozila',vehicle_search='MUP pretres vozila',radar='MUP radar',impound='MUP zapljena i šlep',investigate='MUP kriminalistička istraga',case_manage='MUP upravljanje predmetima',evidence='MUP evidencija dokaza'},
 defaults={duty=1023,radio=1023,shared=1023,gps=1022,panic=1022,notice=512,history=512,identify=1022,documents=1022,search=1022,detain=1022,transport=1022,arrest=1022,fine=1022,sentence=1022,record=1022,warrant=1016,dispatch=1022,traffic=1022,vehicle_search=1022,radar=1022,impound=1022,investigate=1020,case_manage=1016,evidence=1020,color=0},
 colors={{label='Plava',rgb={80,159,255}},{label='Zelena',rgb={83,197,136}},{label='Crvena',rgb={235,96,99}},{label='Zlatna',rgb={238,199,88}},{label='Ljubičasta',rgb={177,142,255}},{label='Tirkizna',rgb={76,204,213}},{label='Bijela',rgb={232,236,242}},{label='Narandžasta',rgb={242,151,79}}},
 services={hitna='Hitna pomoć',vatrogasac='Vatrogasci'},
 heartbeatSeconds=5,maxHeartbeatGap=25,radioLeaseSeconds=12,chatCooldownMs=1800,panicCooldown=90,noticeCooldown=15,radioBase=31000,
 maxChat=220,maxNotice=240
}
local O=UBOrgOps
function O.feature(key)return O.defaults[key]~=nil and key~='color' end
function O.policeOnly(key)return key=='gps' or key=='panic' or key=='identify' or key=='documents' or key=='search' or key=='detain' or key=='transport' or key=='arrest' or key=='fine' or key=='sentence' or key=='record' or key=='warrant' or key=='dispatch' or key=='traffic' or key=='vehicle_search' or key=='radar' or key=='impound' or key=='investigate' or key=='case_manage' or key=='evidence' end
function O.allowed(org,settings,key)
 if not org or tonumber(org.enabled)~=1 or not O.feature(key) then return false end
 if key=='shared' and not UBOrgConfig.public[org.kind] then return false end
 if O.policeOnly(key) and org.kind~='police' then return false end
 local rank=tonumber(org.rank_no)
 local v=tonumber(settings and settings[key..'_mask']) or O.defaults[key]
 return UBOrgConfig.int(rank,1,10) and UBOrgConfig.int(v,0,1023) and (v & (1 << (rank-1)))~=0
end
function O.cleanText(v,max)
 if type(v)~='string' or #v<1 or #v>max or v:find('%c') or v:find('[<>^]') or not v:match('%S') then return nil end
 return v:match('^%s*(.-)%s*$')
end
