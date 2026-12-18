> HISTORIJSKA DOKUMENTACIJA. Za trenutnu kumulativnu instalaciju koristi README_F8.md.

# United Balkan — ispravljena verzija

## Instalacija
1. Pokreni `sql/ub_schema.sql` u svojoj bazi (jednom).
2. Kopiraj foldere `ub_*` u `resources/` (zamijeni stare).
3. U server.cfg (poredak je bitan):
   ensure ox_lib / oxmysql / qbx_core / ox_inventory (kao i do sada), zatim:
   ensure ub_core
   ensure ub_hud
   ensure ub_jobs
   ensure ub_factions  (i ostali ub_* resursi)
4. Admin komande (vrtlar_dodaj) traže ACE `command`.

## Šta je bilo pokvareno i popravljeno
- ub_core: fxmanifest imao zalutalu riječ "lua" -> resurs se nije učitavao; economy.lua nije bio učitan (premješten u shared/).
- ub_blackmarket: manifest.lua -> fxmanifest.lua.
- ub_hud: kod u rootu, manifest ga nije učitavao. Potpuno novi NUI HUD.
- 4 fajla imala ubačen tekst "Oprezno koristite kôd." (sintaksna greška): vodic_textdraw, jewelry_and_storage, properties_menu, autoskola/server (u njemu je bio i cijeli klijentski kod).
- ub_factions: serverski kod (mup_tools, org_van_lock) ležao u client/ folderu -> premješten u server/; dodan client/mup_client.lua (šiljci, radari, barikade, /provjeri, potjernice).
- ub_core/client/rever.lua bio prazan -> napisan (/rever).
- ub_jobs: potpuno prepisan; isplata isključivo serverska; dodan Vrtlar.
- Level/respect se više ne gube ako QBCore:Server:OnPlayerLoaded ne stigne.
- Autoškola: ispit se plaća i provjerava na serveru.

## Koordinate
Koordinate poslova su okvirne. U igri stani na ispravno mjesto, kucaj /koord i prepiši u ub_jobs/shared/jobs_config.lua.
Vrtlar tereni: stani na travu i kucaj /vrtlar_dodaj [naziv] [radijus] (admin), /vrtlar_ukloni [id].
