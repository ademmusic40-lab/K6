> HISTORIJSKA DOKUMENTACIJA. Za trenutnu kumulativnu instalaciju koristi README_F8.md.

# UnitedBalkan F2 — upravljanje privatnim firmama (TEST)

Ovo je kumulativni paket svih prethodnih faza do F2, a ne dodatni resurs uz staru verziju. Koristi samo ovu verziju aktivnih UB resursa.

## Šta donosi F2

- **/firme → Moje firme → Upravljaj firmom** (isto kroz /nekretnine). Postojeći vlasnički NUI: Pregled, Kasa, Cjenovnik, Knjiga. Registar, vlasništvo, porez pri kupovini, limit 3 firme, privatna prodaja, državni otkup, GPS i najam prostora iz F1 ostaju.
- Vlasnik na lokaciji (pješke, routing bucket 0) može otvoriti i otključati firmu. Može zatvoriti i zaključati na daljinu. Zaključavanje kroz stari panel zatvara firmu; otključavanje samo po sebi nije otvaranje poslovanja.
- Poseban trajni poslovni račun, odvojen od lične banke i gotovine. Početno stanje $0. Na lokaciji vlasnik uplaćuje iz LIČNE BANKE i isplaćuje na LIČNU BANKU, u cijelim dolarima, uz jednokratnu potvrdu od 30 sekundi. Ukupni kapacitet $1.000.000, pojedinačna transakcija $1–$100.000 (predloženi zaštitni limiti).
- Kapital nije promet niti profit. Pregled odvojeno prikazuje uplate/isplate kapitala, prihode, rashode i profit od poslovanja. Knjiga prikazuje zadnjih 30 zapisa trenutnog vlasništva. Drugi vlasnik i stanar nemaju pristup tuđim finansijama.
- Cjenovnik za svih 11 tipova firmi iz F1. Cijene proizvoda/usluga u centima, npr. voda $3.00 (dozvoljeno $2.40–$3.60), benzin $1.50/l ($1.20–$1.80). Server provjerava SKU, tip firme, vlasništvo i ±20% dozvoljenog odstupanja. Vlasnik može uređivati daljinski ili resetovati na osnovnu cijenu. Predložene cijene u resources/ub_core/shared/business_catalog.lua se mogu balansirati. Procentualni raspon je u shared/economy_policy.lua. Kapacitet kase je usklađen sa SQL CHECK; ne povećavati samo Lua vrijednost.
- Prodaja drugom igraču/državi traži zatvorenu firmu bez novca u novoj kasi, uz sve stare F1 uslove (nema aktivnog najma, stare imovine itd.). Novi vlasnik ne preuzima cijene, novac niti poslovnu knjigu prethodnog vlasnika. Podaci su vezani za reviziju vlasništva.
- SQL dnevnik bilježi svaki pokušaj monetarne transakcije prije promjene banke. Uplata: debit banke prije dodavanja u kasu. Isplata: rezervacija sredstava u kasi prije kreditiranja banke. Za nejasan ishod firma je blokirana do administrativne provjere. Nema automatskog ponavljanja, refundiranja ili brisanja. ubpending u serverskoj konzoli i sql/VERIFY_F2.sql za pregled. Qbox banka i SQL kasa nisu jedna atomska transakcija; prekid procesa između koraka može zahtijevati ručno usklađivanje.
- Javne garaže ostaju isključene prema dogovoru. Privatne nekretnine i garaže zadržavaju vlasnički NUI.

## Šta F2 ne radi

Nema još kupovine artikala, zaliha, radnika, pravog prometa ni NPC prihoda. Status radnog vremena i cjenovnik su temelji za naredne faze; ne stvaraju novac ni predmete. Stari safe_cash, stock i postojeći iznosi ostaju nepromijenjeni i nisu prebačeni u novu kasu. Funkcionalni interijeri, privatno snabdijevanje, gorivo, tuning i radnje tek se povezuju s poslovnim obračunom. Ograničene legacy funkcije koje nisu prošle sigurnosnu integraciju i dalje su blokirane.

## Instalacija

1. Napravi backup postojećih resursa i baze. Koristi zaseban testni FiveM/Qbox server sa OneSync, ox_lib, oxmysql, ox_inventory, qbx_vehiclekeys, MariaDB 10.5+ (InnoDB). Ovo nije samostalna distribucija FXServera ili Qboxa.
2. **Ako je F1 kompletno instaliran:** zaustavi server i izvrši jednom samo resources/ub_vehicles/sql/ub_business_F2.sql. Ako si na starijoj ili djelimičnoj verziji, prvo potvrdi stanje i koristi sql/MIGRATION_ORDER.txt za redoslijed nedostajućih migracija. SQL klijent mora stati na prvoj grešci; ne koristi --force. DDL nije jedna atomska transakcija.
3. **Ako još ništa nije instalirano:** na čistoj Qbox bazi bez UB schema izvrši sql/INSTALL_FRESH_F2.sql. Sadrži svih 30 migracija u tačnom redoslijedu. Ne koristi je na postojećoj UB bazi.
4. Izvrši sql/VERIFY_F2.sql: prva dva rezultata prazna; 13 navedenih triggera; oba poslovna CHECK ograničenja i indeksi. Pregledaj redove za nedovršene operacije. Očekuje se 56 tabela / 448 kolona iz ugovora (baza može imati druge dodatne kolone).
5. Zamijeni 9 UB resursa iz resources/. Nemoj uključivati legacy_resources/ ni review_disabled/. Zadrži svoj endpoint, licencu, konekciju, konfiguraciju Qboxa i druge postavke. Dodaj ub_document u postojeći ox_inventory prema starijoj dokumentaciji E9. Kopiraj ub_f2.cfg pored server.cfg i dodaj exec ub_f2.cfg jednom (ukloni duple ensure i starije UB profile). Ne pokreći paralelne resource za garaže/fuel/mechanic/vehicleshop. Dodaj ACE za ub.business.admin samo pouzdanim administratorima.
6. Pokreni cijeli testni server, u konzoli ubcheck i ubpending. Payday se ne pokreće ako kontrola strukture i zavisnosti nije uspješna. Admin komande za mapiranje firmi: /tipovifirmi, /kreirajfirmu market Market Harmony, /kreirajbizz, prema historijskom README_F1.md. Ne kreiraju se automatski nasumične firme. Postojeći F1 podaci ostaju.
7. Najprije prođi ručne testove ispod i TEST_PLAN_E9.md. Stari README tekstovi služe za funkcionalne detalje starih faza, ne za novu instalaciju.

## Testiranje F2 na testnom serveru

1. Kupi firmu, ili koristi postojeću. Otvori panel kao vlasnik i drugi igrač; drugi igrač ne smije dobiti pristup kasi/cjenovniku za uređivanje.
2. Otvori na lokaciji, zaključaj preko vlasničkog panela, provjeri zatvoreno stanje. Probaj otvaranje izdaleka (odbijeno), zatvaranje izdaleka (dozvoljeno). Ne testirati prodaju na produkcijskoj imovini.
3. Uplati $1000 iz lične banke, potvrdi, provjeri banku−1000 i kasu+1000. Profit mora ostati $0. Isplati $300, provjeri obrnut iznos, pa ponovo uđi na server — stanja i evidencija moraju ostati. Probaj 0, negativan i prevelik iznos; ne smije proći. Pokušaj potvrditi istu ponudu dvaput.
4. Cijena vode $2.40 i $3.60 dozvoljene, $2.39 i $3.61 odbijene. Reset vraća $3.00. Restartuj testni server i provjeri trajnost.
5. Prodaja s otvorenom firmom ili punom kasom ne prolazi. Zatvori i isprazni kasu, prodaj drugom igraču uz potvrdu. Provjeri da novi vlasnik ima čistu knjigu i osnovni cjenovnik.
6. Kontrolisani prekid bankovne/SQL operacije na potrošnoj testnoj bazi: provjeri da nejasan zapis ostane u ub_business_finance, nema duplog plaćanja i naknadne transakcije ne prolaze. Ne mijenjaj status ručno bez poređenja Qbox banke, ub_core_money evidencije i poslovnog računa.

## Provjere izvršene van FiveM-a

Pokrenuti python tests/run_all.py, python tests/check_package.py, python tests/static_audit.py. Lua/JS parse, provjera NUI callbacka, kumulativnog SQL redoslijeda i mock testovi. Vidi tests/F2_TEST_RESULTS.txt. Mock testovi ne predstavljaju izvršenje stvarnih MariaDB triggera, Qbox perzistencije, CEF renderovanja ili FiveM gameplaya. Za produkciju je potreban live test.

## Sljedeća faza (prijedlog)

F3: zalihe, nabavne cijene, veleprodaja i dostavni lanac uz interakcije postojećih poslova. Potom kupci, stvarna prodaja i ograničeni NPC prihodi (20% normalne NPC zarade kad je vlasnik offline), uz porez i stvarno stanje zaliha.
