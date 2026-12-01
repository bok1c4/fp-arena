# Arena — plan izrade

> **Za agente:** OBAVEZNA POD-VEŠTINA: superpowers:subagent-driven-development (ili superpowers:executing-plans) za izvršavanje zadatak po zadatak. Koraci imaju kućice (`- [ ]`).

**Cilj:** ECS engine u funkcionalnom JavaScript-u i igra „Arena” na njemu, u jednom HTML fajlu, spremna za odbranu i za objavu na `bok1c4.com/arena`.

**Arhitektura:** Celo stanje igre je jedna imutabilna vrednost `svet`; sistemi su čiste funkcije `svet => svet` spojene sa `pipe`. Oko toga je tanka nečista ljuska: osluškivači tastature i miša, crtanje i `requestAnimationFrame`. Jedan korak ljuske je takođe čista funkcija `okvir(stanje, sirovo)`, pa se i premotavanje testira.

**Stack:** HTML, CSS, JavaScript u jednom `<script>` elementu, `<canvas>` 2D. Bez biblioteka, bez builda.

**Spec:** `funkcionalno programiranjee/FP/Projekat/DIZAJN.md` (izgled: `mockup-izgled.html`, varijante A i C). Zahtevi predmeta: `_teams/Funkcionalno programiranje/Deljeni dokumenti/General/Specifikacije Novembarski rok.txt`.

## Opšta ograničenja

- Sve je u `funkcionalno programiranjee/FP/Projekat/Arena.html`; nijedan spoljni fajl, nijedna biblioteka, samo relativne putanje.
- Bez `class`, bez `this`. U logici igre bez izmene u mestu: bez `push`, `splice`, `sort` na postojećem nizu, bez dodele svojstvu postojećeg objekta. Novi objekti preko `{...}` i `[...]`.
- Dozvoljena nečista mesta, i samo ona: objekat `sirovo` koji pune osluškivači, `let stanje` u ljusci, `renderSystem`, `requestAnimationFrame`.
- Bez `Math.random()` i `Date.now()` u logici; nasumičnost samo preko `svet.seme`.
- Konvencije profesorovog primera (`Vezbe9(FlappyBird).html`): komponente su fabrike sa velikim slovom, entitet je običan objekat, `createEntity(id, komponente)`.
- Imena: komponente i sistemi na engleskom (`Position`, `movementSystem`), ostalo na srpskom bez dijakritika u kodu.
- Platno 800×600. Ciljna veličina fajla oko 420 linija; preko 480 znači da nešto treba uprostiti.
- Arhiva nije git repo: nema commit koraka. Zadatak je gotov kad stranica sa testovima pokaže da sve prolazi.
- Poslednja linija skripte: `if (!window.TESTIRANJE) pokreni();`

## Kako se pokreću testovi

Iz korena arhive: `python -m http.server 8765`, pa otvoriti
`http://localhost:8765/funkcionalno%20programiranjee/FP/Projekat/test.html`.
Stranica ispisuje `SVE PROLAZI (N)` ili spisak testova koji padaju. (Mora preko http; `fetch` ne radi sa `file://`.)

## Na šta pregled posebno pazi

Slučajevi koje dizajn ne pominje, a korisnik će na njih naići. Svaki ima test u zadatku koji je naveden.

1. Kursor tačno na igraču ili protivnik tačno na igraču: smer je nula-vektor, ne sme nastati `NaN` (Zadatak 1, `smer`).
2. Premotavanje sa praznom istorijom i premotavanje posle kraja igre: prvo ne radi ništa, drugo vraća igru u status `"igra"` (Zadatak 6).
3. Autopilot kad nema nijednog protivnika: komande bez `NaN`, ne puca (Zadatak 5).
4. Novi talas ne sme da stvori protivnika na igraču: svi nastaju na ivici arene (Zadatak 4).
5. Prozor izgubi fokus dok je taster pritisnut: taster ne sme ostati „zaglavljen” (Zadatak 6, `blur` briše `sirovo.tasteri`).

---

### Zadatak 1: Skelet, jezgro engine-a i testovi

**Fajlovi:**
- Napraviti: `funkcionalno programiranjee/FP/Projekat/Arena.html`
- Napraviti: `funkcionalno programiranjee/FP/Projekat/test.html`

**Interfejsi — proizvodi:**
- `SIRINA = 800`, `VISINA = 600`
- Komponente: `Position(x, y) → {x, y}`, `Velocity(dx, dy) → {dx, dy}`, `Collider(r) → {r}`, `Health(hp, max = hp) → {hp, max}`, `Weapon(pauza, spremno = 0) → {pauza, spremno}`, `Lifetime(preostalo, ukupno = preostalo) → {preostalo, ukupno}`, `Brain(strategija) → {strategija}`, `Player() → {}`, `Enemy(tip) → {tip}`, `Bullet(vlasnik) → {vlasnik}` (`"igrac"` ili `"protivnik"`), `Particle() → {}`
- `createEntity(id, komponente) → {id, ...komponente}`
- `pipe(...funkcije) → x => rezultat` (preko `reduce`)
- `naEntitetima(f) → svet => svet`, gde je `f(entitet, svet) → entitet`
- `sledeci(seme) → [broj, novoSeme]`: `novoSeme = (seme * 1664525 + 1013904223) % 4294967296`, `broj = novoSeme / 4294967296`
- `smer(odX, odY, doX, doY) → {x, y}` jedinični vektor; `{x: 0, y: 0}` kad su tačke iste
- `rastojanje2(a, b) → broj`, kvadrat rastojanja dve `Position` vrednosti
- `pocetniSvet(seme = 1) → svet`: `{entiteti: [igrac], frejm: 0, poeni: 0, talas: 0, seme, status: "igra", komande: {dx: 0, dy: 0, puca: false, ciljX: 400, ciljY: 300}, sledeciId: 2}`; igrač: `id 1`, `Position(400, 300)`, `Velocity(0, 0)`, `Collider(14)`, `Health(5)`, `Weapon(10)`, `Player()`

- [ ] **Korak 1: `test.html` — pokretač testova**

```html
<!doctype html><meta charset="utf-8"><title>Arena — testovi</title><pre id="izlaz">…</pre>
<script>
window.TESTIRANJE = true;
const testovi = [];
const test = (ime, f) => testovi.push([ime, f]);
const jednako = (a, b, poruka = "") => { if (JSON.stringify(a) !== JSON.stringify(b)) throw new Error(`${poruka} očekivano ${JSON.stringify(b)}, dobijeno ${JSON.stringify(a)}`); };
const tacno = (uslov, poruka = "uslov nije ispunjen") => { if (!uslov) throw new Error(poruka); };
const pribliz = (a, b, eps = 1e-6) => tacno(Math.abs(a - b) < eps, `očekivano ≈${b}, dobijeno ${a}`);
const IMENA = "__IMENA__";   // spisak imena koja testovi koriste, dopunjava se po zadacima
fetch("Arena.html").then(r => r.text()).then(html => {
  const kod = html.match(/<script>([\s\S]*)<\/script>/)[1];
  const A = new Function(`${kod}; return {${IMENA}};`)();
  definisiTestove(A);
  const pali = testovi.flatMap(([ime, f]) => { try { f(); return []; } catch (e) { return [`PADA: ${ime} — ${e.message}`]; } });
  document.getElementById("izlaz").textContent = pali.length ? pali.join("\n") : `SVE PROLAZI (${testovi.length})`;
}).catch(e => { document.getElementById("izlaz").textContent = "GREŠKA: " + e.message; });
const definisiTestove = (A) => { /* testovi po zadacima */ };
</script>
```

- [ ] **Korak 2: testovi jezgra (u `definisiTestove`)**

```js
test("pipe primenjuje sleva nadesno", () => jednako(A.pipe(x => x + 1, x => x * 2)(3), 8));
test("pipe bez funkcija vraća ulaz", () => jednako(A.pipe()(5), 5));
test("sledeci je deterministican", () => { jednako(A.sledeci(1), A.sledeci(1)); jednako(A.sledeci(1)[1], 1015568748); });
test("sledeci daje broj u [0, 1)", () => { const [b] = A.sledeci(42); tacno(b >= 0 && b < 1); });
test("smer je jedinicni", () => { const s = A.smer(0, 0, 3, 4); pribliz(s.x, 0.6); pribliz(s.y, 0.8); });
test("smer iste tacke je nula, bez NaN", () => jednako(A.smer(5, 5, 5, 5), {x: 0, y: 0}));
test("rastojanje2", () => jednako(A.rastojanje2({x: 0, y: 0}, {x: 3, y: 4}), 25));
test("naEntitetima ne menja ulaz", () => {
  const svet = A.pocetniSvet(); const kopija = JSON.stringify(svet);
  const novi = A.naEntitetima(e => ({...e, Position: A.Position(1, 2)}))(svet);
  jednako(JSON.stringify(svet), kopija); jednako(novi.entiteti[0].Position, {x: 1, y: 2}); tacno(novi !== svet);
});
test("pocetniSvet ima jednog igraca u centru", () => {
  const s = A.pocetniSvet(7); jednako(s.entiteti.length, 1); tacno(!!s.entiteti[0].Player);
  jednako(s.entiteti[0].Position, {x: 400, y: 300}); jednako(s.seme, 7); jednako(s.status, "igra");
});
```

- [ ] **Korak 3: pokrenuti testove** — očekivano: `GREŠKA` (nema `Arena.html`).
- [ ] **Korak 4: `Arena.html` — skelet i jezgro.** HTML: omotač `<div id="igra" class="neon">` sa trakom `#hud` (elementi `#poeni`, `#talas`, `#zivot` kao traka, `#oznaka`), `<canvas id="platno" width="800" height="600">`, red sa tasterima, link „← Projekti” (`href="/"`). CSS za klase `.neon` i `.retro` po uzoru na `mockup-izgled.html` (A i C). U skripti: sve iz „Interfejsi — proizvodi”, zatim prazna `const pokreni = () => {};` i poslednja linija iz Opštih ograničenja.
- [ ] **Korak 5: pokrenuti testove** — očekivano: `SVE PROLAZI (9)`.

---

### Zadatak 2: Ulaz, oružje i kretanje

**Fajlovi:** menjati `Arena.html`, `test.html`.

**Interfejsi — koristi:** sve iz Zadatka 1.
**Interfejsi — proizvodi:**
- `sirovo`: `{tasteri: {}, misX: 400, misY: 300, misDole: false}` (ključevi u `tasteri` su `KeyboardEvent.code`)
- `komandeSaTastature(sirovo) → {dx, dy, puca, ciljX, ciljY}`: `dx`, `dy` iz W/A/S/D i strelica u skupu −1, 0, 1; `puca = misDole || tasteri.Space`
- `inputSystem(svet) → svet`: igraču postavlja `Velocity` = normalizovan `(dx, dy)` × 4; ako `komande.puca` i `svet.frejm >= Weapon.spremno`, dodaje metak i postavlja `spremno = frejm + pauza`
- Metak: `Position` = igrač + smer × (14 + 4), `Velocity` = smer × 9, `Collider(4)`, `Lifetime(70)`, `Bullet("igrac")`; `id = svet.sledeciId`, a `sledeciId` raste za 1. Ako je smer nula-vektor, metak se ne stvara.
- `movementSystem(svet) → svet`: svakom entitetu sa `Position` i `Velocity` sabira brzinu; entitete sa `Player` ili `Enemy` zadržava unutar `[r, 800 − r] × [r, 600 − r]`

- [ ] **Korak 1: testovi**

```js
const saKomandama = (k) => ({...A.pocetniSvet(), komande: {dx: 0, dy: 0, puca: false, ciljX: 400, ciljY: 300, ...k}});
const igrac = (s) => s.entiteti.find(e => e.Player);
test("tastatura: W i D", () => { const k = A.komandeSaTastature({tasteri: {KeyW: true, KeyD: true}, misX: 10, misY: 20, misDole: true}); jednako(k, {dx: 1, dy: -1, puca: true, ciljX: 10, ciljY: 20}); });
test("tastatura: suprotni tasteri se ponistavaju", () => jednako(A.komandeSaTastature({tasteri: {KeyA: true, KeyD: true}, misX: 0, misY: 0, misDole: false}).dx, 0));
test("ulaz: dijagonala nije brza", () => { const v = igrac(A.inputSystem(saKomandama({dx: 1, dy: 1}))).Velocity; pribliz(Math.hypot(v.dx, v.dy), 4); });
test("ulaz: mirovanje", () => jednako(igrac(A.inputSystem(saKomandama({}))).Velocity, {dx: 0, dy: 0}));
test("ulaz: pucanje stvara metak ka cilju", () => {
  const s = A.inputSystem(saKomandama({puca: true, ciljX: 500, ciljY: 300})); const m = s.entiteti.find(e => e.Bullet);
  jednako(m.Velocity, {dx: 9, dy: 0}); jednako(m.Position, {x: 418, y: 300}); jednako(m.Bullet.vlasnik, "igrac");
  jednako(igrac(s).Weapon.spremno, 10); jednako(s.sledeciId, 3); jednako(m.id, 2);
});
test("ulaz: pauza oruzja", () => { const s1 = A.inputSystem(saKomandama({puca: true, ciljX: 500})); const s2 = A.inputSystem(s1); jednako(s2.entiteti.filter(e => e.Bullet).length, 1); });
test("ulaz: kursor na igracu ne stvara metak", () => jednako(A.inputSystem(saKomandama({puca: true})).entiteti.length, 1));
test("kretanje sabira brzinu", () => { const s = A.pocetniSvet(); const t = {...s, entiteti: [{...s.entiteti[0], Velocity: A.Velocity(3, -2)}]}; jednako(igrac(A.movementSystem(t)).Position, {x: 403, y: 298}); });
test("kretanje: igrac ostaje u areni", () => { const s = A.pocetniSvet(); const t = {...s, entiteti: [{...s.entiteti[0], Position: A.Position(799, 2), Velocity: A.Velocity(50, -50)}]}; jednako(igrac(A.movementSystem(t)).Position, {x: 786, y: 14}); });
test("kretanje: metak sme van arene", () => { const s = A.pocetniSvet(); const m = A.createEntity(9, {Position: A.Position(799, 5), Velocity: A.Velocity(9, 0), Collider: A.Collider(4), Bullet: A.Bullet("igrac")}); jednako(A.movementSystem({...s, entiteti: [m]}).entiteti[0].Position.x, 808); });
```

- [ ] **Korak 2: pokrenuti** — očekivano: novi testovi padaju („nije funkcija”).
- [ ] **Korak 3: napisati `sirovo`, `komandeSaTastature`, `inputSystem`, `movementSystem`.** `movementSystem` je `naEntitetima(...)`.
- [ ] **Korak 4: pokrenuti** — očekivano: `SVE PROLAZI (19)`.

---

### Zadatak 3: Sudari, čišćenje, poeni i čestice

**Fajlovi:** menjati `Arena.html`, `test.html`.

**Interfejsi — proizvodi:**
- `sudaraju(a, b) → bool`: `rastojanje2(a.Position, b.Position) < (a.Collider.r + b.Collider.r) ** 2`
- `collisionSystem(svet) → svet`:
  - metak igrača koji dodiruje protivnika: protivniku `hp − 1`, metak dobija `Lifetime.preostalo = 0`;
  - metak protivnika koji dodiruje igrača: igraču `hp − 1`, metak `preostalo = 0`;
  - protivnik koji dodiruje igrača: igraču `hp − 1`, protivniku `hp = 0`;
  - za svaki pogođen entitet dodaje 10 čestica na njegovoj poziciji: ugao `2π·i/10`, brzina `(cos, sin) × (1 + 2·broj)` gde je `broj` iz `sledeci`, `Lifetime(25)`, `Particle()`, bez `Collider`.
  - Šteta po entitetu se sabira sa `reduce`.
- `POENI = {juri: 10, kruzi: 20, plasljiv: 15}`
- `cleanupSystem(svet) → svet`: smanjuje `Lifetime.preostalo` za 1; uklanja entitete sa `preostalo <= 0` i sa `Health.hp <= 0` (osim igrača); `poeni += ` zbir `POENI[tip]` uklonjenih protivnika (`reduce`); ako igrač ima `hp <= 0`, `status = "kraj"`.

- [ ] **Korak 1: testovi**

```js
const protivnik = (id, x, y, tip = "juri", hp = 2) => A.createEntity(id, {Position: A.Position(x, y), Velocity: A.Velocity(0, 0), Collider: A.Collider(14), Health: A.Health(hp), Enemy: A.Enemy(tip)});
const metak = (id, x, y, vlasnik = "igrac") => A.createEntity(id, {Position: A.Position(x, y), Velocity: A.Velocity(0, 0), Collider: A.Collider(4), Lifetime: A.Lifetime(70), Bullet: A.Bullet(vlasnik)});
const sa = (...dodatni) => { const s = A.pocetniSvet(); return {...s, entiteti: [...s.entiteti, ...dodatni], sledeciId: 100}; };
test("sudaraju: dodir i razmak", () => { tacno(A.sudaraju(protivnik(2, 0, 0), metak(3, 17, 0))); tacno(!A.sudaraju(protivnik(2, 0, 0), metak(3, 18, 0))); });
test("sudar: metak igraca skida zivot protivniku", () => { const s = A.collisionSystem(sa(protivnik(2, 100, 100), metak(3, 100, 100))); jednako(s.entiteti.find(e => e.id === 2).Health.hp, 1); jednako(s.entiteti.find(e => e.id === 3).Lifetime.preostalo, 0); jednako(s.entiteti.filter(e => e.Particle).length, 10); });
test("sudar: dva metka, dve stete", () => jednako(A.collisionSystem(sa(protivnik(2, 100, 100), metak(3, 100, 100), metak(4, 102, 100))).entiteti.find(e => e.id === 2).Health.hp, 0));
test("sudar: metak igraca ne pogadja igraca", () => jednako(igrac(A.collisionSystem(sa(metak(3, 400, 300)))).Health.hp, 5));
test("sudar: metak protivnika pogadja igraca", () => jednako(igrac(A.collisionSystem(sa(metak(3, 400, 300, "protivnik")))).Health.hp, 4));
test("sudar: dodir sa protivnikom", () => { const s = A.collisionSystem(sa(protivnik(2, 405, 300))); jednako(igrac(s).Health.hp, 4); jednako(s.entiteti.find(e => e.id === 2).Health.hp, 0); });
test("sudar: bez dodira nista se ne menja", () => { const s = sa(protivnik(2, 100, 100)); jednako(A.collisionSystem(s).entiteti, s.entiteti); });
test("ciscenje: mrtav protivnik donosi poene", () => { const s = A.cleanupSystem(sa(protivnik(2, 1, 1, "kruzi", 0), protivnik(3, 9, 9, "juri", 1))); jednako(s.poeni, 20); jednako(s.entiteti.filter(e => e.Enemy).length, 1); });
test("ciscenje: istekao metak nestaje", () => { const m = {...metak(3, 1, 1), Lifetime: A.Lifetime(1, 70)}; jednako(A.cleanupSystem(sa(m)).entiteti.length, 1); });
test("ciscenje: trajanje se smanjuje", () => jednako(A.cleanupSystem(sa(metak(3, 1, 1))).entiteti[1].Lifetime.preostalo, 69));
test("ciscenje: mrtav igrac znaci kraj, igrac ostaje", () => { const s0 = A.pocetniSvet(); const s = A.cleanupSystem({...s0, entiteti: [{...s0.entiteti[0], Health: A.Health(0, 5)}]}); jednako(s.status, "kraj"); jednako(s.entiteti.length, 1); });
```

- [ ] **Korak 2: pokrenuti** — očekivano: novi testovi padaju.
- [ ] **Korak 3: napisati `sudaraju`, `collisionSystem`, `POENI`, `cleanupSystem`.**
- [ ] **Korak 4: pokrenuti** — očekivano: `SVE PROLAZI (30)`.

---

### Zadatak 4: AI protivnika i talasi

**Fajlovi:** menjati `Arena.html`, `test.html`.

**Interfejsi — proizvodi:**
- Strategija: `(protivnik, svet) → {dx, dy, puca}` (`dx`, `dy` su gotova brzina u px/frejm)
- `juri`: smer ka igraču × 1.6, `puca: false`
- `kruzi`: `u` = smer ka igraču, `d` = rastojanje; brzina = normalizovan `(−u.y + u.x·k, u.x + u.y·k)` × 2, gde je `k = (d − 220) / 100`; `puca: true`
- `beziKadJeRanjen(strategija, prag = 0.4) → strategija`: kad je `hp / max < prag` vraća smer **od** igrača × 1.8, `puca: false`; inače rezultat prosleđene strategije
- `TIPOVI = {juri: {r: 14, hp: 2, mozak: juri}, kruzi: {r: 11, hp: 1, mozak: kruzi, pauza: 90}, plasljiv: {r: 12, hp: 3, mozak: beziKadJeRanjen(juri)}}`
- `noviProtivnik(id, tip, x, y) → entitet` (sa `Brain`, i `Weapon(pauza, pauza)` ako tip ima `pauza`)
- `brainSystem(svet) → svet`: svakom entitetu sa `Brain` postavlja `Velocity` iz strategije; ako strategija kaže `puca`, entitet ima `Weapon` i `frejm >= spremno`, dodaje metak `Bullet("protivnik")` ka igraču brzinom 4 (`Collider(4)`, `Lifetime(150)`) i pomera `spremno`. Bez igrača ne radi ništa.
- `waveSystem(svet) → svet`: ako je `status === "igra"` i nema nijednog `Enemy`, `talas + 1` i stvara `2 + talas` (novi broj talasa) protivnika. Za svakog troši tri broja iz `sledeci`: tip (`< 0.5` juri, `< 0.8` kruzi, inače plasljiv), ivica (0–3: gore, desno, dole, levo), položaj duž ivice. Novo `seme` i `sledeciId` idu u svet.

- [ ] **Korak 1: testovi**

```js
test("juri ide ka igracu", () => { const r = A.juri(protivnik(2, 100, 300), A.pocetniSvet()); pribliz(r.dx, 1.6); pribliz(r.dy, 0); });
test("juri na igracu: bez NaN", () => jednako(A.juri(protivnik(2, 400, 300), A.pocetniSvet()), {dx: 0, dy: 0, puca: false}));
test("kruzi na zeljenom rastojanju ide po tangenti", () => { const r = A.kruzi(protivnik(2, 180, 300), A.pocetniSvet()); pribliz(r.dx, 0); pribliz(Math.abs(r.dy), 2); tacno(r.puca); });
test("kruzi predaleko: prilazi", () => tacno(A.kruzi(protivnik(2, 0, 300), A.pocetniSvet()).dx > 0));
test("beziKadJeRanjen: zdrav radi kao obmotana strategija", () => jednako(A.beziKadJeRanjen(A.juri)(protivnik(2, 100, 300, "plasljiv", 3), A.pocetniSvet()), A.juri(protivnik(2, 100, 300), A.pocetniSvet())));
test("beziKadJeRanjen: ranjen bezi", () => { const e = {...protivnik(2, 100, 300), Health: A.Health(1, 3)}; pribliz(A.beziKadJeRanjen(A.juri)(e, A.pocetniSvet()).dx, -1.8); });
test("mozak postavlja brzinu", () => { const s = A.brainSystem(sa(A.noviProtivnik(2, "juri", 100, 300))); pribliz(s.entiteti[1].Velocity.dx, 1.6); });
test("mozak: kruzi puca tek posle pauze", () => {
  const s = sa(A.noviProtivnik(2, "kruzi", 180, 300));
  jednako(A.brainSystem(s).entiteti.filter(e => e.Bullet).length, 0);
  const posle = A.brainSystem({...s, frejm: 90}); const m = posle.entiteti.find(e => e.Bullet);
  jednako(m.Bullet.vlasnik, "protivnik"); pribliz(m.Velocity.dx, 4); jednako(posle.entiteti[1].Weapon.spremno, 180);
});
test("talas: prvi talas ima 3 protivnika na ivici", () => {
  const s = A.waveSystem(A.pocetniSvet(5)); const p = s.entiteti.filter(e => e.Enemy);
  jednako(s.talas, 1); jednako(p.length, 3); tacno(s.seme !== 5); jednako(s.sledeciId, 5);
  tacno(p.every(e => [0, 800].includes(e.Position.x) || [0, 600].includes(e.Position.y)), "nije na ivici");
});
test("talas: isto seme, isti talas", () => jednako(JSON.stringify(A.waveSystem(A.pocetniSvet(5))), JSON.stringify(A.waveSystem(A.pocetniSvet(5)))));
test("talas: dok ima protivnika, nista", () => { const s = sa(protivnik(2, 1, 1)); tacno(A.waveSystem(s) === s); });
test("talas: posle kraja igre, nista", () => { const s = {...A.pocetniSvet(), status: "kraj"}; tacno(A.waveSystem(s) === s); });
```

- [ ] **Korak 2: pokrenuti** — očekivano: novi testovi padaju.
- [ ] **Korak 3: napisati strategije, `TIPOVI`, `noviProtivnik`, `brainSystem`, `waveSystem`.**
- [ ] **Korak 4: definisati korak igre:** `const korak = pipe(inputSystem, brainSystem, movementSystem, collisionSystem, cleanupSystem, waveSystem, svet => ({...svet, frejm: svet.frejm + 1}));` i test:

```js
test("korak: 300 frejmova bez NaN i bez izmene ulaza", () => {
  const pocetak = A.pocetniSvet(3); const kopija = JSON.stringify(pocetak);
  const kraj = Array.from({length: 300}).reduce((s) => A.korak({...s, komande: {dx: 1, dy: 0, puca: true, ciljX: 0, ciljY: 0}}), pocetak);
  jednako(JSON.stringify(pocetak), kopija); jednako(kraj.frejm, 300);
  tacno(kraj.entiteti.every(e => Number.isFinite(e.Position.x) && Number.isFinite(e.Position.y)), "NaN u poziciji");
});
```

- [ ] **Korak 5: pokrenuti** — očekivano: `SVE PROLAZI (43)`.

---

### Zadatak 5: Autopilot

**Fajlovi:** menjati `Arena.html`, `test.html`.

**Interfejsi — proizvodi:**
- `komandeAutopilota(svet) → {dx, dy, puca, ciljX, ciljY}`:
  - meta = najbliži `Enemy` (nađen sa `reduce`); `ciljX/Y` = njegova pozicija, `puca: true`. Bez protivnika: cilj je centar arene, `puca: false`.
  - kretanje = zbir `(igrac − p) / rastojanje2` za sve protivnike i protivničke metke bliže od 180 px, plus `(centar − igrac) × 0.00002`; `dx`, `dy` su znak (`Math.sign`) komponenti zbira kad je njihova apsolutna vrednost veća od `0.0005`, inače 0.

- [ ] **Korak 1: testovi**

```js
test("autopilot: nisani najblizeg", () => { const k = A.komandeAutopilota(sa(protivnik(2, 700, 300), protivnik(3, 300, 300))); jednako([k.ciljX, k.ciljY, k.puca], [300, 300, true]); });
test("autopilot: bezi od bliskog protivnika", () => jednako(A.komandeAutopilota(sa(protivnik(2, 340, 300))).dx, 1));
test("autopilot: dalek protivnik ga ne pomera", () => { const k = A.komandeAutopilota(sa(protivnik(2, 50, 300))); jednako([k.dx, k.dy], [0, 0]); });
test("autopilot: bez protivnika, bez NaN, ne puca", () => jednako(A.komandeAutopilota(A.pocetniSvet()), {dx: 0, dy: 0, puca: false, ciljX: 400, ciljY: 300}));
test("autopilot: protivnik tacno na igracu, bez NaN", () => { const k = A.komandeAutopilota(sa(protivnik(2, 400, 300))); tacno([k.dx, k.dy].every(Number.isFinite)); });
test("autopilot: iz ugla se vraca ka centru", () => { const s0 = A.pocetniSvet(); const k = A.komandeAutopilota({...s0, entiteti: [{...s0.entiteti[0], Position: A.Position(20, 20)}]}); jednako([k.dx, k.dy], [1, 1]); });
```

- [ ] **Korak 2: pokrenuti** — očekivano: novi testovi padaju.
- [ ] **Korak 3: napisati `komandeAutopilota`.**
- [ ] **Korak 4: pokrenuti** — očekivano: `SVE PROLAZI (49)`.

---

### Zadatak 6: Ljuska — petlja, premotavanje, teme, crtanje

**Fajlovi:** menjati `Arena.html`, `test.html`.

**Interfejsi — proizvodi:**
- `stanje`: `{svet, istorija: [], autopilot: false, tema: "neon", premotava: false}`; `pocetnoStanje(seme = 1) → stanje`
- `ISTORIJA = 600`
- `okvir(stanje, sirovo) → stanje` (čista):
  - ako `sirovo.tasteri.KeyR` i istorija nije prazna: `svet` = poslednji iz istorije, istorija bez njega, `premotava: true`;
  - inače ako `svet.status === "igra"`: istorija = `[...istorija, svet].slice(-ISTORIJA)`, `svet = korak({...svet, komande})`, gde su komande od autopilota ili tastature; `premotava: false`;
  - inače: samo `premotava: false`.
- `prebaciAutopilot(stanje)`, `sledecaTema(stanje)` (`neon` ↔ `retro`), `novaIgra(stanje)` (novi svet sa semenom `stanje.svet.seme + 1`, prazna istorija; tema i autopilot ostaju) — sve `stanje → stanje`
- `TEME = {neon: {...}, retro: {...}}`: svaka ima `pozadina`, `mreza`, `igrac`, `juri`, `kruzi`, `plasljiv`, `metak`, `cestice` (niz boja), `sjaj` (broj), `trag` (bool), `oblik(ctx, x, y, r)`. Vrednosti preuzeti iz `mockup-izgled.html`, teme A i C.
- `renderSystem(stanje)` (nečista): pozadina i mreža; entiteti po oznakama (`Player`, `Enemy.tip`, `Bullet`, `Particle`) bojama iz teme; traka života iznad protivnika; nišan igrača; providnost čestice `preostalo / ukupno`; plavičast preliv i „⏪” dok `premotava`; tekst kraja igre; upis u `#poeni`, `#talas`, širina `#zivot`, `#oznaka` (vidljiva kad je autopilot), klasa teme na `#igra`. Nijedno `if` po imenu teme.
- `pokreni()` (nečista): `let stanje = pocetnoStanje(1)`; osluškivači `keydown` / `keyup` (pune `sirovo.tasteri`; na `keydown`: `KeyP` → `prebaciAutopilot`, `KeyT` → `sledecaTema`, `Enter` kad je kraj → `novaIgra`; `preventDefault` za `Space` i strelice), `mousemove` / `mousedown` / `mouseup` na platnu (koordinate preko `getBoundingClientRect`), `blur` na prozoru → `sirovo.tasteri = {}` i `misDole = false`; ako `matchMedia("(pointer: coarse)").matches`, uključuje autopilot i prikazuje poruku „Igra se tastaturom i mišem — na telefonu gledaš autopilota”; petlja: `stanje = okvir(stanje, sirovo); renderSystem(stanje); requestAnimationFrame(petlja)`.

- [ ] **Korak 1: testovi**

```js
const mirno = {tasteri: {}, misX: 400, misY: 300, misDole: false};
const nFrejmova = (st, n, sir = mirno) => Array.from({length: n}).reduce((s) => A.okvir(s, sir), st);
test("okvir: napreduje i pamti istoriju", () => { const s = nFrejmova(A.pocetnoStanje(), 3); jednako(s.svet.frejm, 3); jednako(s.istorija.length, 3); tacno(!s.premotava); });
test("okvir: R vraca tacno prethodni svet", () => { const s2 = nFrejmova(A.pocetnoStanje(), 2); const s3 = A.okvir(s2, mirno); const nazad = A.okvir(s3, {...mirno, tasteri: {KeyR: true}}); tacno(nazad.svet === s2.svet, "nije isti objekat"); jednako(nazad.istorija.length, 2); tacno(nazad.premotava); });
test("okvir: R sa praznom istorijom ne radi nista stetno", () => { const s = A.okvir(A.pocetnoStanje(), {...mirno, tasteri: {KeyR: true}}); jednako(s.svet.frejm, 1); });
test("okvir: istorija ima gornju granicu", () => jednako(nFrejmova(A.pocetnoStanje(), 650).istorija.length, 600));
test("okvir: posle kraja igra stoji, R je vraca", () => {
  const s0 = nFrejmova(A.pocetnoStanje(), 5); const kraj = {...s0, svet: {...s0.svet, status: "kraj"}};
  tacno(A.okvir(kraj, mirno).svet === kraj.svet);
  jednako(A.okvir(kraj, {...mirno, tasteri: {KeyR: true}}).svet.status, "igra");
});
test("okvir: autopilot igra sam 600 frejmova i osvaja poene", () => { const s = nFrejmova({...A.pocetnoStanje(2), autopilot: true}, 600); tacno(s.svet.poeni > 0, "autopilot nema poene"); });
test("prekidaci", () => { const s = A.pocetnoStanje(); jednako(A.prebaciAutopilot(s).autopilot, true); jednako(A.sledecaTema(s).tema, "retro"); jednako(A.sledecaTema(A.sledecaTema(s)).tema, "neon"); });
test("novaIgra cuva temu i autopilot", () => { const s = A.novaIgra({...nFrejmova(A.pocetnoStanje(), 10), tema: "retro", autopilot: true}); jednako([s.svet.frejm, s.istorija.length, s.tema, s.autopilot, s.svet.seme], [0, 0, "retro", true, 2]); });
test("teme imaju ista polja", () => jednako(Object.keys(A.TEME.neon).sort(), Object.keys(A.TEME.retro).sort()));
```

- [ ] **Korak 2: pokrenuti** — očekivano: novi testovi padaju.
- [ ] **Korak 3: napisati `pocetnoStanje`, `okvir`, prekidače, `TEME`, `renderSystem`, `pokreni`.**
- [ ] **Korak 4: pokrenuti** — očekivano: `SVE PROLAZI (58)`.
- [ ] **Korak 5: provera u pregledaču** — otvoriti `Arena.html` (preko `http://localhost:8765/...`). Bez grešaka u konzoli. Proveriti redom: WASD pomera; klik puca ka kursoru; protivnici tri boje dolaze sa ivica; pogodak pravi čestice; poeni, talas i život se menjaju u traci; P uključuje oznaku AUTOPILOT i igra ide sama; držanje R vraća unazad uz „⏪”; T menja temu (Retro: kvadrati i linije monitora) bez prekida igre; posle gubitka svih života tekst kraja, Enter počinje novu, R vraća. Napraviti snimak ekrana obe teme.

---

### Zadatak 7: Priprema za odbranu i objavu

**Fajlovi:**
- Napraviti: `funkcionalno programiranjee/FP/Projekat/ODBRANA.md`
- Menjati: `Arena.html` (samo ako provera nađe odstupanje)

- [ ] **Korak 1: provera ograničenja** — u `Arena.html` pretraga ne sme da nađe: `class `, `this.`, `Math.random`, `Date.now`, `.push(`, `.splice(`, `.sort(`; `let ` se javlja samo u `pokreni`. Broj linija ≤ 480.
- [ ] **Korak 2: `ODBRANA.md`** sa tri dela:
  1. Tabela „zahtev iz specifikacije → gde je u kodu” (funkcija i broj linije): sistem ulaza, sistem iscrtavanja, svaki od sopstvenih sistema, kompozicija (`pipe`, `korak`), imutabilnost (`naEntitetima`, `okvir`, istorija), funkcije višeg reda (`pipe`, `naEntitetima`, `beziKadJeRanjen`, `Brain`, `tema.oblik`), `map` / `filter` / `reduce` (po jedno mesto za svaku).
  2. „Moguće izmene na odbrani” iz DIZAJN.md, svaka sa tačnim mestom u kodu i koracima.
  3. Kratki odgovori na teorijska pitanja koja kod izaziva: zašto seme umesto `Math.random`, zašto imutabilnost nije skupa (deljenje nepromenjenih objekata), šta je ovde nečisto i zašto baš to, zašto je strategija funkcija u komponenti.
- [ ] **Korak 3: objava (ne izvršavati bez izričitog odobrenja korisnika)** — u `ODBRANA.md` dodati uputstvo: kopirati `Arena.html` u repo portfolija kao `public/arena/index.html`, objaviti tek posle odbrane; `test.html`, `mockup-izgled.html` i `.md` fajlovi se ne objavljuju.
- [ ] **Korak 4: pokrenuti testove** — očekivano: `SVE PROLAZI (58)`.
