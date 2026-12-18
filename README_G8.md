# UnitedBalkan G8 — Ilegalni NPC poslovi
Kumulativni razvojni paket, uključuje sve prethodne faze do G7.1 i migraciju 54. Ovo su isključivo RP mehanike unutar FiveM servera.

## Poslovi
Odabir specijalizacije: /ilegalniposlovi, uz potvrdu i uslove. Nema osnovice; novac odmah u klasifikovani ilegalni keš. Limit se računa od posljednjeg stvarno završenog paydaya (ne po restartu ili kalendarskom satu). Zadržani su raniji leveli, obavezno članstvo u uličnoj bandi za dilera i zabrana ilegalnog rada članovima legalnih organizacija. Svaki posao samostalan.

| Posao | LVL | Komanda | NPC isplata | Limit | Trajanje radnje | Vjerovatnoća dojave |
|---|---:|---|---:|---:|---:|---:|
| Džeparoš | 4 | /kradi | $80–160 | $2000 | 12s | 35% |
| Provalnik | 6 | /provala | $150–275 | $2500 | 25s | 60% |
| Kradljivac vozila | 8 | /obijauto | $250–450 | $3500 | 20s + dostava | 100% |
| Ulični diler | 6 | /prodajdrogu | $100–180 | $2500 | 12s | 25% |
| Haker | 10 | /hakujatm | $1200–2000 | 2 ATM / $4000 | 30s | 100% |

Trajanja, šanse i obični iznosi po zadatku su razvojni prijedlozi. Klasične isplate se na kraju limita mogu smanjiti na preostali limit. Haker uvijek mora dobiti najmanje $1200 po uspjehu. Konfiguracija trajanja/šansi: resources/ub_jobs/shared/illegal_jobs_config.lua. Limiti i iznosi provjeravaju se u SQL proceduri, uz usklađene postojeće JobsConfig.IllegalLimits; ne mijenjati samo prikaz u NUI.

1. Započni komandom posla (bez ID-a drugog igrača).
2. Prati GPS do potvrđene lokacije. /ilegalni ili E započinje vremenski ograničenu RP radnju.
3. Ostani na mjestu do kraja progress bara. Kradljivac vozila zatim mora stvarno koristiti dodijeljeno NPC vozilo i dovesti ga u označeni depo te se zaustaviti; /ilegalni za završetak.
4. Obavijest o potvrđenoj isplati. /otkaziilegalni otkazuje nezavršeni zadatak.

Za džeparoša i dilera stvara se stvarni mrežni NPC; za vozilo posebno NPC vozilo, nije tuđa privatna ili službena imovina. Provala i ATM su vremenski ograničene RP radnje uz mapirani stvarni ulaz/ATM, bez zasebnog enterijera ili fizičkog otvaranja vrata. Animacije koriste GTA scenarije koje treba provjeriti ingame. Diler prodaje jedan postojeći dozvoljeni predmet iz ox_inventory samo na vlastitoj teritoriji. Nabavka/proizvodnja RP droge nije implementirana u G8. Ako nema aktivnog mjesta ili ne može stvoriti entitet, nema zadatka/isplate.

Server provjerava specijalizaciju, sesiju, policijski status, stvarnu udaljenost, entitet, vrijeme i limit. Policijska dojava se stvara na početku radnje prema šansi; neuspjela obavezna dojava prekida zadatak. G8 ne mijenja MUP hapšenje osim povezivanja evidencije. Nakon potvrđenog hapšenja i službenog oduzimanja ilegalnog keša, NPC restitucija knjigovodstveno raspoređuje zaplijenjeni iznos na prethodne NPC krađe/provale/vozila, bez stvaranja novca i bez isplata stvarnim žrtvama. Potrošen iznos se ne može zaplijeniti ponovno; klasifikacija ne garantuje potpuno praćenje miješane gotovine. Nepotvrđeni račun za isplatu blokira ponavljanje i traži ručnu provjeru; /ubpending u konzoli. Ne resetovati pending/review zapise radi nove isplate.

## Mapiranje i instalacija
- Backup resursa i baze, ugasiti FXServer. Ako je instaliran G7.1 (53 migracije), primijeniti samo #54 resources/ub_jobs/sql/ub_illegal_jobs_G8.sql; inače primijeniti sve nedostajuće po sql/MIGRATION_ORDER.txt. Za praznu UB bazu sql/INSTALL_FRESH_G8.sql. Provjera sql/VERIFY_G8.sql. Ne pokretati fresh SQL nad postojećom bazom.
- Kumulativni paket ima resources i zadržava legacy_resources van aktivnog profila. Testni profil ub_g8.cfg: sačuvati lične postavke servera, bazu, licencu, ACE i podatke; postojeće Qbox/ox zavisnosti moraju biti instalirane. Ne restartovati pojedinačne resurse usred igre.
- Za glavni admin ACE ub.org.head koristiti tačno lični principal (ne group.admin). /ilegalnomap otvara jedinstveni UBUI meni. Mapirati stvarne lokacije pješke; nove lokacije su neaktivne. Za vozilo mapirati slobodan parking i stvarni depo udaljen najmanje 150m. Tek nakon provjere aktivirati. Nema unaprijed aktiviranih lokacija koje bi mogle imati nepostojeće ATM/vrata ili prepreke. Za dilera potrebna postojeća teritorija sa vlasništvom i dozvoljeni inventarski predmet.
- Testirati prvo na posebnom serveru (setr ub_illegal_jobs_enabled 1); za produkciju držati 0 do provjere. Isprobati sve poslove, entitete, animacije, ključeve, policijsku dojavu, zapljenu, limit, drugi karakter, race pri završetku i paydayu, prekid, restart i ponovno spajanje. Provjeriti da tuđe vozilo nije meta. Nema stvarnog MariaDB/FiveM testa u razvojnom okruženju; simulacije ne zamjenjuju ingame test.

## Šta još nije implementirano
Specijalne zadatke za članove kriminalnih organizacija implementirati zasebno: hakerova odgoda dojave pri pljački banke do preuzimanja novca iz sefa; krađa vozila suparničke ilegalne organizacije, otkup i stvarna uplata u kasu; provala suparničke ilegalne baze uz transfer 5% oružja (najmanje 1 ako postoji) i 5% novca iz ilegalne kase. G7.1 već čuva pravila i provjeru uloga, G8 ne izvršava te misije. Krađe direktno od drugih igrača i stvarne restitucije igračima nisu dio ovog NPC modula.
