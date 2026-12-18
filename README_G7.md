# UnitedBalkan G7 — Kriminalne organizacije i teritorije

Kumulativna razvojna verzija nakon G6.6. Sve G1–G6.6 funkcije su uključene. Nema potvrde rada na živom FiveM/MariaDB serveru.

## Komande i prava

- /organizacija > Teritorije i kriminalna organizacija; /teritorije.
- /orgadmin > Teritorije kriminalnih organizacija; /teritorijeadmin. Samo individualni glavni admin (ub.org.head), ne običan admin, lider ili privatni vlasnik.
- /pranjenovca: isključivo aktivan član ulične bande, minimalni level 8, finansijska dozvola čina, aktivna dužnost i prisustvo pješke kod mapiranog sjedišta.
- Postojeći G1–G5 sistemi su kanonski: bande, mafije i MC klubovi; pozivi, činovi, privatna/delegirana nadležnost, limit 30 članova (glavni admin uređuje), /f, vozila, zaduženja opreme, garderoba, dvije kase. Nema novih duplikata registara, vozila ili novca. Legalna organizacija ne može koristiti G7 kriminalne funkcije.

## Teritorije

Glavni admin ode pješke na željenu lokaciju u glavnom svijetu, mapira centar i radijus 25–100m, unese naziv i razlog; aktivira u posebnoj radnji. Nema izmišljenih koordinata niti automatski aktivnih teritorija. Najviše 40, bez preklapanja (10m razmak), trajno u bazi. Moguće preimenovati, deaktivirati i neutralizirati uz razlog. Premještanje samo neaktivne neutralne zone; tip organizacije se ne može pretvoriti u legalni dok ima teritorije. Neaktivne zone ostaju u registru. Neaktivna vlasnička organizacija zadržava kontrolu dok glavni admin ne neutralizira.

Aktivni kriminalni član na dužnosti od čina 2 može započeti izazov unutar zone pješke, živi i slobodan (nije u zatvoru ili zadržan). Neutralna zona: 90 sekundi; rivalska: 120 sekundi, barem jedan aktivan član vlasnika online i na dužnosti u glavnom svijetu (i tokom izazova). Suparnički aktivni član u zoni prekida izazov, a članovi vlasnika na dužnosti dobijaju upozorenje. Ugasiti dužnost, napustiti zonu, sjesti u vozilo, biti uhapšen ili izgubiti članstvo prekida izazov na sljedećoj serverskoj provjeri. Uzorkovanje 2,5s, najveći dozvoljeni zastoj 7,5s; apsolutno kontinuirana detekcija kretanja između uzoraka nije garantirana. Izazov jednog člana po organizaciji i jedne organizacije po zoni, do pet istovremeno; 45s između pokušaja organizacije, 10 min zaštite nakon preuzimanja. Restart poništava nezavršene izazove, ne vlasništvo. 

SQL zaključava zapis zone, provjerava reviziju, status, članstvo, čin i aktivnu dužnost. Provjere pozicije, suparnika i vremena su serverske prije SQL završetka. Evidencija svake izmjene, uključujući mapiranje i promjenu kontrole. Izazov je RP mehanika prisustva; nema automatskog PvP damagea, oružja, plijena, XP-a, pasivne zarade ili policijske potjernice. Server export GetCriminalTerritoryAt(src) daje samo kontrolu zone i status za buduće poslove; sadašnji ilegalni poslovi ostaju zaključani do naredne integracije. GPS se koristi iz NUI menija.

## RP pranje ilegalnog novca

Postojeća klasifikovana ilegalna kasa bande -> postojeća legalna kasa iste bande. Nema direktne konverzije u privatni bankovni račun. Članovi mogu uplaćivati klasifikovani ilegalni keš kroz postojeći meni finansija. Naknada je 30% (zaokružena naviše na cijeli dolar); preostali neto ide u legalnu kasu. Naknada se uklanja iz server ekonomije, ne isplaćuje drugim igračima ili budžetu. 
Primjer: $1.000 -> $300 naknada -> $700 legalna kasa. $101 -> $31 naknada -> $70 legalna kasa.
Zadani raspon $100–5.000 i ukupni bruto limit $5.000 po organizaciji po kalendarskom server satu (nije lični payday). Odložene ili neriješene finansijske operacije organizacije blokiraju transfer. Potvrda ponude ističe za 25s; ponavljanja i zastarjela revizija odbijeni. SQL transakcija i jedinstvena potvrda sprječavaju duplikat; ne kontaktira se osobni novčanik. Nema stvaranja ilegalnog novca iz nepoznate gotovine. Mafia i MC ne mogu prati novac prema uslovu samo banda level 8+.

## Konfiguracija

resources/ub_core/shared/organization_crime.lua: trajanja izazova, zaštita, prag čina, ograničenje pokušaja, broj paralelnih izazova, radijus HQ. SQL ima hard limite: zone 40, radijus 25–100m, minimum naknade 30%, level >=8, transfer 100–5000, najviše 5000 po kalendarskom satu. Ne mijenjati fiksne ekonomske vrijednosti samo u Lua konfiguraciji; uskladiti SQL migracijom i testirati prije promjene. Granice trajanja i učestalosti koje SQL ne provjerava provodi server runtime.
set ub_crime_enabled 1 uključuje funkcije; osnovna vrijednost je isključeno. Testni profil uključuje G7, ali nijedna teritorija nije mapirana ili aktivna dok je admin ne kreira. Osnovne firme/poslovi i raniji moduli ne mijenjaju ekonomiju zbog teritorija.

## Instalacija

1. Zaustaviti server, napraviti backup resursa i baze. Na novoj Qbox/MariaDB bazi koristiti sql/INSTALL_FRESH_G7.sql (51 migracija); na potpuno instaliranoj G6.6 primijeniti samo migraciju 51: resources/ub_core/sql/ub_organization_crime_G7.sql. Ako je verzija starija, primijeniti nedostajuće migracije po sql/MIGRATION_ORDER.txt. Ne pokretati fresh skriptu na postojećoj bazi.
2. Kopirati usklađene aktivne resources; legacy_resources ne pokretati. ub_g7.cfg je test profil (ne prepisivati IP/kredencijale/ACE). Individualni head ACE mora biti dodijeljen stvarnom glavnom administratoru.
3. Provjeriti sql/VERIFY_G7.sql i /ubcheck. Testirati /teritorijeadmin i /organizacija, mapirati i aktivirati zone. Ostaviti sve G7 funkcije isključene na produkciji dok ne prođu provjere.
4. testovi: python tests/check_package.py, python tests/build_schema_contract.py --check, python tests/run_all.py. Rezultat tests/G7_TEST_RESULTS.txt. tests/G7_LIVE_SQL_TEST.sql samo na zasebnoj testnoj bazi (nije izvršen ovdje).

Obavezni ingame test: dva aktivna kriminalna klana, različiti rankovi, neutralna/rivalska zona, offline vlasnik, zaštitni interval, prekid prilikom hodanja izvan zone ili pripadajućih policijskih stanja, rast/pad članstva, ponovni ulazak, server restart, dupli zahtjev, provjera skladišta i kase iz G4/G3, naknada/limit/replay pranja, pristup svim NUI menijima i GPS. Na testnoj bazi provjeriti SQL rollback na neispravnim zahtjevima, concurrent transfer i stale zone revision.

### Šta nije novo u G7
Zadržana postojeća zaduženja dozvoljene opreme i odvojene finansijske kase, nema novog slobodnog inventarskog stash/sefa za proizvoljne predmete. Nema automatske proizvodnje droge, trgovine oružjem, mehanike oružanog rata, reketa niti nagrada od teritorija. Ilegalni poslovi G8 i generičko skladište u narednim fazama. Prethodni G6.6 dokazni registar ostaje virtualan; isto vrijedi za G6.5 logičku vuču/depo. Niti raniji moduli nisu potvrđeni live testom.
