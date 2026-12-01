# FP ispitni projekat — Arena (dizajn)

Datum: 1. 12. 2026. Status: čeka odobrenje.

## Šta pravimo i zašto

ECS engine u JavaScript-u u funkcionalnom stilu i igra na njemu: arena odozgo u kojoj igrač gađa talase protivnika. Dve stvari je izdvajaju:

- **Premotavanje vremena** (taster R) — moguće je zato što je svako stanje igre nova, nepromenjena vrednost.
- **Autopilot** (taster P) — AI preuzima igrača. Tastatura i AI daju isti oblik komandi, pa ostatak igre ne zna ko upravlja.

Poeni se dobijaju na odbrani: izmena uživo i teorijska pitanja. Zato je glavni kriterijum da se svaki deo može objasniti i promeniti za nekoliko minuta.

## Ciljevi

- Ispuniti specifikaciju: sistem ulaza, sistem iscrtavanja, najmanje 3 sopstvena sistema; vidljivi kompozicija, imutabilnost, funkcije višeg reda, `map` / `filter` / `reduce`.
- Jedan HTML fajl, oko 420 linija, bez biblioteka i bez spoljnih fajlova.
- Isti stil kao profesorov primer (`Vezbe9(FlappyBird).html`): komponente su fabrike, entitet je običan objekat, sistemi su čiste funkcije.

## Šta ne pravimo

- Slike, zvuk, meni, nivoi, čuvanje rezultata.
- AI koji uči (neuronske mreže, evolucija).
- Klase, `this`, izmena objekata u mestu u logici igre.

## Šta bi bio neuspeh

- Kod koji radi, ali ga autor ne ume da objasni liniju po liniju.
- Izmena na odbrani koja traži diranje više od jednog sistema.

## Razmatrani pristupi

1. **Arena sa premotavanjem i autopilotom — izabrano.** Najbolje pokazuje imutabilnost, a dodaci su mali (premotavanje ~10 linija, autopilot ~20).
2. Igra memorije — najmanje koda, ali slabo upečatljiva i teško je naći tri prava sistema.
3. Odbrana kula — izgleda najozbiljnije, ali ~450 linija i teška izmena uživo.
4. AI koji uči — odbačeno: stotine linija koje je teško odbraniti.

## Kako izgleda

```
+--------------------------------------------------------------+
| Poeni: 120    Talas: 3    Život: ###--        [AUTOPILOT]    |
|                                                              |
|        (E)                                   (E)             |
|                    .                                         |
|                  .                                           |
|              (I)--->  nišan prati miš                        |
|                                    (e) kruži i gađa          |
|   (E) juri                                                   |
|                                                              |
| WASD kretanje · miš nišan i pucanje · R premotaj · P autopilot|
+--------------------------------------------------------------+
```

Platno 800×600. Entiteti su jednostavni oblici u boji (vidi „Izgled: dve teme”); tipovi protivnika se razlikuju bojom. Kraj igre: tekst „Kraj — Enter za novu igru” (i tada R može da vrati unazad).

## Izgled: dve teme

Igra ima dve teme, **Neon** i **Retro**, koje se menjaju tasterom T (uzor: `mockup-izgled.html`, varijante A i C).

- Tema je podatak: `TEME = { neon: {...}, retro: {...} }`. Svaka sadrži boje (pozadina, mreža, igrač, tri tipa protivnika, metak, čestice), jačinu sjaja, da li meci ostavljaju trag i funkciju `oblik(ctx, x, y, r)` — krug za Neon, kvadrat za Retro.
- `renderSystem(svet, tema)` nema nijedno `if (tema === ...)`; sve čita iz teme. Nova tema je nov objekat u `TEME`.
- Traka sa podacima (poeni, talas, život, oznaka AUTOPILOT, tasteri) je HTML oko platna; tema joj menja CSS klasu. Retro dodaje linije starog monitora preko platna (CSS).
- Izabrana tema **nije** deo `svet`-a, nego stoji pored njega kao stanje prikaza. Zato premotavanje ne vraća temu.
- Čestice pri pogotku su entiteti (`Position`, `Velocity`, `Lifetime`, `Look`), koje stvara `collisionSystem`, a pomeraju i brišu postojeći sistemi.
- Svaki protivnik ima malu traku života iznad sebe. Dok traje premotavanje, slika dobija plavičast ton i oznaku „⏪”.

Cena: oko 70 linija (crtanje, dve teme, CSS), pa je ukupno oko 420 linija.

## Stanje igre

Celo stanje je jedna vrednost, `svet`:

```js
{ entiteti: [...], frejm: 0, poeni: 0, talas: 0, seme: 12345, status: "igra", komande: {...} }
```

Jedna vrednost je uslov za premotavanje: istorija je niz svetova.

## Komponente

`Position(x, y)`, `Velocity(dx, dy)`, `Collider(r)`, `Health(hp)`, `Weapon(pauza, spremno)`, `Lifetime(frejmova)`, `Brain(strategija)`, oznake `Player()`, `Enemy(tip)`, `Bullet(vlasnik)` i `Particle()`. Boje nisu u komponentama: crtanje ih uzima iz teme prema oznaci i tipu.

Entitet: `createEntity(id, {...komponente})`, kao u primeru.

## Sistemi

Svaki sistem je čista funkcija `svet => svet`. Redosled u jednom frejmu:

| # | Sistem | Šta radi | Šta pokazuje |
|---|---|---|---|
| 1 | `inputSystem` (obavezan) | komande → brzina igrača i novi metak | ulaz kao podatak |
| 2 | `brainSystem` (sopstveni) | svaki protivnik poziva svoju strategiju | funkcije višeg reda |
| 3 | `movementSystem` (sopstveni) | pozicija += brzina, ostanak u areni | `map` |
| 4 | `collisionSystem` (sopstveni) | meci ↔ mete, protivnik ↔ igrač, skida život | `reduce` |
| 5 | `cleanupSystem` (sopstveni) | uklanja mrtve i istekle, sabira poene | `filter`, `reduce` |
| 6 | `waveSystem` (sopstveni) | kad nema protivnika, stvara sledeći talas | čista nasumičnost |
| 7 | `renderSystem` (obavezan) | crta — jedini sistem sa sporednim efektom | `forEach` |

Korak igre: `const korak = pipe(inputSystem, brainSystem, movementSystem, collisionSystem, cleanupSystem, waveSystem)`, gde je `pipe` napravljen preko `reduce` (kompozicija funkcija).

Pomoćna funkcija višeg reda `naEntitetima(f)` pretvara funkciju `entitet => entitet` u sistem `svet => svet`, pa se ne ponavlja `{...svet, entiteti: svet.entiteti.map(...)}`.

## Ulaz i autopilot

- Osluškivači događaja samo upisuju sirovo stanje tastera i miša u jedan objekat. To je jedina nečista ivica pored crtanja.
- `komandeSaTastature(sirovo) => {dx, dy, puca, ciljX, ciljY}` — čista.
- `komandeAutopilota(svet) => {…isti oblik…}` — čista: nišani najbližeg protivnika, udaljava se kad je protivnik blizu.
- Petlja bira izvor komandi i stavlja ga u `svet.komande`; `inputSystem` ne zna odakle su.

## AI protivnika

Strategija je funkcija `(protivnik, svet) => {dx, dy, puca}` smeštena u komponentu `Brain`.

- `juri` — pravo ka igraču.
- `kruzi` — drži rastojanje, kreće se u krug i gađa.
- `beziKadJeRanjen(strategija)` — funkcija višeg reda: vraća novu strategiju koja beži ispod određenog života, a inače radi isto što i prosleđena.

Tri tipa protivnika: `juri`, `kruzi`, `beziKadJeRanjen(juri)`.

## Nasumičnost bez sporednih efekata

`Math.random()` je nečista. Umesto nje, `svet.seme` i funkcija `sledeci(seme) => [broj, novoSeme]` (linearni kongruentni generator, 3 linije). `waveSystem` troši seme i vraća novo u svetu.

## Petlja i premotavanje

```js
let svet = pocetniSvet(), istorija = []
const petlja = () => {
  if (sirovo.premotaj && istorija.length) { svet = istorija.at(-1); istorija = istorija.slice(0, -1) }
  else if (svet.status === "igra") { istorija = [...istorija, svet].slice(-600); svet = korak({...svet, komande: izaberiKomande(svet)}) }
  renderSystem(svet); requestAnimationFrame(petlja)
}
```

Istorija čuva poslednjih 600 frejmova (oko 10 sekundi). `let svet` i `let istorija` su jedina dva mesta gde se nešto ponovo dodeljuje.

## Pripremljene izmene za odbranu

Dizajn je uspešan ako svaka od ovih izmena dira jedno mesto:

- novi tip protivnika → nova strategija + red u `waveSystem`;
- brže / jače oružje → brojevi u `Weapon`;
- paket života koji se skuplja → nova komponenta + grana u `collisionSystem`;
- poeni po tipu protivnika → `cleanupSystem`;
- duže premotavanje → broj 600;
- treća tema ili druga boja → objekat u `TEME`;
- nov sistem (npr. trenje) → nova funkcija + jedno ime u `pipe`.

## Ostavljeno onome ko piše kod

Tačni brojevi (brzine, život, pauza oružja, veličina talasa), boje, izgled trake sa podacima, redosled funkcija u fajlu.

## Gde ide

`funkcionalno programiranjee/FP/Projekat/Arena.html` (pred predaju preimenovati po pravilu roka).
