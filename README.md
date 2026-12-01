# Arena — ECS engine u funkcionalnom JavaScript-u

Arena je ispitni projekat iz predmeta Funkcionalno programiranje (Univerzitet Singidunum): mali entity-component-system engine i top-down pucačina napravljena na njemu. Cela igra je jedan HTML fajl (`Arena.html`), bez biblioteka i bez build koraka.

![Demo](snimci/demo.gif)

Igraj u pregledaču: https://bok1c4.github.io/fp-arena/ (ili preuzmi `Arena.html` i otvori ga lokalno).

| Neon | Retro |
| --- | --- |
| ![Neon tema](snimci/neon.jpg) | ![Retro tema](snimci/retro.jpg) |

## Kontrole

| Taster | Akcija |
| --- | --- |
| W A S D ili strelice | kretanje |
| miš | nišan |
| klik ili Space | pucanje |
| R (držati) | premotavanje unazad |
| P | autopilot (igra sam) |
| T | promena teme (Neon / Retro) |
| L ili klik na oznaku `SR` / `EN` | promena jezika (srpski / engleski) |
| + i − | brže / sporije |
| N | nova igra (sledeće seme) |
| Enter | nova igra posle kraja |

## Šta pokazuje

- **ECS**: komponente su fabrike (`Position`, `Velocity`, `Health`, `Brain`...), entiteti su obični objekti čiji ključevi su imena komponenti, sistemi su čiste funkcije `svet => svet` (`inputSystem`, `brainSystem`, `movementSystem`, `collisionSystem`, `cleanupSystem`, `waveSystem`); `renderSystem` je jedini sistem sa sporednim efektom.
- **Kompozicija**: jedan korak igre je `pipe(inputSystem, brainSystem, movementSystem, collisionSystem, cleanupSystem, waveSystem, ...)`.
- **Nepromenljivost i premotavanje**: sistemi vraćaju nove objekte (`{...e, ...}`), pa se svaki prethodni svet čuva u `istorija` i držanjem R se vraća tačno taj svet.
- **Funkcije višeg reda**: `naEntitetima(f)` pravi sistem od funkcije nad jednim entitetom, `beziKadJeRanjen(strategija)` obmotava strategiju protivnika, a `Brain` nosi strategiju (`juri`, `kruzi`) kao vrednost.
- **`map` / `filter` / `reduce`**: ažuriranje entiteta, sudari i čišćenje (`filter`), `pipe` (`reduce` nad listom sistema).
- **Determinističan slučajni izbor**: generator `sledeci(seme)` vraća `[broj, novoSeme]`, bez `Math.random`; isto seme daje istu igru.
- **Autopilot**: `komandeAutopilota` pravi isti oblik komandi (`dx`, `dy`, `puca`, `ciljX`, `ciljY`) kao `komandeSaTastature`, pa ostatak igre ne zna ko igra.

## Pokretanje

Otvori `Arena.html` u pregledaču. Interfejs je na srpskom i engleskom; početni jezik je jezik pregledača, a menja se tasterom L. Nije potreban server ni instalacija. Svako učitavanje počinje od nasumičnog semena, prikazanog u traci iznad platna; da ponoviš istu igru, otvori `Arena.html#<seme>` (npr. `Arena.html#4821`).

## Testovi

Testovi su u `test.html` (73 testa, učitava `Arena.html` i izvršava ih u pregledaču). Iz terminala ih pokreće Windows PowerShell skripta, uz Python 3 i Google Chrome:

```
powershell -NoProfile -ExecutionPolicy Bypass -File testovi.ps1
```

Skripta pokreće lokalni server na slobodnom portu (podrazumevano 8766), otvara `test.html` u headless Chrome-u, ispisuje rezultat po testu, snima sliku stranice u `snimci/testovi.png` i izlaz u `snimci/test-log.txt`, pa zaustavlja server. Izlazni kod je 0 ako svi testovi prolaze, inače 1.

![Testovi](snimci/testovi.png)

Sadržaj `snimci/test-log.txt`:

```
Arena - testovi
Vreme:   2026-12-01 22:55:08
Chrome:  158.0.8127.37
Fajl:    test.html (testira Arena.html)

SVE PROLAZI (73)
✓ pipe primenjuje sleva nadesno
✓ pipe bez funkcija vraća ulaz
✓ sledeci je deterministican
✓ sledeci daje broj u [0, 1)
✓ smer je jedinicni
✓ smer iste tacke je nula, bez NaN
✓ rastojanje2
✓ naEntitetima ne menja ulaz
✓ pocetniSvet ima jednog igraca u centru
✓ tastatura: W i D
✓ tastatura: suprotni tasteri se ponistavaju
✓ ulaz: dijagonala nije brza
✓ ulaz: mirovanje
✓ ulaz: pucanje stvara metak ka cilju
✓ ulaz: pauza oruzja
✓ ulaz: kursor na igracu ne stvara metak
✓ kretanje sabira brzinu
✓ kretanje: igrac ostaje u areni
✓ kretanje: metak sme van arene
✓ sudaraju: dodir i razmak
✓ sudar: metak igraca skida zivot protivniku
✓ sudar: dva metka, dve stete
✓ sudar: metak igraca ne pogadja igraca
✓ sudar: metak protivnika pogadja igraca
✓ sudar: dodir sa protivnikom
✓ sudar: bez dodira nista se ne menja
✓ ciscenje: mrtav protivnik donosi poene
✓ ciscenje: nepoznat tip ne kvari poene
✓ ciscenje: istekao metak nestaje
✓ ciscenje: trajanje se smanjuje
✓ ciscenje: mrtav igrac znaci kraj, igrac ostaje
✓ juri ide ka igracu
✓ juri na igracu: bez NaN
✓ kruzi na zeljenom rastojanju ide po tangenti
✓ kruzi predaleko: prilazi
✓ beziKadJeRanjen: zdrav radi kao obmotana strategija
✓ beziKadJeRanjen: ranjen bezi
✓ mozak postavlja brzinu
✓ mozak: kruzi puca tek posle pauze
✓ talas: prvi talas ima 3 protivnika na ivici
✓ noviProtivnik: strelac ceka pauzu od frejma u kom je nastao
✓ talas: novi strelci ne pucaju odmah
✓ talas: isto seme, isti talas
✓ talas: dok ima protivnika, nista
✓ talas: posle kraja igre, nista
✓ talas: protivnik ne nastaje uz igraca
✓ autopilot: nisani najblizeg
✓ autopilot: bezi od bliskog protivnika
✓ autopilot: dalek protivnik ga ne pomera
✓ autopilot: bez protivnika, bez NaN, ne puca
✓ autopilot: protivnik tacno na igracu, bez NaN
✓ autopilot: iz ugla se vraca ka centru
✓ autopilot: nisani ispred pokretne mete
✓ autopilot: nisani ispred mete i po y
✓ autopilot: nisan ostaje u areni kad je meta uz zid
✓ korak: 300 frejmova bez NaN i bez izmene ulaza
✓ okvir: napreduje i pamti istoriju
✓ okvir: R vraca tacno prethodni svet
✓ okvir: R sa praznom istorijom ne radi nista stetno
✓ okvir: istorija ima gornju granicu
✓ okvir: posle kraja igra stoji, R je vraca
✓ okvir: autopilot igra sam 600 frejmova i osvaja poene
✓ okvir: autopilot zavrsava prvi talas
✓ okvir: isto seme, ista igra; autopilot ne gleda tastaturu; premotavanje pa ponovo isto
✓ prekidaci
✓ novaIgra cuva temu i autopilot
✓ novaIgra: sledece seme, ista brzina
✓ seme: susedna semena daju razlicite igre
✓ promeniBrzinu: duplo, pola i granice
✓ teme imaju ista polja
✓ jezici imaju ista polja
✓ jezik: prekidac i nova igra
✓ jezik nije deo sveta: premotavanje ga ne menja

Rezultat: SVE PROLAZI (73)
```

## Struktura

- `Arena.html` — cela igra: komponente, sistemi, render, ljuska sa događajima.
- `test.html` — 73 testa koji učitavaju `Arena.html`.
- `testovi.ps1` — pokretanje testova iz terminala (headless Chrome).
- `ODBRANA.md` — pregled koda za odbranu: gde je šta i kako se menja.
- `DIZAJN.md` — dizajn projekta: odluke i izgled.
- `PLAN.md` — plan implementacije po zadacima.
- `mockup-izgled.html` — varijante izgleda (Neon, Retro) iz kojih je izabran konačni.
- `snimci/` — slike ekrana (`neon.jpg`, `retro.jpg`), animirani demo (`demo.gif`), snimak testova (`testovi.png`) i log testova (`test-log.txt`).
