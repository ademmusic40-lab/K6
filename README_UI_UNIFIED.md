# UnitedBalkan — jedinstveni izgled NUI-ja (F6 dopuna)

Zajednički izgled je tamni UnitedBalkan panel, plavo-sivi rubovi, mint/zelena primarna akcija, crvena za destruktivne akcije, ista tipografija, razmaci, inputi, kartice i statusni tekst. Raspored ostaje prilagođen zadatku (velika tabela banke, katalog, pitanje ispita, servis/gorivo, nekretnina). HUD statusne trake i audio resurs drvosječe nisu meniji i nisu mijenjani.

## Implementirano

- `/firmakonfig` (F6) koristi **isti estate NUI panel** kao registar, vlasništvo, kasa, zalihe i prodaja firmi; više nije ox_lib context meni. Lista 22 firme, pretraživanje, trenutno stanje mapiranja, pet postavki, osvježi, potvrda mapiranja/resetovanja, ESC i Zatvori. Klijentski bridge poziva postojeće server-side radnje, provjere ACE/revizije i SQL perzistencija ostaju iste.
- Četiri aktivna resursa s vlastitim interaktivnim HTML menijem (`ub_properties`, `ub_banking`, `ub_autoskola`, `ub_vehicles`) učitavaju istu `html/ub_theme.css` poslije lokalnog CSS-a; svaki primjerak je identičan glavnom fajlu `ui_theme/ub_theme.css`. Tema ne mijenja finansijske, poslovne i ispitne radnje.
- `tests/check_ui_theme.py` potvrđuje identične fajlove, HTML učitavanje i fxmanifest. Dio je `tests/run_all.py`.

## Preostali pomoćni meniji

Ne predstavlja se da je sav ox_lib UI već migriran. Pregled Lua poziva pokazuje preostale forme/context/dialog prozore u ovim aktivnim resursima (dio starih ruta je blokiran ili samo admin alat):

- `ub_core`: profil, registar, rever, spawn/tab.
- `ub_jobs`: izbor poslova, prateće interakcije.
- `ub_documents` i `ub_autoskola`: dokumenti, prijave, praktični ispit; teorijski ispit već ima vlastiti NUI.
- `ub_vehicles`: pomoćni vlasnički meniji, garaže, servis, gepek/pretinac, potvrde goriva; gorivo i tuning već imaju vlastiti NUI.
- `ub_properties`: pomoćne potvrde, dealer admin, sefovi, garderoba, najam vozila i stare zaključane rute; glavni katalog autosalona, nekretnine, firme i F6 administracija već imaju NUI.
- `ub_vip`: postojeći pomoćni VIP meniji.

Plan za završno UI usklađivanje F8: migrirati aktivne vidljive context/form dijaloge u isti stil, bez ponovnog uključivanja blokiranih legacy funkcija i bez izmjene serverske autorizacije. Progress animacije, obavještenja i HUD mogu ostati kontekstualni, ali treba uskladiti njihov vizuelni identitet. Testirati fokus/ESC, keyboard, rezolucije, istovremeno otvaranje menija i svaku radnju u igri.

## Provjera

30 mock testnih fajlova; provjerena veza admin NUI/Lua, dozvole, osvježavanje, revizija, map/reset potvrde, ESC i ranije NUI transakcije. Static audit: 165 Lua, 14 JS, 35 literal NUI poziva, 0 grešaka/upozorenja. Pokušano pokretanje lokalnog headless Chromium-a za vizuelni pregled, ali njegov stvarni binarni fajl nedostaje. Zato render/layout u CEF-u/FiveM-u još nije potvrđen; testirati naročito na 720p i 1080p. Nema posebnog ZIP-a, ova dopuna ulazi u sljedeći kumulativni paket.

## F7: logistika
Peti aktivni interaktivni panel (ub_jobs/wood_audio) za /tura ima isti ub_theme.css, a postojeći zvuk drvosječe ostaje u istom HTML-u. Player vidi raspoložive količine, ugovor, GPS status i limit. Provjera CEF rendera i ostali ox_lib meniji ostaju otvoreni.

## F7.1
Isti /tura panel dobio odvojenu NPC sekciju sa server-random dugmetom, brojem dostupnih ruta, rasponom zarade do zajedničkog cap-a i statusom pauze nakon otkazivanja. Postojeći poslovni ugovori ostali ispod. Bez nove UI biblioteke.

## F8: centralni dijalozi
Preostali aktivni pozivi registerContext/showContext/inputDialog/alertDialog u sedam resursa preusmjereni su kroz UBUI bridge na jedan ub_core NUI. HUD interaktivni paneli takođe učitavaju istu paletu. Ox_lib progress/notifikacije/TextUI ostaju, a stvarni CEF render i fokus zahtijevaju live test.
