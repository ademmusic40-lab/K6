
## Dodatna izmjena – posao drvosječe

- Generički zadatak `/sijeci` je isključen za drvosječu i zamijenjen posebnim sistemom sječe.
- Dodana je šumska zona, lokalno kreiranje stabala i sinhronizacija stanja stabala preko servera.
- Dodane su komande `/sjekira`, `/testera`, `/sijeci` i `/utovaridrva`.
- Sječa traje 30 sekundi, utovar traje 20 sekundi, a oborena stabla se obnavljaju nakon 10 minuta.
- Službeni kamion dobija statebag `ubWoodLogs` koji broji trupce utovarene u taj kamion.
- Za inventar je potreban item `wood`; upute za njegovo dodavanje su u `DRVOSECA_SETUP.md`.
