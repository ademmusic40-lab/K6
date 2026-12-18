# UnitedBalkan K5 — Stabilnost i priprema za zatvoreni test

Kumulativni paket od A do K5 (10 aktivnih UB resursa, 9 izdvojenih legacy resursa), zasnovan na K4. Sadrži prethodne poslove, organizacije, ekonomiju, NUI i alate za mapiranje. K3.1/K3.2: 14 stabala, 12 NPC kvarova, kompaktni HUD ostaju isti. K4: 262 centralno podesive postavke ostaju. Ne mijenja se Qboxov karakter/spawn i ne uključuje se NPWD.

## Šta se mijenja
- Dijagnostika SQL strukture pretražuje samo očekivane tabele/objekte u manjim paketima, umjesto čitavog information_schema. Ista upozorenja više se ne ispisuju svake minute. Kontrola grešaka ostaje aktivna; nije samo sakrivanje loga.
- MUP i organizacijska skladišta: registracija inventory hooka mora vratiti valjan ID. Neuspjeh uklanja hookove tog resursa; policija ne ponavlja registraciju prije 60 sekundi. Ako uklanjanje ne uspije, ne ponavlja do restarta inventara; organizacijska zaštita također čeka restart inventara. UB radnje kojima je potrebna potvrđena zaštita ostaju blokirane. Ovo NE dokazuje da konkretna verzija ox_inventory prihvata hookove. Ne pokušavati zaobići zaštitu zbog loga.
- Nova tabela ub_wallet_moves: trajni zapis prije dvostrane novčane operacije, CAS faze, provjera iznosa, identiteta i stvarnog delta salda. Polaganje, podizanje i direktni transferi između računa koriste taj zapis. Ako je Qbox ili SQL ishod nejasan, nema automatskog ponavljanja, automatske refundacije niti prikrivenog zatvaranja. U slučaju otvorenog zapisa novi bankarski transferi, polaganje/podizanje, finansijski proizvodi i payday zahvaćenog karaktera čekaju provjeru. B3 transfer čuva stanje debiting/crediting ako je ishod nejasan; provjera isporuke grupiše online primaoce.
- Ovo nije distribuirana SQL transakcija: Qbox novac i SQL dnevnik nisu isti atomarni sistem. Save poziv nije garancija trajnosti pri gubitku procesa. Journal je evidencija za usklađivanje; ne pokriva svaku vanjsku novčanu operaciju. Ne otključavaj zapis i ne isplaćuj ručno dok nisi provjerio stvarno stanje, identitet i historiju obje strane.
- Bankovni meni koristi aktivnu K4 kamatu, kreditne stope i naknade umjesto fiksiranih iznosa. Ponovna provjera karaktera nakon SQL upita, ograničenje učestalosti čitanja.
- Payday: ako struktura/resursi privremeno nisu spremni prije otvaranja dnevnika, već online kvalifikovanom karakteru daje se do 5 minuta od punog sata za jedan siguran pokušaj nakon oporavka. Nema retroaktivnog paydaya offline, preko drugog sata ili poslije nejasne isplate. Gubitak procesa može izgubiti neclaimani red čekanja. Osnovice, limit, bonus i respekt se ne mijenjaju.
- Metapodaci: manje upita za postojeće karaktere; potvrda identiteta nakon čekanja na SQL; klijentski retry i reset pri odjavi karaktera. To nije popravka Qbox spawn ili NPWD modula.
- Posao koji je administrator isključio ne nudi radne zadatke, ali zaposleni može dati otkaz ako je primio potreban broj paydaya i nema neisplaćene zarade.
- Opcije K5 profila postavljaju se prije pokretanja framework/UB resursa. Ne uključivati paralelne legacy resurse ili konkurentske sisteme vozila, goriva, poslova.

## Instalacija
1. Zaustavi FXServer. Napravi backup cijele baze, resursa, vlastitog server.cfg, ACE i mapa.
2. Ako je K4 potpuno instaliran (migracije 1–67), izvrši SAMO migraciju 68: `resources/ub_core/sql/ub_stability_K5.sql`. Za stariju instalaciju primijeni samo nedostajuće migracije u tačnom redoslijedu iz `sql/MIGRATION_ORDER.txt`. Nemoj pokretati INSTALL_FRESH na postojećoj bazi. Za novu bazu: nakon osnovnog Qbox SQL-a, `sql/INSTALL_FRESH_K5.sql` jednom, bez ignorisanja grešaka.
3. Zamijeni UB resurse kumulativnim paketom. Sačuvaj dodatke u ox_inventory i druga framework podešavanja prema ranijim README datotekama. Ne prepisuj svoje konekcije/licence. U vlastitom server.cfg zamijeni prethodni UB exec sa `exec ub_k5.cfg`, tako da se postavke definišu prije ensure naredbi; ne pokreći iste UB resurse iz drugog dijela konfiguracije. Ne uključuj telefonske resurse koji su uzrokovali beskonačno učitavanje. Opcionalni pma-voice ostaje zaseban.
4. Potpuni restart. K4 pravila se učitavaju iz postojećih SQL postavki. Pokreni `ubcheck`, `ubhealth`, `ubpending` i `ubwalletreview` u txAdmin konzoli. `sql/VERIFY_K5.sql` je dodatna read-only provjera strukture. Prije eventualnog puštanja igrača riješi sve greške, ukloni konflikte i prouči upozorenja, naročito inventory.
5. `tests/K5_LIVE_SQL_TEST.sql` je opcionalan SQL smoke test na zasebnoj testnoj bazi, ne produkciji.

## Dijagnostika
- ubcheck: potpuna strukturna provjera i status zavisnosti; ubhealth: trenutna spremnost i svježina provjere.
- ubpending: ukupni otvoreni zapisi po sistemima. Aktivne operacije mogu biti među zapisima, ne znači da su svi greška.
- ubwalletreview: prvih 50 otvorenih K5 wallet zapisa, konzola servera. Ne mijenja saldo ni podatke.
- Ako se ponavlja "openInventory hook not confirmed", pošalji verziju ox_inventory, njegov fxmanifest i F8/txAdmin log pokretanja. Nemoj isključivati zaštitu. Ako spawn ponovo zapne, testiraj novi i postojeći karakter s NPWD isključenim i pošalji logove. Nemoj brisati karaktere ili baze naslijepo.

## Redoslijed stvarnog testiranja (zatvoreni server)
- [ ] Svježa baza/test migracije; ponovni puni restart s postojećim podacima. ubcheck bez strukturnih grešaka. Potvrđena oba inventory hook statusa.
- [ ] Kreiranje novog karaktera i prvi spawn, izlazak i povratak istog karaktera, prelazak na drugi karakter, HUD i meta.
- [ ] Banka, legalna uplata/podizanje, odbijanje ilegalnog porijekla, online/offline transfer, stanje oba računa poslije restarta. Kredit/štednja prikazuju iste stope kao /serverkonfig.
- [ ] Payday nakon stvarne aktivnosti, osnovica + zarada, odvojeni bonus, limiti, respekt, ista isplata ne smije doći dvaput. Nepreuzeti pending zapisi ostaju za provjeru.
- [ ] Svih 24 legalnih poslova: status, level, dozvola, angažman/otkaz, ograničenje i broj vozila, mapa, svaki korak i potvrda zarade. Testiraj drvosječu 14 stabala i mehaničara 12 kvarova na stvarnim koordinatama. Provjeri 7 riba u čamcu.
- [ ] Prava igrača/org članova, MUP, skladišta, posljedice hapšenja, vozila i rankovi. U paru provjeri autorizaciju i odjavu tokom radnje.
- [ ] Privatna vozila parkirana vani, zaključavanje, garaže bez javnih garaža, zauzeta službena vozila pri paydayu, prodaja/kupovina imovine i iznajmljivanje.
- [ ] Organizacije/teritorije, firme i NPC rute, kamionska logistika, pravosuđe i administratorske ovlasti/rankovi.
- [ ] 2–5 test igrača tokom najmanje dva paydaya. Prati txAdmin hitch, server i F8 greške. Deklarisati beta tek kad se poprave potvrđeni problemi.

## Granice testiranja
Automatizirani Lua/JS mock testovi i statička provjera koda/SQL ugovora ne pokreću FiveM, stvarni Qbox, GTA mapu, CEF ni MariaDB transakcije. Rezultati su u tests/K5_TEST_RESULTS.txt. Ovo je kandidat za zatvoreni test, ne potvrda spremnosti za javno otvaranje. Stvarni server, custom mape i instalirane verzije frameworka nisu dostupni ovom testu.

Završna automatizirana provjera paketa: 105 mock testnih datoteka, 306 Lua i 19 JS sintaksnih provjera, statički audit 0 grešaka / 0 upozorenja. 68 migracija, 145 UB tabela i 1432 očekivane kolone. Provjeren tačan sadržaj i redoslijed kumulativnog SQL-a.
