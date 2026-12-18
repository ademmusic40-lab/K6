> HISTORIJSKA DOKUMENTACIJA. Za trenutnu kumulativnu instalaciju koristi README_F8.md.

# UnitedBalkan — razvojna faza 1
Nije završena verzija svih poslova. Kopija postojećih 17 ub_* resursa, ne kompletan FXServer sa zavisnostima.

- 24 konfiguracije legalnih poslova, osnovice, limiti, staž, NPC napojnice; SQL zaposlenje i obračun na postojećem paydayu.
- Biro rada označava bazu; /zaposlise <ključ> traži potvrdu na bazi. /vrativozilo oslobađa rezervaciju.
- Flota: 148 vozila prema pojedinačnim brojevima, ne 146. 12 prikolica još nije implementirano.
- FleetEnabled=false: namjerno blokirano izdavanje vozila dok se ne unesu provjerene vec4 pozicije u JobsConfig.FleetSlots. Ne uključivati na produkciji bez provjere. Nema automatskog izmišljanja parking koordinata.
- Postojeća autoškola nema D, CE ni F; privremeno C za autobus/kamion. Potrebna nadogradnja dozvola.
- Kapacitet ribara 7 i ilegalni limiti su samo konfiguracija, nisu povezani sa gameplayem. Ilegalna konfiskacija, rijetki ulovi, nove višefazne rute, NPC interakcije, pljačka transporta, prikolice, zaštitar ugovori i potpuna integracija nisu završeni. Stari handleri ostaju i nisu sigurni za produkciju.
- SQL i Qbox novac nisu jedna atomska transakcija; potreban test oporavka kod prekida. Napojnice trenutno vezane za postojeće završetke zadataka, ne stvarne NPC entitete. Drvosječa još nema povezanu isplatu istovara.

## Test instalacija
Backup baze i resursa. Izvršiti sql/ub_jobs_migration.sql na test bazi. Zamijeniti resurse iz kopije. OneSync, ox_lib, oxmysql, qbx_core, ox_inventory i postojeće zavisnosti. Provjeriti parking slotove u igri. Ne koristiti kao gotov produkcijski paket. Nije pokrenut FiveM niti Lua kompajler u ovom okruženju.
