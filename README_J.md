# UnitedBalkan — faza J: administracija i moderacija

**Kumulativni razvojni paket A–J.** Nemoj kombinovati stare ZIP-ove sa ovim paketom. Sačuvaj originalni Qbox/Ox framework, mape i ostale vanjske resurse. Ovo nije testirana produkcijska instalacija.

## Instalacija
1. Zaustavi FXServer i napravi backup baze i postojećih resursa.
2. Baza već na I: samo migracija 64 `resources/ub_core/sql/ub_admin_J.sql`. Starija baza: sve nedostajuće migracije redom iz `sql/MIGRATION_ORDER.txt`. Prazna UB baza sa instaliranom osnovnom Qbox shemom: `sql/INSTALL_FRESH_J.sql`. Ne pokretati fresh na postojećoj UB bazi niti --force.
3. Pokreni `sql/VERIFY_J.sql`: prve dvije provjere moraju biti prazne. Konfiguracija `exec ub_j.cfg` zamjenjuje stari UB profil. Zadrži ostale svoje postavke. `set ub_admin_enabled 1` prije ensure ub_core; kada je uključeno, neispravna J baza blokira nove konekcije umjesto da propusti ban.
4. U server.cfg glavnom adminu dodijeli postojeću posebnu ACE dozvolu **samo pojedinačno**, ne cijeloj grupi:
   ```
   # zamijeni YOUR_LICENSE_HERE svojim stvarnim license identifikatorom
   add_ace identifier.license:YOUR_LICENSE_HERE ub.org.head allow
   ```
   Za J postoji i ub.admin.head, ali ub.org.head je preporučen jer je već povezan sa organizacijama/pravosuđem. J ne daje Qbox/txAdmin ovlaštenja i ne smiješ dodijeliti command allow novom osoblju. Provjeri i ostale postojeće ACE grantove i vanjske admin skripte; J ne može ograničiti vanjski resurs s vlastitim pristupom.
5. Puni restart, `/ubcheck`, konzolni `ubpending`. U igri `/admin` → započni dužnost → igrači online → odaberi budućeg člana tima → postavi rang. Korisnik dobije pristup prema account license, kroz sve karaktere tog računa.

## J1 — rangovi i dužnost
| Rang | Dostupno |
|---|---|
| Helper | Privatni reporti, helper chat, osnovni RP profil zaposlenja/organizacije |
| Moderator | Helper + opomena, kick, goto, freeze/unfreeze, spectate, admin chat |
| Admin | Moderator + bring, waypoint, ban do 7 dana, unban, pregled vozila/nekretnina/kazni i aktivnih sankcija |
| Senior Admin | Admin + ban do 30 dana, opoziv opomene, audit, pregled ekonomije i finansijske historije igrača, nadzor reporta |
| Glavni admin | Sve + ban do 3650 dana ili trajni, dodjela/promjena/ukidanje rangova 1–4, korekcija banke, prečice na postojeće konfiguracijske menije |

Samo glavnom adminu je dostupno imenovanje osoblja; njegov status je zasebna ACE dozvola, ne baza. Osoblje ne može sankcionisati sebe, niti jednak/viši rang. Aktivna dužnost, karakter, stvarni license, rang i stanje svijeta provjeravaju se serverski; stari ID i token ne mogu se koristiti poslije zamjene karaktera ili odjave. Dužnost se prekida na odjavu/promjenu karaktera, gubitak ovlaštenja ili neodgovarajuće stanje. Nema dodatne plate/ekonomskog bonusa za admina.

## J2 — reporti i chat
- Igrač ima jednu otvorenu prijavu po računu, kategoriju i opis, opcionalnog prijavljenog igrača kod RP prekršaja, te pregled svoje historije. Cooldown novih prijava 60 s.
- Osoblje na dužnosti vidi red, preuzima predmet, dopisuje se i zatvara; prijava se vraća u red ako dodijeljeni admin više nije na dužnosti. Senior može nadzirati preuzete predmete. Revizija i SQL zaključavanje štite od istovremenog preuzimanja i starih klikova.
- Poruke su privatne (reporter/dodijeljeni admin/senior; otvorene prijave vidi tim na dužnosti), bez slanja license identifikatora klijentu. Report nije automatski kazna.
- /a za Moderator+, /hc za Helper+, samo dužnost; privatni chat se evidentira.

## J3–J4 — moderacija i unified NUI
- Sve J radnje idu kroz isti server ACL i audit, bez obzira na komandu ili NUI. Za radnje nad igračem obavezno obrazloženje; NUI dodatno traži potvrdu.
- Opomena vrijedi 30 realnih dana, tri aktivne opomene rezultiraju kickom. Raniji ub_players_meta.warns zadržan kao historijski brojač, nije retroaktivno migriran u aktivne J opomene. Ban djeluje na račun, a ne samo trenutni ID/karakter. U ovom izdanju izdavanje bana zahtijeva online metu; ukidanje bana radi i offline putem broja sankcije i administratorskog menija.
- Freeze maksimalno 60 s, spectate maksimalno 120 s. Fly/noclip, neograničeno oživljavanje, spawn predmeta i direktno uklanjanje tuđih stvari namjerno nisu dodani. Teleport/freeze/spectate se ne izvršavaju u privatnim instancama, nad privedenim ili zatvorenim igračem; za teleport i freeze treba biti pješice, spectate može posmatrati i igrača u vozilu. Waypoint zahtijeva lokalno učitan teren.
- NUI koristi isti UBUI bridge i dizajn UnitedBalkana. Za određivanje tačnog prikaza spectate kamere/streaminga potrebno je stvarno in-game testiranje.

## J5 — finansije, nadzor i integracija
- Senior i glavni admin imaju listu stanja državne blagajne, državnih transakcija, nepotvrđenih finansijskih operacija i audit pregleda finansija. Prikaz je informativan, ne gasi dugove i ne mijenja budžet.
- Glavni admin može izvršiti obrazloženu korekciju BANKOVNOG stanja drugog online računa, od -$5000 do +$5000 po radnji, bez negativnog stanja. Ne može sebi. Ne izdaje keš, predmete, VIP ekonomske pogodnosti, niti dodaje novac u državni budžet. Korekcija je poseban auditirani izvor/odliv novca. Koristi samo nakon provjere stvarne greške.
- Trajni journal: identitet, rank, dužnost, razlog, iznos prije/poslije, pokušaj i ishod. Finansijski lock, CAS status, Qbox mutacija i save; ne može se garantovati ACID transakcija između Qbox i MariaDB. Nepotvrđeni pokušaji idu u review, nema automatskog ponavljanja. Ponovna korekcija istog karaktera blokirana dok prethodna nije razriješena.
- Konzola `ubadminreview [audit ID] completed/failed [dokaz ručnog usklađivanja]` samo evidentira provjeren ishod; ne ponavlja debit ili kredit. Audit namjere za već izvršene kazne ostaje u bazi, opozivi imaju zaseban zapis.
- Pregledi online igrača: rank, level, posao, organizacija, opomene; Admin+ vozila/nekretnine/policijski predmeti, Senior+ stanje i zadnjih 30 finansijskih redova. Nema slobodnog mijenjanja vlasništva, brisanja kaznenog dosjea ili direktnog editovanja inventara preko J.
- Glavni admin ima prečice za /orgadmin, /pravosudjekonfig, /firmakonfig, /radnekonfig, /transportkonfig, /zatvorkonfig i /bankamap. Ti moduli zadržavaju postojeće posebne ACE kontrole i sopstvene revizije/evidencije. Jedinstveni NUI nije zamjena za sve njihove validacije. Stare široke command ACE provjere u aktivnim UB resursima zamijenjene su head provjerom; stari nezaštićeni klijentski adminTeleport handler je uklonjen. Ograničeni su i parametri nekih starijih mapiranja.
- Audit nije nepromjenjivo eksterno skladište protiv pristupa konzoli ili SQL administratora. Redovno radi backup, ne dijeli SQL pristup i provjeravaj staff roster.

## Komande
| Komanda | Funkcija |
|---|---|
| /admin | Glavni administracijski NUI |
| /aduty | Početak/kraj administratorske dužnosti |
| /report | Moje prijave, kreiranje i poruke |
| /reporti | Red prijava za staff |
| /pitaj [pitanje] | Kreira prijavu kategorije pitanje |
| /prijavi [ID] [razlog] | RP prijava |
| /odgovori [broj prijave] [tekst] | Odgovor u dodijeljenoj prijavi (nije ID igrača) |
| /a [poruka], /hc [poruka] | Privatni staff chat |
| /warn [ID] [razlog], /kick [ID] [razlog] | Opomena/kick |
| /ban [ID] [dani] [razlog] | 0 = trajni, samo head |
| /unban [broj sankcije] [razlog] | Opoziv bana |
| /goto ili /idido [ID] [razlog] | Idi do igrača |
| /gethere ili /portajdosebe [ID] [razlog] | Dovedi igrača |
| /freeze, /unfreeze [ID] [razlog] | Privremeno zaustavljanje |
| /spectate [ID] [razlog], /specoff | Posmatranje i prekid |
| /tpm ili /portajmarker | Teleport do markera uz potvrdu |
| ubadminreview | Samo konzola, usklađivanje audit zapisa |

## Obavezno prije produkcije
- MariaDB: `tests/J_LIVE_SQL_TEST.sql` samo na izdvojenoj probnoj bazi. U ovoj okolini nije dostupan MariaDB niti FXServer.
- In-game: glavni admin + Helper + Moderator + Admin + obični igrač. Provjeri svaku kombinaciju prava, promjenu ranka tokom dužnosti, reconnect, ban na drugom karakteru, odjavu tokom freeze/spectate, stvarno kretanje kamere, report/poruke, restart, finansijsku korekciju i uštedu sa bankom, kontrolu privacy i sve prijašnje faze. Napravi backup i testnu ekonomiju.
- Ako si ranije koristio txAdmin, Qbox admin, druge staff modove ili široke ACE grantove, njih posebno provjeri. Ovaj ZIP ih ne sadrži i ne garantuje njihovo ponašanje.
- Brojevi i granice J su predložene vrijednosti, jer korisnik nije definisao sve; izvori su shared/admin_config.lua i SQL ograničenja. Za promjenu DB-granica potrebna je usklađena migracija, ne samo izmjena klijenta.
