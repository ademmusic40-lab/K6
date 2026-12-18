# UnitedBalkan K3.2 — kompaktni prilagodljivi HUD

Kumulativna verzija K3.1 (14 stabala / 12 NPC kvarova) s nadograđenim HUD-om. Nema novih SQL migracija, niti promjena novca, poslova, gladovanja, žeđi, zdravlja, oštećenja, točenja ili potrošnje goriva.

## Zadani izgled
- Gore desno: keš, banka, level, posao i respekt na 45% ranije normalne veličine. Podrazumijevano sakriveni tokom igranja. F7 ili /novac prikazuje podatke odmah na 10 sekundi, novi pritisak ponovo pokreće tajmer. Tipka se može promijeniti u FiveM Key Bindings. Način stalnog prikaza moguće je uključiti u postavkama.
- Upozorenja potjere, teritorija i zatvorske kazne ostaju odvojena od privremeno skrivenog finansijskog bloka. Zadatak, TAB lista, /stats i meni poslova ostaju.
- Glad i žeđ na 70% ranije veličine: ikona hrane, flašice, broj i grafička traka, bez natpisa. Custom UB zdravlje u cijelosti uklonjeno; štit je zadržan samo kada igrač stvarno ima oklop, također ikona i traka. Nije mijenjan gameplay zdravlja niti izvorni GTA/Qbox minimap ili eventualni drugi resurs koji crta zaseban HUD.
- Brzina na 50% ranije veličine. Ispod nje check-engine ikona i pumpa s grafičkim trakama, bez brojčanih postotaka. Za električni automobil ikona baterije. Sigurnosni pojas ostaje kao ikona kada vozilo ima smisla za pojas; bicikl samo brzina.
- Boje motora i goriva: >75 zeleno, >50 do 75 žuto, >25 do 50 narandžasto, <=25 crveno. Potvrđeni UB mehanički kvar također prikazuje crveni check engine, čak i kada native zdravlje motora još nije nisko. 
- Za gorivo se prvo čita stvarno replicirano stanje `ubFuelPercent`, zatim generičko stanje i native fuel. Stari zasebni `ub_vehicles` fuel HUD ne prikazuje se dok je `ub_hud` pokrenut; ostaje rezervni prikaz ako se glavni resurs zaustavi. Fizička logika goriva i zabrana vožnje pri kvaru/praznom rezervoaru ostaju.

## Postavke tokom igranja
`/hudpostavke` otvara kompaktni UB NUI sa živim pregledom prikaza novca i sliderima:
- novac i status (30–120%, zadano 45%);
- glad i žeđ (30–120%, zadano 70%);
- vozilo (30–120%, zadano 50%);
- ukupna skala (70–180%, zadano 100%); postojeći /hudscale ostaje.
- način prikaza: na tipku 10 sekundi ili stalno, te vraćanje preporučenih vrijednosti.

Postavke se čuvaju lokalno u FiveM KVP za klijent; ne utiču na druge igrače. F1 vodič → Postavke HUD-a ima iste kontrole. /hud ostaje opći toggle glavnog HUD-a.

## Instalacija
Ako je prethodni K3/K3.1 već instaliran sa migracijom 66, **ne pokreći novi SQL**. Novi paket koristi isti profil `ub_k3.cfg`. Za stariju bazu slijedi README_K3.md, izvrši samo nedostajuće migracije. Zaustavi server, sačuvaj backup baze i vlastitih konfiguracija/terena; koristi kumulativne resurse (promjene K3.2 su `ub_hud` i `ub_vehicles`). Ako koristiš zaseban dodatni ox/Qbox HUD, provjeri da nije aktivan paralelno. Puni restart. Ne pokreći prethodno problematične telefonske resurse.

## Testovi i ograničenja
100 mock test datoteka prošlo je nakon promjena. Testovi pokrivaju 10-sekundni tajmer, ponovni pritisak, trajne postavke i reset, skrivanje pri pauzi/odjavi, autoritativno gorivo, pravi kvar, sve pragove boja, ikone hrane/vode/motora/pumpe/baterije, uklanjanje custom zdravlja, zaštitu praznog rezervoara i sprečavanje duplog prikaza. Statička validacija kumulativnog paketa također je prošla. Nije pokrenut pravi FiveM/CEF ni MariaDB; dostupni lokalni Chromium nema instaliran binarni izvršni fajl, pa nema potvrde fizičkog vizuelnog prikaza u 1080p ili na drugim rezolucijama. U igri provjeri čitljivost i eventualni konflikt F7 s drugim resursom, testiraj 10 sekundi, prazno gorivo, kvar, električni automobil te ulazak/izlazak iz vozila.
