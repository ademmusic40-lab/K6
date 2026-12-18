> HISTORIJSKA DOKUMENTACIJA. Za trenutnu kumulativnu instalaciju koristi README_F8.md.

# UnitedBalkan F3 — zalihe, veleprodaja, snabdijevanje (TEST)

F3 je nastavak iste kumulativne radne verzije F2. U ovoj fazi se ne kreira zaseban ZIP; radni direktorij F3 postaje osnova za F4. U konačni paket ide samo jedna aktivna verzija svakog UB resursa, zajedničke migracije, uputstvo i testovi.

## Igrač

1. /firme → Moje firme → Upravljaj firmom → Zalihe. Pregled količine i kapaciteta po artiklu, nabavne cijene, stanje firme i posljednjih 15 narudžbi. Vlasnik mora imati novac u poslovnoj kasi iz F2. Trošak ide iz poslovne kase, ne iz igračeve banke.
2. Na lokaciji firme odaberi veleprodajno skladište, artikal i količinu. Potvrdi ponudu koja važi 30 s. Jedna aktivna narudžba po firmi. Narudžba rezerviše kapacitet i odmah knjiži rashod. Zaliha se još ne povećava.
3. GPS veleprodaje → Preuzmi robu pješke na označenoj lokaciji (12 s). GPS firme → Istovari robu na označenoj lokaciji firme (10 s). Server provjerava identitet, poziciju, vrijeme, status, narudžbu i kapacitet. Odlazak, smrt, prekid veze i promjena karaktera otkazuju samo trenutnu radnju, ne plaćenu narudžbu.
4. Narudžba u transportu ostaje u SQL bazi; nakon povratka na server vlasnik može nastaviti dostavu. Nakon istovara zaliha se poveća samo jednom. Za F3 radi se o RP teretnom manifestu, bez još vezivanja robe za konkretno specijalizovano vozilo, prikazivanja paketa ili dodjeljivanja ox_inventory predmeta.
5. Otkaz prije preuzimanja: puni povrat u poslovnu kasu uz posebni zapis povrata rashoda (provjera kapaciteta kase). Narudžba koja je već preuzeta ne vraća se automatski; završiti istovar. Ponuda se potvrđuje uz jednokratni token.
6. Otpis je trajno uklanjanje odabrane količine robe BEZ vraćanja novca. Vlasnik na lokaciji mora potvrditi količinu. Evidencija zalihe bilježi promjenu. Za prodaju firme potrebno je zatvoriti firmu, isprazniti kasu i zalihe te završiti/otkazati narudžbu, uz sve F1/F2 uslove.

## Konfiguracija i ekonomija

- Admin s ACE ub.business.admin fizički stane na željenu lokaciju i izvrši /kreirajveleprodaju [naziv]. Npr. /kreirajveleprodaju Veleprodaja LS. Maksimalno 12 lokacija, duplikat unutar 20 m odbijen. Ruta mora biti najmanje 80 m udaljena od ulaza firme. Nema nasumično postavljenih skladišta. ubcheck daje upozorenje ako nijedno nije postavljeno.
- Nabavna cijena je predloženo **60% osnovne F2 maloprodajne cijene**, nevezana za vlasnikovu promjenu cjenovnika. Cijena po jedinici je u centima, ukupna faktura se zaokružuje naviše na cijeli dolar. Primjer: voda $3.00 osnovna, $1.80 nabavna; 50 komada košta $90. Kapacitet vode 300, maksimalna pojedinačna narudžba 100. Ostali artikli imaju vlastite kapacitete.
- Predloženi parametri, ne konačni balans: resources/ub_core/shared/business_catalog.lua, UBBusinessCatalog.supply. Servisni/tuning artikli predstavljaju pakete materijala, ne gotova vozila ili prodajne usluge. Početno stanje zaliha 0.
- Ne dodjeljuje se oružje, municija, automobili, medicinski artikli ili drugi inventory predmeti direktno; potrebna je checkout integracija F4. Flota rent-a-car, gorivo u postojećem sistemu benzinskih pumpi i električna energija nisu zaliha u ovom modulu, jer imaju posebne postojeće sustave. Samo kanistri ulaze u F3 zalihe pumpi. Povezivanje stvarnih tankova i cisterni, kamiondžije/dostavljača i drugih poslova tek u F7.
- F2 knjiga prikazuje nabavku kao rashod i povrat kao umanjenje rashoda; uplate kapitala nisu prihod. Do F4 nema prihoda od trgovine. Operativni profit je trenutno **promet minus plaćeni neto rashodi** (novčani tok, ne obračun COGS po prodanim artiklima). Cijene i marže balance će se ponovo procijeniti u završnim fazama.

## Serverska arhitektura

Nove tabele: ub_wholesale_depots, ub_business_stock, ub_business_orders, ub_business_stock_moves. Sve su InnoDB. Cijena i količina potvrđuju se na serveru. SQL procedure zaključavaju kanonski red firme i izvode povezani rashod, rezervaciju, refund, prijem ili otpis u jednoj DB transakciji. Ne dira se Qbox banka (F2 uplate iz banke zasebno ostaju ne-atomske između Qbox i SQL). Jedinstveni ključ narudžbe, jedna aktivna narudžba i jedinstven prijem narudžbe štite od duplikata. Vlasnička revizija izoluje stare podatke. Server provjerava lokaciju svakih 500 ms tokom rada; ox_lib progress je samo prikaz.

Kada sljedeći modul bude mijenjao zalihe ili poslovni račun, koristiti isti commerce lock i zaključavati red firme prije ostalih poslovnih DML upita. Ne stvarati novu paralelnu kasu. Ne uređivati aktivne narudžbe, knjižene rashode ni vlasništvo direktno u SQL-u bez usklađivanja.

## Instalacija (za budući kumulativni paket)

- F2 kompletno instaliran: nakon backupa i zaustavljanja servera izvršiti samo resources/ub_vehicles/sql/ub_business_F3.sql jednom. Za prethodnu ili djelimičnu verziju koristi sql/MIGRATION_ORDER.txt.
- Čista Qbox baza bez UB instalacije: sql/INSTALL_FRESH_F3.sql (31 migracija). Ne ponavljati čisti installer nad postojećom UB bazom. Klijent mora stati na prvoj SQL grešci.
- sql/VERIFY_F3.sql: struktura 60 tabela / 494 ugovorenih kolona, 14 triggera, 3 nove F3 procedure, F3 indeksi i CHECK. Aktivan red narudžbe nije neuspješna finansijska transakcija. Pregledati i stare neriješene zapise.
- Zamijeniti svih 9 resursa kroz resources/, koristiti ub_f3.cfg, ne aktivirati legacy_resources ili review_disabled. Zadržati sopstveni server.cfg i Qbox konfiguraciju prema historijskom README_F2.md. Javne garaže ostaju isključene. Pokrenuti ubcheck / ubpending iz konzole, potom kreirati veleprodajnu lokaciju.
- F3 je pripremljen u radnom direktoriju, ne instaliran na live server. Stara dokumentacija je historijska; ovaj README je mjerodavan za F3.

## In-game testni plan

1. Napraviti testni market i veleprodajno skladište na različitim lokacijama. Kao vlasnik uplatiti $1000 u poslovnu kasu F2. Drugi igrač ne smije naručiti ili otpisati robu firme.
2. Naručiti 50 voda, potvrditi $90. Stanje kase $910, rashod $90, zaliha 0 do dostave. Probati neispravne SKU, količine, iznos i ponovnu potvrdu.
3. Doći na lokaciju preuzimanja, testirati otkaz progressa, napuštanje lokacije i ponovno preuzimanje. Nakon preuzimanja odlogovati se, ponovo ući, završiti istovar. Zaliha točno 50 i jedan zapis prijema. Nema promjene lične banke tokom nabavke.
4. Naručiti drugu robu, otkazati prije preuzimanja, provjeriti puni povrat. Poslije preuzimanja otkaz mora biti odbijen.
5. Otpisati određenu količinu, provjeriti evidenciju i da se novac nije promijenio. Prodaja firme sa zalihama ili otvorenom narudžbom blokirana čak i s praznom kasom. Nakon zatvaranja i čišćenja, prodaja koristi F1 logiku.
6. Restart testnog servera, pregled stanja zaliha, rashoda, narudžbi, cjenovnika. Testirati SQL procedure i rollback na potrošnoj bazi koristeći SQL klijent i stvarni oxmysql/Qbox.
7. Provjeriti stvarni CEF NUI i ox_lib progress, lokacije i rute na FiveM serveru. Ako je depo preblizu firmi ili nijedan depot nije postavljen, narudžba je nedostupna.

Automatizovani testovi u tests/F3_TEST_RESULTS.txt. Mockovi predstavljaju logiku SQL procedura, ne izvršavaju stvarni MariaDB. Nema tvrdnje da je cijeli gamemode spreman za produkciju bez live testa.

## Dalje

F4: prodaja pravim igračima iz stvarnih zaliha, validirani SKU → inventory/service mapping, server-side checkout, porez države, evidentiran prihod i sprječavanje kupovine iz praznih zaliha. F5: virtualni NPC kupci s ograničenim offline prihodom 20% i potrošnjom stvarnih zaliha. F6–F8: radnici, transportna integracija i završne provjere. Predloženi prvi objedinjeni paket F5, sljedeći F8.
