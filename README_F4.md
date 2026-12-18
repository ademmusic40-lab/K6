> HISTORIJSKA DOKUMENTACIJA. Za trenutnu kumulativnu instalaciju koristi README_F8.md.

# UnitedBalkan F4 — prodaja stvarnim kupcima (TEST)

F4 je nastavak jedne kumulativne radne verzije F3. Nije napravljen novi ZIP; F4 je osnova za F5, nakon koje planiramo kumulativnu distribuciju. Prethodni moduli se ne kopiraju kao dodatni paralelni resursi.

## Igrač i vlasnik

1. Na ulazu u kupljenu, otključanu i otvorenu firmu kupac pritisne E → Otvori trgovinu. NUI prikazuje podržane artikle, cijenu po komadu, stvarnu količinu na zalihi, raspoloživost i stanje kupčeve banke. Kupi → količina → potvrda računa; ponuda traje 30 sekundi. Jedan SKU po računu, 1–10 komada (skuplji predmeti 1–3 ili 1–5).
2. Server provjerava karakter, da je kupac na lokaciji pješke, u glavnom svijetu, da je firma otvorena, da novac i prostor u inventaru postoje, da je SKU dozvoljen za vrstu firme, da je cijena iz F2 važeća i da zaliha iz F3 nije potrošena. Klijent ne određuje stvarnu cijenu, porez, dodijeljeni predmet niti iznos naplate.
3. Plaćanje za sada samo ličnom bankom, ne gotovinom. Vlasnik ne može kupovati u potpuno vlastitoj firmi. To su zaštitne odluke da generička prodaja ne postane zaobilazni put za pranje ilegalne gotovine. Kupac plaća iznos artikala plus poslovni porez od 5% (prema već postojećoj politici). Stvarni kupac plaća normalnu cijenu i kad vlasnik nije online; buduće NPC pravilo od 20% odnosi se samo na NPC prodaju.
4. Cijene po jedinici ostaju u centima iz F2. Faktura za odabranu količinu se zaokruži naviše na cijeli dolar, a porez na najbliži cijeli dolar preko postojećeg CalculateTax API-ja. Vrlo mali računi mogu imati $0 poreza zbog cijelih dolara. Primjer 10 voda po $3.00 = $30 + $2 poreza = $32; firma +$30, država +$2, zaliha −10, kupac +10 voda. Uplata kapitala nije promet.
5. Kupac dobija obavještenje i broj računa. Kod vlasnika /firme → Upravljaj firmom → Prodaja prikazuje 20 zadnjih računa te ukupan broj završenih prodaja, komada, promet bez poreza i odvojeno porez državi za trenutnu reviziju vlasništva. Poslovna knjiga F2 bilježi prihod. Predmeti nose identifikator računa u metadata za usklađivanje. Kupac vidi svojih posljednjih 5 računa u toj firmi, ne tuđe transakcije.

## Podržani artikli

23 nova stvarna ox_inventory predmeta (prefiks ub_shop_ da ne remeti postojeći katalog):

- Market i fast food: voda, sok, energetsko piće, sendvič, burger, pizza, obrok. Poslije potvrđenog korištenja predmeta u ox_inventory, server povećava glad/žeđ uz gornju granicu 100. Animacije i progress kroz ox_inventory.
- Medicinski artikli: zavoj i prva pomoć, ograničeno liječenje žive osobe poslije potrošnje predmeta. Server native kad je dostupna; inače isključivo server-to-client efekt. Ne oživljava mrtvog igrača niti liječi laststand. Potrebna provjera na stvarnom FXServeru.
- Trafika/odjevni predmeti i nakit: cigarete, kišobran, majica, jakna, hlače, kapa, obuća, tri tipa naočala, sat, ogrlica, prsten, futrola kao **RP predmeti za posjedovanje i razmjenu**. Još nemaju funkcije pušenja, opremanja odjeće/nakita, držanja kišobrana ili funkcionalne futrole. NUI izričito označava tu osobinu.
- Telefon, radio, telefonski kredit, licencirana oprema, municija, rent-a-car, mehaničarske/tuning usluge, kanister i gorivo/električna energija nisu dostupni kroz generički checkout. Oni ostaju u postojećem/future specijalizovanom sistemu. Ne izdajemo zamjenske lažne telefone, oružje, vozila, opremu, gorivo ili duple zalihe; posebno ograničene legacy funkcije ostaju blokirane. Zalihe F3 za specijalizovane artikle označene su u NUI-ju da još nema odgovarajuće prodaje.
- Slike artikala u ox_inventory nisu dodane u F4; po želji admin može u vlastiti inventory dodati ikone.

## Instalacija (kasniji kumulativni paket)

1. Na testnom serveru napravi backup i zaustavi UB resurse. Qbox, OneSync, oxmysql, ox_lib, ox_inventory, qbx_vehiclekeys i MariaDB 10.5+ InnoDB kao ranije. Ovo nije samostalni distro FXServera.
2. Ako je F3 potpuno instaliran, izvrši jednom samo resources/ub_vehicles/sql/ub_business_F4.sql. Za djelimičnu/raniju verziju koristi sql/MIGRATION_ORDER.txt. Čista Qbox baza bez UB migracija: sql/INSTALL_FRESH_F4.sql s 32 migracije. Nikad ne izvršavati čisti installer nad postojećom UB bazom, niti nastaviti na SQL grešku.
3. Obavezno spoji samo retke unutar return tabele iz resources/ub_core/install/ox_inventory_items_F4.lua u postojeći ox_inventory/data/items.lua; ne zamjenjuj cijelu datoteku. Zadrži sve postojeće iteme te ub_document iz resources/ub_documents/install/items.lua. Ne pokreći paralelne prodavnice istih UB artikala iz drugih skripti.
4. Poslije SQL migracije pokreni sql/VERIFY_F4.sql; ugovor strukture 61 tabela / 516 kolona, 15 triggera, 3 nove F4 procedure, CHECK i jedinstveni indeksi. Zamijeni 9 UB resursa, koristi ub_f4.cfg, zadrži postojeće konekcije/postavke server.cfg; ne aktiviraj legacy_resources i review_disabled. U konzoli ubcheck i ubpending. Nedostajući F4 inventory item je greška provjere, ne automatsko kreiranje predmeta; dovrši merge i restartuj testni server.
5. Kreiraj firmu i veleprodajno skladište prema F3, kupi i napuni zalihu, otvori firmu. Kupac na lokaciji otvara trgovinu. Ne aktiviraju se automatski nasumični objekti. Javne garaže ostaju isključene.

## Sigurnost / evidencija i ručno usklađivanje

F4 radi pod istim commerce lockom kao F1/F2/F3. SQL rezervacija zaključava kanonski red firme i jednom smanjuje zalihu, upisuje račun i stock movement retail_reserve. Jedinstven aktivni račun po firmi i po kupcu. Potom durable status debiting → Qbox debit i Save → paid → granting → ox_inventory AddItem → granted → SQL settlement: prihod i porez države u istom DB commit-u, stanje complete. State ledger koristi postojeću kategoriju business_tax i jedinstvenu referencu ub_vehicles:retail_ID. Prije naplate status reserved se može bezbjedno otkazati i vratiti robu u zalihu. Uspješan račun ne može ponovo naplatiti/grantovati robu. Prekidi ili nejasan rezultat poslije početka debita ostavljaju račun otvoren za provjeru; firma i kupčeve nove maloprodajne transakcije su blokirane do usklađivanja.

Qbox bankovni saldo, ox_inventory i poslovni SQL nisu jedna atomska trajna transakcija. Ox Inventory nema dokumentovan per-player SaveInventory export koji ovdje koristimo; ne garantujemo očuvanje upravo izdatog predmeta ako proces padne prije njegovog redovnog snimanja. Ne ponavljati debit ili grant na slijepo. Administrator poredi ub_business_retail, ub_business_stock_moves, ub_core_money (reason Retail F4 #ID), Qbox banku, inventory metadata ubRetailReceipt=request_key, ub_business_finance i ub_state_ledger. Samo status reserved prije debiting može biti bezbjedno oslobođen kroz ub_retail_cancel uz provjeru podataka; druge faze zahtijevaju pojedinačno usklađivanje. Nema neprovjerene komande za brisanje, kreditiranje, refundiranje ili preskakanje faza. SQL VERIFY i ubpending pregledavaju nedovršene račune. Ako je firmi potrebna prodaja vlasništva, sve nedovršene operacije prvo riješiti.

Dokumentacija korištenih ox_inventory interfejsa: https://overextended.dev/docs/ox_inventory/Functions/Server i https://overextended.dev/docs/ox_inventory/Guides/creatingItems (CanCarryItem, AddItem, GetInventory, item data). Server usedItem callback slijedi javni ox_inventory/server.lua i Qbox bridge koji koristi citizenid kao identitet inventara. Konkretne verzije na korisnikovom serveru nisu pokrenute u ovom testu.

## Live testni plan

- Sa dva različita karaktera kupi vodu iz napunjene firme: 10 × $3, kupac −$32, owner kasa +$30, država +$2, zaliha −10, inventory +10 s metadata računa. Ponovi potvrdu: odbijena. Testiraj i dok je vlasnik odjavljen.
- Zatvorena firma, neprodana firma, daljinska kupovina, ulazak u vozilo, vlastita firma, pogrešan SKU, nemoguć iznos, bez bankovnog salda, puni inventory, prazna zaliha i promjena cijene između ponude/potvrde: ne smiju naplatiti.
- Na potrošnoj testnoj bazi simuliraj SQL rollback rezervacije, neuspjelo Qbox snimanje, neuspješan AddItem i prekid prije završnog SQL obračuna; potvrdi da ne postoje dupli predmet, porez ili naplata. Ne briši otvorene račune bez usklađivanja. SQL procedure izvršiti na stvarnoj MariaDB.
- Potroši kupljeno piće/obrok, provjeri glad/žeđ u HUD-u, prekini progress i provjeri da potrošnja ne daje efekt. Testiraj zavoj i prvu pomoć na živom povrijeđenom karakteru te odbijanje na mrtvom/laststand. Probaj odjavu i ponovnu prijavu, provjeri trajnost inventara i banke.
- Provjeri CEF prikaz NUI-ja, tipke vlasničkog menija/ESC, sve F1–F3 transakcije i lokacije.

Mock testovi i statičke provjere su izvršeni van FiveM-a. Vidi tests/F4_TEST_RESULTS.txt. Oni ne predstavljaju potvrdu MariaDB procedure/triggera, CEF rendera ili Qbox/ox_inventory stvarne perzistencije.

## Dalje

F5: NPC kupovine s potrošnjom stvarne zalihe, budžetskim/periodičnim limitima, bez dodjele inventara stvarnom igraču, 20% offline NPC prihoda po ranijem pravilu. Koristiti istu poslovnu kasu, državni porez, evidenciju i vlasničku reviziju. Nakon F5 prvi kumulativni ZIP, nakon F8 sljedeći objedinjeni paket.
