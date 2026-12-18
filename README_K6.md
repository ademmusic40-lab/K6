# UnitedBalkan K6 — sef i skladište nekretnine

Kumulativno uključuje K5.3. Ovo je testna verzija, ne potvrda rada na tvom instaliranom FiveM-u.

## Nadogradnja
1. Napravi backup SQL baze i resursa. Zaustavi server.
2. Na postojeću bazu koja već ima sve kroz K5.3 izvrši ISKLJUČIVO novu migraciju 69: `resources/ub_properties/sql/ub_estate_storage_K6.sql`. Ne izvršavaj fresh SQL na postojećoj bazi. Za potpuno novu Qbox bazu (bez UB tabela) postoji `sql/INSTALL_FRESH_K6.sql`.
3. Pokreni `sql/VERIFY_K6.sql`; provjeri prazne rezultate nedostajućih tabela/kolona i otvorene transakcije.
4. Zamijeni odgovarajuće UB resurse kumulativnom verzijom. Učitaj postavku `set ub_estate_storage_enabled 1` prije ensure; zadrži vlastite ACE, licence, DB i mapiranja. K5.3 chat adapter ostaje prema README_K5_3.md.
5. U konzoli: `ubcheck`, `ubhousecheck`. Ako se pojavi "hook not confirmed", fizičko skladište je namjerno zaključano. Ne uklanjaj zaštitu; uskladi instalirani ox_inventory s API-jem koji vraća ID registriranog hooka. Poznati raniji problem inventarskih hookova iz stvarnog servera još nije potvrđeno riješen.

## Upotreba
Uđi u svoju kuću/stan/vikendicu preko postojećeg NUI. Kod izlazne tačke pritisni G za zajednički NUI "SEF" (E za izlaz). Samo vlasnik, unutar serverom potvrđene instance (routing bucket + identity + lokacija), živ i bez pritvora. Ugovoreni stanar može koristiti prostor prema postojećoj politici najma, ne i vlasnikov lični sef. Otključana kuća ne daje gostu pristup sefu. Ekran napuštanja / odlaska karaktera uklanja sesiju.

- Inventar nekretnine: 100 slotova, ukupni fizički kapacitet 1.000 kg (bez dodatnog 2 kg limita za drogu unutar skladišta). Lični limit ostaje pri podizanju u inventar igrača. Dokumenti, zadužena org oprema, dokazni predmeti i tuđi zaštićeni predmeti nisu dozvoljeni. Samo stvarni owner pristup, ograničena sesija, čuvanje podataka preko standardnog ox_inventory. Skladište nije plijen provale; nema novih ilegalnih nekretninskih akcija u ovoj fazi.
- Gotovina: limit sefa 1.000.000 USD. Depozit samo dokazano legalne gotovine (ne pretvara ilegalnu/nepoznatu u legalnu). Povlačenje zadržava porijeklo: stara nerazvrstana sredstva ostaju nerazvrstana. Svaki gotovinski prijenos stvara trajni zapis, rezervaciju za isplatu, potvrdu cash delta i spremanja, pa završava SQL potvrdom. Dvosmislen ishod zaključava naredni prijenos/prodaju i zapis za provjeru; ne pokušava automatski ponoviti/refundirati. Konzola `ubhousecheck` prikazuje otvorene zapise. Nema automatskog ručnog "ispravi saldo" gumba.
- Zlato/dijamanti: transfer sa jednom atomskom multi-table SQL promjenom stanja, do 1.000.000 jedinica po saldu. Nakit: prebacivanje postojećih vlastitih predmeta, uz kategorijske limite kod igrača. Legacy kupovina nakita ostaje blokirana; postojeće predmete možeš skladištiti.
- Prodaja države/igraču blokirana kada nekretnina ima skladiste sa predmetima, ostatak novca/metala/nakita, neriješen sef ili okupiranu instancu. Neprepoznat format cache/persistent stash podataka također blokira prodaju (fail closed).
- Garaže ostaju postojeći sistem parkiranja i inventari vozila, ne dobivaju automatski kućni sef. Vlasnički sef je isti za stambene nekretnine, ne firme.

## Testiranje
Automatski mock suite: 119 testnih datoteka; provjera 69 SQL migracija, 147 tabela, 1444 kolone; statička analiza 0 grešaka i upozorenja. Mocks simuliraju server, SQL i provider; NISU zamjena za stvarni SQL/FiveM/CEF test.
U igri testiraj sa dva igrača vlasnika i gosta, uključujući izlazak/relog, prebacivanje običnih predmeta/dokumenata, 2kg granicu aktivnog inventara, sef legalne gotovine, nelegalnu gotovinu, zlato, dijamante i nakit, prodaju dok su stvari unutra i nakon praznjenja. Prije javnog servera obavezno testiraj SQL procedure na kopiji baze i simuliraj prekid tokom wallet prijenosa. K7 (kreditno oduzimanje i osiguranje) još nije uključen.
