-- H: route templates; all entities and stages are selected by the server.
-- "park" = own assigned vehicle stopped, "foot" = on foot with own vehicle nearby when required.
local function step(point,label,mode,seconds,op,kind,model,anim,keep)
 return {point=point,label=label,mode=mode,seconds=seconds,op=op,kind=kind,model=model,scenario=anim,keep=keep}
end
local carry='WORLD_HUMAN_GARDENER_PLANT'
local check='WORLD_HUMAN_CLIPBOARD'
local npc='a_m_m_business_01'
local crate='prop_box_wood02a_pu'
local bag='prop_rub_binbag_01'
UBCivilWork={
 maxRoutes=25,maxSeconds=1200,progressGrace=7,rareFishChance=1,rareHuntChance=1,
 models={crate=crate,bag=bag,ore='prop_rock_4_big2',pallet='prop_pallet_02a',coffin='prop_coffin_02',mail='prop_cs_cardbox_01'},
 jobs={
  cistac={steps={
   step('a','Očisti prvu hrpu otpada','foot',8,'take','object',bag,'WORLD_HUMAN_JANITOR'),
   step('b','Očisti drugu hrpu otpada','foot',8,'take','object',bag,'WORLD_HUMAN_JANITOR'),
   step('c','Odloži prikupljeni otpad','foot',5,'drop','object','prop_bin_05a',carry)}},
  farmer={cargo='crate',freight=1,steps={
   step('a','Obradi označeni dio njive traktorom','park',12,'work'),
   step('b','Pokupi sanduk uroda','foot',12,'take','object',crate,carry),
   step('c','Predaj urod u skladište','foot',8,'drop','object','prop_pallet_01a',carry)}},
  smecar={cargo='bag',steps={
   step('a','Pokupi prvu vreću otpada','foot',8,'take','object',bag,carry),
   step('b','Pokupi drugu vreću otpada','foot',8,'take','object',bag,carry),
   step('c','Istovari otpad na deponiji','park',10,'drop')}},
  skladistar={cargo='pallet',freight=1,steps={
   step('a','Podigni označenu paletu viljuškarom','park',8,'take','object','prop_pallet_02a'),
   step('b','Spusti paletu na označeno mjesto','park',8,'drop'),
   step('c','Potvrdi stanje skladišta','foot',5,'work',nil,nil,check)}},
  dostavljac={cargo='crate',customer=true,steps={
   step('a','Utovari paket u kombi','foot',10,'take','object',crate,carry),
   step('b','Predaj paket kupcu','foot',8,'drop','ped',npc,check,true),
   step('b','Potvrdi primitak pošiljke','foot',5,'work',nil,nil,check)}},
  gradjevinac={steps={
   step('a','Preuzmi materijal','foot',7,'take','object','prop_tool_box_04',carry),
   step('b','Obradi građevinski element','foot',18,'work','object','prop_barrier_work05','WORLD_HUMAN_CONST_DRILL'),
   step('c','Predaj posao nadzorniku','foot',6,'drop','ped',npc,check)}},
  rudar={cargo='ore',freight=1,steps={
   step('a','Iskopaj rudu','foot',18,'mine','object','prop_rock_4_big2','WORLD_HUMAN_CONST_DRILL',true),
   step('a','Utovari iskopanu rudu','foot',10,'take',nil,nil,carry),
   step('b','Istovari rudu na obradi','park',10,'drop')}},
  ribar={fishing=true,steps={
   step('b','Pripremi pribor u čamcu','park',6,'work'),
   step('a','Ulov ribe','park',12,'fish'),
   step('b','Predaj ulov na pristaništu','park',7,'sellFish')}},
  postar={cargo='mail',customer=true,steps={
   step('a','Preuzmi poštu','foot',8,'take','object','prop_cs_cardbox_01',carry),
   step('b','Uruči prvu pošiljku','foot',7,'work','ped',npc,check),
   step('c','Uruči drugu pošiljku','foot',7,'drop','ped','a_f_y_business_01',check)}},
  grobar={cargo='coffin',customer=true,steps={
   step('a','Preuzmi pogrebnu opremu','foot',10,'take','object','prop_coffin_02',carry),
   step('b','Pripremi grobno mjesto','foot',15,'work','object','prop_tool_shovel','WORLD_HUMAN_GARDENER_PLANT'),
   step('b','Završi ukop','foot',12,'drop','object','prop_coffin_02',carry),
   step('c','Predaj dokumentaciju upravi groblja','foot',5,'work','ped',npc,check)}},
  taxi={customer=true,steps={
   step('a','Ukrcaj putnika','park',12,'board','ped',npc,nil,true),
   step('b','Iskrcaj putnika na odredištu','park',12,'alight'),
   step('b','Zaključi vožnju','park',3,'work')}},
  bus={customer=true,steps={
   step('a','Ukrcaj putnika na stanici','park',14,'board','ped','a_f_y_business_01',nil,true),
   step('b','Iskrcaj putnika na sljedećoj stanici','park',14,'alight'),
   step('c','Završi autobusku liniju','park',5,'work')}},
  lovac={cargo='crate',hunting=true,steps={
   step('a','Pronađi i evidentiraj divljač','foot',12,'track','ped','a_c_deer','WORLD_HUMAN_BINOCULARS',true),
   step('a','Pripremi virtualni ulov i utovari ga','foot',15,'hunt',nil,nil,carry),
   step('b','Predaj ulov lovačkom društvu','foot',8,'drop','object',crate,carry)}},
  hitna={customer=true,steps={
   step('a','Pruži RP pomoć pacijentu','foot',15,'tend','ped','a_m_m_skidrow_01','CODE_HUMAN_MEDIC_TEND_TO_DEAD',true),
   step('a','Ukrcaj pacijenta','park',15,'board',nil,nil,nil,true),
   step('b','Predaj pacijenta bolnici','park',15,'alight')}},
  vatrogasac={steps={
   step('a','Zaustavi vozilo kod intervencije','park',5,'work'),
   step('a','Ugasi RP požar','foot',20,'fire','object','prop_barrel_02a'),
   step('b','Vrati se i potvrdi intervenciju','park',6,'work')}},
  zastitar={customer=true,steps={
   step('a','Preuzmi VIP klijenta','park',12,'board','ped',npc,nil,true),
   step('b','Dovedi VIP klijenta na odredište','park',12,'alight'),
   step('b','Potvrdi izvršenu pratnju','park',5,'work')}},
  pilot={customer=true,aircraft=true,steps={
   step('a','Ukrcaj putnika na aerodromu','park',18,'board','ped',npc,nil,true),
   step('b','Sleti i iskrcaj putnika','park',18,'alight'),
   step('b','Zaključi let i predaj dokumentaciju','park',8,'work')}},
  deejay={customer=true,steps={
   step('a','Pripremi DJ opremu','foot',8,'setup','object','prop_dj_deck_02',check,true),
   step('a','Odradi DJ set','foot',35,'dj',nil,nil,nil),
   step('b','Zaključi nastup kod organizatora','foot',7,'work','ped',npc,check)}},
  slepa={tow=true,customer=true,steps={
   step('a','Pregledaj pokvareno NPC vozilo','foot',8,'assess','vehicle','asea',check,true),
   step('a','Utovari vozilo na flatbed','park',15,'tow',nil,nil,nil,true),
   step('b','Dovezi vozilo u depo','park',10,'towDrop'),
   step('b','Predaj vozilo radniku depoa','foot',6,'work','ped',npc,check)}}
 }
}
-- Fixed job list, keys sorted for admin NUI. These are proposed draft coordinates, not live-map verified.
