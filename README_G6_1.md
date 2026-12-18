# UnitedBalkan G6.1 — Legitimisanje, dokumenti i pretres

Kumulativno izdanje na osnovi G5. Stvarni FXServer, MariaDB i klijent još nisu testirani.

## Igranje i dozvole

| Komanda | Radnja | Trajanje |
|---|---|---|
| /mup | Zajednički UnitedBalkan NUI, izbor igrača/radnje i vlastita evidencija | — |
| /legitimisi [ID] | Provjera fizičke lične karte ili pasoša | 3 s |
| /provjeridokumente [ID] | Provjera dokumenata, dozvola i saobraćajne | 5 s |
| /pretres [ID] | Potpuni pregled direktnog inventara, gotovine i slotova revera | 8 s |
| /pretresirever [ID] | Kompatibilni alias potpunog pregleda; stari direktni pretres uklonjen | 8 s |

U radnji izaberi igrača i upiši RP razlog (5–120 bajtova). Meta dobija obavijest o službeniku, činu i razlogu. Radnja ne zamrzava igrača i ne traži njegovo tehničko odobrenje. Oboje moraju biti živi, u istoj dimenziji, udaljeni najviše 3 m, bez odmicanja više od 1,5 m od početne pozicije; službenik mora biti pješice. Dokumenti i legitimisanje dozvoljeni su ako meta sjedi u zaustavljenom vozilu. Pri pretresu oboje moraju biti pješice. Prekid, smjena karaktera, odjava, gubitak dužnosti, ovlaštenja, udaljenost ili greška baze poništavaju radnju. Poslije provjere postoji cooldown od 7 s po meti.

Samo stvarni aktivni član organizacije tipa police, na aktivnoj organizacijskoj dužnosti iz G5, s odobrenjem za konkretnu radnju. Početno činovi 2–10; lider i nadležni admin/vlasnik mogu zasebno odrediti činove za legitimisanje, dokumente i pretres. Put: /organizacija → Dužnost i komunikacije → Operativne dozvole i boja chata (ili /orgadmin, /mojaorg za nadležnu osobu). Vlasništvo samo po sebi ne dozvoljava policijske radnje. Civilna dužnost hitne ili vatrogasaca ne daje policijska prava.

## Podaci i granice radnji
- Identitet se potvrđuje samo stvarnom fizičkom ličnom kartom/pasošem vlasnika aktivnim u bazi. Bez važećeg dokumenta identitet nije potvrđen. Ne prikazuje se puni identitet direktno iz baze.
- Provjera dokumenata verifikuje fizičke dokumente, vlasništvo, aktivnost, status kategorija vozačke, suspenziju, ponovno polaganje, kaznene bodove, registraciju vozila, tablice i važenje prema registru; radna karta prema trenutnom poslu. Dozvola za oružje čiji registar još nije implementiran ne proglašava se potvrđenom.
- Pretres prikazuje količine i nazive predmeta u direktnom ox_inventory inventaru, Qbox gotovinu i postojeće slotove revera; nema bankovnog stanja, privatnih metadata, tajnih citizenid u NUI rezultatu, pretrage pretinca, gepeka ili ugniježđenih torbi. Ne dupliraju se cash/money slotovi.
- Sumnjivi predmeti označavaju se prema listi iz resources/ub_police/config.lua. Oznaka (kao ni samo nošenje oružja) nije automatska utvrđena krivica niti dozvola za zapljenu. Ne kreiraju se nove vrste predmeta.
- G6.1 je isključivo čitanje. Nema hapšenja, lisica, oduzimanja predmeta, uplate kazne, automatske zapljene gotovine ili droge. To pripada sljedećim koracima. Pravila o ilegalnoj zaradi ostaju nepromijenjena.
- Rezultat je trenutni serverski snimak na završetku, a ne trajni otvoreni inventar. Standardni ox_inventory hookovi sprečavaju neovlašteni direktni pristup tuđem igračkom inventaru i pomjeranje predmeta; normalno davanje predmeta iz vlastitog inventara ostaje dopušteno. Testirati s instaliranom verzijom inventara i svim drugim resursima koji imaju legitiman pristup. Nije zaštita od zlonamjernog serverskog resursa.
- SQL ub_police_checks čuva službenika, metu, org, čin, razloge, vrstu, vrijeme, status, zbirni rezultat; ne čuva detaljni popis predmeta i iznose gotovine. Službenik može pregledati svojih posljednjih 30 provjera. Nije krivični dosje. Istovremene provjere s istim učesnikom blokirane su. Nedovršene provjere čiste se nakon restarta.
- NUI koristi postojeći UBUI stil i zajednički dijalog. Trajanje, udaljenost, cooldown i označeni predmeti su u config.lua. Dosadašnji poslovi, payday, vozila, /f i voice nisu redizajnirani.

## Instalacija
- Backup baze i resursa, zaustavi server. Za novu bazu koristi sql/INSTALL_FRESH_G6_1.sql (45 migracija). Ako su sve migracije do G5 već uspješno primijenjene, samo #45 resources/ub_police/sql/ub_police_G6_1.sql. Ne ponavljati cijelu instalaciju na postojećoj bazi.
- ub_g6_1.cfg je profil redoslijeda integracijskog testa; zadrži vlastiti server.cfg, ACE, konekciju, Qbox i ostale vanjske resurse. Novi ub_police startuj nakon ub_documents, obavezan OneSync i kompatibilni ox_inventory s GetInventoryItems/registerHook. Nemoj pokretati legacy_resources ili review_disabled.
- sql/VERIFY_G6_1.sql i /ubcheck za preflight. tests/G6_1_LIVE_SQL_TEST.sql samo na odvojenoj testnoj MariaDB bazi.
- tests/G6_1_TEST_RESULTS.txt: simulirani Lua/JS testovi i statičke provjere. To nije stvarni multiplayer ili MariaDB test; ne puštati javno bez integracijskog testa.

## Test na serveru
1. Policajci različitih činova, vlasnik bez članstva, drugi org, dva klijenta, na/van dužnosti. Isključi pojedinačnu dozvolu i provjeri prekid započete radnje.
2. Lična/pasoš ispravni, nedostaju, opozvani ili tuđi; vozačka suspendovana, registracija istekla/opozvana. Provjeri stvarne podatke i privatnost.
3. RP razlog i obavijesti; napuštanje kruga, ulazak u automobil, kretanje vozila, promjena dimenzije, smrt, odjava, prekid NUI, konkurentne provjere i brzo ponavljanje.
4. Pretres sa stvarnim predmetima, gotovinom i reverom: nema promjene stanja, nema banke/skrivenih podataka. Direktni pokušaj otvaranja tuđeg inventoryja i swap u oba smjera mora biti odbijen; normalni give mora proći. Testiraj i postojeće resurse koji otvaraju inventar.
5. Stvarna migracija, audit samo završenog/otkazanog postupka, restart i SQL prekid, cooldown, NUI focus/ESC. Ponovi regresijske G5 i ranije testove.
