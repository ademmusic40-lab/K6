> HISTORIJSKA DOKUMENTACIJA. Za trenutnu kumulativnu instalaciju koristi README_F8.md.

# UnitedBalkan F7.1 — 15 nezavisnih NPC tura (TEST)

F7.1 je kumulativna radna verzija F7 i svih ranijih faza, bez zasebnog ZIP-a prema dogovoru. Prethodnih 10 stvarnih poslovnih ruta ostaju identične. Dodatno je uneseno 15 NPC ruta, sa različitim parovima polazišta/odredišta, tipom robe i odgovarajućim GTA prikolicama (fizička prikolica, nisu posebno modelirani vidljivi tereti niti NPC pedovi). NPC naručilac je simulirani ugovor, ne privatna firma ili pravi igrač.

## Ugovori
| Kod rute | Teret | Prikolica | Zarada |
|---|---|---|---:|
| npc_cars | Automobili | tr2 | $420 |
| npc_construction | Građevinski materijal | trflat | $350 |
| npc_furniture | Namještaj | trailers2 | $320 |
| npc_appliances | Bijela tehnika | trailers | $340 |
| npc_electronics | Elektronika | trailers3 | $380 |
| npc_containers | Brodski kontejneri | trailers | $400 |
| npc_frozen | Smrznuta hrana | trailers2 | $330 |
| npc_drinks | Piće | trailers3 | $290 |
| npc_farm_eq | Poljoprivredna oprema | trflat | $370 |
| npc_medical | Medicinska oprema | trailers2 | $390 |
| npc_machinery | Industrijske mašine | trflat | $430 |
| npc_textiles | Tekstil | trailers | $280 |
| npc_parts | Automobilski dijelovi | trailers3 | $350 |
| npc_recycling | Reciklažni materijal | trailers | $300 |
| npc_mail | Poštanske pošiljke | trailers2 | $320 |

Isti Packer, C+CE, level 12, $106 osnovica van limita, zajednički $1850 limit, 11 paydaya do otkaza. U /tura postoje dvije odvojene cjeline: NPC i stvarni poslovni ugovori. NPC dugme dodjeljuje jednu nasumičnu slobodnu mapiranu rutu na serveru, izbjegava posljednju dodijeljenu ako postoji drugi izbor. Nije dozvoljeno poslati direktan NPC route_key, odabrati najskuplju ili zatražiti dodatnu rutu dok je jedna aktivna. Igrač ne bira sam cijenu, koordinate niti model. Prilikom otkaza NPC ugovora postoji 60 s SQL cooldown samo za nove NPC ugovore, uključujući otkaz zbog izgubljene prikolice ili restarta. Stvarne rute nisu blokirane tim cooldownom.

Tri koraka: uzmi ugovor u službenom kamionu kod baze → pokupi fizičku prikolicu i potvrdi preuzimanje → dostavi na GPS tačku i potvrdi istovar. Poslije isporuke dodatni prihod se duguje na payday i može biti ograničen preostalim limitom. F6 profit Balkan Logistics od rada drugih igrača ostaje aktivan. Napojnice nisu dodane za virtualne NPC naručioce.

## Ekonomija
SQL route/order contract_type odvaja stock i npc. NPC nema skladišnog čvora, ne rezerviše, proizvodi ili troši robu, ne mijenja zalihu pumpe, ne proizvodi promet dućana. NPC koristi istu SQL evidenciju ugovora i jedinstveni aktivni slot po radniku i ruti; završetak atomarno kreditira samo earnings i status ugovora. F6 provizija se obračunava iz te stvarne radne zarade. Stari stock ugovori i evidencija ostaju stock nakon migracije. Restart otkazuje rezervisane NPC ugovore, bez povrata nepostojeće robe; stvarni stock ugovori vraćaju zalihe po F7 pravilima.

Nasumične rute ne zavise od zaliha igrača; mogu biti nedostupne ako su sve prikolice zauzete/blokirane, posao/licenca nije validan, NPC režim isključen ili payday limit dosegnut.

## Konfiguracija i instalacija
Od F7 izvrši resources/ub_vehicles/sql/ub_logistics_F7_1.sql uz backup i zaustavljen server, samo jednom. Za čistu Qbox bazu: sql/INSTALL_FRESH_F7_1.sql, 36 migracija; sql/VERIFY_F7_1.sql. Aktivni profil ub_f7_1.cfg (F7 + NPC switch). Za postojeću instalaciju koristi odgovarajući slijed nedostajućih migracija. Postavke i rute u ub_freight_routes; loaded SQL ne prepisuje se nakon restarta. ACE ub.business.admin za mapiranje.

**Važno:** svih 15 parova koordinata su nacrti, uneseni kako bi se mogli lokalno testirati bez ručnog unosa svih 30 točaka. U testnom profilu su omogućeni; nisu fizički provjereni u GTA svijetu. Isključi NPC rute na produkciji putem set ub_logistics_npc_enabled 0 dok ih ne provjeriš. Na samom serveru možeš onemogućiti pojedinačnu rutu, mapirati pa aktivirati:
- /teretaktiv npc_cars 0
- /teretpunkt npc_cars pickup
- /teretpunkt npc_cars drop
- /teretaktiv npc_cars 1

NPC pickup se provjerava na blizinu drugih vozila, rute se biraju samo ako su slobodne. Za fizički model, ravnu podlogu, prostor za manevriranje, ispravne visine, kačenje, cijelu cestovnu trasu i odredište potreban je ingame test. F7 mehanizam server-proximity fallback nije nezavisna provjera hitcha ako FXServer ne izlaže odgovarajući native. NUI koristi identičnu zajedničku temu kao F7, CEF render i rezolucije još nisu testirane. Ovo nije produkcijska potvrda.

## Testiranje
tests/F7_1_TEST_RESULTS.txt: lokalni runtime i NUI mockovi, schema i static audit. tests/F7_1_LIVE_SQL_TEST.sql: samo potrošna MariaDB kopija, provjera NPC ugovora, replaya, cap, cooldown i nepromijenjenih realnih zaliha. Ponovi i tests/F7_LIVE_SQL_TEST.sql na odvojenoj potrošnoj kopiji. Nema lokalnog MariaDB ili FXServera. U igri testiraj 15 pickup/drop parova, sve trailer modele, prekid i restart, pogrešnu licencu/vozilo, pokušaj rute bez prelaska puta, 2 istovremena vozača, NPC cooldown te stock/NPC miješanje do zajedničkog cap-a, i F6 udio firme.
