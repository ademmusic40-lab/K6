# UnitedBalkan K3.1 — više stabala i NPC kvarova

Kumulativni paket K3, proširen prema dogovoru na **14 stabala** i **12 lokacija NPC kvarova**.
- `/mapaposlova → Drvosječa`: stabla 1–14.
- `/mapaposlova → Mehaničar`: NPC kvarovi 1–12.
- Originalne tačke i brojevi su zadržani (stabla 1–8, kvarovi 1–6), pa postojeći SQL zapisi ostaju kompatibilni. Nove tačke imaju zasebne brojeve, GPS i opciju mapiranja.
- Nove početne koordinate su okvirne; fizički provjeri pristup, visinu, položaj i slobodan prostor prije produkcije. Mapiranje uzima tvoju stvarnu poziciju i smjer; izmjene stupaju na snagu pri punom restartu.
- Igra koristi proširenu listu u stvarnim sistemima sječe i nasumičnog odabira NPC kvarova. Vrijeme sječe/utovara, isplata, nivo i dozvole nisu mijenjani.

## Instalacija
Zaustavi server i napravi backup; koristi ovaj paket umjesto starog K3. Ako je migracija 66 već izvršena, nema nove SQL migracije. Ako nije, prati README_K3.md i redoslijed nedostajućih migracija. Zadrži `ub_k3.cfg`, `terrains.json` i vlastite server/Qbox postavke; ne izvršavaj fresh SQL na postojećoj bazi. Pun restart (ne parcijalni restart tokom radnih sesija).

Dodatni automatizovani test provjerava stvarne konfiguracije, postojeće sačuvane mape, mapiranje posljednjih slotova 14/12, ponovno učitavanje i korištenje novih slotova u radnoj logici. Nije izvršen test u živom FiveM svijetu ili MariaDB serveru.
