# UnitedBalkan G7.0.1 — Teritorije: 500 sekundi + satni prihod

Ova izmjena nadograđuje G7; G7.1 (inventarsko skladište) nije obuhvaćeno.

- Neutralna i suparnička teritorija: 500 sekundi (8 min 20 s) serverski provjerenog izazova.
- Zadržani raniji uslovi čina, dužnosti, prisustva, aktivnog suparnika, 10-minutne zaštite i administracije.
- Svaka aktivna osvojena teritorija donosi nasumičnih $200–300 u ilegalnu kasu organizacije, nezavisno od ličnog paydaya ili broja članova online.
- Prvi prihod dospijeva 60 minuta nakon osvajanja; prihod se obrađuje na serveru svakih približno 60 sekundi. Svaka naredna uplata je 60 minuta nakon zadnje obrade. Samo aktivna organizacija i aktivna zona mogu dobiti prihod; pune kase preskaču isplatu bez gubitka rezervisanih uplata. Isplata se ne dijeli članovima niti u legalnu kasu.
- Kod neutralizacije, promjene vlasnika ili isključenja zone, sat se poništava. Pri aktivaciji vlastite zone kreće novi sat.
- Vrijeme, iznos, primalac, ishod i dokaz protiv duplikata su u bazi. Nema retroaktivne isplate za period pre ove migracije. Poslije zastoja servera obrađuje se najviše jedna dospjela uplata po teritoriji, a zatim kreće novi sat. Nema gomilanja za propuštene sate.
- Komanda /teritorije > Prihod teritorija: posljednjih 25 isplata organizacije, uključujući preskočene isplate. NUI prikazuje sljedeći termin za vlastite teritorije. Finansijska izmjena evidentirana u audit registru.
- Testni profil ub_g7_0_1.cfg uključuje ub_crime_enabled i ub_crime_income_enabled. Za produkciju ih uključi tek poslije testiranja.

Instalacija: backup i zaustavljen server. Ako G7 (51 migracija) već radi, primijeni isključivo migraciju #52 resources/ub_core/sql/ub_territory_income_G7_0_1.sql te zamijeni usklađene resurse. Na novoj bazi koristi sql/INSTALL_FRESH_G7_0_1.sql sa 52 migracije. Za druge verzije prati sql/MIGRATION_ORDER.txt. Provjeri sql/VERIFY_G7_0_1.sql, /ubcheck i testnu SQL skriptu tests/G7_0_1_LIVE_SQL_TEST.sql isključivo na testnoj bazi. Lokalni rezultati tests/G7_0_1_TEST_RESULTS.txt.

Nije potvrđeno stvarno izvršenje SQL-a ili ingame ponašanje; testovi simuliraju serverski tok. Oružani sukobi, proizvoljna zajednička skladišta i ilegalni poslovi ostaju naredne faze. Ova dopuna mijenja ranije G7 navode o trajanju i odsustvu teritorijalnog prihoda.
