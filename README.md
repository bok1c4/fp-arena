# fp-arena

Top-down arena shooter on a small ECS engine in functional JavaScript: one HTML file, with rewind and replay.

`web` · `JavaScript` `ECS` · [bok1c4.com](https://bok1c4.com/#work)

![Demo](snimci/demo.gif)

Play in the browser: https://bok1c4.github.io/fp-arena/ (or download `Arena.html` and open it).

| Neon | Retro |
| --- | --- |
| ![Neon theme](snimci/neon.jpg) | ![Retro theme](snimci/retro.jpg) |

## What it is

Arena is an exam project for the Functional Programming course (Singidunum University): a small entity-component-system (ECS) engine written in functional-style JavaScript, and a top-down arena shooter built on it. The player fights waves of enemies. The whole game state is one immutable value and every game system is a pure function, so the game can rewind time (hold R), replay any run from its seed, and hand control to an autopilot (P). The whole game is one HTML file, `Arena.html`, with no libraries and no build step. Code identifiers are in Serbian; the interface is in Serbian and English.

## How it works

Everything below is in the single `<script>` element of `Arena.html`.

### Two layers of state

- **The world (`svet`)** is the game itself: the entity list, frame counter (`frejm`), score (`poeni`), wave number (`talas`), random seed (`seme`), status (`"igra"` playing, `"kraj"` game over), the current commands (`komande`) and the next free entity id (`sledeciId`). `pocetniSvet(seme)` builds the first world.
- **The shell state (`stanje`)** wraps the world with things that are not part of the game: the rewind history (`istorija`), autopilot on/off, theme (`tema`), language (`jezik`), the rewind flag (`premotava`), game speed (`brzina`) and the seed shown to the player. `pocetnoStanje(seme)` builds it.

Because theme, language and autopilot live outside the world, rewinding never changes them. A test checks this for the language.

### ECS pieces

- **Components** are factory functions that return plain objects: `Position`, `Velocity`, `Collider`, `Health`, `Weapon`, `Lifetime`, `Brain`, and the tags `Player`, `Enemy(tip)`, `Bullet(vlasnik)`, `Particle`.
- **Entities** are plain objects whose keys are component names, made with `createEntity(id, components)`. A system finds the entities it cares about by checking for a key, e.g. `filter((e) => e.Enemy)`.
- **Systems** are pure functions `world => new world`. `naEntitetima(f)` turns a function on one entity into a system over all entities (`map`).
- **Composition**: `pipe` composes functions left to right with `reduce`. One game step is:

```js
const korak = pipe(inputSystem, brainSystem, movementSystem, collisionSystem,
                   cleanupSystem, waveSystem, (svet) => ({...svet, frejm: svet.frejm + 1}));
```

### The systems, in order

| System | What it does |
| --- | --- |
| `inputSystem` | Turns `svet.komande` into the player's velocity and, if the weapon is ready, a new bullet toward the aim point. |
| `brainSystem` | Calls each entity's `Brain.strategija` to set its velocity; shooters whose weapon is ready fire a bullet at the player. |
| `movementSystem` | Adds velocity to position. Player and enemies are clamped to the 800×600 arena; bullets and particles are not. |
| `collisionSystem` | Circle-vs-circle tests: player bullets vs enemies, enemy bullets vs player, enemies vs player. Builds a list of hits, sums damage per entity with `reduce`, spends bullets, and spawns a burst of `Particle` entities per hit entity. |
| `cleanupSystem` | Counts down `Lifetime`, removes expired and dead entities (never the player), adds score per killed enemy type (`POENI`), sets status to `"kraj"` when the player dies. |
| `waveSystem` | When no enemies are left, spawns the next wave (`2 + wave` enemies) on the arena edge, at least `RAZMAK_TALASA` (150 px) from the player. |
| `renderSystem` | The only impure system. Draws the world on the canvas and updates the HUD. It runs outside `korak`. |

Enemy behaviour is a strategy function `(enemy, world) => {dx, dy, puca}` stored in the `Brain` component. There are two strategies, `juri` (chase) and `kruzi` (circle at about 220 px and shoot), and one higher-order wrapper, `beziKadJeRanjen(strategy)`, which flees when health drops below 40%. The three enemy types in `TIPOVI` are `juri`, `kruzi` and `plasljiv` (= `beziKadJeRanjen(juri)`).

### Input and autopilot

Event listeners only write raw key and mouse state into one object, `sirovo`. Two pure functions turn input into the same command shape `{dx, dy, puca, ciljX, ciljY}`:

- `komandeSaTastature(sirovo)` from the keyboard and mouse;
- `komandeAutopilota(svet)` from the world: it aims ahead of the nearest enemy (target speed × bullet flight time), is pushed away from enemies and enemy bullets closer than 180 px, and is weakly pulled toward the centre.

The rest of the game does not know which one is playing.

### One frame

`pokreni()` sets up listeners and starts a `requestAnimationFrame` loop (`petlja`). The loop runs a fixed number of simulation steps per second and draws once per animation frame:

```mermaid
flowchart TD
  RAF["requestAnimationFrame: petlja"] --> ACC{"enough time for one step?<br/>(1000/60 ms ÷ speed)"}
  ACC -- yes --> OKVIR["okvir(stanje, sirovo)"]
  OKVIR --> R{"R held?"}
  R -- "yes, history not empty" --> POP["world = last world in istorija"]
  R -- "yes, history empty" --> IDLE
  R -- no --> PLAY{"status = igra?"}
  PLAY -- yes --> CMD["komande = autopilot ? komandeAutopilota(svet) : komandeSaTastature(sirovo)"]
  CMD --> KORAK["korak: input → brain → movement → collision → cleanup → wave → frejm+1"]
  KORAK --> HIST["push old world to istorija (keep last 600)"]
  PLAY -- no --> IDLE["world stays"]
  POP --> ACC
  HIST --> ACC
  IDLE --> ACC
  ACC -- no --> RENDER["renderSystem(stanje)"]
  RENDER --> RAF
```

- The simulation runs 60 steps per second (`TRAJANJE_KORAKA`) times the speed factor (0.5× to 8×, keys + and −).
- If more than 250 ms passed since the last step (e.g. the tab was hidden), the loop does not catch up.
- Rewind pops one world per step from `istorija`, which keeps the last `ISTORIJA` = 600 worlds (10 seconds at 1×).

### Randomness

There is no `Math.random`. `sledeci(seme)` is a linear congruential generator that returns `[number in [0, 1), new seed]`. The seed lives in the world, so `waveSystem` and the particle burst in `collisionSystem` take it from the world and put the new seed back. The start seed comes from the address (`Arena.html#4821`) or, if there is none, from the clock (`Date.now`, read once). `promesaj` scrambles the start seed so neighbouring seeds (1, 2, 3…) give different games. N (or Enter after game over) starts a new game with seed + 1.

### Themes and languages

`TEME` (Neon, Retro) and `JEZICI` (`sr`, `en`) are plain data objects with the same keys. `renderSystem` reads `TEME[stanje.tema]` and `JEZICI[stanje.jezik]`; it has no `if` on a theme or language name. A theme even carries its shape function (`oblik`: circle or square). HTML elements that show text carry `data-tekst="key"` and are filled in one line.

### Tests

`test.html` sets `window.TESTIRANJE = true`, fetches `Arena.html`, takes the script with a regex, runs it with `new Function` and gets back the named functions it tests. The flag stops `pokreni()` from starting the game. The 73 tests cover the pure logic: each system, the strategies, the autopilot, `okvir` (history, rewind, the 600-world limit), determinism (same seed, same game, even after rewind and replay) and that systems do not change their input.

### Names in the code

| Serbian | English | Serbian | English |
| --- | --- | --- | --- |
| `svet` | world | `stanje` | shell state |
| `entiteti` | entities | `korak` | one game step |
| `okvir` | one frame of the shell | `istorija` | rewind history |
| `sirovo` | raw input | `komande` | commands |
| `seme`, `sledeci` | seed, next | `talas` | wave |
| `poeni` | score | `frejm` | frame counter |
| `igrac`, `protivnik`, `metak` | player, enemy, bullet | `cestica` | particle |
| `juri`, `kruzi`, `plasljiv` | chases, circles, timid | `beziKadJeRanjen` | flee when wounded |
| `petlja`, `pokreni` | loop, start | `brzina` | speed |

## Design decisions

What the code and the project docs show:

- **Pure systems composed with `pipe`.** Every game system returns a new world and never edits the old one (`{...e, ...}`, `[...list]`). This is what makes rewind a plain list of old worlds. `DIZAJN.md` names rewind as the reason for this choice.
- **World and shell are separate.** Things a player sets (theme, language, autopilot, speed) are outside the world, so rewind and replay do not touch them.
- **Input is data.** Keyboard and autopilot both produce the same command object, and the command is stored in the world before `korak` runs. Systems never read the keyboard.
- **Randomness is a value.** A seeded LCG in the world replaces `Math.random`, so the same seed and commands give the same game. The constants are chosen so all arithmetic stays below 2^53 and is exact in JavaScript numbers (explained in `ODBRANA.md`). The address seed is cut to 1–999999 for the same reason.
- **Entity ids come from the world** (`sledeciId`), not from a global counter, so they are deterministic too.
- **Particles are entities.** `collisionSystem` creates them; the existing movement and cleanup systems move and remove them. The burst uses `reduce`, not `map`, because each random number needs the seed from the one before.
- **Behaviour is a function stored in a component.** `Brain` holds a strategy; `brainSystem` does not know enemy types. New behaviour can be built by wrapping an old one (`beziKadJeRanjen`).
- **Themes and texts are data, not branches.** Adding a theme or language means adding one object with the same keys (tests check the keys match).
- **Fixed-step simulation, separate rendering.** Game logic runs in fixed steps independent of the display refresh rate; drawing happens once per animation frame.
- **Impure code is kept at the edge**: the `sirovo` object, event listeners, two `let` variables in `pokreni`, `requestAnimationFrame`, `renderSystem`, one clock read and one read of `navigator.language`.
- **One file, no libraries, no build.** This was a course requirement (`DIZAJN.md`). `ODBRANA.md` records a 520-line limit for `Arena.html`, set by the author.

Inferred (not stated in the code or docs):

- *Inferred:* tests load the game through `fetch` + regex + `new Function` so that the game can stay one plain HTML file with no module system.
- *Inferred:* bullet ownership is a string field (`Bullet.vlasnik`: `"igrac"` / `"protivnik"`) rather than separate components to keep the component list short.
- *Inferred:* the strategy in `brainSystem` is called up to twice per shooter per step (once to decide whether to shoot, once for velocity); `ODBRANA.md` says this is safe because the strategy is pure, and it looks like a readability choice over speed.

More detail, in Serbian: [`DIZAJN.md`](DIZAJN.md) (design and choices), [`PLAN.md`](PLAN.md) (task-by-task build plan), [`ODBRANA.md`](ODBRANA.md) (code walkthrough, where each requirement lives, prepared changes, known limits). [`PORTFOLIO.md`](PORTFOLIO.md) is an English project summary.

## Running it

**Play:** open `Arena.html` in a browser. No server, install or build is needed. Add `#<seed>` to replay a game, e.g. `Arena.html#4821`. The seed is shown in the bar above the canvas. The start language follows the browser (Serbian for `sr`, `hr`, `bs`; otherwise English). On a device with a coarse (touch) pointer the autopilot turns on and a note says the game needs a keyboard and mouse.

| Key | Action |
| --- | --- |
| W A S D or arrows | move |
| mouse | aim |
| left click or Space | shoot |
| R (hold) | rewind |
| P | autopilot on/off |
| T | theme (Neon / Retro) |
| L, or click `SR` / `EN` | language |
| + and − | faster / slower (0.5× to 8×) |
| N | new game (next seed) |
| Enter | new game after game over |

**Test (Windows):** the repository's script needs Windows PowerShell, Python 3 and Google Chrome:

```bash
powershell -NoProfile -ExecutionPolicy Bypass -File testovi.ps1
```

It starts `python -m http.server` on a free port (from 8766), opens `test.html` in headless Chrome, prints one line per test, saves the output to `snimci/test-log.txt` and a screenshot to `snimci/testovi.png`, and stops the server. Exit code 0 means all tests pass.

**Test (any OS, by hand):** `test.html` fetches `Arena.html`, so it must be served over HTTP, not opened as a file. Serve the folder the same way the script does:

```bash
python3 -m http.server 8766 --bind 127.0.0.1
```

Then open `http://127.0.0.1:8766/test.html`. The first line says `SVE PROLAZI (73)` ("all pass") or `PADA n od 73` ("n of 73 fail").

## Scaling and next steps

These are proposals, not work done. The game today has one player and small waves (`2 + wave` enemies), and nothing in the repository measures performance, so there are no numbers here.

### More entities

| Bottleneck in the code | Proposed step |
| --- | --- |
| `collisionSystem` tests every bullet against every enemy and every enemy against the player: work grows with bullets × enemies. | A uniform grid or spatial hash built once per step, then test only nearby cells. The arena is a fixed 800×600, so a grid fits well. |
| In `collisionSystem`, `potroseni.includes(e.id)` scans the list of spent bullets for each entity, and the damage `reduce` copies the accumulator object on every hit (`{...zbir}`). Both grow quadratically with hits. | Use a `Set` for spent ids and a `Map` (or a local mutable accumulator that never escapes the function) for damage. The system stays pure from the outside. |
| The strategies (`juri`, `kruzi`, `beziKadJeRanjen`) each search the whole entity list for the player (`svet.entiteti.find((x) => x.Player)`), so this runs once or twice per enemy per step; `brainSystem` also uses `strelci.includes(e)` inside a `map`. | Look up the player once per step and pass it in; mark shooters with a `Set` of ids. |
| Every system filters the whole entity list by component key. There is no per-component index. | Keep an index per component (or group entities by component set) in the world, updated when entities are added or removed. |
| Each step copies every moved entity, and the history holds up to 600 whole worlds. Memory and garbage grow with entity count × 600. | Since the game is deterministic, store a full world every N steps plus the commands in between, and rebuild by replaying. Rewind cost then moves from memory to compute. |
| `renderSystem` redraws the background grid and sets `shadowBlur` (Neon) for every shape, and rewrites every HUD text node, on every animation frame. *Inferred* to be the main render cost; not measured. | Draw the grid once to an offscreen canvas; batch shapes by colour; update HUD text only when a value changes. |

### More systems

Adding a system is one function plus one name in `pipe` (`ODBRANA.md` walks through an example). The limits are the fixed order in one list and that each system sees the whole world. Next steps if the list grows: declare which components each system reads and writes, so order and conflicts can be checked; split `Arena.html` into ES modules (it is one file by course rule and has a 520-line cap).

### More players

The code assumes one player in many places: `komande` is one object in the world, `inputSystem` sets the same velocity on every `Player` entity and fires only from the first, strategies and the autopilot chase the first player found, the HUD reads `sa("Player")[0]`, and the game ends when "the" player dies. `collisionSystem` already handles a list of players. Steps:

1. Commands keyed by player id (`komande: {[id]: {...}}`) and `inputSystem` reading each player's own entry.
2. Strategies pick a target (e.g. nearest player) instead of the first one.
3. Game over when all players are dead; HUD per player.
4. Networking: because a step is a pure function of world + commands, lockstep (send only commands, every client runs `korak`) is a natural fit. *Inferred risk:* `ODBRANA.md` notes that same-seed-same-game is only checked in Chrome and other browsers may differ in the last bit of `Math.hypot`, `cos` and `sin`. Cross-browser lockstep would need fixed-point math or a server that owns the world.

### Known limits

- Rewind goes back at most 600 steps (10 seconds at 1× speed).
- Determinism is checked only in Chrome/Chromium (see above).
- One bullet that overlaps two enemies at once damages both.
- The chosen language is not saved between page loads.
- Keyboard and mouse only; on touch devices you watch the autopilot.
- The canvas is a fixed 800×600 (scaled by CSS).
- The test script is Windows-only; the manual route above works anywhere.

## Repository layout

- `Arena.html` — the whole game: components, systems, render, shell.
- `test.html` — 73 browser tests that load `Arena.html`.
- `testovi.ps1` — runs the tests from a terminal in headless Chrome (Windows).
- `DIZAJN.md`, `PLAN.md`, `ODBRANA.md` — design, build plan and code walkthrough (Serbian).
- `PORTFOLIO.md` — English project summary.
- `mockup-izgled.html` — layout variants from which the two themes were picked.
- `snimci/` — screenshots, demo GIF, test screenshot and test log.
