# The demo

Santtu, 2026-12-28 (decision 58): the code is to go private, and the public
page gets a demo instead of the whole game.

## What is in it

- **Gràcia, the Gòtic and Barceloneta**, whole: ten walks, two
  bosses, their Llistes, every dog and leash that can be had there. Stamping
  Gràcia opens the Gòtic down the L4, and the Gòtic opens Barceloneta, as the
  network does when a stop between has no barri (`docs/specs/loop.md`).
- **The metro map shows the whole city.** Stations without a barri are gray
  and small, and a line over the map says they are in the full game.
- Three stamps are not the finale: the film for the last stamp stays out of it.

## How it is made

- `app/demo.gd` names the barris (`BARRIS`). The preset `Web (demo)` sets the
  feature tag `demo`; with it the network is cut to those barris.
- **The other barris' files are not in the build**, so nothing in it can be
  unlocked: maps, walks, styles, lists, films and postcards. `python
  tools/demo_files.py --write` puts the list in the preset. The code and the
  models built in code are all there, as compiled scripts.
- `.github/workflows/pages.yml` puts up this preset and no other.

## Checks

- `tests/unit/test_demo.gd`: three barris, each opens the next, the line
  over the map.
- `tests/tools/test_demo_files.py`: the preset leaves out what the tool says,
  every map and walk is in or out on purpose, and the page's workflow exports
  the demo only.
- By hand, 2026-12-28: the exported pack (11 MB) run by itself. The title and
  a walk in Barceloneta start; an Eixample walk asked for by name is "not found".
