# UnitedBalkan K5.2 — administratorski vozni park i respawn

Kumulativno od K5.1. Isti UB NUI i isti registri, bez nove baze vozila, novih SQL migracija ili novih resursa. Ostatak servera, TAB, HUD, /koristi, inventar i NPWD isključenje ostaju iz K5.1.

## Pristup i komande

Glavni administrator (postojeći ACE `ub.admin.head` ili `ub.org.head`, kao kod prethodnog /flotaadmin), prijavljen karakter, glavni svijet, živ i bez aktivnog policijskog zadržavanja. Nije za obične igrače ili lidere organizacija (njihove postojeće konfiguracijske ovlasti ostaju).

- `/flotaadmin`: Vozila poslova, Vozila organizacija, Privatna vozila igrača, RAC, RTC, VR. Isti meni dostupan iz /admin > Konfiguracija > Vozni park.
- `/flotaprivatna`: 30 redova po stranici, pretraga trajnog ID-a iz player_vehicles, tablice ili CID-a vlasnika. Dodavanje koristi ONLINE server ID vlasnika (nije ID vozila), katalog modela, trenutno parking mjesto i postojeći limit vlasničkih slotova. Dodano vozilo nema kupovnu cijenu niti državnu otkupnu vrijednost. Vlasnik ga može preuzeti svojom /v… komandom ili se pojavi na RAC-u ako je parking slobodan.
- `/rac`: server-side ukupni reset. Ne izvršavati u sred aktivnog RP događaja bez potrebe. Privatna vozila obrađuju se u stranicama po 50 iz baze, jedan po jedan pod postojećom zaštitom transakcija. Završna poruka prikazuje broj uspjelih/preskočenih privatnih vozila; poslovi i organizacije koriste postojeći raspored postepenog spawna. Zauzeta vozila i vozila vezana za aktivne operacije se ne diraju.
- `/rtc`: vozilo u kojem admin sjedi na MJESTU VOZAČA, zaustavljeno, bez putnika; vraća ga na njegovo sačuvano parking mjesto. Za službeno vozilo obavlja i popravku; privatno ostaje oštećeno. Admin ostaje u vozilu. Prepreke i aktivne operacije blokiraju reset. Ako fizička popravka ne može biti potvrđena, prijavljuje se djelomičan ishod.
- `/vr`: trenutno vozilo na mjestu vozača. Službeno ili privatno, server provjerava RP registraciju i stvarnog vozača. Pokreće popravku na stvarnom entitetu, provjerava motor/karoseriju prije potvrde; privatnom se upisuje stanje, brišu mehanički kvar i maske oštećenih guma/prozora, servisna kilometraža se osvježi. Gorivo i tuning ostaju. Ne služi za NPC promet/prikolice niti aktivnu pljačku, zapljenu, zadatak ili poseban transport.

## Upravljanje pojedinačnim vozilima

- Posao: trajni identitet je naziv posla + ID slota (1–20). Dodaj novi slobodni slot pješke na parkingu i po odobrenom modelu posla; postojeći slot možeš remapirati ili isključiti. Ugašen slot se ne spawnuje, a postojeće vozilo se povlači tek kad nema putnika, zaduženja i administrativnog pristupa. Postojeće tablice ostaju, dodatni slotovi imaju determinističke UX tablice. Razlog i revizija se upisuju kroz postojeću SQL proceduru/historiju.
- Organizacija: dodaj/proširi odobreni predložak (model, ukupna količina, minimalni čin), mapiraj novi slot. Svaki mapirani slot ima trajni SQL ID. Uklanjanje parking slota povlači konkretno vozilo nakon razduženja, a ne cijeli predložak. MUP politika čina i ostale whitelist provjere ostaju. Zaključano vozilo se privremeno otvara samo administratoru koji testira slobodno vozilo. Ransom/posebne operacije nisu zaobilažene.
- Privatno: pretraži ID/tablicu/CID, sjedni, odredi parking ili trajno obriši. Preparkiranje snima novu početnu lokaciju server-side, iz vozila ili pješke. Vozilo je moguće voziti samo kad je slobodno. Trajno brisanje zahtijeva razlog, upis tačne tablice i dodatnu potvrdu u NUI; nema povrata novca. Blokirano kad je garažirano, impound, u aktivnom servisu, vuči, trgovini, zauzeto, ima predmete u gepeku/pretincu ili se ne može provjeriti stanje skladišta. Provjera koristi Qbox/Ox player_vehicles kolone trunk/glovebox i učitane Ox inventare. Ako stvarni instalirani fork skladišti podatke drugačije, brisanje se odbija — ne gasiti zaštitu, potrebno uskladiti provider. Brisanje koristi postojeći vehicle_history trigger; administrativni razlog, ID i CID se zapisuju u server log.
- Admin pristup je privremena, server-side identitetska dozvola i ključevi za konkretni entitet; ne dodaje admina u posao/org, ne izdaje zadatke i ne mijenja vlasništvo. Ako je vozilo udaljeno, admin se prvo premjesti blizu, a zatim klijent pokušava ući nakon streaminga. Ključevi izdani samo radi ove radnje se uklanjaju nakon izlaska/isteka; postojeći ključevi se ne oduzimaju. Pristup se odbija za zadužena vozila i putnike.
- Ove komande upravljaju isključivo registrovanim UB flotama i player_vehicles, ne ambient/NPC prometom, ispitnim vozilima, privremenim prikolicama ili tuđim providerom koji ima svoj životni ciklus.

## Payday i RAC

| Vrsta | Payday | /rac | /rtc |
|---|---|---|---|
| Poslovi | slobodni slotovi reset, novi entitet punog stanja i goriva | isto | parking + popravka (vozač admin ostaje) |
| Organizacije | postojeći satni reset slobodnih, nerazdužena i ransom izuzeti | isto uz neovisnu zaštitu | parking + popravka |
| Privatna | nema automatskog reseta | slobodna vanjska vozila vraćaju se na parking | parking bez popravke |

Službena vozila sa stvarnim putnikom ili vozačem, aktivnim zadatkom, teretom, aktivnom administrativnom dozvolom ili posebnim zaduženjem se čuvaju. Neaktivno zaduženo vozilo posla može se razdužiti na payday-u; zadužena šlepa se konzervativno čuva dok je radnik ne razduži jer nalog za vuču ima zaseban životni ciklus. Promjene mapiranja se izvršavaju kad se vozilo sigurno oslobodi. Spawn u blokiranom parking prostoru se odgađa; ne gura druga vozila niti putnike. Službena flota se postepeno popunjava u postojećem bounded loop-u.

Za živo privatno vozilo koristi se ISTI entitet, bez SetVehicleFixed, ponovnog CreateVehicle ili promjene goriva/tuninga/oštećenja. Sačuvana lokacija se upotrebljava, a fuel/mileage cursor se resetuje na stvarnu novu poziciju da teleport ne postane pređena kilometraža. Ako RPC ne potvrdi promjenu koordinata, vozilo se preskoči. Za vanjsko vozilo koje nije na mapi, RAC može napraviti samo jedan entitet koristeći postojeći spawnRow i sačuvano zdravlje, gorivo, tuning i maintenance. Precizna fizička deformacija nestalog entiteta nije pohranjena u starom formatu baze; ne tvrdi se da je moguće obnoviti baš svaki udubljeni panel. Ako provider ne može vratiti sačuvano oštećenje, spawnRow odbija takav spawn umjesto besplatne popravke. Vozila u privatnoj garaži/depoju ostaju tamo. Vlasnikove /v komande ostaju kako je bilo.

## Instalacija i zatvoreni test
1. Backup baze i resursa, zaustavi server. Kopiraj kumulativnu verziju resursa i ub_k5.cfg. Nema migracije 69. Ako nemaš prethodni K5.1 merge Ox item definicija, obavezno vidi README_K5_1.md. Ne uključuj NPWD.
2. Puni restart svih povezanih resource-a. Nemoj pokretati paralelnu vanjsku RAC/RTC/VR komandu istog imena. Provjeri postojeći ACE za glavnog admina.
3. Dva igrača: servisni vozač i putnik. Na payday-u vozilo ostaje ako je jedan u njemu; slobodno oštećeno vozilo se zamijeni potpuno ispravnim. Testiraj i aktivni zadatak dok je radnik izvan vozila, drva na kamionu, šlepu u aktivnoj vuči; moraju ostati.
4. Dodaj job slot #4 na slobodnom mjestu, provjeri tablice, restart i radnika; remapiraj, isključi, provjeri nakon razduženja. Za org povećaj predložak i mapiraj novi ID, provjeri hijerarhiju MUP činova i vožnju nečlana.
5. Privatno ošteti motor, karoseriju, gumu, potroši gorivo, odvezi od parkinga; /rac: slobodno vozilo vraćeno bez popravke. Zauzet auto, privatna garaža i depo ne idu na RAC. /rtc za admina u vozilu, /vr zatim provjeri trajnu popravku nakon garažiranja/restarta. Testiraj parking, duplikate tablica i karakterski reconnect. Pokušaj brisanja sa predmetima u gepeku/pretincu: odbijeno. Prazno, potvrđeno brisanje uz backup. Provjeri da običan igrač nema nijednu admin komandu, tuđi ID ne stvara pristup i da ključevi nestanu nakon admin izlaska.
6. Provjeri stvarne FiveM native, mrežni streaming, server-side health očitanje, qbx_vehiclekeys HasKeys/GiveKeys/RemoveKeys, postojeće Ox skladišne kolone i hookove. U ovom okruženju FXServer/CEF/MariaDB ni korisnikova instalirana verzija Qbox/Ox nisu pokrenuti.

Testne datoteke i rezultati u tests/K5_2_TEST_RESULTS.txt. Kumulativne automatske provjere: 113 mock testnih datoteka, 325 Lua, 19 JS, 0 grešaka/upozorenja statičkog audita; 68 SQL migracija, 145 tabela i 1432 očekivane kolone.
