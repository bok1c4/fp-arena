# Arena

**Tagline:** A top-down arena shooter on a hand-written ECS engine in functional-style JavaScript.

## Short description (project card)
Arena is a browser game built on a small entity-component-system engine written in a functional style: the whole game state is one immutable value and every system is a pure function. Because of that, the game can rewind time, replay any run from its seed, and hand the controls to an autopilot.

## Longer description
Arena is one HTML file with no libraries. The engine follows the entity-component-system pattern: components are factory functions, entities are plain objects, and systems are pure functions `world => world` composed with `pipe`. Each frame produces a new world instead of changing the old one, so time rewind is a list of past worlds. Randomness comes from a seed stored in the world, which makes a run reproducible: the same seed always gives the same game. An autopilot produces the same command object as the keyboard, so the rest of the game does not know who is playing. Two visual themes (Neon and Retro) are plain data objects read by the renderer.

## Highlights
- Time rewind (hold R) restores exact past worlds, up to 600 steps back.
- Autopilot (P) aims ahead of moving targets and steers away from nearby threats.
- Seeded randomness: the seed is shown in the HUD and `#<seed>` in the address replays that game.
- Three enemy behaviours built from strategy functions, one of them a higher-order wrapper (`beziKadJeRanjen`).
- Game speed from 0.5× to 8× with a fixed-step loop, independent of the display refresh rate.
- The interface is available in Serbian and English (key L or a click on the tag in the HUD); the texts are plain data objects, like the themes, so adding a language means adding one object and extending the switch function.
- 73 browser tests cover the pure logic, including determinism and rewind-then-replay.

## Tech and numbers (measured on 2026-12-01 at the commit that added the language switch)
- JavaScript, HTML, CSS, Canvas 2D; no libraries, no build step.
- `Arena.html`: 520 lines, about 27 KB, one `<script>` element, no external files.
- `test.html`: 73 tests, all passing in Chrome 158; run from a terminal with `testovi.ps1`.
- No `class`, no `this`; impure code is limited to input listeners, rendering and the game loop.

## Links
- Live demo: https://bok1c4.github.io/fp-arena/
- Repository: https://github.com/bok1c4/fp-arena

## Media (paths in the repository; raw base: `https://raw.githubusercontent.com/bok1c4/fp-arena/main/`)
| File | Raw URL | What it shows |
|---|---|---|
| `snimci/demo.gif` | https://raw.githubusercontent.com/bok1c4/fp-arena/main/snimci/demo.gif | 480×392, about 16 s: autopilot in the Neon theme, a rewind, then the Retro theme. The top strip in the GIF was drawn by the recording helper. |
| `snimci/neon.jpg` | https://raw.githubusercontent.com/bok1c4/fp-arena/main/snimci/neon.jpg | 800×655 screenshot of the page in the Neon theme with the autopilot on. |
| `snimci/retro.jpg` | https://raw.githubusercontent.com/bok1c4/fp-arena/main/snimci/retro.jpg | 800×655 screenshot of the page in the Retro theme. |
| `snimci/testovi.png` | https://raw.githubusercontent.com/bok1c4/fp-arena/main/snimci/testovi.png | 900×1500 screenshot of the test page listing all 73 passing tests. |

## Controls
| Key | Action |
|---|---|
| W A S D or arrow keys | Move |
| Mouse (left button) or Space | Aim and shoot |
| R (hold) | Rewind time |
| P | Autopilot on/off |
| T | Switch theme |
| L | Switch language (Serbian / English) |
| + / − | Game speed (0.5× to 8×) |
| N | New game with the next seed |
| Enter | New game after game over |

## Context
Exam project for the course Functional Programming (4th year), December 2026. The UI is available in Serbian and English; code identifiers are in Serbian.
How it was made: the design and the plan were worked out with the author; the implementation was written by AI agents, with a review after each task and a final whole-project review.

## Suggested tags
`javascript` `functional-programming` `ecs` `game` `canvas` `immutability` `deterministic` `no-dependencies`
