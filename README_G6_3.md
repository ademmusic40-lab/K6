# UnitedBalkan G6.3 — Kazneni sistem, zatvor i dosje

Kumulativna razvojna verzija: sve do G6.2 + G6.3. Stvarni FiveM/OneSync, MariaDB i ox_inventory/Qbox runtime još nisu testirani. Ovo nije potvrđena produkcijska instalacija.

## Komande
| Komanda | Funkcija |
|---|---|
| /mup → Kazne i dosje | Jedinstveni UB NUI, ovlaštene policijske radnje |
| /kazna [ID] | Izdavanje novčane kazne |
| /zatvor [ID] | Zatvorski prijem nakon G6.2 hapšenja |
| /dosje [ID] | Kazneni dosje legitimisanog igrača u blizini |
| /kazne | Vlastite neplaćene/plaćene kazne i krivični dosje |
| /platikaznu [ID kazne] | Potvrda plaćanja vlastite kazne iz banke |
| /ubpustizatvor [ID slučaja] [razlog] | Administrativno puštanje, samo glavni admin ACE ub.org.head ili konzola |

MUP (članstvo i dužnost iz G5) ima tri zasebna prava fine, sentence, record, početno činovi 2–10. Nadležni/lider mijenjaju činove kroz G5 operativne dozvole. Vlasnik bez članstva nema operativno pravo. Kriminalni poslovi i dalje zaključani.

## Početni cjenovnik za srednju ekonomiju
Uredi resources/ub_police/config.lua, UBPolice.justice.fines i crimes; stvarni iznos/trajanje izračunava server, ne klijent. Možeš dodati nove ključeve i nazive. Ovo su prijedlozi, ne ranije odobrene konačne tarife.
| Prekršaj | Kazna | D6 bodovi |
|---|---:|---:|
| Nepropisno parkiranje | $60 | — |
| Narušavanje javnog reda | $80 | — |
| Manje prekoračenje brzine | $100 | 1 |
| Crveno svjetlo | $120 | 1 |
| Neregistrovano vozilo | $150 | — |
| Vožnja bez važeće dozvole | $180 | — |
| Veliko prekoračenje brzine | $250 | 3 |
| Opasna vožnja | $300 | 3 |
| Saobraćajna nezgoda | $400 | 4 |
| Vožnja pod uticajem | $450 | 5 |
| Bijeg od policijske kontrole | $500 | 6 |

| Krivično djelo | Kazna | Online zatvor |
|---|---:|---:|
| Krađa / džeparenje | $250 | 3 min |
| Napad | $400 | 5 min |
| Provala | $450 | 5 min |
| Nedozvoljena trgovina drogom | $550 | 6 min |
| Krađa vozila | $650 | 7 min |
| Kriminalitet bankomata | $800 | 8 min |
| Pljačka | $850 | 10 min |
| Teško krivično djelo | $1.500 | 15 min |

## Kazna i dosje
- Službenik je pješice, u glavnom svijetu, do 3 m. Meta može sjediti u zaustavljenom vozilu. Potrebna vlastita završena G6.1 provjera identiteta/dokumenata u posljednje 3 min, isti subjekt, org i službenik. Jedan slučaj po provjeri; isto djelo istog službenika/subjekta ima cooldown 180 s. RP razlog obavezan. Nema automatskog detektovanja prekršaja, policajac odlučuje u okviru RP pravila.
- Za bodovni prekršaj službenik odabire kategoriju koju igrač stvarno posjeduje u D6 registru. Ne određuje proizvoljan broj bodova; postojeći AddLicenseOffence i ub_license_offences koriste tačan referentni ključ UBPOLICE:ID slučaja. D6 suspenzija i brisanje nakon paydaya ostaju. Server ne zaključuje sam kojom kategorijom je neko upravljao u trenutku prekršaja.
- Kazna je dug. Igrač plaća kada ima dovoljno sredstava; nema automatskog oduzimanja banke, gotovine, kamata, nove zatvorske kazne zbog duga niti skidanja s paydaya. Samo vlastita kazna, server zna iznos. SQL prvo journalira debit, core koristi postojeći wallet lock. Nakon potvrđenog Qbox debita i Save poziva SQL procedura ub_police_fine_settle jednim commitom knjiži ub_state_ledger i stvarni ub_state_budget te označava kaznu plaćenom. Nema provizije policajcu ili privatnoj org.
- Vanjski Qbox debit i SQL nisu zajednički ACID commit. Debiting/review se nikad ne terete automatski ponovo. Debited se može sigurno ponovo pokušati knjižiti (idempotentna SQL procedura). Ako je debit nejasan, restart prebacuje stari debiting u review; konzola /ubpending i VERIFY. Tek nakon stvarnog ručnog usklađivanja: ubkaznareview [ID] unpaid ili debited [napomena], bez neposrednog mijenjanja novca. Ne odobravati debit bez dokaza. Bodovi pending/review se provjeravaju po stvarnom D6 zapisu, ne dodaju se automatski ponovo; nakon korekcije D6 ovlašteni admin/konzola može provjeriti zapis: ubpointsreview [ID].
- ub_police_cases čuva org, čin, službenika, subjekta (interno), razlog, tarifu u trenutku izdavanja, bodove i zatvorski status. Vlastite kazne dostupne i dok je zatvoren. Tuđi dosje samo ovlaštenom policajcu u blizini s nedavnom G6.1 potvrdom stvarnog fizičkog identiteta; ne šalju se citizenid, bankovno stanje, metadata ili skriveni podaci. Prikazuje do 50 dosje zapisa odnosno 60 vlastitih s prioritetom neplaćenih; stariju vlastitu kaznu može platiti po ID-u.
- Kazneni dosje zasad bilježi RP policijske odluke; nije zamjena za buduće pravosuđe, žalbu, sudske presude ili wanted sistem. Nema povrata zaplijenjenog novca žrtvama dok ne napravimo ledger kriminalnih poslova.

## Zatvorski prijem i online vrijeme
- G6.2 lisice, pretres (po potrebi), /uhapsi, sprovođenje/prevoz; službenik sa sentence dozvolom i isti privedeni igrač dolaze pješice na konfigurirani zatvorski prijem. Moraju biti u glavnom svijetu, blizu prijema (9 m), uz potvrđen completed arrest. Jedan slučaj po hapšenju, samo jedna aktivna zatvorska kazna po karakteru. Odabir krivičnog djela fiksira kaznu i trajanje. SQL baza bilježi prije zatvorskog premještanja.
- Početne koordinate iz ranijeg legacy zatvora: prijem oko 1845.1,2585.9,45.6, zona izvršenja 1690.2,2565.4,45.5 (65 m), izlaz 1846.5,2585.8,45.6. **Probne koordinate treba mapirati/provjeriti uživo.** Podesivo u UBPolice.justice.jail; jailEnabled=false isključuje nove prijeme. Posebna rezervisana routing bucket 990001 (svi zatvorenici zajedno, bez NPC populacije i client entity spawning); ne koristiti isti bucket za druge resurse. Ne simulira pun zatvorski kompleks, NPC stražare ili zatvorske poslove.
- Server gleda karakter, ped, bucket, položaj i zdravlje, svake 1 s korigira izlaz iz zone; svakih 5 s trajno smanjuje preostalo vrijeme samo pri uzastopnim validnim online uzorcima. Ne računa offline vrijeme, mrtvog/laststand igrača, izvan zone ili nedostupnu bazu. Pri reconnectu/restartu nastavlja od zadnje potvrđene vrijednosti; vrijeme između zadnjeg ticka i odjave se konzervativno ne priznaje. Ne vjeruje klijentskom timeru. HUD dobija potvrđene sekunde.
- Po završetku SQL zatvara kaznu i zadržava pending izlazak dok server ne potvrdi povratak u glavni svijet van zatvorske zone. Administrativno puštanje zapisuje razlog; ne briše novčanu kaznu. RPC korekcije moraju uspjeti u stvarnom FiveM; ne garantujemo neprobojnost protiv izmijenjenog klijenta/zlonamjernih resursa. Ako korekcija ne uspije, vrijeme se ne umanjuje. Oružje se blokira standardnim client kontrolama, legalni inventar nije konfiskovan; G6.2 zapljena ostaje zasebna. Raniji ub_players_meta.jail_seconds nije autoritativan i stare legacy kazne nisu automatski migrirane; profil čita novi registar.
- Osnovica/payday ostaju po prethodnim pravilima; nema nove naplate ili ukidanja osnovice.

## Instalacija/test
1. Backup, zaustavljeni FXServer. Nova kompatibilna Qbox baza: sql/INSTALL_FRESH_G6_3.sql (47 migracija). Ako je G6.2 u cijelosti primijenjen, dodaj samo #47 resources/ub_police/sql/ub_police_G6_3.sql. Starija baza: samo nedostajuće migracije. Ne ponavljati fresh i ne koristiti --force.
2. ub_g6_3.cfg kao integracijski testni profil, zadrži vlastiti server.cfg, OneSync, okruženje Qbox/ox_inventory, ACE i zavisnosti. Ne pokretati stari legacy kod. Ne hot-restartovati dok su igrači povezani.
3. sql/VERIFY_G6_3.sql, /ubcheck i tests/G6_3_LIVE_SQL_TEST.sql samo na odvojenoj testnoj bazi.
4. 60 simuliranih Lua/JS testnih datoteka, statička analiza, tačan kumulativni SQL redoslijed. Testovi nisu stvarne SQL transakcije, GTA/native/OneSync ispitivanje ili provjera trajnosti Qbox spremanja.
5. In-game: dva igrača na dužnosti/van dužnosti; nevažeći dokumenti, tuđi dosje, ponovljena provjera/kazna, bodovna kategorija i D6 suspenzija; plaćanje uz premalo bankovnog novca i dvostruka naplata; provjera budžeta; stvarne pozicije prijema/zatvora i routing bucket, vozilo, bijeg, laststand, relog/smjena karaktera/restart; odsluženje uz internet/SQL prekid, kutni slučaj izlaska, admin puštanje; potvrdi DB stanje i inventar. Regresija svih prethodnih modula prije otvaranja javnog servera.
