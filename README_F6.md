> HISTORIJSKA DOKUMENTACIJA. Za trenutnu kumulativnu instalaciju koristi README_F8.md.

# UnitedBalkan F6 — radna preduzeća i in-game konfiguracija (TEST)

Po korisnikovoj odluci F6 **nije sistem zapošljavanja igrača u običnim trgovinama**. Dodana su 22 radna preduzeća, po jedno za svaki navedeni legalni posao osim hitne i vatrogasaca, koji ostaju javne službe. Ilegalni poslovi nisu privatna legalna preduzeća. F6 se nastavlja na kumulativni F5; nema zasebnog ZIP-a prema dogovoru, sljedeći kumulativni paket planiran je nakon F8.

## Konfiguracija

**UI dopuna:** /firmakonfig koristi isti UnitedBalkan NUI kao nekretnine, firme i prodaja. Zajednička tema četiri interaktivna HTML resursa i lista za završno usklađivanje: README_UI_UNIFIED.md.

- Fajl sa početnim vrijednostima: `resources/ub_core/shared/job_companies.lua`.
- Aktivne vrijednosti nakon instalacije F6: SQL tabela `ub_job_company_settings`. SQL migracija prvi put ubacuje početne vrijednosti iz konfig fajla; nije ponovno izvršavati.
- U igri: `/firmakonfig`, samo ACE `ub.business.admin`. U server.cfg ili aktivnom UB profilu pouzdanom adminu dodaj `add_ace group.admin ub.business.admin allow` (ne dodavati običnim igračima).
- Odaberi preduzeće → **Uredi postavke**: level kupovine 14–100, cijena 1–950000, udio 0–30%, limit 0–25000 $/sat, uključena/isključena provizija. Promjene se trajno spremaju u SQL, bez restarta. Promjena cijene/levela ažurira stvarnu nekretninu u istoj SQL transakciji. Stari quote se provjerava prema novoj stvarnoj cijeni i levelu. Konfig revizija blokira stari edit. Udio i limit za zadatke koji su već uhvaćeni u journal ostaju na vrijednostima iz trenutka rada.
- **Vrati početne postavke** koristi vrijednosti iz konfig fajla trenutno učitanog na serveru. Ako ručno promijeniš fajl, restart odgovarajuće UB resurse (preporučeno puni restart testnog servera) da nove default vrijednosti budu učitane; zatim klikni reset za željeno preduzeće. Ingame ne prepisuje Lua fajl i ne zahtijeva restart.
- Početne cijene izabrane kao prijedlog srednje ekonomije; leveli 14–20 prema limitima radnika kao dogovor. 12% početni udio; limit je šest punih radnika po payday periodu (npr. Pilana $972/h, UnitedTaxi $864/h). Održavanje nije automatski naplaćeno jer njegova pravila nisu definisana.
- **Mapiraj na mojoj lokaciji**: stani pješke na stvarni ulaz, u glavnom svijetu, odaberi firmu i potvrdi. Server uzima koordinate, ne klijent. Jedno mapiranje po preduzeću, nema nasumičnih lokacija. Ako već postoji nekretnina unutar 4 m, mapiranje je odbijeno. Zatim se preduzeće pojavljuje u /firme i markeru na lokaciji. Nemoj kreirati work_ tip kroz generički /kreirajfirmu.

## Poslovanje

Postojeći limit 3 firme je zajednički za trgovine i radna preduzeća. Kupovina, prodaja državi/igraču, vlasnička revizija, kasa, NUI, zaključa/otključa, najam prostora i porezi koriste postojeći F1/F2/E7.1 sistem. Zaposlenje i postojeći level, vozila, osnovice i limiti poslova ostaju nepromijenjeni. NUI radnog preduzeća ne nudi cjenovnik, zalihe ni generičku NPC prodaju; nudi pregled, kasu, Radnici i knjigu.

Vlasnik otvara preduzeće na lokaciji, zatim ostvaruje prihod od redovnih validiranih zadataka drugih igrača dok je preduzeće otvoreno i otključano, i kad je vlasnik offline. Vlasnik ne može otpustiti radnika niti smanjiti njegovu zaradu. Zatvaranje zaustavlja nove provizije, ne javni posao. Državno/neprodano preduzeće ne generiše proviziju privatnom igraču. Nema isplate za osnovicu, reset paydaya, napojnicu, vlastiti rad ili novac iz zasebnih cash transakcija. Provizija je dodatni ograničeni ekonomični prihod, ne odbitak plate. Rijetki bonusi nisu dio postojeće osnovne redovne PayJobServer earnings logike; kad se implementiraju moraju ostati odvojeni od redovne earnings kolone ili će ih SQL capture tretirati kao redovni posao. Posebni poslovi šlepa/DJ još su zaključani u postojećem core-u, a budući specijalizovani ugovori i real-player zarada ne pripisuju se automatski.

SQL capture na redovnom povećanju ub_job_work.earnings upisuje trajni work event u istoj transakciji kao radnikova zarada, sa revizijom, vlasnikom, satom i postotkom. Scheduler u zajedničkom commerce locku obrađuje događaje u redoslijedu, kreditira kasu, porez 5% iz dodatnog simuliranog prometa, poslovnu knjigu i event atomarno. Zbroj centi prije zaokruživanja čuva 12% i kod malih zadataka. Limit se primjenjuje na globalni sat kao payday, po preduzeću, uključujući promjenu vlasnika. Ako je kasa puna ili je limit dosegnut, višak se ne prenosi. Stanje pending je trajno, ne ponavljati ručne isplate. Prodaja je blokirana dok firma nije zatvorena, kasa prazna i svi događaji knjiženi. Direkta ručna SQL povećanja earnings nisu legitiman način administracije: i ona aktiviraju capture trigger.

Owner NUI prikazuje broj različitih radnika koji su generisali događaje u trenutnoj reviziji vlasništva (ne broj trenutno online), zadatke, redovnu zaradu radnika, prihod, porez, trenutni satni limit, broj pending događaja i posljednjih 20 redova bez worker citizenid-a.

## Instalacija i testiranje

Od potvrđenog F5 primijeni jednom `resources/ub_vehicles/sql/ub_business_F6.sql`, od čiste Qbox baze koristi `sql/INSTALL_FRESH_F6.sql`. Ranije verzije: MIGRATION_ORDER.txt, samo nedostajuće migracije. 34 migracije, 64 tabele/558 kolona, 17 triggera. Backup, zaustavljeni resursi, MariaDB 10.5+ InnoDB, merge F4 inventory predmeta i ub_document kao u README_F5. Nakon `sql/VERIFY_F6.sql` zamijeni 9 aktivnih UB resursa i koristi `ub_f6.cfg`; `ubcheck` i `ubpending`. Legacy ne aktivirati. SQL procedura i triggeri nisu provjereni na stvarnoj MariaDB, niti je admin UI otvoren u stvarnom FiveM-u. `tests/F6_LIVE_SQL_TEST.sql` samo na čistoj potrošnoj kopiji (kreira primjer i ostavlja ga).

Ingame: admin mapira Pilanu; neadmin mora biti odbijen. Uredi level/cijenu/udio/limit, drugi admin sa starom revizijom mora biti odbijen. Restart i provjeri trajnost; reset default. Kupi sa levelom 17, otvori; drugi igrač završi zadatak drvosječe od $150, radnik +$150 za payday, preduzeće +$18, porez +$1. Vlasnik odjavljen: isti prihod. Vlasnik sam radi: bez provizije. Zatvori firmu: radnik i dalje zarađuje, vlasnik ne dobija novu proviziju. Provjeri cap, no double nakon restarta, pending blokira prodaju, istovremeni cash/withdraw/transfer, reviziju vlasništva, nepostojeće mapiranje, porez/račun. Pregledaj F5 i prethodne planove. U F6_TEST_RESULTS.txt su lokalni automatizovani rezultati, nisu live test.
