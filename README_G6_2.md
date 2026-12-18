# UnitedBalkan G6.2 — Privođenje, hapšenje i zapljena

Kumulativna razvojna verzija obnovljena iz provjerenog G6.1 paketa. Sadrži prethodne faze i novu integraciju. Nije testirana na stvarnom FXServeru, MariaDB i GTA klijentu.

## Komande i tok
| Komanda | Funkcija |
|---|---|
| /mup | Postojeći UB NUI: provjere, privođenje i hapšenje |
| /privodjenje | Direktan pristup meniju privođenja |
| /lisice [ID] | Lisice uz obavezan RP razlog, animacija ruku iza leđa |
| /skinilisice [ID] | Završetak privođenja |
| /sprovedi [ID] | Započni/zaustavi sprovođenje |
| /uauto [ID] | Zadnje sjedište potvrđenog službenog vozila |
| /izauta [ID] | Izvedi privedenog iz tog vozila |
| /uhapsi [ID] | Evidentiraj hapšenje uz RP razlog i potvrdu; automatska zapljena |

Jedan službenik može sam obaviti postupak. Za lisice i hapšenje oboje živi, pješice, u istoj dimenziji i do 3 m udaljenosti. Jedan privedeni po službeniku; nema paralelnog pretresa dok se vrši hapšenje. Za hapšenje prvo zaustavi sprovođenje. G6.1 pretres ostaje samo pregled, nije zapljena.

Samo stvaran član aktivnog MUP-a na organizacijskoj dužnosti. Zasebne dozvole za lisice, transport i hapšenje, početno činovi 2–10. Lider ili nadležni admin/vlasnik uređuje tačne činove kroz postojeće menije /organizacija, /orgadmin ili /mojaorg → Dužnost i komunikacije → Operativne dozvole i boja chata. Vlasništvo ne daje operativna prava bez članstva. G6.2 ne izriče automatsku zatvorsku kaznu; prijem u zatvor, kaznena evidencija i sudski postupci dolaze u narednim fazama.

## Fizičke radnje
- Privedeni normalno hoda, sa idle animacijom lisica iza leđa. Kontrole borbe, sprinta, skoka, vožnje i inventara ograničene su u klijentu. Sprovođenje prikvači igrača uz službenika; prekida se preko 9 m ili pri ulasku u vozilo.
- G6.1 ox_inventory server hookovi odbijaju otvaranje inventara i premještanje predmeta za/od privedenog (uključujući give). invBusy, invHotkeys, canUseWeapons ograničavaju standardni klijent. Nije apsolutna zaštita protiv izmijenjenog klijenta ili drugih zlonamjernih resursa.
- Vozilo mora biti zaustavljeno i blizu (5 m), stvarni automobil iz G4.1 MUP registra zadužen na službenika; provjera aktuelnog čina, licence i konfiguracije. Server bira slobodno zadnje sjedište 1/2 i provjerava stvarnu mrežnu popunjenost; nema potvrde ako TaskWarpPedIntoVehicle RPC ne uspije. Motocikli i nezadužena vozila nisu prihvatljivi. Uklanjanje iz vozila takođe provjerava stvarno stanje. Vozila s nepodržanim zadnjim sjedištem i mrežnu replikaciju obavezno testirati uživo.
- Gubitak dužnosti/dozvole, karaktera, dimenzije, smrt/laststand, odjava ili nedostupan inventar prekidaju privođenje. Maksimalno početno 10 min (config.lua). Restart zatvara aktivna privođenja, ne vraća igrače u lisice. Klijent uklanja stanje ako heartbeat nestane.
- /uboslobodi [ID] [razlog] samo konzola ili glavni admin ACE ub.org.head: oporavak zaglavljenog privođenja; ne vraća zaplijenjenu imovinu.

## Novac, predmeti i evidencija
- Koristi ub_cash_origin (legal/illegal/observed) i postojeći finance lock. Oduzima potvrđeni ilegalni keš iz Qbox novčanika, nikad legalan, banku ili novac nepoznatog porijekla. B2 klasifikacija se konzervativno poništava pri neobjašnjenoj promjeni izvan UB finansijskog sloja. Zato svi budući kriminalni poslovi trebaju koristiti centralni classified cash API i evidenciju porijekla/vlasnika.
- Legacy ilegalni poslovi su još zaključani. Povrat ukradenog novca konkretnim žrtvama zahtijeva budući ledger; nema proizvoljnog kreditiranja žrtve, policajca ili budžeta u ovoj fazi.
- Automatski se oduzimaju samo direktni ox_inventory slotovi s liste confiscateItems u resources/ub_police/config.lua; stvarne item ključeve budućih droga treba uskladiti s tom listom. Točan slot, naziv, količina i metadata provjeravaju se prije RemoveItem. Nakon zapljene ponovo se provjeravaju konfigurirani predmeti. Ne oduzimaju se dokumenti, legalno oružje, rever, obični predmeti, cash/money itemi ili sadržaj skrivenih torbi/gepeka. Dozvola za oružje i zapljena na osnovu njenog statusa nisu uvedene.
- ub_police_custody bilježi službenika, subjekta, org, čin, razloge, vrijeme i status. ub_police_evidence bilježi svaku stavku prije uklanjanja, iznos/količinu, prije-stanje, slot i metadata. NUI prikazuje vlastitih posljednjih 30 postupaka i zbir potvrđenih zapljena, ne sirovi citizenid ili metadata. Novac/predmeti ne idu policajcu.
- Jedinstveni evidence ključ i in-memory lock sprečavaju ponavljanje iste zapljene. SQL journal i vanjske Qbox/ox_inventory mutacije nisu zajednički ACID commit: prekid poslije mutacije može zahtijevati ručno usklađivanje, pa se pending/review nikad automatski ne izvršavaju ponovo. Neriješeni review zaustavlja novo hapšenje tog karaktera.
- /ubpending (konzola), sql/VERIFY_G6_2.sql. Nakon stvarnog usklađivanja, konzola može označiti slučaj: ubpolicereview [ID privođenja] [napomena]. Ostavlja originalnu evidenciju, ne mijenja novac ili predmete. Ne koristiti samo za uklanjanje upozorenja.

## Instalacija
- Backup resursa i baze; zaustavi server. Na čistoj kompatibilnoj Qbox bazi sql/INSTALL_FRESH_G6_2.sql (46 migracija). Ako je G6.1 već primijenjen, SAMO #46 resources/ub_police/sql/ub_police_G6_2.sql. Od starije baze redom samo nedostajuće migracije, ne ponavljati fresh SQL. Bez --force.
- ub_g6_2.cfg je testni profil, ne kompletan server.cfg. Zadrži licence, konekciju, ACE, OneSync, Qbox, ox_inventory, ox_lib i oxmysql; ne pokretati legacy_resources/review_disabled. Bez hot-restarta dok se igrači nalaze na serveru.
- sql/VERIFY_G6_2.sql + /ubcheck; tests/G6_2_LIVE_SQL_TEST.sql samo na odvojenoj testnoj bazi.
- tests/G6_2_TEST_RESULTS.txt: 57 simuliranih Lua/JS testnih datoteka. Statička provjera, 46 izvornih migracija, manifesti, callbackovi i NUI. Nema potvrde stvarnog GTA, MariaDB, OneSync ili ox_inventory spremanja.

## In-game obavezni testovi
1. Kadet, službenik, vlasnik bez članstva, civil, druga orga: dužnost/činovi, udaljenost, routing bucket i direktan pokušaj lažnog callbacka.
2. Lisice, animacija, escort, zabrana borbenih radnji, inventory guard, skidanje i prekid; promjena karaktera, smrt, odjava/restart; admin oporavak.
3. Stvarno zaduženo policijsko vozilo, dva klijenta, prazno/puno zadnje sjedište, motocikl, privatno vozilo, vozilo u kretanju. Provjeri transport i izlazak bez lažnog uspjeha.
4. Testni classified cash iznosi legal/illegal/unknown, stvarni ox_inventory predmeti u različitim slotovima. Sačuvaj legalan novac i banku. Potvrdi trajno stanje poslije reconnecta.
5. Dupla radnja, prekid SQL/provider-a prije/poslije mutacije, gubitak prava i promjena inventara. Provjeri review marker i da ponovljeno hapšenje ne preskoči prethodno neriješeno stanje.
6. Regresija G6.1, G5 radio/GPS/panic, posao/payday/dokument/vozilo. G6.3 nije aktiviran.
