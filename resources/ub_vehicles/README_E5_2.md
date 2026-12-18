# UnitedBalkan – E5.2 / ub_vehicles 1.5.2

Kumulativna zamjena resursa E5.1. Ovaj dokument ima prednost nad starijim README_E5.md za sistem goriva. Ne mijenja poslove, bankarstvo, dokumente ni osnovicu zarade.

## Instalacija
1. Napravi backup baze i trenutnog foldera ub_vehicles. Zaustavi FXServer (ne samo resource restart, jer prethodne mrežne entitete kod ne preuzima automatski).
2. Ako je E5/E5.1 već instaliran, izvrši samo sql/ub_vehicles_E5_2.sql. Ako nije, izvrši nedostajuće migracije ranijih faza redom, uključujući E5 prije E5.2. Ne ponavljaj stare ALTER TABLE naredbe.
3. Zamijeni cijeli folder ub_vehicles iz ovog ZIP-a. Zadrži prethodno instalirane ub_core, ub_documents, ub_properties, ox_lib, oxmysql i qbx_core. Uključi OneSync.
4. Pokreni testni server. Provjeri postojeće fuel/key/garage resurse prije isključivanja njihovog upravljanja gorivom; ovaj modul je jedini predviđeni pisac vlastitog stanja goriva. Provjeri da su player_vehicles i nove tabele InnoDB.
5. Provjeri UI, SQL, pumpne lokacije i native funkcije opisane ispod. Ne puštaj na produkciju bez testa.

## Komande i postupak
- /gorivo (ili /punjenje): izađi iz vlastitog spawnovanog vozila, ugasi motor, priđi vozilu unutar odgovarajuće servisne zone. Odaberi količinu, cijena i vrijeme su prikazani. Potvrdi. Plaća se s banke tek nakon serverove potvrde završetka. Prekid prije početka obrade naplate ne naplaćuje niti djelomično puni.
- /kanister: jedan trajni lični kanister kapaciteta 20 L, benzin ili dizel. Može se dopuniti na cestovnoj pumpi i presuti u vlastito kompatibilno cestovno vozilo izvan pumpe. Prenos ne naplaćuje drugi put. Ne miješa različite vrste goriva dok nije prazan. Kanister je zaseban DB zapis po karakteru, nije ox_inventory item i ne može se trgovati, baciti ili ukrasti. Početni prazan kanister je besplatan.
- Raspoloživa količina i zaliha zavise od prethodnih kupovina i rezervacija. Cijene i količina ne prihvataju se od klijenta. Najmanja dopuna 0.1 jedinica. Zbog cjelobrojne ekonomije ukupni račun zaokružuje se naviše na cijeli dolar (UI prikazuje taj iznos).
- HUD prikazuje stanje goriva/baterije i upozorenje ispod 15%. Prazan rezervoar gasi motor; ponovno pokretanje zahtijeva dopunu. Server čuva količinu, engine cutoff je klijentski uz serverski pokušaj gdje native postoji; nije anticheat.
- Cestovna vozila: 5 servisnih zona. Brodovi: Puerto Del Sol i Alamo Sea. Avio gorivo: LSIA i Sandy aerodrom. EV: Voltic, Surge, Raiden (katalog); dodaj ih u zalihe željenih salona po postojećem E2 postupku. Ne dodaju se automatski u salone. Stara kolona ub_fuel_litres zadržava naziv radi kompatibilnosti; u električnim vozilima predstavlja kWh.

| Vrsta | Cijena | Brzina dopune |
|---|---:|---:|
| Benzin | $1.50/L | 2 L/s |
| Dizel | $1.30/L | 2 L/s |
| Avio gorivo | $2.50/L | 3 L/s |
| Struja | $0.40/kWh | 1 kWh/s |
| Prenos iz kanistera | Besplatno | 0.7 L/s |

Minimalno trajanje 4 sekunde. Avio/EV cijene, brzine i zalihe su predložene postavke srednje ekonomije; promijeni shared_fuel.lua i SQL konfiguraciju po želji.
Potrošnja se računa iz serverski opaženog kretanja i vremena. Ako server nudi engine state, uzimamo ga za ler; inače je ler gruba procjena prema vozaču u sjedištu. Brodovi/avioni troše prema satnici kada se kreću ili rade. Nema simulacije RPM-a, tereta ili temperature.

## Zalihe, naplata i oporavak
Zalihe su trajne i ne resetuju se po paydayu. Cestovna goriva počinju na 10.000 L, marina na 8.000 L, avio gorivo 15.000/20.000 L, EV na 3.000 kWh.
- ACE: add_ace group.admin ub.fuel.restock allow
- /ubgorivozaliha route68 petrol 5000 – dopuna do kapaciteta. Konzola: ubgorivozaliha route68 petrol 5000. Nema klijentskog mrežnog eventa za restock.
- Export GetFuelStationStock(station,kind) je samo za čitanje. Id stanice i vrste u shared_fuel.lua. Kamiondžijska cisterna i poslovni prihod pumpi nisu još integrisani; gorivo trenutno predstavlja trošak ekonomije.

E5.2 vodi ub_fuel_operations. Stanje rezervoara/kanistera, zaliha i status complete se ažuriraju jednom SQL multi-table naredbom; bankovni debit u ub_core je odvojen i ne može se garantovati end-to-end atomskost. U slučaju nejasnog rezultata journal ostaje pending/debited/debit_review i blokira nove dopune; za vozilo i spawn/prodaju. Ne izvršavati automatski novu naplatu.
Administrator: prvo uporedi bankovni dnevnik sa referencom fuel2_ID, ub_fuel_operations i stvarno stanje vozila/stanice/kanistera. Tek nakon provjere, ručno uskladi stanje ili povrat novca, označi odgovarajući zapis complete/cancelled, pa restartuj server da se poništi in-memory blokada. Zadržan je i stari ub_fuel_purchases dnevnik.
Primjer dijagnostike (read-only):
```sql
SELECT * FROM ub_fuel_operations WHERE status NOT IN ('complete','cancelled');
SELECT * FROM ub_fuel_purchases WHERE status NOT IN ('complete','cancelled');
SELECT * FROM ub_fuel_stock ORDER BY station,fuel;
```

## Testovi i ograničenja
- Lua 5.4 syntax parser: svi Lua fajlovi; tests/test_fuel.lua i tests/test_fuel_flow.lua (mock server, Qbox, SQL).
- Node syntax i tests/test_ui.js (mock DOM/NUI). Testovi ne potvrđuju stvarnu SQL semantiku niti FiveM API.
- Dinamički NUI ima lokalni sintetički zvuk. Model mlaznice, kanistera i animacija su postojeći native props/anim; crijevo/električni kabl je lokalni rope uz fallback linijske grafike kad je pronađen pumpni objekt. Modeli/attach offseti, zvuk i animacija zahtijevaju ingame test i tuning. EV koristi generičku mlaznicu kao privremeni konektor; nema posebne mapped punionice. Ako nema fizičkog pumpnog objekta u blizini, nema vidljivog crijeva. Sve servisne zone su konfiguracijske približne lokacije, naročito marine i aerodromi; nisu fizički mape novih pumpi.
- HUD i effect nisu mrežno sinhronizovani drugim igračima kao rekviziti. Samo privatna vozila koja je ub_vehicles sam spawnovao; flotna/NPC/poslovna vozila i vanjski garažni spawner nisu obuhvaćeni.
- Potrebno ingame: naplata, ponovljeni zahtjev, prazan rezervoar, prekid kretanjem/upaljenim motorom/smrću/izlaskom, dva kupca iste zalihe, nedovoljan bankovni saldo, prazan kanister, pogrešno gorivo, usidren brod, parkiran avion, EV, restart i ponovna pojava stanja. Potreban test stvarne SQL migracije i stvarnih native funkcija.
