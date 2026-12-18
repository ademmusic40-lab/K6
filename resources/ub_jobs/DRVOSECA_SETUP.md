# UnitedBalkan – nova mehanika drvosječe

## Šta je dodano
- Šumske tačke odabrane približno 450–550 m od baze drvosječe.
- /sjekira i /testera: preuzimanje sjekire samo kod zadnjeg dijela vlastitog službenog Bobcat XL kamiona.
- /sijeci: 30 sekundi sječe uz animaciju i stanje stabla koje se sinhronizuje među igračima.
- Oboreno stablo ostaje kao prop na zemlji.
- /utovaridrva: 20 sekundi utovara uz provjeru blizine oborenog stabla i službenog kamiona.
- Stablo se vraća nakon 10 minuta.
- Server provjerava posao, službeno vozilo, udaljenost, trajanje i zauzetost stabla.

## Važna instalacijska stavka: ox_inventory
Ovaj resurs isporučuje drva kao item `wood` (3 komada po stablu). Dodaj item u `ox_inventory/data/items.lua` ako ga već nema:

```lua
['wood'] = {
    label = 'Drvo',
    weight = 1000,
    stack = true,
    close = true,
    description = 'Sirovo drvo dobijeno sječom stabala.'
},
```

Ako koristiš drugi naziv itema, promijeni `logItem` u `shared/drvosjeca_config.lua`.

## Obavezna provjera u igri
Koordinate šume i visine terena su početne GTA V lokacije, nisu potvrđene live testom na tvom serveru. Uđi na server, provjeri da li se stabla pojavljuju na terenu i po potrebi pomjeri `forest` tačke u `shared/drvosjeca_config.lua`. Ako tvoj server koristi drugačiji Bobcat XL model ili custom vozilo, promijeni `vehicle` i provjere modela usklađeno.

## Napomena o vizuelnom padu
Koristi se GTA world prop za oboreno stablo (nije fizička simulacija cijelog stabla koje se lomi u realnom vremenu). Stablo se zamijeni sinhronizovanim oborenim deblom nakon potvrđene 30-sekundne sječe. Za potpuno fizički pad sa animiranim lomljenjem potreban je poseban custom model/animacija.


## Bobcat XL
- Level 8 i B kategorija (`ub_licenses.cat_b`), provjera na serveru pri zapošljavanju i izdavanju vozila.
- Kapacitet 6 trupaca (2 stabla); podešavanje u `shared/drvosjeca_config.lua`.
- Dva reda trupaca i dvije proceduralno iscrtane narandžaste gurtne. Nema custom 3D modela gurtni ili nosača.
- `/istovaridrva` prazni vizuelni teret u bazi. Postojeći item wood ostaje u inventaru; skladište i preuzimanje kamiondžije nisu implementirani.
- Plata nepromijenjena. Trailerlogs se ne spawnuje za drvosječu.
- Obavezno provjeriti dimenzije i položaj propova u igri; cargo parametri su početne procjene.
