> HISTORIJSKA DOKUMENTACIJA. Za trenutnu kumulativnu instalaciju koristi README_F8.md.

# UnitedBalkan F5 — kumulativni testni paket

**Ovo je kumulativna verzija dosadašnjeg projekta, uključujući A/core, B ekonomiju, D dokumente i autoškolu, E vozila/nekretnine i F1–F5 firme.** Sadrži 9 aktivnih UB resursa, sve 33 migracije, instalacijske upute i testove. Ne miješati stare ZIP-ove. Ovo nije FXServer/Qbox distribucija i još nije potvrđeno u igri. Izvorni Qbox, baza, licenca, konfiguracija hostinga, mape i zavisnosti ostaju tvoji. Stari nedovršeni resursi nisu automatski aktivirani.

## Šta je novo u F5

NPC kupci su simulirani serverski (nema fizičkog NPC peda ni zasebnog inventara). Firma mora biti kupljena, otvorena i otključana, imati stvarnu zalihu F3 i slobodan prostor u poslovnoj kasi. Bez kupovine zalihe, nema pasivne zarade. Ako postoje nedovršene transakcije F2/F4 ili vlasništva, NPC prodaja miruje.

- Svaki sat je podijeljen na 5 termina po 12 minuta prema SQL server-clock epoch vremenu. Online vlasnik može imati najviše jednu NPC kupovinu po terminu (5/sat). Offline vlasnik može imati prodaju u jednom od tih 5 termina, određenom ID-jem firme (1/sat). Puni iznos prodajnog računa se priznaje u oba slučaja. Ovo je 20% maksimalne prilike i limita prometa, **ne garantovanih 20% prethodne stvarne zarade**. Stvarni broj prodaja i prihod variraju sa zalihama i količinama.
- Online status je učitan Qbox karakter sa odgovarajućim citizenid-jem; ne zavisi od lokacije vlasnika, njegove sesije NUI ili klijentskog eventa. Vlasnik se može odjaviti dok drugi igrači kupuju; F4 njihovu prodaju ne umanjuje.
- Nema nadoknađivanja propuštenih termina dok server ne radi. Kad server radi, može biti NPC prometa i bez aktivnih igrača. Nema ponovljenog računa nakon restarta niti resetovanja limita prodajom firme. ID firme + vremenski termin imaju trajni UNIQUE ključ.
- NPC bira samo postojeće F4 artikle, koristi aktuelni vlasnički cjenovnik, rezerviše 1–3 dostupne jedinice (optika, juvelirnica i futrola samo 1), plaća normalnu cijenu i 5% poreza. Sitni računi imaju cijelodollarsko zaokruživanje kao F4. Nije potrebna stvarna kupčeva banka ili inventory.
- Prihod ide u poslovnu kasu, ne direktno u džep vlasnika. NPC promet je ograničen izvor novca ekonomije; porez dolazi od simulirane NPC transakcije, ne iz postojećeg državnog budžeta. Vlasnik može povući novac u svoju banku na lokaciji firme kroz F2.
- NUI kartica Prodaja razdvaja stvarne igrače i NPC račune. NPC dio prikazuje ukupan promet, offline dio, prodane jedinice, broj računa, porez, maksimalne online/offline limite i zadnjih 15 NPC računa trenutne revizije vlasništva. Knjiga F2 uključuje oba izvora prihoda.

### Predloženi limiti srednje ekonomije, prije poreza

| Firma | Maks. po 12-min terminu | Maks. / sat online | Maks. / sat offline |
|---|---:|---:|---:|
| Market | $75 | $375 | $75 |
| Fast food | $45 | $225 | $45 |
| Trafika | $35 | $175 | $35 |
| Butik | $80 | $400 | $80 |
| Optika | $150 | $750 | $150 |
| Juvelirnica | $300 | $1.500 | $300 |
| Prodavnica oružja (samo futrola) | $45 | $225 | $45 |

To su **gornje granice prometa**, ne fiksne plate/profit niti prihod bez nabavke. Količina je dodatno ograničena zalihom i cijenom. U praksi je prihod često manji. Gorivo, rent-a-car, mehanika, tuning, municija, licencirana oprema i telefon ne prolaze kroz generičku NPC prodaju. Specijalizovane integracije ostaju za kasnije. Konfiguracija srednje ekonomije (±20% cijena, 5% porez i 20% offline) i limiti su u shared/business_catalog.lua, shared/economy_policy.lua i hard guardu SQL procedure; svaku promjenu politike uskladiti između Lua i SQL migracije. Izvršavanje se namjerno pauzira ako policy odstupa od dogovorene konfiguracije. Prekidač: `set ub_business_npc_enabled 0` isključuje nove NPC prodaje bez brisanja računa i zaliha; profil ima 1.

## Kako instalirati — pročitaj prije pokretanja

1. Prvo **testni server i backup baze/resursa**. Ne pokretati preko produkcije bez provjere. Zaustaviti UB resurse. Potrebni kompatibilni Qbox/QBX, OneSync, oxmysql, ox_lib, ox_inventory, qbx_vehiclekeys i MariaDB 10.5+ / InnoDB. Zadržati svoj server.cfg, mrežne i licence parametre. Ovaj ZIP nije kompletna baza ili FXServer.
2. Odaberi samo jednu SQL putanju:
   - **Nova Qbox baza, bez ijedne UB migracije:** izvrši `sql/INSTALL_FRESH_F5.sql`.
   - **Potpuno instaliran F2 (zadnji ZIP):** redom izvrši `resources/ub_vehicles/sql/ub_business_F3.sql`, `ub_business_F4.sql`, `ub_business_F5.sql` iz istog foldera.
   - **Potpuno instaliran F3:** F4 pa F5.
   - **Potpuno instaliran F4:** samo `resources/ub_vehicles/sql/ub_business_F5.sql`.
   - **Nepoznato ili starije stanje:** prvo pročitaj `sql/MIGRATION_ORDER.txt`; primijeni samo nedostajuće migracije, od prve stvarno nedostajuće. Ako je neka stara migracija djelimično izvršena, prvo ručno uskladi strukturu. Ne pokretati clean installer preko postojeće baze. Ne koristiti --force i zaustaviti se na prvoj grešci. DDL migracije nisu jedna atomska transakcija.
3. **Obavezno** spoji stavke iz `resources/ub_core/install/ox_inventory_items_F4.lua` u postojeći `ox_inventory/data/items.lua` (samo retke unutar return tabele, nemoj zamijeniti inventory fajl). Zadrži/dodaj `ub_document` iz `resources/ub_documents/install/items.lua`. Ne duplirati iteme. F4 uključuje 23 nova predmeta i njihove efekte za hranu/piće/prvu pomoć. Odjeća/nakit su RP predmeti, još nisu vizuelno opremljeni, ikone nisu dodane. Ne radi zamjenske dummy iteme.
4. Zamijeni 9 UB resursa iz `resources/` kao jednu verziju. **Ne aktivirati** `legacy_resources/` i `review_disabled/`. Izbjegni paralelne garaže, vehicle-shop, fuel, mehaničarske i druge konfliktnе skripte. Javne garaže ostaju isključene. Zadrži privatne garaže i NUI nekretnina. Prethodne mape/konfiguracije korisnika nisu automatski spojene ako si ih sam uređivao; prvo pregledaj diff.
5. Kopiraj `ub_f5.cfg` pored server.cfg. Zamijeni raniji UB exec profil sa `exec ub_f5.cfg` i ukloni duple ensure liste u postojećoj konfiguraciji. Nemoj prepisati ostale postavke svog servera ovim profilom. Draft fleet i rute autoškole su testne; osiguranje je isključeno kao u prethodnom testnom profilu. Za kreiranje firmi/skladišta ACE `add_ace group.admin ub.business.admin allow` dodaj samo pouzdanoj admin grupi.
6. Izvrši `sql/VERIFY_F5.sql` (prva dva rezultata prazna, 62 tabele / 533 očekivane kolone, 15 triggera, NPC procedura i UNIQUE/CHECK). Pokreni server, u konzoli `ubcheck`, `ubpending`. Pregledaj greške, upozorenja i nejasne F4 debit/grant zapise. Ne resetuj blagajnu ili journal.
7. Kreiraj firmu i veleprodaju prema F1/F3 (`/kreirajfirmu`, `/kreirajveleprodaju` s dozvoljenim ACE). Nema nasumično mapiranih firmi/skladišta. Kupi firmu, uplati kapital, naruči i dovezi robu, otvori firmu na lokaciji. NPC prodaja se dogodi u važećem terminu, uz stvarnu zalihu.
8. Prije produkcije prođi `TEST_PLAN_E9.md` i live testne planove iz F1–F5. Stariji README fajlovi su dokumentacija istorije, ne zasebni instalacijski koraci.

## Tehničke garancije i ograničenja

F5 scheduler nema klijentski event ili RPC za stvaranje prometa. Skenira do 25 kandidata svakih 30 sekundi s kursorom, propušta ako je zajednički commerce lock zauzet, i pušta lock između firmi. Velik broj firmi ili gužva može značiti propuštene termine; ne akumulira propuštene narudžbe. SQL provjerava kanonskog vlasnika/reviziju, otvoren status, vrijeme, jedinstvenost termina, dozvoljeni SKU, količinu, trenutnu cijenu, promet, porez, zalihu i kapacitet kase. Zaključava red firme prije stock/state izmjena. `ub_npc_sale` u istoj InnoDB transakciji upisuje račun, stavku poslovne knjige, skidanje zalihe, stanje kase i državni porez; rollback sve poništava. Za razliku od F4, nema Qbox banke ili ox_inventory perzistencije preko granica SQL transakcije. Nema dodatnog pending journala za NPC jer se sve knjiži zajedno. SQL greška znači da se ne ubacuju ručne korekcije; pregledaj stvarni račun i verifikaciju.

Ograničenje F4 ostaje: debit Qbox banke i grant ox_inventory predmeta nisu jedna trajna SQL transakcija. Kod nejasnog ishoda F4 blokira ponovno knjiženje i traži ručno usklađivanje; vidi README_F4.md. Automatski testovi ne potvrđuju ponašanje ovih eksternih sistema.

## Test na serveru

- Provjeri čistu instalaciju i nadogradnju sa F2 na kopiji; uz `ubcheck` nema grešaka. SQL fixture `tests/F5_LIVE_SQL_TEST.sql` je **samo za potrošnu čistu bazu sa zaustavljenim FXServerom**; kreira testne firme i namjerno izaziva rollback, ostavlja fixture podatke. Ne izvršavati na stvarnoj bazi. Nije pokrenut u ovom okruženju.
- Online vlasnik: otvori firmu, naruči i isporuči robu, provjeri da NPC račun ne može nastati dvaput u istom terminu. Sačekaj sljedeći 12-min termin. Zaliha minus stvarna količina, firma plus subtotal, porez državi, bez lične bankovne ili inventory transakcije.
- Offline vlasnik: u istom satu maksimalno jedan termin, bez restarta i nakon restarta tokom termina. Za firmu sa ID-jem i terminom čiji ostatak modulo 5 nije jednak, nema offline prodaje. Stvarna F4 prodaja drugom igraču ostaje puna.
- Zatvorena/zaključana firma, prazna zaliha, puna kasa, neriješeni F2/F4 račun, nepodržan SKU, promijenjena cijena, prebacivanje vlasništva, prekidač 0: moraju blokirati nove NPC prodaje. Na kopiji baze testiraj i SQL rollback.
- U NUI Prodaja provjeri odvojene NPC/igrač statistike, porez i oznaku online/offline. Provjeri da novi igrač/vlasnik ne vidi račune stare revizije. Testiraj istovremenu stvarnu kupovinu i NPC prodaju posljednjeg artikla.
- Pokreni Python 3 `tests/run_all.py`, `tests/check_package.py`, uz liblua5.4 i Node. Provjeri SQL rezultate `VERIFY_F5.sql`.

Rezultati automatizovanih testova su u `tests/F5_TEST_RESULTS.txt`. **Mock testovi, parsiranje koda i provjera paketa nisu stvarni ingame ili MariaDB test.** Niti jedan prethodni ZIP nije potvrđen kao produkcijski ispravan. Prije puštanja igračima preporučujem testirati osnovni core, ekonomiju, dokumente, vozila, nekretnine, F1–F5 i poslove odvojeno.

Dalje: F6 radnici i radna mjesta privatnih firmi, F7 specijalizovane usluge i logističke integracije, F8 završna integracija firmi — prijedlog redoslijeda, podložan dogovoru.
