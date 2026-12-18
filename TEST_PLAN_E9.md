# E9 — kontrolna lista za prvi testni server

Ovo je lista za **ingame test**, a ne lista potvrđenih rezultata. Za svaku stavku zapiši PASS / FAIL / BLOCKED, relevantnu komandu, vrijeme, prvi console error, šta očekuješ i šta se stvarno dogodilo. Testirati s dva testna karaktera i čistom testnom bazom. Bez pravih podataka.

| ID | Test | Očekivanje |
|---|---|---|
| 01 | Pokretanje; ubcheck / ubpending u konzoli | Nema grešaka strukture ni nedostajućih resursa. Draft upozorenja su očekivana. Nema nezavršenih zapisa u čistoj bazi. |
| 02 | Novi karakter, /profil, /stats, HUD, reconnect i drugi karakter | Level 0; novac prema Qbox konfiguraciji; nema tuđeg zaposlenja/metapodataka, ne ostaje stari VIP. |
| 03 | /poslovi → farmer ili čistač → GPS → /zaposlise [ključ] | NE ne zapošljava. DA na bazi zapošljava samo uz level i odgovarajuću dozvolu. Farmer ima F kategoriju. |
| 04 | Zadatak, timer, napuštanje tačke, pokušaj ponovne potvrde | Zarada samo nakon ispravnog dolaska i trajanja; napojnica ako bude izvučena, $2–20 gotovine. Cap ne uključuje osnovicu. |
| 05 | 30 stvarnih aktivnih minuta i satna granica | Osnovica + rad, jedna isplata, reset task zarade, staž +1, respekt +1. Otkaz tek nakon ugovorenog staža. |
| 06 | Testni restart između payday transakcija (samo disposable baza) | Pending stage ostaje. Bez ponovnog isplaćivanja. Prvo uskladi journal; ne brisati pending. |
| 07 | Bankomat, povlačenje, depozit legalne gotovine, transfer drugom online/offline liku, štednja/kredit | Nema proizvoljnog povećanja salda; nepoznata/ilegalna gotovina odbijena. Offline transfer stigne jednom pri loginu. |
| 08 | Šalter dokumenata /dokumenti, autoškola teorija/praktika, B i druge kategorije | Ispit daje odgovarajuću dozvolu, fizički item obavezan. Suspenzija blokira službene poslove. Nakon isteka traži praktični ispit prema D pravilima; penalty decay na payday. |
| 09 | Flota po bazama | Provjeri svaki slot i model pojedinačno. Bez preklapanja, plovilo na vodi, avion u sigurnoj zoni; zauzeta/rezervisana vozila se ne respawnaju pri paydayu. |
| 10 | Drvosječa level 8 + B, Bobcat, /sjekira ili /testera, /sijeci, /utovaridrva, /istovaridrva | Stablo vidljivo, kontakt sjekire i zvuk, pad stabla, 30 s sječe, 20 s utovara, balvani vidljivi i nestanu tek na istovaru; zarada do cap. |
| 11 | Mehaničar /npckvar, /popravi, /servis, /servisponuda | Kvar na stvarnom vozilu i timer; otkaz bez naplate; NPC rad ulazi u payday, od provjerenog igrač-posla gotovinska provizija. |
| 12 | Postavi salon ovlaštenim admin komandama /kreirajsalon, /salonizlog, /salonspawn, /salondodaj | Validne pozicije i katalog; probna vožnja, kupovina, VIN, ključevi, /parkiraj, ponovno spajanje. |
| 13 | Registracija, važeći dokument, gorivo /gorivo /kanister | Vozilo koristi odgovarajuće gorivo; stanje se ne resetuje besplatno; zaliha opada pri kupovini; ne plaća se dvaput. |
| 14 | Servis, kilometraža, stanje guma i motora | Server pamti stanje; neovlaštena popravka ne vraća health; prava popravka ima cijenu i journal. |
| 15 | Kreiraj kuću /kreirajnekretninu i privatnu garažu /kreirajgarazu + /garazaspawn po pomoći u komandi | Mapa, privatno vlasništvo, ključana vrata, NUI /nekretnine i /garaze, nema novih spremanja u javne garaže. |
| 16 | NUI najam/prodaja dva karaktera; payday najamnina; /najamnina | Potvrda oba igrača, tačna cijena, vlasnik dobije kredit jednom, nedovoljna sredstva ne stvaraju negativni saldo. |
| 17 | Privatna garaža /spremivozilo, preuzimanje, depo | Tuđa/zauzeta vozila se ne spremaju. VIN, gorivo, tuniranje ostaju. Oslobađanje iz depoa samo po pravilu. |
| 18 | /tuning u Burtonu/La Mesi/Harmonyju, pregled dijelova, naplata, /tuningrad [ID] | Samo vlastito cestovno vozilo; promjene na lokalnoj kopiji do kupovine, cijena servera, tajmer, stvarni efekti, drugi igrač vidi modove; restart/garage zadrži stanje. |
| 19 | /dajvip [ID] [0/1/2] [dani]; /vip; /viphod | Kozmetičke pogodnosti, ističu/ukidaju se; nema gratis performansi, tablica ni dodatnog donatorskog slota. Audio samo uz xsound. |
| 20 | Pokušaj nedovršenih ilegalnih poslova, DJ, šlepa, kamionske logistike i privatnog snabdijevanja | Oznaka nedostupno ili blokiran nedovršen dio; ne smije dodavati novac, mijenjati inventar ili oštetiti vozila mimo validacije. |

## Kada stati

Ako ne prolazi 01, **ne testirati ekonomiju**. Ako se pojavi neočekivano zaduženje, duplikat vozila ili novca, zaustavi test i sačuvaj zapis. Testovi 02–20 su oznake kvaliteta; jedna uspješna sesija nije pouzdanost pod opterećenjem. Poslije toga dva igrača istovremeno testiraju ekonomiju, posao, garažu i tuning, zatim ponoviti uz kontrolisani reconnect/puni restart.
