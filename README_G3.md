# UnitedBalkan G3 — budžeti, kase i plate organizacija

Kumulativni TEST checkpoint G3. Nadograđuje G2 bez zamjene prethodnih A–F sistema. G3 ne aktivira policijske akcije, ilegalne poslove, duty, izdavanje opreme ni flotu organizacija.

## Model finansija

- /organizacija → Finansije organizacije: član vidi vlastitu platu, uplate i ličnu evidenciju. Čin, kojem je admin dodijelio pravo Finansije (bit 16), vidi sve transakcije (posljednjih 40), stanje kase i zauzeće limita plata. Član može uplatiti svoj novac u aktivnu organizaciju. Sredstva su zajednička, nisu štedni račun člana i ne vraćaju se automatski pri izlasku.
- Legalna kasa ide preko ličnog bankovnog računa. Kriminalne organizacije imaju i zasebnu ilegalnu kasu: isključivo već klasifikovani ilegalni keš, ne običan ili neklasifikovani keš. Nema pretvaranja ilegalnog novca u bankovni novac putem organizacije. Pranje novca nije uvedeno niti prošireno ovom fazom.
- Lider/ovlašteni član može podizati sredstva privatne legalne ili kriminalne organizacije, samo iz odgovarajuće kase. MUP, pravosuđe i vlada NE dozvoljavaju privatne isplate iz javnog budžeta. Admin također ne može tim menijem prebaciti javni novac na lični račun.
- /orgadmin → odabrana organizacija → Finansije i budžet: administrator s ACE ub.org.admin upravlja državnim dotacijama i povratom novca u državni budžet javnih organizacija, te vidi evidenciju. Dotacije zahtijevaju aktivnu organizaciju i stvarno raspoloživa državna sredstva; povrat je moguć i iz deaktivirane organizacije. Rutinska dotacija ne koristi rezervno finansiranje.
- Predloženi sigurnosni limiti: maksimalno $10.000 po članskoj uplati/isplati, $20.000 po organizaciji i serverskom satu za povlačenja, $50.000 po državnom prijenosu, $1.000.000 po kasi. Ponuda traje 25 sekundi, vezana je za karakter, iznos, vrstu prijenosa, org/revision i sesiju. Potvrda se može iskoristiti samo jednom. Ovi limiti su infrastrukturalna pravila u shared/organizations.lua i odgovarajućim SQL procedurama, nisu dio adminsko-igračkog podešavanja. Mijenjati sva mjesta i testove zajedno.

## PayDay

- Plata čina (0–5000) i ukupan plafon plata organizacije (0–100000) po serverskom satu uređuju se kroz isti zajednički NUI u /orgadmin. Nula znači nema isplate. Promjene se primjenjuju na naredni kvalifikovani payday. Nema nove zasebne isplate u istom satu.
- Aktivno članstvo u trenutku primljenog paydaya, postojeći minimum aktivnog vremena (30 min), dovoljan novac i raspoloživi limit. Isplaćuje se cijela plata na račun ili ništa; nema djelimične isplate, retroaktivnih isplata ni offline plate. Ako limit ili sredstva nisu dovoljni, igrač dobija obavijest. Red obračuna je postojeći red paydaya, ne prioritet ranga. Duty i njegov uticaj na obračun planirati u G5.
- Civilni posao i organizacijska plata isplaćuju se odvojeno. Osnovica i limit civilnog posla ostaju kakvi su bili. Ako nema civilnog posla, a organizacijska plata je isplaćena, nema dodatne naknade za nezaposlenost.
- MUP, pravosuđe i vlada koriste legalnu kasu, a nedostajući iznos uzimaju iz državnog budžeta. Samo MUP može koristiti postojeću politiku rezervnog finansiranja ako redovni budžet nije dovoljan (postojeći EMS/vatrogasni posao nije promijenjen). Državni budžet se ne resetuje kod migracije. Ostale organizacije finansiraju plate isključivo iz vlastite legalne kase. Ilegalni saldo nikad ne finansira bankovnu platu.
- Predložene početne vrijednosti samo za netaknute, neaktivne predloške G1 (revision=1, bez članstva); ništa se ne aktivira i nema automatske početne dotacije:

| Organizacija | Čin 1 | Lider (čin 10) | Ukupan plafon |
|---|---:|---:|---:|
| MUP | $155 | $230 | $6.500 |
| Pravosuđe | $140 | $210 | $2.600 |
| Vlada | $125 | $195 | $2.200 |

Ostali činovi i privatne/kriminalne organizacije ostaju bez novih zadanih plata. Već uređene organizacije se ne prepisuju. Administrator određuje konkretne iznose u igri.

## Trajna evidencija i oporavak

SQL InnoDB journal ub_org_finance ima jedinstvenu potvrdu po transakciji i jedinstveni (citizenid,salary_hour) za platu. Operacije zaključavaju organizacijski red i provjeravaju stanje/ulogu. Isplate iz kase i državnog budžeta rezervišu sredstva prije knjiženja walleta; uplata u kasu potvrđuje se nakon debitiranja walleta. Dvije odvojene komponente (Qbox wallet Save i SQL) ne mogu garantovati zajednički atomski commit: prekid u tom intervalu može ostaviti stanje pending/review. Takva transakcija se nikad automatski ne ponavlja niti vraća. Neriješen zapis blokira samo finansijske radnje i sljedeće paydaye tog karaktera. Ostali članovi nisu blokirani; rezerva ostaje zauzeta, a sumnjiva uplata zauzima kapacitet kase. Admin vidi status i broj zapisa za provjeru. Upis klasifikacije novca, ub_core_money (razlog ub-org:<id>), saldo Qbox igrača, ub_payday_runs, ub_org_finance i ub_state_ledger služe za ručnu rekonstrukciju uz backup. G3 nema automatsku kompenzaciju niti admin dugme za brisanje pending/redova. Nemoj brisati evidenciju, ručno ponavljati isplatu ili nagađati je li novac stigao. Potvrdi trajno spremljeni novac i sve povezane zapise prije korekcije uz zaustavljene resurse.

## Instalacija i provjera (TEST kopija)

1. Backup baze, resursa i server.cfg. Zaustavi sve UB resurse; zadrži Qbox, licence, oxmysql/ox_lib/ox_inventory i sve postojeće konfiguracije. Koristi cijeli skup 9 aktivnih resursa zajedno, ne miješaj G2 i G3 fajlove. legacy_resources/review_disabled nisu aktivni.
2. Čista postojeća Qbox baza: samo sql/INSTALL_FRESH_G3.sql (40 migracija), ne izvršavati ranije fresh skripte zajedno. Potvrđena G2: samo resources/ub_core/sql/ub_organizations_G3.sql. Za ostale faze koristi MIGRATION_ORDER.txt prema stvarno primijenjenim migracijama. MariaDB 10.5+ InnoDB, izvršiti sa SQL klijentom koji prekida na grešci; migracije uključuju DDL i nisu sve jedna transakcija.
3. Provjeri sql/VERIFY_G3.sql i ubcheck. Koristi exec ub_g3.cfg umjesto starog UB profila; zadrži ispravnu ACE konfiguraciju i ne pokreći paralelni native Qbox payroll koji bi duplicirao ovu isplatu. Nije dovoljno da nema konzolnih grešaka: provjeriti i efekte.
4. Prije uvrštavanja na produkciju izvrši tests/G3_LIVE_SQL_TEST.sql na odbačivoj, migriranoj kopiji baze koristeći namjenske Qbox testne karaktere prema uputi u datoteci. Test privremeno mijenja državni budžet i ne smije se izvršiti na live bazi.
5. Ingame provjeri: legalna i kriminalna org, uplata/isplata i stvarni saldo oba walleta, član bez pravo Finansije, javna org bez isplate lideru, ACE admin dotacija/povrat, promjena čina i plafona, dupli klik i istek 25 s, dva igrača i isti limit, restart i prekid spremanja, stvarni payday s civilnim poslom i bez njega, ilegalni keš koji ostaje ilegalan, limit kase, neaktivne org, nedovoljan državni budžet i MUP rezerva. Potvrdi realno trajno stanje nakon ponovne prijave, audit, NUI ESC/fokus i 720p/1080p.

## Rezultati

- tests/run_all.py: 43 mock test datoteke prošle; 184 Lua parse / 18 JS parse; statički audit 0 grešaka i 0 upozorenja.
- tests/check_package.py: 40 migracija, odgovarajući fresh SQL, 9 aktivnih i 9 karantenskih resursa, provjereno.
- Mock preflight namjerno testira nedostajuće kolone, indekse i procedure te upozorenja za ugašene opcionalne sisteme. Njegov izlaz nije nalaz s tvog stvarnog servera.
- Pravi MariaDB SQL, Qbox Save ponašanje, OneSync/FXServer i CEF NUI nisu testirani u ovoj radnoj okolini. Rezultate testova čitati kao provjeru logike, ne kao potvrdu spremnosti za produkciju. Nema promjena na tvom stvarnom serveru.

Sljedeće: G4 — vozila, uniforme i oprema organizacija (admin konfiguracija i ovlaštenja). 
