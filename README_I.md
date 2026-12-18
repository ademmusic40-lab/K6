# UnitedBalkan — faza I: pravosuđe i zatvor

Kumulativni razvojni paket: sve faze do H + I. Ne miješati stare pojedinačne ZIP-ove sa ovim paketom. Ovo nije potvrđena produkcijska instalacija.

## Ugradnja
1. Zaustavi server, napravi sigurnosnu kopiju baze i resursa. Sačuvaj svoju originalnu Qbox/Ox instalaciju, MLO/mape, licencu, connection string i ACE.
2. Ako je H već u bazi, primijeni SAMO migraciju 63: resources/ub_police/sql/ub_police_I.sql. Za stariju bazu primijeni sve nedostajuće migracije redom iz sql/MIGRATION_ORDER.txt, po jednom. Za praznu UB bazu uz već instalirane Qbox tablice: sql/INSTALL_FRESH_I.sql. Fresh nikada na postojećoj UB bazi. Predviđen MariaDB 10.5+; ne pokretati uz --force.
3. sql/VERIFY_I.sql, exec ub_i.cfg umjesto prethodnog UB test profila. Uključi ub_court_enabled 1 i ub_prison_work_enabled 1 prije starta resursa; sva tri zatvorska mjesta rada i dalje su neaktivna do potvrde. Koristi puni restart, ne pojedinačne re-startove tokom igre.
4. /ubcheck i konzolni ubpending. Donja provjera prison_work_credit u VERIFY_I mora biti prazna.
5. /orgadmin: aktiviraj postojeće Ministarstvo pravde (pravda, tip justice) ili kreiraj justice organizaciju, postavi lidera/članove, činove i plate. /pravosudjekonfig: samo glavni admin uz ACE ub.org.head dodjeljuje sudiju ili advokata konkretnom online karakteru koji je stvarni član aktivnog pravosuđa; može opozvati ulogu ili vratiti zaglavljen dodijeljen predmet u red. Članstvo, trenutna uloga i aktivna dužnost provjeravaju se pri svakoj službenoj radnji. Upis i opoziv ostaju u ub_court_staff_history. Vlasništvo ili samo rang lidera ne daje pravo presuđivanja. Advokati/sudije koriste postojeće organizacijske plate; nema dodatnog automatskog honorara.
6. /zatvorkonfig: mapiraj tri stvarne sigurne lokacije unutar postojeće zatvorske zone (moguće mapirati iz običnog svijeta), aktiviraj sve tri. Razmak najmanje 8 m. Probne koordinate nisu potvrđene u GTA.

## Komande
| Komanda | Funkcija |
|---|---|
| /sud | Unified UBUI: vlastiti predmeti, žalbe, kaucija, sudski rad i uslovna kazna |
| /sudpredmet [broj] | Otvori samo vlastiti ili ovlašteno dodijeljeni predmet |
| /advokat | Pozivi, prihvaćanje i odbrana u predmetu |
| /kaucija | Pregled odobrenog depozita i uplate/povrata |
| /pravosudjekonfig | Glavni admin: imenovanja, opozivi, ponovna dodjela |
| /zatvorskirad | Čišćenje, praonica, održavanje; bez novčanih nagrada |
| /zatvorradnja | Izvrši označenu zatvorsku radnju (G takođe radi) |
| /zatvorkonfig | Glavni admin: GPS, mapiranje, aktivacija tri tačke |
| /kazne, /dosje, /mup | Stari meni, s oznakama sudskog statusa i pristupom pravosuđu |
| ubkaucijareview [ID] [offered/debited/refundable/refunded] [razlog] | Samo konzola, stvarno ručno usklađivanje novčanika; ne mijenja direktno novac. |

## I1–I3: upis, odbrana, ročište
- Postojeći G6.3 MUP intake, kazne, fizički dokumenti, potjernice, zapljene, istrage i online zatvorsko vrijeme ostaju. Redovno MUP postupanje ne zavisi od online sudije.
- Igrač može uložiti jednu žalbu po još neplaćenom predmetu tokom 7 realnih dana od odluke. Imenovani sudija na dužnosti takođe može pokrenuti pregled neplaćenog predmeta po ID-u. Plaćanje kazne je pauzirano dok je court_state=pending; zatvorski sat se ne zaustavlja. Ako nema sudije, pregled čeka. Igrač može odustati (policijska odluka ostaje) ako nema zadržane kaucije ili nejasne finansijske radnje. Nije uveden automatski timeout koji izriče presudu.
- Sudija preuzima iz reda čekanja, ne smije biti optuženi, službenik koji je izdao kaznu ni zastupnik. Advokat se poziva online, mora biti imenovan i na dužnosti, prihvata ili odbija. Stranka može odlučiti da nastupa sama. Iskazi stranke, odbrane, dodijeljenog sudije i izdavaoca kazne ostaju u dosjeu. Dodijeljeni sudija vidi sažetke G6.6 istraga samo ako su povezane preko konkretnog sentence/custody/check ID-a i iste MUP org; nema globalnog privatnog inventara niti slobodnog pretraživanja tuđeg dosjea.
- Sudija otvara ročište, stranka potvrđuje pristup preko NUI-ja (uključujući iz zatvora). Online RP razgovor uz postojeći chat/voice ostaje na igračima. GPS sudnice je nacrt, nije MLO niti prisilni teleport i ročište nije uslovljeno prisustvom u tom objektu.
- Sudija unosi obrazloženje: potvrđuje, umanjuje 25/50/75% trenutne neplaćene novčane i preostale/odgođene zatvorske kazne, poništava (ako nema D6 bodova) ili izriče uslovnu kaznu. Ne može povećati policijsku kaznu. Bodovne saobraćajne kazne mogu se finansijski ublažiti, ali bodovi i suspenzija se ne poništavaju kroz I; zadržan D6 sistem. Ranije plaćene kazne nemaju automatski ponovni pregled/refund u ovoj verziji. Poništenje ne vraća zaplijenjene stvari ili ilegalni keš; evidencija zapljene/povrata žrtvama ostaje G6/G8. Historija se ne briše.
- SQL zaključa predmet i reviziju; stale klikovi, ponavljanja, neovlaštena uloga i konflikt odbijaju se. Dosje razlikuje policijsku odluku, pregled, potvrđeno, ublaženo, poništeno i uslovnu kaznu.

## I4: povratna kaucija
- Odobrava dodijeljeni sudija samo za trenutno aktivnu zatvorsku kaznu. Predloženi iznos = izvorna neplaćena kazna, minimum 200$, maksimum 1500$; iznos ne šalje klijent i može se urediti u UBPolice.court uz zadržavanje DB granica, ili odgovarajuću migraciju.
- Igrač potvrđuje bankovnu uplatu. Uplaćeni depozit nije proizvedeni novac niti ide sudiji; ostaje escrow u ub_court_reviews dok nije obrađen.
- Nakon potvrđenog debita SQL jednom transakcijom evidentira kauciju i privremeno pušta zatvorenika, čuvajući odgođene sekunde. Ako je kazna već odslužena tokom potvrde, depozit je odmah dostupan za povrat. Nakon pristupa ročištu i presude, novac se može preuzeti iz banke jednom. Ako je zatvor potvrđen/ublažen, odgođeno trajanje se ponovo aktivira; ako je poništeno/uslovno, ne vraća se neposredno u zatvor.
- Samo ako se održava otvoreno ročište, i sudija na dužnosti i stranka su legitimno online, a stranka nije pristupila, server evidentira uzastopne uzorke do 180 sekundi. Offline vrijeme ne računa se. Sudija poslije takvog izostanka može obrazloženo zadržati depozit u stvarnom državnom budžetu i potvrditi kaznu. Nema automatske kazne zbog odjave.
- Qbox bankovni debit/kredit nije dio ACID SQL transakcije. Wallet lock, identitet, compare-and-set sa iznosom, journal prije mutacije i save; samo debited ponovo knjiženje, ne ponavljanje debita. Nejasni debiting/refunding poslije restartovanja prelaze u review_debit/review_refund. Konzola /ubpending + VERIFY_I; ručna korekcija nakon stvarnog usklađivanja.

## I5: uslovna kazna
- Ako postoji preostala ili odgođena zatvorska kazna, sudija može umjesto izvršenja odrediti **3 primljena kasnija paydaya**. Jedna aktivna uslovna po karakteru. SQL broji samo completed payday_runs (kasniji sat). Ne računaju se tri sata ako igrač nije primio payday.
- Novi neriješeni krivični predmet označi uslovnu kaznu za sudski pregled; sama policijska optužba ne vraća igrača u zatvor. Sudija može završiti bez povratka ili opozvati samo ako je nova krivica sudski potvrđena i nema drugog aktivnog zatvora ili nepotvrđenog izlaza. Opoziv ponovo aktivira stari slučaj i suspendovano vrijeme, uz jail_generation da klijent ne ignorira ponovno aktiviranje. Odbijanje zbog drugog zatvora ne briše uslovnu kaznu; sudija ponovi nakon završetka.

## I6: zatvorski rad
- Tri individualne rutine, svaka tri fizički razdvojene tačke i 8 s po radnji. Stvarni server-created objekt, pripadajući prison routing bucket 990001, net ID, pozicija i timer se provjeravaju. Odlazak, brisanje objekta, smrt, odjava, promjena karaktera ili izlazak poništava nezavršeni zadatak.
- Do 15 s manje kazne po završenoj ruti, ukupno najviše 20% prvobitnog trajanja i najviše 60 s. Zadatak ne generira novac ili prenosive predmete; redovni zatvorski sat ostaje. SQL ključ UUID i zaključani slučaj sprečavaju dvostruku olakšicu.

## I7: verifikacija / poznate granice
- Automatski python tests/build_schema_contract.py --check; python tests/check_package.py; python tests/run_all.py. Rezultati u tests/I_TEST_RESULTS.txt. tests/I_LIVE_SQL_TEST.sql je pripremljen za zasebnu testnu MariaDB bazu; NIJE izvršen; simulirani wallet debit ne predstavlja stvarnu transakciju.
- Nije pokrenut pravi FiveM/Qbox/MariaDB server. Obavezno testirati političke/pravosudne ACE, koordinate, prison bucket, network objekte, HUD, ročište, realno stanje banke pri uplati i refundu, offline/reconnect/restart, 180 s online izostanak, istovremena presuda/plaćanje, ponovljena presuda, dvije uslovne, tri stvarna paydaya, opoziv dok druga kazna traje, bodovne/plaćene kazne i G8 zapljene.
- Ograničenje nije realni pravni savjet, nego interna RP ekonomija. Sve nove sankcije su početni balans koji možeš podesiti; vrijednosti 3 paydaya, 180 s, 20%/60 s i maksimalna kaucija postoje i u SQL pravilima i ne smiju se promijeniti samo u klijentu.
