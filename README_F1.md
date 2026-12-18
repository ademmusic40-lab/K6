> HISTORIJSKA DOKUMENTACIJA. Za trenutnu kumulativnu instalaciju koristi README_F8.md.

# UnitedBalkan F1 — vlasništvo i kupovina firmi (TEST)

Kumulativan paket E9 + F1. **Samo ova arhiva**, nemoj kombinovati stare ZIP-ove. F1 dodaje registar, kupovinu, privatnu prodaju, otkup države i trajnu historiju vlasništva. Rad, kasa, zalihe, NPC prodaja, radnici i privatne mehaničarske/tuning/pumpne integracije dolaze u F2–F8.

## Instalacija
- Backup servera i baze; zaseban TEST FXServer s Qbox + njegovim SQL, ox_lib, oxmysql, ox_inventory, qbx_vehiclekeys i OneSync te MariaDB 10.5+ (InnoDB). Nije samostalan server.
- Ako je E9 u potpunosti instaliran, izvrši samo resources/ub_vehicles/sql/ub_business_F1.sql jednom. Ne izvršavati dijelove na produkciji bez backupa. Ako postoje stari vlasnici sa više od 3 firme, migracija se zaustavlja prije promjene tabela; ručno uskladi imovinu, ne briši firme. Stare postojeće firme s najviše 3 po vlasniku dobijaju slot 1–3 po ID-u; vlasništvo i vrijednost ostaju.
- Od čiste Qbox baze bez UB migracija: sql/INSTALL_FRESH_F1.sql. Djelimične instalacije: sql/MIGRATION_ORDER.txt (29 migracija) i samo nedostajuće migracije. SQL klijent mora stati na prvoj grešci, ne koristiti --force. DDL nije jedna atomska transakcija.
- Pokreni sql/VERIFY_F1.sql (prva dva rezultata prazna, 12 triggera, procedura državnog budžeta, jedinstveni F1 indeks i CHECK). Ne briši nepoznate transakcije.
- Zamijeni 9 resursa iz resources/, legacy_resources i review_disabled ne aktivirati. Zadrži/licencu/konekciju svog servera. Dodaj ub_document item u postojeći ox_inventory items.lua prema E9. Kopiraj ub_f1.cfg kraj server.cfg i exec jednom; ukloni stari UB exec/ensure duplikate. Pogledaj raniji README_E9.md za konfliktne vehicle/fuel/garage skripte i opći testni plan. Dodaj ACE **add_ace group.admin ub.business.admin allow** samo grupi svojih pouzdanih admina; nisu svi igrači admini. Pokreni puni testni server i ubcheck + ubpending.
- F1 ne dodaje generičke lokacije firmi naslijepo. Admin fizički mapira ulaz, ne mora programirati novi objekat. Ako nema nijednog reda firme, /firme pokazuje praznu ponudu, a ubcheck upozorava.

## Igrač
1. /firme ili /bizz otvara postojeći NUI s novim registrom: „Sve dostupne”, „Moje firme”, „Na prodaju”. Prikaz vrste, registracije UB-BIZ-000001, minimalnog levela, osnovne cijene, poreza, ukupne cijene i limita. Odaberi firmu, klikni GPS. Ne možeš kupiti daljinski.
2. Dođi pješke do ulaza u glavnom svijetu, E ili /firme → Kupi. Server ponovo provjerava level, vlasništvo, broj firmi, stanje objekta, cijenu, banku, prisutnost i jednokratnu ponudu (30 s). Klijent ne određuje cijenu/porez pri kupovini od države. Potvrdi ili odustani. Banka plaća osnovnu cijenu + 5% poreza. Državni prihod od prodaje i porez su odvojene stavke budžeta.
3. /firme → Moje firme, ili /nekretnine: zaključaj/otključaj, prodaj igraču uz njegovu potvrdu (oba pješke na lokaciji, dogovorena cijena + kupčev porez 5%), prodaj državi za 60% **registrovane osnovne vrijednosti**, ne za 60% prethodne privatne cijene. Budžet mora imati sredstva; nema rezervnog finansiranja kupovine firmi. /stats ispisuje sve nazive, ne samo jednu firmu.
4. Zadržane opcije dozvoli/uredi/zabrani najam prostora, ugovor $10–5000/payday i otkaz stanara, postojeći ugovori ostaju. Najam nije prenos licence, firme, kontrole kase niti prava na zaradu; fizički firm-specific interijeri i poslovanje tek u kasnijim fazama. Aktivni najam, novac/roba u staroj kasi, povezana imovina ili neriješen journal mogu blokirati prodaju.
5. Tri firme po karakteru (citizenid), bez VIP izuzetka. Garaže i kuće ne računaju se u taj limit. Nakon prodaje slot se oslobađa. Firma je i dalje postojeći zapis ub_properties.slot_cmd='bizz'; nema dvostrukog sistema vlasništva. Nestandardni stari tipovi se sačuvaju (ne mogu se kupiti dok se tip ne mapira).

## Admin i početni balans
- /tipovifirmi: ispis tipova i cijena u serversku konzolu.
- /kreirajfirmu [tip] [naziv]: podrazumijevani level i cijena. Primjer: /kreirajfirmu market Mini market Harmony
- /kreirajbizz [tip] [level 8-20] [cijena 1-950000] [naziv]: ručno balansiranje pri kreiranju, npr. /kreirajbizz market 9 75000 Market Harmony. Stani pješke na ulaz u routing bucketu 0. Duplikat unutar 4 m odbijen. Alias komande /kreirajjuvelirnicu, /kreirajoptiku, /kreirajrent imaju [level] [cijena] [naziv] i istu ACE/validaciju. Ništa se ne kreira na pogrešnoj lokaciji automatski.
- Cijene su **prijedlog** za srednju ekonomiju, nisu ranije precizno dogovorene. Podešavanje u ub_core/shared/business.lua. Granica od $950.000 ostavlja prostor za 5% poreza unutar bankovne transakcije do $1M.

| Tip | Level | Osnovna cijena |
|---|---:|---:|
| trafika | 8 | $25.000 |
| market | 8 | $65.000 |
| fastfood | 9 | $85.000 |
| optika | 10 | $85.000 |
| butik | 10 | $95.000 |
| rentacar | 12 | $120.000 |
| mehanicar | 12 | $130.000 |
| juvelirnica | 12 | $160.000 |
| tuning | 14 | $180.000 |
| gunshop | 15 | $250.000 |
| pump | 16 | $250.000 |

## Integritet
- SQL CHECK zahtijeva slot 1–3 za vlasnika firme, UNIQUE(owner,ub_business_slot) sprečava duple slotove. Sve promjene vlasništva idu kroz isti E7.1 asset lock i journal. F1 quote pamti reviziju/vrstu. SQL trigger povećava reviziju pri promjeni vlasnika i zapisuje historiju (ub_business_history); direktno brisanje firme u vlasništvu odbijeno.
- Ako naplata, budžet, isplata prodavca ili konačni SQL update nisu potvrđeni, zapis ostaje na administrativnoj provjeri. Neriješena kupovina blokira sljedeću kupovinu istog karaktera. Ne tvrditi da je Qbox novac atomski s UB SQL journalom. Bankovni transfer drugom igraču, porez i državna kasa koriste postojeći core API, bez paralelnih direktnih uplata.
- F2 može koristiti serverski exports.ub_vehicles:GetBusinessRecord(id), koji vraća kanonski tip, vlasnika, reviziju, stanje i pending flag. Dodatni F2 autorizacijski i transakcijski sloj treba koristiti isti lock, ne vjerovati klijentskoj kartici firme.

## Testovi i ograničenja
- python3 tests/run_all.py i python3 tests/check_package.py. Rezultati tests/F1_TEST_RESULTS.txt. Testovi su lažni Qbox/SQL/native slojevi. SQL CHECK, UNIQUE, triggeri i transakcije nisu izvršeni na stvarnoj MariaDB; FiveM NUI nije renderovan ni testiran uživo.
- Ingame: prvo E9 TEST_PLAN_E9.md, zatim kreiraj najmanje četiri firme, /firme i filteri, pristup daljinski ne naplaćuje, kupovina bez levela/novca ne naplaćuje, kupovina tri i odbijanje četvrte, privatna prodaja sa dva karaktera, otkup države, ponovi potvrdu i restart, provjeri stanje banke/budžeta/istorije. Provjeri da kupovina kuće/garaže i dalje djeluje. Test države s nedovoljno budžeta, prekid i pending samo na disposable bazi. Stari E9 nedovršeni moduli ostaju nedovršeni. Automatska maloprodajna i NPC prodaja nisu uključene u F1.
