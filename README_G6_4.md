# UnitedBalkan G6.4 — Potjernice i policijske dojave

Kumulativna razvojna verzija svega do G6.3 + G6.4. Stari README-i i rezultati ostaju kao historija, ne kao instalacijski redoslijed. **Nema stvarnog FiveM/OneSync ili MariaDB testa u ovom okruženju.**

## Potjernice

- Izdavanje samo policijskom članu na službenoj dužnosti s ACL dozvolom warrant; podrazumijevano rank 4–10. Pregled aktivnih potjernica dostupan warrant ili dispatch ovlaštenju. Admin/ovlašteni upravljač orgom može promijeniti rankove kroz postojeći G5 NUI Operativne dozvole; ista pravila važe za privatne organizacije tipa police. Ostali tipovi nemaju MUP ovlaštenja.
- Broj završene G6.1 provjere identiteta/dokumenata iz iste org, obavezno potvrđen fizički identitet, do 24 stvarna sata starosti. Ime se čita iz RP karaktera na serveru; potjernica se može izdati i kada je traženi karakter offline. Ne može se izdati za vlastiti karakter. Jedna aktivna po karakteru, jedna po broju provjere (sprječava replay; za novu potjernicu potreban novi potvrđeni zapis). RP razlog 5–120 bajtova.
- Prioriteti 1–5: 30, 60, 120, 180 i 240 minuta stvarnog vremena. Rokovi teku offline i kroz restart. Bez GTA zvjezdica, automatske presude, automatskog zatvora ili kontinuiranog GPS praćenja. Pri potvrđenoj G6.1 identifikaciji ili G6.3 uvidu u dosje rezultat prikazuje traženo lice, broj, prioritet i razlog. Ako SQL nije dostupan, prikazuje neprovjeren status, ne lažnu potvrdu da nema potjernice.
- Povlačenje isključivo uz trenutno warrant ovlaštenje u org koja je izdala potjernicu, obavezan razlog; zatvoreni redovi ostaju u SQL. Rok isteka ne produžava se. Lista do 50, prioritet pa noviji ID.
- SQL trigger nakon uspješnog G6.2 arrest_state=completed zatvara aktivnu potjernicu za istog karaktera koja je izdata prije početka hapšenja i tada nije istekla (sekundna preciznost: ista sekunda ne zatvara potjernicu; ručno provjeriti). Ako se potjernica povuče/istekne tokom hapšenja, ne prepisuje se zatvoreni status. Lisice, pending, review, puki pretres ili nepotvrđena zapljena nisu dovoljan uslov. Ne oduzima dodatni novac; hapšenje koristi G6.2. Posljedica: kvar triggera može blokirati dovršavanje SQL potvrde hapšenja; G6.2 review štiti od ponovne zapljene. Testirati stvarnu SQL integraciju prije produkcije.

## Dojave

- Igrač može poslati jednu aktivnu dojavu u glavnom svijetu (bucket 0); server čita stvarnu poziciju peda, ne vjeruje lokaciji iz klijenta. Poruka 5–160 bajtova, najmanje 60 s između novih dojava. Rok 15 stvarnih minuta; poziv ne garantuje dolazak patrole i ne teleportuje NPC-e. Pozivalac vidi status svoje dojave; samo nepreuzetu može otkazati.
- Policijski dispatch ACL: rank 2–10 podrazumijevano; rankovi uređivi u G5 NUI. Obavještenja samo trenutno ovlaštenom MUP-u na dužnosti, ne javnom chatu. Lista otvorenih/preuzetih dojava, jedna dodjela po policajcu i jedna patrola po dojavi, atomsko ograničenje u bazi. MUP može vidjeti tekst dojave, ali tačne GPS koordinate dobija samo policajac kojem je dodijeljena. Nema identifikacije pozivaoca ili live praćenja. GPS je obični waypoint na prvobitnoj lokaciji.
- Preuzimanje samo u glavnom svijetu; zaključivanje na udaljenosti do 35 m s obaveznim ishodom. Moguće vratiti slobodnoj patroli. Izlazak sa dužnosti/gubitak ACL/disconnect vraća dodjelu u red (periodična provjera svakih 10 s), dok još vrijedi. Restart prvo vraća aktivne dodjele u red; rokovi ostaju. SQL historija svake promjene statusa, policajca i razloga rješenja. Nema dodatne plate/bonusa niti promjene paydaya.
- NUI: isti UBUI bridge kao prethodni sistemi, komande otvaraju postojeće dizajnerski usklađene menije.
- Buduća integracija: server-only export ub_police:CreateCrimeDispatch(src, code, ref) sa whitelistom resursa (podrazumijevano prazna), konfiguriranim tipovima i jedinstvenim ref. Omogućiti tek nakon što pozivajući resurs sam potvrdi RP incident; izvozi samo generičku dojavu, bez automatske identifikacije, kazne ili potjernice. Kriminalni poslovi još nisu povezani; NPC hitna/vatrogasci ne mijenjaju se ovim modulom. MUP radio ostaje G5, nova dojava koristi privatnu obavijest i GPS, ne šalje glasovni radio sadržaj.

## Komande

- /mup — Potjernice i dojave
- /potjernica [broj provjere] — forma izdavanja
- /potjernice — aktivna tražena lica, povlačenje po ovlaštenju
- /dojave — policijska lista i preuzimanje, GPS, vraćanje i ishod
- /pozovipoliciju [poruka] — dojava (bez poruke otvara NUI)
- /mojadojava — status/otkazivanje vlastite dojave.

Konfiguracija: resources/ub_police/config.lua, UBPolice.dispatch. ACL: resources/ub_core/shared/organization_ops.lua i SQL, koristi NUI da mijenjaš postojeću org. Vrijednosti trajanja, udaljenosti, rankova, limita i cooldowna su početni prijedlozi, ne eksplicitno odobreni balans.

## Instalacija i test

1. Backup i potpuno zaustavi FXServer. Za novu Qbox bazu koristi sql/INSTALL_FRESH_G6_4.sql (48 migracija). Ako su sve prethodne primijenjene, izvrši samo #48 resources/ub_police/sql/ub_police_G6_4.sql. Nikada ne ponavljaj fresh i ne koristi --force, ne miješaj ranije ZIP-ove. Koristi redoslijed ako nedostaju raniji koraci.
2. ub_g6_4.cfg je testni profil, zadrži svoj normalan Qbox/oxmysql/ox_inventory/OneSync setup, server.cfg i ACE. Ne pokretati legacy_resources. Ne hot-restartati dok su igrači povezani.
3. sql/VERIFY_G6_4.sql, /ubcheck, tests/G6_4_LIVE_SQL_TEST.sql na zasebnoj testnoj bazi. SQL fixture nije pokrenut ovdje; važno provjeriti constraint/trigger kompatibilnost realne MariaDB verzije, posebice prijelaz G6.2 hapšenja i audit.
4. In-game: dva karaktera i dvije patrole; potvrđen/nepotvrđen dokument, drugi rank, van dužnosti, druga org, istekao broj provjere, offline subjekt, ponovljena provjera, istek/povlačenje, lisice vs potvrđeno hapšenje, neuspjela zapljena, promjena karaktera/relog/restart. Dojave: dva pokušaja preuzimanja, neovlašteni GPS, pogrešna lokacija, istek, offline policajac, otkazivanje, dupli poziv, druga instanca, SQL prekid. Provjeri da ništa nije javno i da G5 radio/D6 dozvole/G6.2 zapljena/G6.3 dosje rade bez regresije.
5. Pokreni python tests/run_all.py i python tests/check_package.py iz korijena paketa. Rezultati u tests/G6_4_TEST_RESULTS.txt. Testovi simuliraju Lua/JS, a ne stvarne native, SQL transakcije i Qbox/ox_inventory.
