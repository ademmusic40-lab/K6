> HISTORIJSKA DOKUMENTACIJA. Za trenutnu kumulativnu instalaciju koristi README_F8.md.

# UnitedBalkan – E5.3 integracijski paket (TEST)

Jedan kumulativni ZIP od posljednje pune Stage3 arhive + najnovijih verzija resursa E4.1, E5.2, B6, D7, D6, E3.1 i E2.3. Ne kombinuj sa starim ZIP-ovima iz razgovora. Ovo NIJE samostalan FXServer/Qbox paket: sadrži UnitedBalkan resurse, SQL i konfiguraciju; ne sadrži Qbox/ox, mapu cijelog GTA svijeta, server ključ ni korisničke podatke. Ne tvrdimo da je gamemode live testiran.

## 1. Instalacija od početka
1. Napravi rezervnu kopiju cijelog servera i baze. Testiraj na zasebnoj bazi/testnom FXServeru, ne na produkciji.
2. Osiguraj postojeći Qbox framework i njegov SQL (players, player_vehicles), oxmysql, ox_lib, ox_inventory, qbx_vehiclekeys i OneSync. Koristi MariaDB 10.5+ s CREATE ROUTINE/TRIGGER dozvolama. Paket pristupa i Qbox tabelama prema ranijim fazama, pa stvarna verzija mora proći preflight.
3. Ako u bazi JOŠ NEMA UB tabela/migracija: u ispravnoj odabranoj bazi u jednom SQL klijentu koji prekida na grešci izvrši sql/INSTALL_FRESH_E5_3.sql. Ne koristi opciju nastavljanja poslije greške. Ako preflight odbije instalaciju, ne zaobilazi ga. DDL nije jedna atomska transakcija; rollback je backup.
4. Ako si već izvršio neke UB migracije: **nemoj pokrenuti INSTALL_FRESH_E5_3.sql**. Koristi sql/MIGRATION_ORDER.txt kao redoslijed, provjeri postojeće kolone/tabele/triggere i pokreni samo stvarno nedostajuće migracije. Neke stare ALTER naredbe nisu idempotentne. Ne uklanjaj historiju transakcija, paydaya ili postojećih karaktera.
5. Pokreni sql/VERIFY_E5_3.sql. Prva dva rezultata trebaju biti prazna, duplikati tablica prazni, očekuj jednu proceduru i sedam navedenih triggera. To nije dokaz potpune kompatibilnosti svih SQL upita.
6. U ox_inventory/data/items.lua unutar postojeće return tabele dodaj SAMO stavku ub_document iz resources/ub_documents/install/items.lua. Ne zamjenjuj cijeli ox_inventory items.lua.
7. Zamijeni stare UB resurse folderima iz **resources/**. U svojem postojećem server.cfg ukloni stare UB ensure linije i eventualno automatski ensure grupe koja bi pokrenula legacy module. Sačuvaj licence, connection string, endpoint, admin konfiguraciju i sve Qbox postavke.
8. Kopiraj ub_e5_3.cfg kraj server.cfg. Uključi jednom s "exec ub_e5_3.cfg". Ako osnovni Qbox resursi već imaju ensure linije, nemoj ih ponavljati iz dodatnog cfg-a. Zaustavi ili konfiguriraj konfliktne ekonomske i vehicle/garage/fuel skripte samo nakon provjere kompatibilnosti; ne onemogućuj naslijepo ključne Qbox resurse.
9. Pokreni TEST server, u konzoli izvrši ubcheck, provjeri greške i ingame listu ispod. Ako bilo koji resurs ne starta, nemoj nastaviti na produkciju.

## 2. Aktivni i sačuvani resursi
| Uključen TEST profil | Izvorna verzija |
|---|---|
| ub_core | E4.1 (nasljeđuje B7) |
| ub_hud | Stage3 / UI Stage2 |
| ub_autoskola | D6 |
| ub_documents | E3.1 |
| ub_banking | B6 |
| ub_vehicles | E5.2 |
| ub_properties | E2.3 |
| ub_jobs | D7 |
| ub_vip | Stage3 |

Svih 18 UB resursa je u arhivi. Devet starijih resursa je izdvojeno u legacy_resources: ub_factions, ub_blackmarket, ub_casino, ub_events, ub_minigames, ub_phones, ub_quests, ub_dmzona i ub_showdown. **Nemoj ih kopirati među aktivne niti pokretati dok se ne završi audit njihove gameplay logike.** Nisu obrisani; u njima postoje klijentske potvrde nagrada, ponavljanja zahtjeva i nezaštićeni pristupi koje ne mogu odgovorno pustiti u preporučenu konfiguraciju. review_disabled/ sadrži sačuvani stari kod uklonjenih duplikata/special handlera, nije resurs.

## 3. Ispravke E5.3
- Nema dvostruke registracije callbacka organizacijskih vozila; uklonjen je stari klijentski event koji direktno upisuje štetu privatnih vozila u bazu.
- Qbox klijentski PlayerData kroz dokumentovani modul; core novac i save kroz dokumentovane server exports. Qbox API: https://docs.qbox.re/resources/qbx_core/exports/server i https://docs.qbox.re/resources/qbx_core/modules/playerdata. Stvarne kompatibilnosti tek potvrditi na instaliranoj verziji.
- Banka sada prima isključivo legalnu klasifikovanu gotovinu preko core MoveFunds. Ako su prethodne nepoznate promjene gotovine poništile klasifikaciju, uplata se odbija. Ne pere ilegalnu gotovinu i ne označava staru gotovinu legalnom. Kredit/štednja kao ranije; oduzimanje imovine nije implementirano.
- Generički rad: dodijeli rutu, dođi do checkpointa, traži početak od servera, ostani u zoni, završi timer. Kod potrebnog vozila mora biti rezervisano službeno, igrač vozač, vozilo zaustavljeno na radnoj tački. Nema ponovnog isplaćivanja istog taska. Prekid tokom rada otkazuje zadatak. NPC tip se daje samo kad je priznata zarada >0. Nije potpuni anti-cheat.
- Zaposlenje vezano za citizenid, ne samo server source. Zapisi zapošljavanja/otkaza u core auditu.
- Flota je ranije bila isključena i lista slotova prazna. TEST cfg sada eksplicitno uključuje draft raspored prema postojećim koordinatama i fleetCount. Auto-generisani redovi nisu mapirani/terenski provjereni; neke lokacije mogu biti neupotrebljive. Nema besplatnih dodatnih privatnih vozila. Prazni/missing slotovi pokušavaju spawn svake minute; payday ne dira zauzeta ili rezervisana vozila. Produkcijski raspored: ručno popuniti JobsConfig.FleetSlots, isključiti ub_jobs_draft_slots.
- Drvosječa sada nosi teret u serverskom stanju vozila, ne dodaje paralelno item wood u lični inventar. Sječa 30s, utovar 20s, provjera udaljenosti za vrijeme rada. Istovar u bazi dodaje zaradu za payday (150 po stablu kao postojeća privremena taskPay vrijednost, do limita 1350), uklanja teret, bez dupliranja. Prije istovara izaći iz Bobcata. Animacije/stabla/gurtne moraju se ingame provjeriti. Cargo nije trajno skladište nakon restarta; logistički pickup kamiondžije ostaje plan.
- Vrtlar: provjera rezervisane kosilice/vozača i minimalnog serverski opaženog kretanja pored klijentske procjene pokrivenosti. Još nije potpuni sistem serverskih ćelija.
- Kupovina/spawn privatnih vozila nastavlja E5.2; server drži VIN mapu i postavlja Qbox vehicleid statebag, daje ključeve gdje dependency radi. Ne usvaja vozilo samo zato što ima klijentski replicirani VIN. Garage transferi i dalje zaključani do E7.
- Uklonjen dupli kiosk kanister (koristi /kanister iz E5.2); VIP pločice ne mogu zaobići regularnu registraciju. Popravljeni ulazi/izlazi nekretnina i garaža koristeći serversku sesiju, stvarnu poziciju i vlasnika. Zaštićena čitanja tuđih sefova i dodataka.
- Autoškola rute ranije sve isključene; TEST cfg uključuje postojeće draft rute radi testiranja. Za produkciju isključi ub_school_draft_routes i uključi samo ručno potvrđene kategorije.

## 4. Šta još nije spremno
U aktivnim resursima funkcije koje bi mogle narušiti novac/imovinu ili dati proizvoljnu nagradu namjerno su fail-closed: legacy kupovina/prodaja nekretnina, kupovina garaže i alarm, novi najam, transakcija sefa, dodatci/kradja nakita, rent-a-car, rever oružje, zlato/dijamanti, kockice, hapšenje i brak bez potvrde. Meniji nekih starih opcija još postoje, ali server odbija promjene. Ranije nekretnine i imovina nisu izbrisane. Saloni, registracija, dokumenti, gorivo i testne vožnje ostaju u testnom profilu.
Poslovi mehaničar, šlepa i DJ blokirani su za novo zaposlenje dok posebne rute nisu povezane; postojeći radni ugovori ostaju u bazi. Generičke radne rute su pojednostavljeni checkpointovi, ne sve prethodno dogovorene realistične 3–4 faze. Ribarova kvota 7, rijetka riba/divljač, realno otimanje blindiranog transporta, kriminalni limiti, zapljena, pranje novca, NPC prodaja firmi i kamionske prikolice još nisu gotov gameplay. Ne tvrditi da su implementirani samo zato što postoje konfiguracijske vrijednosti.
Više resursa koristi odvojeni Qbox novac i SQL. Dnevnici pending/debited/review zahtijevaju pregled, nikada slijepo ponavljanje ili brisanje statusa. Za gorivo detalji u README_E5_2.md; motor, zvuk, pumpne lokacije i lokalni props ostaju ingame provjera.

## 5. Test-plan prije produkcije
1. Pokretanje, ubcheck, provjera SQL logova, novi karakter na level 0, reconnect/switch, HUD/stats i /profil.
2. Farmer/čistač: GPS baza, DA/NE ugovor, ruta, prijevremeni pokušaj, ponovljena naplata, payday osnovica + rad, limit i otkaz.
3. Autoškola teorija/praktika, fizički dokument, suspendovana/istekla dozvola i posao kojem treba kategorija.
4. Flota u svim bazama; bez sudara i preklapanja; payday zauzeto/slobodno vozilo. Prvo mapirati parking zone. Drvosječa: vidljiv bor, sjekira, zvuk, pad, 30/20 sekundi, Bobcat teret, istovar i payday.
5. Banka: povuci 20, uplati legalnih 20, odbij nepoznatu gotovinu, transfer, štednja, rata; provjera budžeta i logova.
6. Salon: katalog, probna vožnja, kupovina, ključevi, dokument, registracija, spawn, gorivo, restart, prodaja; konkurentski Qbox garage/fuel resursi.
7. Prekid servera između dvije faze transakcije isključivo na test bazi, provjeri pending bez duplikata.
8. Tek nakon uspješnih testova i završetka blokiranih modula pripremi produkcijski profil.

## 6. Provjere u ovoj reviziji
- tests/static_audit.py: pregled manifest putanja, Lua 5.4 sintakse (Cfx hash literali normalizovani samo u testu), Node JS sintakse, literalnih UB exporta, callbackova i eventa. Nema runtime testova frameworka.
- tests/test_jobs_flow.lua: mock provjera dolaska, trajanja, ponavljanja i promjene karaktera.
- resources/ub_vehicles/tests/: E5.2 mock server/SQL, izračun goriva i NUI logika.
- Stvarna MariaDB migracija i FXServer nisu bili dostupni za izvršavanje; nema live garancije.
