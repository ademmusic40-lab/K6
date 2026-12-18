# UnitedBalkan G6.6 — Kriminalistička policija i istrage

Kumulativna razvojna verzija G6.6 nad G6.5. Nije potvrđena na živom FiveM serveru ili MariaDB bazi.

## Korištenje

- /mup > Kriminalistička policija; /istrage, /novipredmet, /predmet [ID], /dokazi [ID].
- Iste zajedničke UBUI komponente kao ostatak servera.
- Na dužnosti, u istoj policijskoj organizaciji: istražitelj i evidencija dokaza po zadanim rankovima 3–10; upravljanje predmetima 4–10. Ovlaštenja se pojedinačno uređuju kroz postojeći organizacijski meni.
- Istražitelj vidi dodijeljene predmete; rukovodilac sve predmete svoje organizacije. Rukovodilac može predmet dodijeliti trenutno prisutnom istražitelju na dužnosti.
- Otvaranje: naslov, opis, kategorija iz RP kataloga, nizak/srednji/visok prioritet. Kategorija nije automatska optužba ili presuda.
- Predmet: otvoren, na pregledu, zaključen. Za slanje na pregled potrebna je bilješka, povezan zapis ili dokaz. Za zaključenje na pregledu svi evidentirani dokazi moraju biti arhivirani (ili evidentirane dispozicije). Ishodi: riješen, nedovoljno dokaza, proslijeđen; rukovodilac može ponovo otvoriti predmet sa obrazloženjem.
- Bilješke tipa zapažanje, razgovor, lokacija, trag; lokacija dolazi sa servera. Bilješka o razgovoru je službeni zapis policajca, nije izjava potvrđena od strane drugog igrača.
- Osumnjičeni, svjedok, žrtva ili osoba od interesa samo iz uspješne identifikacije iste organizacije (24 sata); moguće povlačenje pogrešne uloge uz razlog, bez brisanja historije. Dosje prikazuje samo aktivne predmete vidljive službeniku.
- Povezuju se postojeće potvrđene identifikacije, hapšenja, prekršaji/predmeti G6.3, potjernice, zaključeni pozivi i saobraćajni zapisi/zaključene vuče iste organizacije.
- Dokazni registar: isključivo već potvrđene G6.2 zapljene iz zaključenog hapšenja. Jedinstven zapis, bez duplikata. Evidentirano (secured), arhivirano (archived), za predmete i evidentirana dispozicija (disposal_recorded; rukovodilac). Novac se samo arhivira; nema isplate, povrata, stvaranja, fizičkog skladišta ili ponovnog uništavanja stvari. Ove promjene su stanja evidencije, ne stvarno premještanje inventara.
- Svaka uspješna izmjena ima broj revizije i audit zapis; transakcija sprječava prepisivanje iz zastarjelog menija.
- Zadane granice: 30 aktivnih predmeta po organizaciji (serverska provjera pri otvaranju; istovremena otvaranja mogu kratko preći granicu), 30 sekundi između otvaranja po karakteru, 200 bilješki, 100 uloga, 200 vezanih zapisa i 200 dokaza po predmetu. Postoje konfigurabilna ograničenja učestalosti zahtjeva i prikaza stranica.

## Instalacija

1. Zaustaviti server i napraviti backup postojeće baze i resursa.
2. Ako je baza nova, koristiti sql/INSTALL_FRESH_G6_6.sql (50 migracija) prema postojećim uputama za osnovni Qbox/oxmysql. Ako je G6.5 već uredno instaliran, primijeniti samo migraciju #50: resources/ub_police/sql/ub_police_G6_6.sql. Ako je starija, izvršiti nedostajuće migracije redoslijedom sql/MIGRATION_ORDER.txt. Ne uvoziti fresh SQL preko postojeće baze.
3. Prenijeti usklađene resurse iz kumulativnog paketa; koristiti ub_g6_6.cfg kao profil za provjeru zavisnosti i redoslijeda pokretanja, ne prepisivati lične konekcijske/ACE postavke. Legacy resursi u karantenu ostaju isključeni.
4. Izvršiti sql/VERIFY_G6_6.sql te /ubcheck. Prijašnji README dokumenti opisuju historiju modula; u slučaju razlika važe najnoviji fajlovi i migracije.

## Provjera

- python tests/check_package.py
- python tests/build_schema_contract.py
- python tests/run_all.py
- Rezultat lokalnih testova: tests/G6_6_TEST_RESULTS.txt.
- tests/G6_6_LIVE_SQL_TEST.sql je pripremljen za testnu bazu sa svih 50 migracija; ne pokretati na produkcijskoj bazi. Nije izvršen na stvarnom DB serveru.

U igri provjeriti dvije policijske organizacije, različite rankove, rad na dužnosti i van dužnosti, dodjelu drugom istražitelju, konkurentne revizije, nevažeću identifikaciju, GPS bilješku, duplikat zapljene, gotovinu i zabranu dispozicije gotovine, zatvaranje s aktivnim dokazom, korekciju/ponovno otvaranje, /dosje i opstajanje podataka nakon restarta. Provjeriti pristup i fokus NUI menija na stvarnom klijentu. 

Nema automatske forenzike (otisci, kamere, DNK), fotografija, fizičke arhive dokaza, automatske integracije budućih ilegalnih poslova ili automatske presude. G6.5 vuča i depo i dalje su logički/virtualni (ne potvrđeno fizičko parkiranje). 
