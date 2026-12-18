# UnitedBalkan — faza H: legalni poslovi

Kumulativni paket (sve prethodne faze do G9 + H). Ne miješati pojedinačne starije zipove s ovim paketom.
H uvodi 19 namjenskih serverom kontrolisanih radnih sekvenci; pet ranijih posebnih sistema ostaje integrisano.

## Instalacija (prvo testni server)
1. Zaustavi server; napravi sigurnosnu kopiju resursa i baze. Sačuvaj originalne Qbox/Ox resurse, mape, licence, MySQL konfiguraciju, ACE i postavke servera. U paketu je 10 aktivnih UB resursa; legacy_resources ne pokretati.
2. Ako je G9 već migriran, izvrši isključivo migraciju 62: resources/ub_jobs/sql/ub_civil_work_H.sql. Za starije faze izvrši nedostajuće migracije redom iz sql/MIGRATION_ORDER.txt, svaku samo jednom. Za novu UB bazu sa već instaliranim Qbox framework tablicama koristi sql/INSTALL_FRESH_H.sql. NIKAD fresh na postojećoj UB bazi.
3. Pokreni sql/VERIFY_H.sql. PostgreSQL nije podržan; predviđen MariaDB 10.5+ / oxmysql.
4. Učitaj ub_h.cfg umjesto starijeg UB test profila, nakon standardnog frameworka. Provjeri ACE za glavnog admina (ub.org.head). Profil je za testiranje; rizične sisteme drži isključenim dok ih ne testiraš. Puni restart servera.
5. /ubcheck i /ubpending; provjeri motor baze, rutine, triggere, preflight. Za H setr ub_civil_work_enabled 1 mora biti definisan prije starta ub_jobs.
6. /radnekonfig: glavni admin bira posao, navigira na A/B/C, fizički provjerava i snima vlastitu lokaciju, aktivira rutu. 38 nacrta namjerno nije omogućeno. Sve tri tačke moraju biti popunjene, čak i kada predložak koristi samo A/B; prema koracima provjeri gdje je sigurno parkirati i gdje pješak/NPC treba da stoji. Dvije početne rute po poslu i maksimalno 25 po poslu. Nacrt nije tvrdnja o prohodnosti karte.
7. Radnik: /poslovi, dođi u bazu i potvrdi posao, preuzmi dodijeljeno vozilo kad je potrebno. Komanda konkretnog posla (vidljiva u /poslovi) ili /radni, odaberi rutu. GPS. Na tački G ili /radnja; zatim sljedeća tačka. /otkazirada raskida ugovor bez isplate. /predajribu vraća ribara na pristanište nakon najmanje jedne ribe.

## Poslovi
| Posao | Koraci | Zarada po ruti/ulovu (prije ograničenja) |
|---|---|---:|
| Čistač | dvije hrpe otpada, odlaganje | 40 |
| Farmer | traktor na označenom dijelu njive, urod, skladište | 45 |
| Smećar | dvije vreće, deponija | 100 |
| Skladištar | paleta, premještanje, potvrda | 60 |
| Dostavljač | paket, NPC kupac, potvrda | 100 |
| Građevinac | materijal, rad, nadzornik | 75 |
| Rudar | iskop, utovar, istovar | 160 |
| Ribar | priprema, do sedam ulova, pristanište | 40/riba |
| Poštar | pošta, dva NPC primatelja | 50 |
| Grobar | oprema, mjesto, ukop, potvrda | 210 |
| Šlep | pregled, flatbed, transport, depo | 220 |
| Taksista | NPC putnik, iskrcavanje, potvrda | 120 |
| Vozač autobusa | stanica, NPC putnik, završetak linije | 240 |
| Lovac | evidentiranje divljači, RP ulov, predaja | 100 |
| Bolničar | pomoć, ukrcaj, bolnica | 200 |
| Vatrogasac | dolazak, simulirana intervencija, baza | 290 |
| Zaštitar | NPC VIP klijent, pratnja, potvrda | 200 |
| Pilot | NPC putnik, let, iskrcavanje i potvrda | 450 |
| DJ | oprema, 35 s originalnog zvuka, organizator | 390 |

Drvosječa: postojeća šuma, sjekira, 30 s sječa, 20 s utovar, Bobcat XL teret; H odbija početak ako lokalni objekt nije učitan. Vrtlar: server sada vodi mrežu pokrivenosti, ne priznaje klijentov postotak. Mehaničar: postojeći NPC pozivi i realni klijenti. Kamiondžija: zadržane server-ekonomske pošiljke i 15 NPC ruta iz F7.1. Blindirani transport: G9 individualne tarife $525/$438/$350 (1/2/3 člana), postojeća pravila pljačke samo gotovine. Svih 19 H zadataka samostalno se obavlja.

## Ekonomija i NUI
- Osnovice, level, licence, limiti, otkazni paydayi i flota iz prethodnih konfiguracija ostaju. Osnovica izvan limita. Redovna H zarada ide na payday; SQL sam odlučuje o tarifi i ograničenju. Jedinstveni UUID potvrde i zaključavanje radnog i rutnog reda štite od duple naplate.
- Ribar: 7 riba najviše po čamcu (virtualni ulov, ne inventory predmeti); 1% po ulovu dok već nema bonusa u toj turi, bonus $150–200. Lovac: 1% po ulovu, $250–300. Bonus ostaje unutar posebnog bonus_earnings i nije dio redovnog limita. Ako je redovni limit već potpuno dosegnut u trenutku predaje, ne isplaćuje se bonus. Jedan bonus po turi; ne može se ponavljati nakon potvrđene predaje. 
- Naljepnice i NUI radnih zadataka koriste postojeći UBUI/ub_hud. NPC napojnica $2–20 odmah u kešu, prema već utvrđenim šansama. Postojeći F6 trigger za zaradu firme i F7 trigger za freight_units ostaju; transakcija H povećava earnings i freight_units za odobrene farmer/rudar/skladištar ture.
- /pratnjaigraca: zaštitar i klijent potvrđuju dobrovoljni ugovor, zajedno se kreću najmanje 50m tokom najmanje 60s. Uplata s banke klijenta, bez NPC limita po paydayu, najviše $5000 u pojedinom ugovoru (zaštitna granica, ne satni limit). Nema izdavanja server novca.
- Izmjena lokacija u NUI koristi reviziju i ne dopušta mijenjanje aktivno rezervisanih ruta. /radnekonfig isključivo za ub.org.head.

## Granice i obavezni in-game test
- Ovo je integrisani programski testni paket, ne potvrda produkcijske spremnosti. Stvarni FiveM, Qbox, OneSync, GTA modeli, animacije, sjedala, attachmenti, audio i MariaDB procedura nisu izvršeni u ovom okruženju. 38 nacrta i postojeće fleet/forest/ostale rute potrebno je provjeriti fizički; server neće pokrenuti H posao bez aktivne rute.
- U H stvarni objekti/NPC vozila/NPC likovi kreiraju se za zadatak na serveru. Ulov, ukop i radovi na njivi su RP simulacija, požar je lokalni vizualni efekt, teret su lokalni vizualni attachmenti; nisu inventar, potpuna fizika uzgoja, stvarni požar ili svjetski persistirani objekti. Drvosječina stabla iz prethodne faze ostaju lokalno renderovana, server potvrđuje lokaciju/vrijeme/stanje, a klijent gleda je li stablo učitano. Ne garantovati točne efekte/sjedala bez in-game testa.
- Testirati svaki posao barem jednom i dva istovremena radnika; nepravilni redoslijed, preuranjeni završetak, odlazak, kvar objekta, pogrešno vozilo, odspajanje, povrat flote, dozvole, legalne organizacije, payday i stvarni saldo, bonus na $980/1000, bonus na $1490/1500, blokada nakon limita, smrt, MUP šlep i NPC šlep, privatni ugovor bez novca i dvostruki klik.
- Posebno testirati server natives CreateObjectNoOffset, CreatePed, CreateVehicleServerSetter, GetVehiclePedIsIn za NPC, sync attach flatbeda, model palete/štapa, pilot i bolničar putničko sjedište, simulaciju vatre i šume.
- Automatski: python tests/build_schema_contract.py --check; python tests/check_package.py; python tests/run_all.py. SQL validirati na izolovanoj MariaDB/Qbox testnoj bazi prije produkcije.
