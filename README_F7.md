> HISTORIJSKA DOKUMENTACIJA. Za trenutnu kumulativnu instalaciju koristi README_F8.md.

# UnitedBalkan F7 — stvarni transport tereta (TEST)

Nastavlja se na F6 i ostaje u kumulativnoj radnoj verziji. Nema novog ZIP-a prije F8. Kamiondžija više ne dobija generički checkpoint. Uslovi ostaju level 12, C + CE, osnovica $106, redovni limit $1850/payday, otkaz nakon 11 paydaya. Koristi dodijeljeni Packer iz postojeće flote.

## Rute i zarada

| Kod | Teret | Prikolica | Količina | Zarada |
|---|---|---|---:|---:|
| wood | Baza drvosječa → pilana | trailerlogs | 6 balvana | $350 |
| ore | Rudnik → fabrika | trailers | 5 jedinica | $350 |
| farm | Farmer → skladište hrane | trailers | 5 jedinica | $280 |
| goods | Skladištar → gradski depo | trailers2 | 5 jedinica | $300 |
| petrol68 / diesel68 | Rafinerija → Route 68 | tanker | 1000 L | $400 |
| petrol_davis / diesel_davis | Rafinerija → Davis | tanker | 1000 L | $400 |
| petrol_sandy / diesel_sandy | Rafinerija → Sandy Shores | tanker | 1000 L | $400 |

Radnik sve radi sam. U bazi kamiondžije zaustavi službeni Packer i otvori **/tura** (UB NUI, isti skin). Izaberi ugovor sa dostupnom robom; na GPS tački pojavljuje se dodijeljena prikolica. Zakači je fizički putem vožnje unazad i potvrdi **/preuzmiteret** ili akciju u /tura; vozi do sljedeće GPS tačke; zaustavi kamion i potvrdi **/isporuciteret**. Ugovor možeš otkazati /otkaziteret ili NUI potvrdom. Zarada je ograničena preostalim limitom, isplaćuje se na payday; F6 Balkan Logistics dobija redovni udio od drugih radnika.

## Stvarna roba, rezervacija i sigurnost

Plaćeni, validirani istovar drvosječe proizvodi stvarnih 3 ili 6 balvana; plaćeni zadatak farmera/rudara/skladištara po jedinicu odgovarajuće robe. Trigger upisuje zalihu u istoj transakciji kao earnings update, samo uz povećanje freight_units. Ako je cap dosegnut i rad nema redovne isplate, ne stvara transportnu zalihu; ako je izvor pun, višak nije dostupan kamiondžiji. Nema automatske proizvodnje prilikom paydaya. Sirovine imaju konačne zalihe i odredišne depoe, ali potrošnja/prerada i veza s F3 veleprodajnim SKU-ovima nisu implementirane; admin može simulirati potrošnju. Rafinerija starta sa po 6000 L proizvedenog benzina/dizela; trenutno ju kontrolisano dopunjava admin. Fuel delivery zaista dodaje 1000 L u E5.2 ub_fuel_stock namijenjene pumpe, ne stvara drugu kopiju niti privatnom vlasniku pripisuje dodatnu zaradu.

Svaki ugovor rezerviše robu i jedan route slot/driver slot u SQL. Na otkaz ili restart vraća se tačno rezervisana količina (rezervisano mjesto ne mogu zauzeti nove sirovine); na isporuku se istovremeno prenosi zaliha i upisuje plata + trajni receipt. SQL ponovljeni complete/cancel ne može ponoviti operaciju. Ako je odredište popunjeno u međuvremenu ili je dostignut cap, kompletiranje odbijeno; čekanje ili otkaz. Ugovor najviše 1 sat, gubitak kamiona/prikolice/posla, teleport ili >15 s razdvojenosti za vrijeme transporta prekida ugovor. Server prati uslove radnog odnosa, dodijeljeni entitet, udaljenost stvarne prikolice i truckera, vrijeme, pređenu udaljenost, stanje i GPS. Klijent provjerava mehaničko kačenje na kamion pri preuzimanju i isporuci. Ako FiveM server izlaže GetVehicleTrailerVehicle, provjera je i serverska; ako nije, fallback je stvarna blizina i paralelno kretanje entiteta, a ne nezavisna potvrda hitcha. Ovo je odbrana od osnovnih zloupotreba, nije anticheat garancija. Provjeriti tačan model i hitch u igri. Gubitak SQL potvrde zadržava receipt i oporavak; postojeća starija worker-pay logika i drvosječa nisu prepravljeni u sveobuhvatni idempotentni journal za nejasan odgovor konekcije.

## Mapiranje

Rute su namjerno deaktivirane dok admin ne odabere stvarne slobodne tačke za prikolice i istovar (dug kamion sa prikolicom treba prostor). ACE ub.business.admin. Stani pješke tamo gdje treba da stoji prikolica, okreni se željenim smjerom i upiši:
- /teretpunkt wood pickup (unutar 180 m baze drvosječa; druge sirovine analogno)
- /teretpunkt wood drop (kod ulaza/istovara pilane)
- /teretaktiv wood 1
- /teretaktiv wood 0 — ne prima nove ugovore; postojeći može završiti ili biti otkazan. Za remap nema aktivnog ugovora.
- Gorivo: mapiraj pickup u stvarnoj rafineriji i drop do 75 m odgovarajuće pumpe. Svaki aktivni pickup mora imati najmanje 20 m razmaka od drugog. Ne mapirati na javnoj cesti, ugrađenim objektima ili neprohodnom terenu.
- /teretzaliha refinery diesel 6000 — kontrolisana dopuna; /teretzaliha sawmill wood -30 — simulirana potrošnja. Audit sprema admina i deltu, bez prelaska kapaciteta i bez diranja rezervisanog tereta. Ova komanda je samo admin alat, nije posao.

## Instalacija i provjere

Od F6 izvrši samo resources/ub_vehicles/sql/ub_logistics_F7.sql uz backup i zaustavljen server. Za praznu Qbox bazu sql/INSTALL_FRESH_F7.sql (35 migracija). sql/VERIFY_F7.sql, ubcheck, ubpending; ub_f7.cfg sa set ub_logistics_enabled 1; bez aktiviranja legacy resursa. F7 SQL ima 68 tabela, 602 očekivane kolone (uključujući osnovni Qbox contract), 18 UB triggera. tests/F7_LIVE_SQL_TEST.sql provjera na potrošnoj kopiji, ne na serveru koji se koristi. Lokalno nema MariaDB ni FXServera, tako da SQL izvršavanje, fizičko kačenje, render NUI, GTA modeli, koordinate i stvarni payday još moraju biti testirani. Ne tvrditi produkcijsku spremnost.

Ingame: mapiraj wood i diesel68; drvosječa istovari dva stabla, provjeri 6 balvana; drugi vozač preuzima prikolicu, nema duple rezervacije; istovari na pilani, provjeri 6 na odredištu, 350 za payday i proviziju firme; prekini rutu, vrati zalihu; testiraj odvajanje, tuđi kamion, restart, ograničenje zarade, puni depo/pumpu, puni izvor tokom rezervacije i istovremenu potrošnju goriva. Poslije svakog testa provjeri rezervisane količine, receipts i F6 journal. Provjeriti sve varijante rute i NUI na ciljnoj rezoluciji.

Preostalo za naredni modul: integracija raw depoa sa veleprodajom/retail lancem, automatski obrt zaliha rafinerije, veza specijalizovanih privatnih usluga sa ekonomijom, preostali pomoćni NUI prozori i zajednički in-game test. F7 uključuje logistiku, ne predstavlja da su svi specijalni servisi završeni.
