# UnitedBalkan K1–K2 — centralno upravljanje službenim vozilima

Kumulativni razvojni paket A–J + K1/K2. Dodaje mapiranje pojedinačnih parking mjesta poslova, koristi postojeća pojedinačna parking mjesta organizacija, te popravlja kompatibilnost ox_inventory hook ID-a. Daljnji K3–K7 nisu dio ovog izdanja. Nije testiran u pokrenutom FiveM-u ili MariaDB-u.

## Instalacija na postojeći J

1. Zaustavi server, napravi backup baze/resursa, zadrži stvarni Qbox/Ox framework i svoje server.cfg postavke. Ne pokreći više ZIP-ova istovremeno.
2. Ako su sve prethodne migracije do 64 već primijenjene, izvrši SAMO migraciju 65: `resources/ub_jobs/sql/ub_fleet_layout_K1_K2.sql`. Za praznu UB bazu sa već instaliranim Qbox tabelama koristi `sql/INSTALL_FRESH_K.sql`; za stariju bazu sve nedostajuće migracije redom iz MIGRATION_ORDER. Nikad fresh na postojećoj bazi.
3. Zamijeni UB resurse ovim paketom (promijenjeni su ub_core, ub_jobs, ub_police). Koristi `exec ub_k.cfg` umjesto prethodnog UB test profila, ili preslikaj njegove relevantne postavke u svoj stvarni cfg ako već imaš prilagođeni Qbox redoslijed. Ne zamjenjuj licencu, endpoint, konekciju baze, vanilla Qbox resurse.
4. Ključne postavke prije pokretanja UB resursa:
   ```cfg
   setr ub_jobs_fleet_enabled 1
   setr ub_jobs_fleet_layout_enabled 1
   setr ub_jobs_draft_slots 1
   set ub_org_fleet_enabled 1
   set ub_admin_enabled 1
   ```
   Posljednja probna mjesta iz starih konfiguracija (draft) ostaju u ovom TEST profilu. Kad završiš stvarno mapiranje svih željenih slotova, stavi `setr ub_jobs_draft_slots 0` i uradi puni restart. Mapped ostaju, disabled ostaju isključeni, a nepotvrđeni draft više se ne spawnuju. Ne isključuj fleet_layout konvar dok želiš primjenjivati DB lokacije.
5. Puni restart. `sql/VERIFY_K.sql` (prve dvije provjere prazne), `/ubcheck`, konzolni `ubpending` i `ubheadcheck [online server ID]`.
6. Ako admin i dalje ne radi, primjer ACE zapisa (zamijeni samo HASH stvarnim identifikatorom, bez prefiksa license: u HASH):
   ```cfg
   add_ace identifier.license:HASH ub.org.head allow
   ```
   Ne koristi identifier.license:license:HASH. Samo pojedinačni glavni administrator, ne group.admin. `ubheadcheck` je read-only i javlja da li taj online karakter ima očekivane ACE dozvole i da li je J spreman. Za org menije koristi baš ub.org.head, kao ranije.
7. NPWD i dodatke koje si isključio ostavi isključene i u stvarnom server.cfg/group ensure. Ovaj paket ne mijenja qbx_spawn, qbx_idcard ili izgled karaktera i ne uključuje NPWD.

## Rad u igri

`/flotaadmin` ili `/admin → Konfiguracijski meniji → Vozni park`.

- **Vozila poslova:** biraj posao i broj vozila, uz postojeći model i registarsku oznaku. Stani pješke na stvarnu željenu lokaciju (npr. na pristanište/odgovarajuću vodenu površinu ili aerodromski parking, prema tipu vozila) i okreni se u željenom smjeru. Unesi razlog, potvrdi Mapiraj. Server snima vlastite koordinate i heading. Igrač ne može poslati proizvoljne koordinate/model ili ID entiteta. Udaljenost 4 m minimalno štiti od preklapanja; za kamione, avione i brodove ostavi znatno više prostora, te stvarno provjeri Z, koliziju i teren. Koordinate ped-a nisu dokaz da vozilo fizički stane — posebno za brodove i avione map treba testirati. GPS služi za dolazak do mjesta.
- **Vozila organizacija:** centralni meni vodi u postojeći G4/G4.1 menadžment organizacije i njenog parkinga; izaberi Parking mjesta → model i slot. Lider/vlasnik/delegat zadržava postojeća, ranije odobrena ovlaštenja, glavni admin ima pristup svim organizacijama. Modeli, broj i rank-maske ostaju iz ranije konfiguracije, posebno MUP automatska rank politika. K ne daje pravo običnom adminu da mimo postojećeg ACL promijeni tuđu organizaciju.
- **Isključi parking:** slot više nije dostupan za novo zaduženje nakon primjene. **Vrati probnu lokaciju:** samo ako je draft lokacija omogućena. Izmjene imaju trajnu reviziju i history (karakter, razlog, vrijednosti, vrijeme). Ranije draft lokacije se ne smatraju potvrđenima.
- 21 konfigurisan posao s vozilima / 148 konfigurisanih civilnih slotova, prema postojećem jobs_config; nema dodavanja neograničenog broja modela. Poslovi bez vozila, zaključani poslovi i uslovi vozačkih dozvola ostaju nepromijenjeni. Broj slotova ne znači da su fizičke lokacije već pregledane.
- Ako je auto zaduženo ili ima putnike, remap/disable se čuva u bazi, ali stara runtime lokacija ostaje do praznog i razduženog vozila. Novo zaduženje takvog slota je blokirano. Postojeće zaduženje koristi staru lokaciju za povrat. Očuva se u toku rada, uz ranije provjere članstva/dozvole; na payday se obnavljaju samo nezadužena prazna vozila. Prazno vozilo se ponovo stvara tek kad nema fizičke prepreke na parkingu. Pregled se osvježava svakih 15 s; stvaranje je ograničeno na 16 pokušaja po ciklusu, kružno da blokirani raniji slotovi ne izgladnjuju ostale.
- Civilni radnik dobija meni `/sluzbenovozilo` (ili E kod baze); može vidjeti vlastiti posao, status, GPS do parkinga, zadužiti dostupno auto tek pješke u krugu do 8 m, uz fizičku dozvolu i stvarno zaposlenje. Više ne warp-uje u daleko vozilo sa baze. `/vrativozilo` ili meni: vozilo parkirati kod vlastitog parking mjesta, izaći, završiti zadatke i razdužiti. Stari zahtjevi za licence i zaštita službenog auta ostaju, kao i RP izuzeci organizacijskih vozila iz G8.
- Stalni fizički entiteti nisu SQL podaci; lokacija je trajna, vozilo se ponovno stvara na startu. Koristi puni restart, ne pojedinačni restart usred igre. Ako postoji konfliktni stari entitet s istom rezervisanom tablicom, novi spawn se zaustavlja umjesto stvaranja duplikata.
- SQL transakcija blokira preklapanje potvrđenih civilnih parking mjesta i postojećih organizacijskih prema minimalnom razmaku; server dodatno provjerava probne civilne slotove pri K mapiranju. Org map drugi smjer kontroliše SQL trigger za mapped civilne tačke; ne garantuje preklapanje sa svim legacy, draft, privatnim ili NPC parking tačkama. Provjera slobodnog terena i odgovarajuće visine ostaje stvarno mapiranje.

## Popravke u odnosu na logove s prvog testiranja
- ox_inventory: dokumentovani noviji API vraća string hook ID umjesto starijeg numeričkog. K prihvata oba valjana oblika; G6.1 policijska zaštita, G7.1 stash i G4 pozajmica opreme ostaju fail-closed. U slučaju djelimične registracije poznati hookovi se uklanjaju prije pokušaja. Ne zaobilazi se zaštita inventara. Provjeriti stvarnu verziju i testirati razmjenu/pokušaj neovlaštenog otvaranja.
- E9 preflight više ne traži sve kolone cijele baze jednim velikim upitom, nego samo potrebne UB/Qbox tabele u grupama 16. Provjerava K primarne ključeve, procedure, triggere i CHECK ograničenja.
- Dodatna read-only konzolna komanda `ubheadcheck`.
- Ne mijenjam spawn karaktera pošto je korisnik potvrdio uspješan ulazak nakon isključivanja NPWD-a. Ako se ponovi, testirati novi karakter i poslati F8 + server log.

## Testiranje
`tests/K_TEST_RESULTS.txt`: potvrđen prolaz svih simuliranih testova i statičke provjere. Novi testovi: K fleet, K NUI, noviji i stariji hook ID. `tests/K_LIVE_SQL_TEST.sql` samo za izdvojenu jednokratnu probnu MariaDB bazu, nije izvršen ovdje.

Prije produkcije: mapiraj dva parking mjesta taksija, rezerviši prvo zakonskim radnikom i premjesti parking dok je rezervisano; provjeri staru lokaciju za povrat, payday, putnike, remap nakon razduženja, restart i GPS; provjeri neovlaštenog igrača i fizičku dozvolu, MUP rank i parking, brod/avion, prazan i pun parking, inventory hook (pretres, prijenos, normalna razmjena, stash), nov karakter. Provjeri da je SQL migracija stvarno uspjela i da txAdmin console log nema K/ox grešaka.
