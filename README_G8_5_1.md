> Historija G8.5.1. Za trenutnu instalaciju i G9 vidi README_G9.md.

# UnitedBalkan G8.5.1 — kategorije banaka
- Manja ruralna banka: $5.000–8.000 nasumično (uključujući granice).
- Gradska banka: $18.000–25.000 nasumično (uključujući granice).
- Glavni admin kroz /bankamap (ili /orgadmin > Mapiranje kriminalnih RP poslova) bira kategoriju pri stvaranju nove banke. Za postojeću deaktiviraj banku, odaberi Promijeni kategoriju, provjeri položaje i ponovno aktiviraj. Stare lokacije dobivaju ruralnu kategoriju kao konzervativnu zadanu vrijednost; klasificiraj gradske banke ručno. Nisu automatski mapirani novi MLO objekti.
- Iznos određuje SQL procedura na osnovi zaključane kategorije i revizije banke, nikad klijent. Zajednički NUI pokazuje raspon. Stari upisi ostaju netaknuti (bank_type NULL); novi bilježe kategoriju i iznos.
- Plijen ide u ilegalnu kasu organizacije iz državnog budžeta. Očuvani su prethodni cooldown (3600 s), jedinstveni račun, zaštita budžetskog minimuma $50.000, limit ilegalne kase i RP dojava. Ako nema dovoljno novca, nema umanjene ili djelomične isplate.

## Instalacija
- Kumulativni paket uključuje sve faze do G8.5.1. Backup baze i potpuni stop FXServera prije promjena.
- Ako su prethodnih 59 migracija primijenjene, izvrši samo migraciju 60, resources/ub_core/sql/ub_bank_heist_types_G8_5_1.sql. Inače izvrši samo nedostajuće migracije, po sql/MIGRATION_ORDER.txt. Za praznu UB bazu nakon standardnih framework tablica koristi sql/INSTALL_FRESH_G8_5_1.sql; ne pokretati fresh nad postojećom bazom.
- Provjera: sql/VERIFY_G8_5_1.sql, /ubcheck, /ubpending. Koristi exec ub_g8_5_1.cfg umjesto starog UB test profila; ne zamjenjuj stvarni server.cfg ili framework. Drži ub_bank_heist_enabled=0 i ostale neprovjerene sisteme isključene na produkciji do live testiranja.
- tests/G8_5_LIVE_SQL_TEST.sql sada očekuje 60 migracija i provjerava oba raspona, oba načina dojave i bilans. Isključivo zasebna testna baza, ne produkcija.
- Lua/JS mockovi ne izvršavaju MariaDB procedure ili FiveM native funkcije u stvarnom serveru. Potrebna live provjera migracije, oba tipa banke, granica isplate, NUI-a, budžeta i prethodnih RP mehanika.
