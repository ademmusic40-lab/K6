# UnitedBalkan K3 — in-game mapiranje poslova

Kumulativni paket A–J, K1/K2 i K3. Novi zajednički meni povezuje aktivne sisteme mapiranja bez kopiranja njihovih ruta u paralelne tabele. Koristi isti UB NUI. Ne mijenja konfiguraciju spawnanja karaktera, telefon, ekonomiju, licence, broj vozila niti isplate prethodnih faza.

## Instalacija

1. Zaustavi FXServer i sačuvaj backup baze, resursa i stvarnog server.cfg. 
2. Ako je baza već na K1/K2 (migracije 1–65), izvrši **samo 66**, `resources/ub_jobs/sql/ub_job_layout_K3.sql`. Ako je baza na J, izvrši 65 pa 66. Za starije izdanje izvrši samo stvarno nedostajuće migracije redom iz `sql/MIGRATION_ORDER.txt`. Na praznoj UB bazi sa postojećim Qbox osnovnim tabelama koristi `sql/INSTALL_FRESH_K3.sql`; nikada na postojećoj UB bazi. Zaustavi SQL klijent na grešci.
3. Zamijeni UB resurse kumulativnim ZIP-om, ne miješaj stare i nove verzije. Zadrži vlastite Qbox/Ox resurse, licencu, endpoint, konekciju baze i vlastite mape. Ako si ranije kreirao terene košenja, **sačuvaj i vrati `ub_jobs/terrains.json`**. Ne aktiviraj tri NPWD resursa koja su kod tebe izazvala infinite loading dok ne dijagnosticiramo konflikt.
4. Koristi `exec ub_k3.cfg` umjesto prethodnog UB test profila (ili preslikaj relevantne convar/ensure postavke u svoj stvarni cfg). Prije `ensure ub_jobs` mora biti `setr ub_job_layout_enabled 1`. Nemoj isključiti ovu postavku ako želiš koristiti sačuvane mape.
5. Puni restart. U konzoli očekuj `[UB K3] Job layout loaded`. Ako nema potvrde, prvo provjeri migraciju 66, DB i log, ne pokušavaj popraviti brisanjem tabela. `/ubcheck`, `sql/VERIFY_K3.sql` (prva dva upita trebaju vratiti nula redova), `ubheadcheck [ID]`. 
6. Glavni admin: `add_ace identifier.license:HASH ub.org.head allow` (samo tvoj stvarni individualni license HASH, bez dvostrukog prefiksa; nikad cijeli group.admin). Alternativni `ub.admin.head` je također prihvaćen za K3 i povezane H/G9/G8 mape. Stare organizacijske ACE postavke ostaju potrebne za org sisteme prema postojećim instrukcijama.

## /mapaposlova

Možeš otvoriti i preko /admin → Konfiguracija → Mapiranje poslova. Izaberi radno mjesto, zatim bazu ili radnu tačku.

- Baza: GPS do aktivne lokacije, GPS do sačuvane lokacije, Mapiraj ovdje, Vrati originalnu lokaciju.
- Stani pješke, živ, u glavnom svijetu, na željenom mjestu. Mapiranje uzima koordinate i smjer od servera. Upis zahtijeva razlog, potvrdu, glavni admin ACE i odgovarajuću reviziju.
- Baze, 14 stabala drvosječe i 12 NPC lokacija mehaničara čuvaju se u SQL odmah, uz istoriju svake izmjene. **Ove izmjene primjenjuju se tek nakon planiranog punog restarta.** Meni prikazuje obje lokacije i status „Čeka restart”. Tako promjena baze ne mijenja uslove istovara/utovara postojećeg zadatka u toku smjene. Ne koristi samostalni restart ub_jobs usred rada, jer i on ponovo učitava mapu i prekida smjene. Nakon punog restarta klijenti preuzimaju stvarne aktivne baze i koordinate stabala; ako mapa nije dostupna, radne smjene ostaju blokirane umjesto korištenja različitih klijentskih i serverskih tačaka.
- Premještanje baze ne premješta parking vozila, samostalne rute, preuzimanje tereta niti druge resurse koji imaju zasebne lokacije. Remap parkinga preko /flotaadmin → Poslovi; posebno provjeri pickup i drop u /mapaposlova → Kamiondžija. Ako seliš drvosječu, mapiraj svih 14 stabala (minimalan međusobni razmak 6 m) i fizički provjeri šumu i put do baze; udaljenost ~500 m je cilj dizajna, ne automatski generirana šuma. 
- 19 H poslova direktno otvara postojeće radne rute A/B/C (koraci zavise od posla). Kreiraj neaktivnu rutu, mapiraj A/B/C, provjeri i aktiviraj. Zadržava postojeće uslove rezervacije i revizije. Stare generičke checkpoint koordinate ne nude se za H poslove.
- Kamiondžija: pregled stvarnih F7/F7.1 teretnih ruta, GPS za preuzimanje i predaju, mapiranje pješke, aktivacija/deaktivacija. Meni koristi postojeće /teretpunkt i /teretaktiv komande (najprije deaktiviraj, mapiraj, provjeri, aktiviraj; nakon akcije provjeri server obavijest i klikni „Osvježi rute”). Povezane robe i 15 nezavisnih NPC ugovora ostaju. Ne mapira nove vrste robe; postojeća ograničenja pumpe i baze dobavljača ostaju.
- Blindirani transport: postojeći /transportkonfig, pošiljke, posade i rute netaknute. Nakon premještanja baze provjeri minimalnu udaljenost odredišta.
- Vrtlar: postojeći sistem stvarnog košenja, dodavanje, pregled/GPS, uklanjanje kad teren nije u radu. Ova lista se i dalje čuva u lokalnom `terrains.json`, ne u novoj SQL tabeli (sačuvaj pri nadogradnji). Izmjena preko dodavanja novog i uklanjanja starog terena. 
- Ilegalne radne lokacije: ulaz u postojeći /ilegalnomap. Specijalni bankovni/organizacijski/ilegalni supply sistemi zadržavaju svoje namjenske menije; K3 ne mijenja njihovu logiku. Pratnja stvarnih igrača i policijska šlep služba koriste stvarne ciljeve, ne fiksne nove checkpointove.
- K3 ne kreira GTA map assete, ne bira automatski ispravne kolizije, tlo, pristupni put ili tip površine. Provjeri trajekt/pristanište, avion/pistu, kamionski prostor, objekte, vrata, stabla i lokacije vozila u igri.

## Provjere

- 97 automatizovanih mock test datoteka, uključujući K3 serverski i NUI test. `tests/run_all.py`, `tests/check_package.py` i statička provjera uspješno prošli.
- 66 migracija, 141 tabela (uključuje Qbox tabele), 1394 očekivane kolone u schema contractu.
- Nema stvarnog FXServer/MariaDB testa u ovom okruženju. SQL test `tests/K3_LIVE_SQL_TEST.sql` samo za jednokratnu izdvojenu testnu bazu nakon migracije 66, nikako za produkcijsku bazu.
- Preporučeni in-game acceptance: mapiraj bazu farmera na drugu lokaciju; provjeri status prije restarta, ponovo uđi nakon restarta, GPS, zapošljavanje baš tamo, odbijanje na staroj lokaciji, zaduženje na odvojenim parking mjestima. Mapiraj jedno stablo i NPC kvar, restart, provjeri vidljivi objekat, animaciju i provjere blizine, te stvarni spawn vozila. Provjeri deaktivaciju rute dok je zauzeta, neovlašten pritisak na meni, i puni restart bez gubitka mapiranih lokacija.
