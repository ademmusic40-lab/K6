# UnitedBalkan G3.1 — nadležnost, privatno vlasništvo i liderstvo

Ova kumulativna verzija nadograđuje G3. Pravila G1/G2 o prenosu liderstva običnim članskim pozivom više ne važe. Sve prethodne organizacije zadržavaju članove, plate, kase i trenutne lidere. Po defaultu nema delegirane nadležnosti/privatnog vlasnika.

## Glavni admin — jedini koji dodjeljuje nadležnost

U server.cfg (ili ub_g3_1.cfg) dodijeli ACE samo svom provjerenom individualnom FiveM principalu, primjer:
```cfg
add_ace identifier.license:YOUR_LICENSE_HERE ub.org.head allow
```
Zamijeni placeholder stvarnim license identifikatorom. Ne dodjeljuj ub.org.head cijeloj group.admin, niti širokom naslijeđenom principalu. Tvoj glavni ACE je zaseban od ub.org.admin i uključuje pristup orgadmin meniju. Dok ga ne postaviš, obični admini nemaju pravo imenovanja/smjene lidera ni dodjele nadležnosti.

- /orgadmin → organizacija → Nadležnost i vlasništvo: odaberi igrača online putem ID ili offline CitizenID, zatim potvrdi. Dodjela može zamijeniti ranijeg upravitelja. Glavni admin ima nadležnost nad svim organizacijama, čak i privatnim.
- Delegirana nadležnost: dostupna za sve tipove. Delegirani igrač upravlja samo konkretnom organizacijom.
- Privatni vlasnik: ručna dodjela kupcu za ne-državne tipove (legal, gang, mafia, mc). Državne organizacije MUP, pravosuđe, vlada ne mogu postati privatno vlasništvo. Trenutno NEMA prodajnog tržišta, cijene, naplate, kupoprodajnog ugovora ni direktnog prijenosa vlasništva igrač→igrač; glavnom adminu je ostavljen ručni unos kupca i revokacija. Ne troši novac igrača. Posebni sistem kupovine se može dodati kasnije preko iste kontrole nadležnosti.
- Oduzimanje nadležnosti trenutno vraća nadležnost glavnom adminu; ne briše karakter, članstvo, kasu, ugovore ni trenutnog lidera. Po potrebi lidera smijeni odvojeno. Svaka promjena se bilježi u trajni audit, povećava reviziju i poništava stare NUI ponude i ranije otvorene edit prikaze. Upis nadležnosti čuva se na kanonskom CitizenID-u; nije vezan samo za trenutni online ID.
- Jedan nosilac nadležnosti po org, isti karakter može upravljati više organizacija. Nema posebnog limita broja privatnih org po karakteru u G3.1 (globalni limit G1 od 100 org ostaje). Limit 3 privatne firme iz ekonomije nije automatski primijenjen na ove organizacije.
- Obični admin s ub.org.admin nastavlja konfiguraciju nedodijeljenih organizacija, ali ne može imenovati, smijeniti, izbaciti ili degradirati lidera. Ne mijenja tip organizacije. Delegirane/privatne org ne može uređivati ako nije njihova nadležna osoba. Glavni admin jedini može promijeniti tip i za to prvo mora opozvati nadležnost (i zadovoljiti stara pravila članstva/novca).
- Kreiranje novih org ostaje administratorska radnja. Nadležna osoba ne može sama prenijeti vlasništvo/nadležnost, kreirati drugu org, promijeniti tip, ili steći glavni ACE. Nije dodijeljena bilo kakva opća admin privilegija.

## Igrač — /mojaorg

Odvojeno od /organizacija i običnog članstva:
- lista svih organizacija kojima je konkretni karakter nadležan (s ID organizacije);
- uređivanje naziva, statusa, nivoa, broja članova, plafona plata, činova, internih ovlaštenja, plata, sjedišta, članstva, predložaka vozila i opreme;
- pregled audita, kasa i finansijskog registra; za privatnu ili delegiranu ne-državnu org može uplatiti/isplatiti legalni bankovni ili klasifikovani ilegalni keš u skladu s G3 politikom; državna lična isplata i državne dotacije iz owner menija nisu dopuštene. Državne dotacije ostaju glavnom adminu (obični admin samo na nedodijeljenoj javnoj org). 
- /postavilider [ID organizacije] otvara provjereni NUI odabir karaktera (online ID ili offline CitizenID) s potvrdom. Pri imenovanju novog lidera stari se vraća na čin 1; organizacija zadržava samo jednog lidera. Novi upis mora poštovati minimalni level, kapacitet i jedinstveno članstvo. 
- /skinilider [ID organizacije] pronalazi trenutnog lidera i nakon potvrde vraća ga na čin 1 bez izbacivanja. Tek nakon toga može se ukloniti kao običan član. Imenovanje i smjena samo kroz glavni admin ili stvarnog vlasnika/delegiranog upravitelja. Čin lidera više se ne može prenijeti pozivom član→član, običnim rankom, uklanjanjem člana ni admin bypassom. G2 pozivi za redovno članstvo ostaju.
- Isti karakter može biti npr. član MUP-a i vlasnik privatne legalne organizacije; posjedovanje ne daje članstvo, čin, platu, oružje, policijske akcije, službeno vozilo niti pristup operativnom skladištu druge org. Mogućnost ilegalnih poslova i dalje provjerava stvarno članstvo. Nema automatskog novca od vlasništva.
- G4 predlošci vozila i opreme ostaju samo konfiguracija (nema spawna/izdavanja u G3.1).
- Sva sučelja koriste postojeći UB zajednički NUI i serverske provjere. Ne oslanjaju se na skrivanje klijentskih opcija. SQL članstvo ima dodatnu provjeru autoriteta i revizije. ACE i identitet provjerava server; DB procedure su samo za povjerljivi QB/UB server, ne daju se korisnicima direktni DB pristup.

## Instalacija i test
- Kopija baze + backup; zaustaviti UB resurse. Prati README_G3.md, README_F8.md i ranije dependencies. Ne pokreći legacy_resources ili review_disabled.
- Potvrđeni G3: samo resources/ub_core/sql/ub_organizations_G3_1.sql. Svježa Qbox baza: samo sql/INSTALL_FRESH_G3_1.sql (41 migracija). Ako prethodne faze nisu u bazi, slijedi MIGRATION_ORDER.txt od stvarno primijenjene faze. MariaDB 10.5+ i InnoDB. DDL nije globalno atomski; ne koristiti --force.
- Kopiraj svih 9 aktivnih resursa iz istog paketa. exec ub_g3_1.cfg umjesto ub_g3.cfg; provjeri stvarni pojedinačni ACE glavnoga admina i SQL VERIFY_G3_1.sql + ubcheck. Ne miješaj stare G2/G3 ub_core sa novim SQL procedurama.
- tests/run_all.py: 45 mock datoteka, 186 Lua i 18 JS parsiranja; 0 static errors i 0 warnings. tests/check_package.py provjerio svih 41 migracija i raspored resursa. Testovi su kontrolirani mock, ne stvarna baza ili CEF.
- tests/G3_1_LIVE_SQL_TEST.sql je dodatni SQL test za odbačivu bazu, nije izvršen ovdje. G1/G2/G3 SQL testovi ažurirani na novu head-only politiku. Nemoj pokretati fixture na live bazi. Provjeri i u igri: stvarni ACE, obični admin bez head ACE, lider bez vlasništva, nečlan vlasnik, vlasnik u drugoj org, offline imenovanje i smjena, revokacija dok je stari meni otvoren, pokušaj rank 10 i uklanjanja lidera preko obične akcije, ponovna prijava, trajnost audit zapisa, vlasnik više org, državna ograničenja kase. Potvrdi stvarne SQL transakcije prije produkcije.
- Nije izmijenjen stvarni server; nije testirano u FiveM/MariaDB/CEF. G3 pending/review politika za novac i dalje vrijedi.

Sljedeći korak G4: operativna flota, uniforme i oprema; održavati razliku vlasnika/upravitelja od članskog činovnog pristupa konkretnim akcijama.
