# UnitedBalkan G4.1 – članstvo, činovi i zaštita službenih vozila

Kumulativni paket kroz G4.1. Ne kombinovati stare verzije istog resursa sa ovim paketom.

## Članstvo
- Zadani limit svake organizacije 30 članova, uključujući lidera. Glavni admin sa odgovarajućim ACE pravom iz G3.1: /orgadmin → organizacija → Uredi organizaciju → Maksimalan broj članova (1–100). Obični admin, lider i vlasnik ne mogu mijenjati limit. Broj članova se provjerava i u SQL transakciji pri prijemu.
- Migracija postavlja postojeće organizacije na 30. Ako ih neka ima više, postojeći članovi se ne izbacuju. Nova primanja blokirana su dok broj ne padne ispod limita ili glavni admin podigne limit. Izmjene su u evidenciji. Posjedovanje organizacije bez članstva ne zauzima člansko mjesto.

## Vozila
Lider: /organizacija → Pristup vozilima po činovima ili /orgvozila. Nadležni vlasnik/admin: /mojaorg odnosno /orgadmin → Vozni park → Pristup vozilima po činovima. Izaberi model, u zajedničkom NUI-ju označi konkretne činove i potvrdi. Npr. Bison samo činovi 2 i 5; čak ni lider nema pristup ako njegov čin 10 nije odabran. Prazna lista zabranjuje svima. Zadaje se po modelu, važi za sve njegove slotove. Vraćanje na minimalni čin vraća staro pravilo minimalnog čina i prava Vozila. Eksplicitna lista ima prednost nad opštim pravom Vozila. Sve operativne provjere članstva, licence, fizičkog dokumenta, lokacije i zaduženja ostaju. Izmjene autorizirane na serveru i u SQL, zapisane u auditu. Brisanje čina briše njegov bit iz lista; brisanje obaveznih MUP činova nije dozvoljeno.

### MUP (kind=police)
| Najmanji čin | Pristup |
|---|---|
| 1 Član/kadet | Nema službenog vozačkog zaduženja |
| 2 Patrola | police, police2, police3, sheriff, sheriff2 i odobreni obični modeli |
| 3 Saobraćajna | policeb + sva vozila čina 2 |
| 4 Kriminalistička | police4, fbi, fbi2 + niži činovi |
| 5 Specijalna | riot, riot2, policet + niži činovi |
| 6–10 | sve prethodno, uz odgovarajuću dozvolu kategorije |

MUP ima automatsko nasljeđivanje po broju čina i fiksni model-floor, ne proizvoljne liste; izuzetak od opšteg bita Vozila. Migracija dodaje nedostajuće činove 2–5 (plata kao osnovni čin), postojeće nazive/plate i članove ne briše/ne prebacuje. Ako ranije rangovi drugačije znače, glavni admin mora prilagoditi nazive i članove. Novi MUP ima te činove unaprijed; čin 1 ostaje Član. Vozila policije se ne stvaraju bez konfiguriranih modela i ručno mapiranih parking slotova kao u G4. Vozačke kategorije A/B/C po modelima ostaju obavezne.

## Zaštita službenih vozila
- Civilna i organizacijska vozila prepoznaje server preko vlastitog registra entiteta; plate i client state bag nisu dokaz autorizacije. Parkirana nezadužena vozila zaključana su. Samo aktivni zaposleni/član koji ispunjava uslove i koji je zadužio konkretno vozilo dobija ključeve i smije voziti. Kolega ne može preuzeti tuđe zaduženje. Vlasništvo organizacije nije operativno članstvo.
- Putnik/klijent može sjesti na druga sjedišta otključanog vozila. Server prati vozačko sjedište u intervalima od 500 ms; neovlaštenom vozaču pokušava ugasiti motor i naređuje izlazak. Klijent dodatno sprečava normalan ulazak i upravljanje; ne teleportuje igrače van vozila. Članstvo, aktualna SQL evidencija, dozvole i promjene ACL-a se provjeravaju periodično (oko 10 s); gubitak prava ukida zaduženje i ključeve. Odjava, otkaz, promjena karaktera i vraćanje vozila ukidaju zaduženje. Zauzeta/zadužena vozila se ne resetuju na payday.
- NPC vozilo mehaničara je nepokretna meta popravke, ne vozilo za preuzimanje. Prikolice logistike označavaju se za konkretan kamion; klijent odvaja neovlaštene spojeve. Ako server build izlaže trailer native, server otkriva tuđi hitch, odbija spajanje i poništava rutu; isplata i dalje zavisi od serverske rute. Ovo nije zaštita od fizičkog guranja, oštećenja ili zlonamjernih eksternih skripti. Server export ub_core:IsProtectedServiceVehicle(entity) je kanonska provjera za budući posao krađe vozila. Taj posao je i dalje zaključan. Raniji plan pljačke novca iz blindiranog transporta ostaje zasebna mehanika.
- Qbox ključ/OneSync kompatibilnost, stvarni GTA modeli, rad client guard-a, trailer native i SQL DDL moraju proći live test. Ne tvrdimo potpunu zaštitu od cheatova. Samo aktivni UB resursi su obuhvaćeni; legacy skripte ostaju izvan aktivnog profila. Ne pokretati stare paralelne job/faction/garage resurse. Za resursni restart s orphan entitetima važi G4 ograničenje; koristiti kompletan restart na testnom serveru.

## Instalacija i test
- Na čist Qbox schema: sql/INSTALL_FRESH_G4_1.sql (43 migracije). Na bazi koja je već kompletno migrirana kroz G4: samo #43 resources/ub_core/sql/ub_organization_vehicle_access_G4_1.sql. Za raniju bazu pratiti MIGRATION_ORDER, preskočiti već primijenjene migracije; backup i zaustavljen FXServer. Ne koristiti --force. Ne izvršavati fresh instalaciju na postojećoj UB bazi.
- Konfiguracija: ub_g4_1.cfg, zadrži svoje tajne i ACE postavke; SQL VERIFY_G4_1.sql + /ubcheck, pa testiranje. Preflight prepoznaje novi stupac, proceduru i triggere. Provjeri stvarne Qbox zavisnosti.
- tests/G4_1_TEST_RESULTS.txt: statička/Lua/JS provjera i mockovi; nisu live MariaDB/OneSync testovi.
- Obavezni live scenariji: 30. član/31. odbijen; glavni admin može promijeniti limit, obični admin i vlasnik ne; spuštanje ispod broja članova bez izbacivanja; vanjski vlasnik ne može voziti; lider sačuva tačnu listu, niži/neoznačeni/viši ne mogu zadužiti; MUP činovi 1–5 i 10 s odgovarajućim licencama; promjena ACL-a dok je vozač u vozilu; odlazak iz org/otkaz/licenca; neovlaštena vožnja iz suvozačkog sjedišta, krađa ključa, NPC i prikolica; payday s putnicima, zaduženjem i praznim slotom; kompletan restart.
