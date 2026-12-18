# UnitedBalkan K4 — Centralna administratorska konfiguracija

Kumulativno od K3.2. Koristi postojeći UB NUI (isti izgled, navigacija, potvrda i povratak); ne uvodi drugi HUD niti telefonske resurse.

## Pristup
- `/serverkonfig`, odnosno `/admin` → Konfiguracijski meniji → Centralna konfiguracija.
- Samo eksplicitna `ub.org.head` ili `ub.admin.head` ACE dozvola koju već koristi ub_core. Ne dodjeljuj ovu dozvolu običnim administratorima ili općoj grupi. Nije dodijeljena automatski.
- 262 statički dozvoljene postavke, uz aktivnu, sačuvanu i zadanu vrijednost, raspon, obavezan razlog, potvrdu i mogućnost resetiranja. SQL CAS blokira zastarjeli prikaz; 50 posljednjih izmjena u meniju, potpuna historija u bazi.
- Katalog je definisan u `resources/ub_core/server/k4_catalog.lua`; **ne mijenjati samostalno min, max ili default u tom fajlu kada je DB već instaliran** — mijenjaj željene vrijednosti ingame. SQL seed i katalog moraju biti identični.

## Obuhvat
- Svih 24 legalna posla: level za novo zapošljavanje, osnovica, limit rada, broj primljenih paydaya do otkaza, omogućavanje novog zasnivanja rada i radnih zadataka. Osnovica ne ulazi u limit. Već zarađeni novac i postojeća zaposlenja se ne brišu; isključeni posao ne daje nove zadatke, ali postojeći radnik zadržava osnovicu i mogućnost otkaza prema važećim pravilima. Promjena minimalnog levela ne otpušta postojeće radnike.
- 21 stvarni tarifni posao (19 H civilnih + drvosječa + mehaničar): naknada po poslu odnosno po ribi. Riba ostaje ograničena na 7 u čamcu, rijetki ulov i bonus ostaju nepromijenjeni. SQL H i G9 procedure zamijenjene su u novoj migraciji da server zaista koristi aktivni limit; H također koristi aktivni iznos.
- Broj slotova službenih vozila za poslove koji imaju vozila: 1–20. Smanjenje broja čuva prethodno mapirane pozicije za kasniju ponovnu aktivaciju. **Novi slotovi iznad izvornog broja nisu automatski mapirani:** nakon restarta mapiraj ih preko `/flotaposlovi`. Mapped slotovi ostaju zaštićeni i aktiviranje zavisi od konfiguracije flote. Za isključivanje pojedinačnih slotova koristi postojeći meni.
- 68 modela vozila: osnovna cijena iz autoritativnog kataloga, koristi se u salonima i obračunu vrijednosti modela gdje drugi sistemi inače koriste taj katalog. Izvorni model, vozilo igrača, već plaćena cijena i vlasništvo nisu izmijenjeni.
- 13 ekonomskih postavki: pomoć nezaposlenom, porez vozila (+ dodatni luksuzni), privatni transfer vozila, nekretnine, kamate na štednju i pet nivoa novih kredita, stopa i maksimalna naknada bankarskog transfera. Stope se upisuju u baznim poenima (100 znači 1%, 50 znači 0,5%). Postojeći krediti već imaju ugovorenu glavnicu/ratu i neće se retroaktivno mijenjati.
- 19 tarifa MUP-a za nove prekršajne/krivične kazne. NUI prikazuje aktuelne tarife sa servera. Ne mijenjaju se postojeći slučajevi, dokazi, bodovi ili zatvorska trajanja.
- Cijene slobodnih državnih nekretnina i samostalnih garaža po ID-u: od $1 do $750.000, **vrijedi odmah** nakon potvrde. Ista serverska brava kao kod prodaje, ponovna provjera vlasništva, cijene, historijske revizije i neriješenih transakcija. Nema uređivanja imovine igrača, malih povezanih garaža, javnih garaža ili mapiranih firmi vezanih za posao. Za povezane firme koristi `/firmakonfig`. Posebna historija je u `ub_k4_asset_price_history`.
- U istom meniju prečice za postojeće organizacije (limit članova, aktiviranje, rankovi), flote i mapiranja, firme (konfiguracija poslodavačkih firmi), civilne rute, blindirani transport, salon, pravosuđe, zatvorski rad i mape banaka. Prvobitne namjenske ACE dozvole ostaju obavezne.

## Namjerno fiksirano / ograničeno
- Sve statičke postavke (osim cijene državne nekretnine/garaže i postojećih modularnih editora) postaju aktivne **tek poslije potpunog FXServer restarta**, ne pojedinačnog `restart ub_core`. To drži Lua, klijentske prikaze i SQL obračun u istom stanju. Ne restartati pojedinačne UB resurse tokom igre.
- Nije uključen univerzalni toggle proizvoljnih resursa, niti proizvoljno uređivanje SQL-a, bankovnih stanja, ilegalnih pravila, fiskalnog poreza firmi, naknada posebnih ruta, iznosa rare bonusa ili pravila prethodno definisanih zaštita. Vrtlar ima posebne tarife terena, prevoz kamionom cijene po ruti, blindirani transport zadržava G9 tarife tima $525/$438/$350 (limit je podesiv). To nije isti tip tarifa kao H.
- Bez izmjena K3.2 HUD-a, 14 stabala i 12 NPC kvarova. Ne uključivati prethodno problematične telefonske resurse.

## Instalacija postojećeg servera (K3/K3.1/K3.2)
1. Zaustavi FXServer. Backup SQL baze, resursa i vlastitih mapa/konfiga. Provjeri u `sql/MIGRATION_ORDER.txt` da su 1–66 već izvršene.
2. Izvrši **samo migraciju 67**: `resources/ub_core/sql/ub_config_K4.sql`. Ne pokreći kompletni fresh SQL nad postojećim podacima. Za stariju bazu izvrši redom samo nedostajuće migracije.
3. Postavi kumulativne resurse; aktivni profil `ub_k4.cfg` (zamijeni prethodni `exec ub_k3.cfg` u vlastitom server.cfg). Ne mijenjaj connection string, licence, ACE, korisničke mape i resurse koji nisu dio UB. Ne pokreći paralelne legacy resurse.
4. Puni restart. U konzoli očekuj poruku `[UB K4] Active settings loaded`, zatim provjeri `ubcheck`. Ako se konfiguracija ne učita, ne resetuj tabele; najprije pogledaj greške i provjeri migraciju. `sql/VERIFY_K4.sql` je read-only provjera.
5. U igri promijeni jednu testnu osnovicu i cap, provjeri da je označeno kao pending, provjeri prije/poslije potpunog restarta u /poslovi te stvaran payday. Vrati željene vrijednosti.

Za potpuno novu Qbox bazu tek nakon normalnog Qbox framework SQL-a koristi `sql/INSTALL_FRESH_K4.sql` jednom (67 redoslijednih UB migracija; backup, zaustavljen server, SQL klijent koji staje na greškama). 

## Testni status
103 mock test datoteke prošle, uključujući K4 pristup, granice i reset, CAS, historiju, nemogućnost aktiviranja na pojedinačnom restartu, fail-closed u slučaju neispravne konfiguracije, svih 24 zadana pravila, 68 vozila, očuvanih 14 stabala/12 kvarova i zajednički NUI. Statički audit 0 grešaka / 0 upozorenja, 67 migracija, 144 tabele i 1418 očekivanih kolona. MariaDB transakcije niti pravi FiveM/CEF nisu pokrenuti, nema garancije ingame ponašanja. Posebno testirati SQL migraciju 67, promjene H i G9 isplata, stvarnu državnu kupovinu prije/nakon cijene, stare ponude, stvarni kredit i novu kaznu, te mapiranje dodatnih vozila.
