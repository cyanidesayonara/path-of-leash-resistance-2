# Path of Leash Resistance 2

**You are the dog. Your human walks on autopilot with their phone. The leash is a real 3D rope.**

*Path of Leash Resistance 2* is a 3D physics-driven neighborhood toybox and
mission game built in Godot 4.7 (strictly typed GDScript), set in a living
miniature Barcelona, starting in Vila de Gràcia.

- **Website:** https://cyanidesayonara.github.io/path-of-leash-resistance-2/
- **Engine:** Godot 4.7 (Forward+, typed GDScript with warnings as errors)
- **Status:** sixteen barris to walk, a demo of two in the browser, in playtesting

![A small dog and its human under the big bronze cat of the Rambla del Raval](site/img/raval-cat.jpg)

| A leash wound round a lamppost | A skater clears a leash held low |
|---|---|
| ![A human swung round a lamppost by the leash](site/img/whirl.jpg) | ![A skater jumps the leash in front of the white museum](site/img/skater.jpg) |

| The Sagrada Família | The Three Chimneys, Sant Adrià |
|---|---|
| ![The Sagrada Família](site/img/sagrada.jpg) | ![The old power station by the beach](site/img/sant-adria.jpg) |

---

## What It Plays Like

Your human has a route, a phone, and zero situational awareness. Your job is
to steer the walk from the other end of a physical braided leash:

- **A real 3D rope.** Verlet simulation with height, sag, taut snap,
  stick-slip pole wraps, snagging around bollards and cafe tables, and
  leash-on-leash crossings that grip like a pole.
- **Tug, whirl, and fling.** Plant your paws and tug to negotiate with your
  human's momentum, wind the leash around a lamppost, or build enough speed
  to whip a loose object -- or your human -- off balance.
- **Telegraphed autopilot.** Your human drifts toward coffee, stops to text,
  or gets distracted on a 0.8-second telegraph so you can read the beat and
  pull them clear of bikes, scooters, and terrace chairs.
- **Dog business.** Sniff, mark, and dig across the neighborhood's plazas,
  boop petanca boules in Plaça del Diamant, and weave through Festa de
  Gràcia garlands and El Gegant.
- **Couch co-op.** Two dogs, two leashes, one shared plaza -- on one
  keyboard or gamepads. Cross your leashes to wind a maypole around a lamp
  post.

## Vila de Gràcia (M3 Slice)

The current vertical slice models five connected Gràcia plazas -- Plaça del
Sol, Plaça del Diamant, Plaça de la Virreina, Plaça de la Vila de Gràcia,
and Plaça del Raspall -- linked by narrow streets, terrace cafes, petanca
courts, pigeons, ambient swifts, and Barcelona's Panot de flor sidewalks.

Missions are data-driven JSON files under `data/missions/`:

- `first_walk.json` -- The First Walk: get your human across Gràcia intact.
- `el_barri.json` -- Around the Neighborhood: sniff, mark, dig, and interrupt a petanque game.
- `la_volta.json` -- The Gràcia Loop: a full neighborhood circuit with
  live street traffic and walkers.
- `festa.json` -- The Gràcia Street Party: overhead garlands and El Gegant in the
  plaza.
- `--mission=free` -- Free roam across the neighborhood.

## Running Locally

Requires **Godot 4.7** (placed at `godot/Godot_v4.7-stable_win64_console.exe`
on Windows, or found via `tools/godot.sh`) and Python 3.11+ for the test and
verification tooling.

Check your local setup:

```bash
python tools/doctor.py
```

Play:

```bash
# Default solo walk
godot/Godot_v4.7-stable_win64_console.exe --path .

# Two-player couch co-op
godot/Godot_v4.7-stable_win64_console.exe --path . -- --players=2

# Launch a specific mission or free roam
godot/Godot_v4.7-stable_win64_console.exe --path . -- --mission=res://data/missions/la_volta.json
godot/Godot_v4.7-stable_win64_console.exe --path . -- --mission=free
```

### Controls

| Action | Player 1 (Keyboard) | Player 2 (Shared Keyboard) | Gamepad |
|---|---|---|---|
| Move | `W A S D` | Arrow keys | Left stick |
| Sprint | `Shift` | Right `Shift` | `RB` |
| Plant your paws | `Space` | Right `Ctrl` | `A` |
| Sniff / Mark / Dig | `E` / `Q` / `F` | `.` / `,` / `/` | `X` / `Y` / `B` |
| Camera mode / Overview | `C` / `V` | -- | D-pad right / up |
| Pause / Go back | `Tab` / `Esc` | -- | `Start` / `B` |
| Sun (Day / Golden Hour) | `K` | -- | -- |
| Rain shower / Dog breed | `J` / `B` | -- | -- |
| Metro map / Controls | `T` / `H` | -- | `Back` / D-pad left |
| Restart / Mute audio | `R` / `N` | -- | -- |

What the dog does is yours to change, under Settings, Keys and buttons.

## Architecture and Engineering

The codebase is split into strict layers (enforced by `tools/check.py`):

- `sim/` -- Pure, deterministic 120 Hz simulation (`SimWorld`, Verlet rope,
  leash-on-leash solver, telegraphed human autopilot, missions, dog business,
  petanca, pigeons). Zero scene-tree or rendering dependencies. Every state
  can be serialized and hashed with SHA-256 for exact replay verification.
- `view/` -- Diorama rendering, custom Barcelona shaders (Panot de flor,
  terracotta roofs, trencadis, animated day-to-golden-hour sun swing),
  procedural dog and human animation, camera rigs, and spatial 3D audio.
- `ui/` -- HUD, business prompts, mission switcher, and overlays. Never
  imports `app/`.
- `app/` -- Thin session loop, input routing, and the scripted `Drive`
  harness (`tools/drives/*.json`) for reproducible visual captures and frame
  budget checks.

Run the automated checks and test suite:

```bash
# Fast tier (checks + unit/scenario tests, < 30 s)
bash tools/run_tests.sh --fast

# Full tier (goldens, replays, soak, rope budgets, headless smoke)
bash tools/run_tests.sh

# Capture a scripted visual contact sheet + GPU/CPU budget report
bash tools/capture.sh plaza_look
```

## Documentation

- [`docs/VISION.md`](docs/VISION.md) -- Design pillars and open questions
- [`docs/ART_DIRECTION.md`](docs/ART_DIRECTION.md) -- Tabletop Barcelona diorama look and palette
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) -- Layer boundaries and determinism rules
- [`docs/WORLD_MAP.md`](docs/WORLD_MAP.md) -- The Barcelona barri network
- [`docs/ROADMAP.md`](docs/ROADMAP.md) -- Milestones from M0 through M4
- [`docs/MAP.md`](docs/MAP.md) -- Generated map of every script in the repo

## Support

If the walk made you smile, you can [leave a tip on Ko-fi](https://ko-fi.com/santtunykanen).

## License

Copyright (c) 2026 Santtu Nykänen. All rights reserved. See [`LICENSE`](LICENSE).
