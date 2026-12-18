# UnitedBalkan G5 — dužnost, komunikacije i evidencija

Kumulativno izdanje G5: sve kroz G4.1, sa novim operativnim sistemom. Nije potvrđena live produkcijska instalacija.

## Komande
- `/f [poruka]` — privatni organizacijski tekstualni chat, samo online članovima iste aktivne organizacije. I van dužnosti. Boja, naziv organizacije, čin i RP ime automatski sa servera. 220 bajtova poruka, razmak 1,8 s; ne dopušta kontrolne znakove/markup (^, <, >). Članstvo se provjerava u bazi pri svakom slanju; vlasništvo nije članstvo. Obične poruke se namjerno ne spremaju u SQL.
- `/duznost` — početak/završetak. Ako karakter ima i organizaciju i posao hitne/vatrogasaca, izaberi kontekst u NUI meniju. Moguće i `/duznost org` ili `/duznost service`. Jedna aktivna smjena po karakteru.
- `/sluzba` ili `/organizacija → Dužnost i komunikacije` — zajednički, postojeći UB NUI: status, trajanje, radio, online članovi, smjene, obavijesti, historija, panic.
- `/orgradio` — meni; `/orgradio org`, `/orgradio shared`, `/orgradio leave`. Koristi standardni pma-voice push-to-talk kad je provider instaliran. Jedan kanal istovremeno.
- `/panic` ili PANIC u NUI — samo MUP član na dužnosti kojem je odobreno, sa servera očitana lokacija, u glavnom svijetu; 90 s cooldown po karakteru. MUP jedinice iste organizacije na dužnosti i s GPS pravom vide crvenu trepćuću oznaku 60 s. Igrač za sada nema automatsko slanje NPC pojačanja.

## Ovlaštenja i boje
Lider: /organizacija → Dužnost i komunikacije → Operativne dozvole i boja chata. Glavni admin/ovlašteni admin ili vlasnik: /orgadmin ili /mojaorg → Operativne dozvole i boja chata. Označi tačno činove za svaku funkciju. SQL ponovo provjerava stvarnog lidera, nadležnost, poznate činove i revision; promjene u auditu. Zadanih 8 boja (plava default). /f pripada svim članovima, ne uvjetuje se dužnošću ni dodatnim bitom.

Početne dozvole:
| Funkcija | Pristup |
|---|---|
| Dužnost / interni radio | Svi činovi, radio samo na dužnosti |
| Zajednički radio službi | Odobreni činovi MUP-a, vlade, pravosuđa na dužnosti; aktivni zaposleni hitne/vatrogasaca na civilnoj dužnosti uz dozvole |
| MUP GPS / panic | Čin 2–10 prema G4.1, na dužnosti; lider može izmijeniti |
| Objavljivanje obavijesti / historija | Čin 10; podesivo |
| Čitanje obavijesti / online roster | Aktivni članovi iste organizacije |
| Konfiguracija | Stvarni lider ili nadležna osoba iz G3.1, nezavisno od operativne dužnosti |

GPS: on-duty MUP jedinice iste org su vidljive samo ovlaštenim on-duty članovima, uključujući praćenje kadeta na dužnosti. Privatne poruke s koordinatama šalju se samo primaocima, ne globalno i ne putem public state baga; ne šalju se lokacije iz drugih dimenzija niti mrtvih pedova. Oznake se brišu nakon završetka dužnosti, promjene prava (periodična provjera), odjave ili gubitka svježeg GPS paketa. Lider može podesiti GPS i panic zasebno. Lokacija panica očitava se na serveru; audit pamti RP događaj.

Evidencija: smjene u ub_org_duty_shifts; server potvrđuje heartbeat svakih 5 s dok su članstvo/zaposlenje i dužnost validni. Stanje je jedinstveno po citizenid; prekid, otkaz, gubitak prava, promjena karaktera i greška baze zatvaraju dužnost na posljednjoj potvrđenoj sekundi. Restart zatvara otvorene smjene na posljednjem heartbeat-u (ne računa offline vrijeme). Aktivnost nije AFK detektor niti obračun plate. **Nema promjene ranijih payday pravila, osnovice, limita rada, G4.1 službenih vozila ili originalnih pet organizational rank permissions.** Duty export ub_core:IsOrganizationOnDuty(src,orgId,feature) je temelj za G6; buduće konkretne policijske radnje moraju imati vlastite serverske provjere.

Obavijesti: pohranjene trajno, 20 najnovijih dostupno članovima (i offline članovima kada se vrate); online primaju chat i notify, izmjene i panic evidentirani; zadnjih 40 smjena i 40 operativnih audit zapisa za ovlaštene činove. Nema automatske isplate plata na osnovu dužnosti, niti promjene karaktera zbog vlasništva.

## Glasovni radio (opcionalna integracija)
G5 ne kopira niti distribuira eksterni voice resurs. Instaliraj kompatibilnu verziju pma-voice ako je nemaš, startuj je prije ub_core, osiguraj da radio radi (`setr voice_enableRadios 1`). Primjer u ub_g5.cfg, opcionalni `ensure pma-voice` je komentiran. `ub_org_voice_enabled 0` onemogućava UB radio. Standardni FiveM chat resurs `chat` potreban je za /f. Bez voice providera, /f, dužnosti, GPS, panic i obavijesti rade neovisno. NUI prikazuje da voice nije dostupan.

PMA dokumentacija: https://github.com/AvarianKnight/pma-voice (server setter addChannelCheck/setPlayerRadio i getter getPlayersInRadioChannel). Rezerviši 31000 za državni kanal, 31000+ID organizacije za privatni kanal; ne dozvoli drugom radio resursu da koristi/registrira iste kanale. Prije prve autorizirane veze UB postavlja provjeru na providera i uklanja ranije priključene igrače. Providerov join event zahtijeva aktivni serverski grant. Heartbeat ponovo provjerava prava, a istek granta/odjava/oduzimanje prava izbacuje igrača; periodično se uklanjaju neovlašteni zaštićeni radio učesnici. Promjena kanala, prekid dužnosti i restart providera poništavaju stari pristup. Pma-voice nema višekanalno slušanje u ovom adapteru: izaberi interni ili zajednički kanal. Ne garantujemo zaštitu protiv modifikovanog/malicioznog voice resursa ili direktnog eksternog pristupa Mumble; testirati stvarni provider. Ne hot-restartovati UB ili voice dok su igrači povezani.

## Instalacija
- Na čistoj, kompatibilnoj Qbox bazi: sql/INSTALL_FRESH_G5.sql (44 migracije). Ako je G4.1 već primijenjen, samo #44 resources/ub_core/sql/ub_organization_operations_G5.sql uz postojeće podatke; od ranije faze redom dodati samo nedostajuće migracije. Backup, zaustavljen FXServer, bez --force.
- Zadrži vlastiti server.cfg, konekciju, ACE licence i ovisnosti. ub_g5.cfg je profil za integracijski test, ne kompletan server.cfg. Ne osiguravaj isti resurs dvaput i ne pokreći legacy_resources.
- sql/VERIFY_G5.sql + /ubcheck provjeravaju novu shemu; pokreni tests/G5_LIVE_SQL_TEST.sql samo na testnoj bazi. 
- 51 mock test datoteka (Lua/JS), statička provjera sintakse, manifesti, uparivanje callback-ova, NUI bridge i točan kumulativni SQL redoslijed. Rezultati su tests/G5_TEST_RESULTS.txt. Nema izvršavanja stvarnih SQL procedura, voice/Mumble ili GTA klijenta u ovom okruženju.

## Obavezni in-game test
1. Dva člana, drugi org, vlasnik koji nije član: /f bez dužnosti, boja, spam, promjena čina/uklanjanje, privatnost primaoca.
2. Duty start/stop/multicharacter/logout, pokušaj dva istodobna starta, prestanak prava, oporavak baze, potpun restart.
3. Voice: drugi org, nečlan, owner bez članstva, direktan pma join na zaštićeni kanal, prethodni neovlašteni učesnik, prebacivanje internog/zajedničkog, hitna/fire uz aktivno zaposlenje i dozvolu, izbacivanje na gubitku prava, provider restart.
4. MUP GPS/panic s barem 3 klijenta, drugi routing bucket, kadet bez GPS/panic prava, cooldown, odjava, promjena čina, čišćenje blipova, nema broadcasta trećem orgu.
5. Zapis obavijesti, offline pregled, promjena dozvole i boje, zastarjeli revision, NUI ESC, G4.1 vozila i ranija ekonomija.
