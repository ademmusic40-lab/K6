> HISTORIJSKA DOKUMENTACIJA. Za trenutnu kumulativnu instalaciju koristi README_F8.md.

# UnitedBalkan E7 – garaže, parking i policijski depo

**Kumulativni TEST paket E5.3 + E6 + E7.** Ne kombinuj ranije ZIP arhive. Sadrži UB resurse, SQL, konfiguraciju i testove, ne kompletan Qbox/FXServer. Niti prethodne faze niti E7 nisu izvršene u GTA/FiveM igri. Ne instalirati na produkciju bez provjere.

## Instalacija
1. Backup servera i baze; zaseban testni FXServer i testna kopija baze. Osiguraj postojeće Qbox/ox resurse, Qbox SQL i OneSync. MariaDB 10.5+.
2. Ako UB migracije nisu ranije izvršene, nakon čiste Qbox sheme izvrši **sql/INSTALL_FRESH_E7.sql** u odabranoj bazi s prekidom na prvoj grešci. Ne koristi --force. Ako je instaliran E6, jedina nova migracija je **resources/ub_vehicles/sql/ub_vehicles_E7.sql**. Ako je instalirana bilo koja druga ranija faza, koristi sql/MIGRATION_ORDER.txt, provjeri shemu i izvrši samo nedostajuće migracije. Ne ponavljaj stare DDL naredbe naslijepo.
3. Izvrši sql/VERIFY_E7.sql. Provjeri missing table/column, duple tablice, proceduru i triggere, nekonzistentne state redove, neriješene račune, pending zapljene. Zadnji rezultat navodi garaže bez izlazne tačke (potrebno mapiranje, nije greška SQL).
4. U ox_inventory/data/items.lua unutar postojeće return tabele dodaj ub_document iz resources/ub_documents/install/items.lua; ne zamjenjuj cijeli items.lua.
5. Zamijeni UB resurse iz resources/. Sačuvaj server.cfg licence, DB string, endpoint, admin podešavanja. Ne pokreći legacy_resources/ ni review_disabled/. Uključi jednom „exec ub_e7.cfg” (osnovne Qbox ensure linije samo jednom).
6. **Jedan sistem privatnih vozila:** E7 koristi Qbox state 0/1/2 i UB VIN/stored_garage_id/ub_impound_id. Ne pokretati paralelno qbx_garages ili druge garage, impound, fuel, persistence resurse koji mogu samostalno spawnovati/brisati ili upisivati isti VIN. Provjeri konfiguraciju i zavisnosti Qbox vehicle persistence; ne uklanjaj qbx_core, qbx_vehiclekeys ili potrebne framework resurse. Qbox native state 1 bez UB garaže / state 2 bez UB depo zapisa traži ručnu migraciju, ne otključava se automatski. E7 ne pretvara nepoznate zapise u slobodna vozila.
7. U konzoli izvrši ubcheck, zatim ingame listu ispod. Stare README faze opisuju ranija ograničenja (koristi nove SQL/cfg nazive iz ovog dokumenta).

## Funkcionalnost E7
- 4 javne cestovne garaže (Legion, Del Perro, Sandy, Paleto), marina, avio hangar i policijski depo. Svaka javna garaža ima 12 mjesta po igraču, besplatna, odvojeni tipovi vozila. Sve navedene pozicije su draft; mapirati i provjeriti visinu, ulaz/izlaz, navigaciju, dovoljnu širinu i plovnost u igri.
- Male garaže: 2 mjesta ukupno, vezane za konkretan ID kuće/stana, besplatne uz već postojeću nekretninu. Vlasništvo se provjerava direktno iz aktuelnog ub_properties reda (ne prepisuje se vlasnik na zahtjev klijenta). Bivši vlasnik može preuzeti samo svoja ranije spremljena vozila, ne može novo spremiti. Stanari nemaju automatski pristup, zasad samo vlasnici.
- Velike garaže: 10 mjesta ukupno, level 8+, administrator određuje cijenu i lokaciju. Kupovina uz potvrdu i bankovni debit, puni iznos u budžet kroz property_tax, bez automatskog ponavljanja. Nema unaprijed kreiranih BUY privatnih garaža bez mapiranja.
- Ovaj korak **ne reinstalira kupovinu/prodaju samih kuća/stanova** (legacy transakcije nekretnina ostaju zaključane kao u E5.3), samo vezuje garažu za aktualno vlasništvo iz baze. Nema fizičkog enterijera niti lažnih lokalnih kopija vozila; meni na ulazu prikazuje vlastita vozila.
- /garaza: lista i GPS, na ulazu meni. /spremivozilo: parkiraj uz ulaz, ugasi motor, izađi i priđi vozilu. Server provjerava vlasništvo, VIN, dozvolu pristupa garaži, tip vozila, kapacitet, zaustavljenost, prazna sjedišta i konkurentne transakcije. Nakon DB potvrde briše mrežno vozilo. /garaza na ulazu omogućava preuzimanje samo vlastitih vozila, na provjerenom slobodnom izlazu, bez spawnanja u igrača. Bez važećeg izlaza nema spremanja/preuzimanja. /v iz garaže/depoa vodi u odgovarajući meni, ne spawn.
- /parkiraj: vozač privatnog praćenog vozila u mirovanju čuva stvarne serverske koordinate, gorivo, kilometražu i poznatu štetu, automobil ostaje na mapi. Na sljedeći puni restart može se preuzeti na zapamćenoj lokaciji ako je slobodna. Kod hot-restarta resursa stara mrežna vozila mogu ostati neprihvaćena: blokira se ponovno spawnanje po tablici/VIN-u, ne usvajamo proizvoljne statebag vrijednosti. Koristi puni restart testnog servera umjesto hot-restarta.
- /zaplijeni: samo policijski job (police/mup/saobracajna/krim/specijalna) na dužnosti, uz obavezan razlog (5–200 znakova), prazno, zaustavljeno, praćeno privatno cestovno vozilo drugog igrača u blizini. Sprema VIN, vlasnika, službenika, razlog, datum i fiksnu naknadu. Bez trenutnog brisanja zauzetog auta i bez zapljene vlastitog auta. Nije fizički posao šlepe; vozilo se administrativno uklanja s mape nakon DB potvrde.
- /depo: popis svojih zaplijenjenih vozila, razlog, GPS, naknada. Samo na lokaciji i uz potvrdu cijene: motocikl 180$, skuter 150$, standardni auto 250$, kombi/poljoprivredno 300$, autobus/kamion 400$. Banka -> državni budžet (fine), potom vozilo ide u garažu depoa za preuzimanje. Nema policijske gotovinske nagrade. Nema roka zadržavanja (može odmah platiti); iznose i kapacitete sam postavio kao privremeni balans u shared_garages.lua.
- Poznati engine/body health, gorivo, kilometraža, stanje kvara, bitmaske guma/stakala ostaju po VIN-u kroz spremanje/preuzimanje. E6 ograničenja native-a ostaju: oštećeno vozilo može biti blokirano za spawn kada server ne može potvrditi vraćanje engine/body. Ne tvrdi da su modifikacije laka/tuninga po Qbox mods potpuno integrisane.
- Journal prije naplate; DB promjena stanja i payment status (release/buy) u jednom multi-table UPDATE. Ako Qbox debit, treasury ili SQL ne potvrde operaciju, journal ostaje na ručnoj provjeri (pending/debited/debit_review). Ne brisati ili automatski ponavljati. Ako brisanje vozila poslije DB upisa ne uspije, ne spawnati drugi primjerak; retry spremanja/zapljene samo nad istim praznim praćenim vozilom. Po potrebi ručno uskladiti zapis i mrežni entitet na testnom serveru uz backup.

## Administracija lokacija
U server.cfg odobri samo pouzdanoj grupi: add_ace group.admin ub.garage.admin allow
- Stani na ulaz, /kreirajgarazu velika 35000 Naziv garaže
- Stani blizu ulaza kuće/stana (do 60m), /kreirajgarazu mala ID_nekretnine Naziv
- Nakon dobijanja ID-a stani na izlazno parking mjesto (5–60m od ulaza), okreni se u smjeru vozila, /garazaspawn ID
- Za javne garage koordinate u SQL-u se ne prepisuju ponovnom migracijom. Na terenu koriguj ulaz i izlaz prije produkcije. Koristi sigurno mjesto bez objekata, vozila i pješaka; za avio vozila veliki slobodan prostor.

## Test plan
1. Novi karakter, ubcheck, kupovina i spawn privatnog vozila; /parkiraj pa puni restart, provjeri kilometražu/gorivo. Prethodne E6 i B/D/E5 funkcije testiraj prema njihovim README.
2. Javna garaža: /spremivozilo, /v ne izvlači auto, preuzimanje samo uz garažu, drugi igrač nema pristup tom vozilu; zauzeta izlazna tačka odbija spawn. Tip plovilo/letjelica ne može u cestovnu garažu.
3. Mala garaža: popuni 2 slota, 3. odbij; promjena vlasnika nekretnine, stari vlasnik može samo preuzeti svoje vozilo. Velika: level 7 odbijen, level 8 potvrda, debit jednom i 10 mjesta.
4. Policija: off-duty odbij; okupirano vozilo odbij; legalna zapljena, /v i prodaja blokirani; drugi igrač ne može preuzeti; vlasnik plaća jednom, auto u garaži depoa, preuzimanje. Nedovoljno sredstava / dupli token / prekid transakcije na testnoj bazi.
5. Testiraj stvarne FiveM native, Qbox verzije, MariaDB migracije, konkurenciju resursa. Statički i mock testovi nisu live garancija.

## Testovi u paketu
tests/static_audit.py, tests/test_jobs_flow.lua, resources/ub_vehicles/tests/test_fuel*.lua, test_maintenance*.lua, test_garage_flow.lua, test_ui.js. Provjera Lua/JS sintakse, manifest putanja, literalnih UB callbackova/exporta, te mock ownership/capacity/domain/state/timing/payment. Dva ranija upozorenja za legacy events ostaju.
