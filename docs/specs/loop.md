# The loop: title, metro map, walk, stamp, next line

Backlog 52, decisions 19, 29 and `docs/WORLD_MAP.md` (Unlocks follow the
lines). One flow that saves and resumes:

1. **Title.** Play (a new save) or Continue (a save with progress), Free
   Walk in Gràcia, couch co-op, Quit.
   Play goes from the intro straight into the first walk
   (`docs/specs/first-walk.md`); the map comes after its results.
2. **The metro map.** Continue opens it; Esc goes back to the
   title. Stations with a barri are
   open, locked or stamped, and each has a postcard under the lines
   (`ui/postcard.gd`): the barri from above with its name in front of it, a
   locked one faded. Picking an open one shows its card large, with its walks
   under it, and a walk starts the metro ride into it. The map opens on the station last played
   from. The barri picked says how far along it is ("1 of 2 walks  ·  La
   Llista 6 of 15"), each walk its stars or "not walked yet", and the
   heading the whole campaign's stars and Llista items.
3. **A walk.** Unchanged: missions as `docs/specs/missions.md` has them.
   However it was picked (the map, the walks menu), the save remembers its
   station.
4. **Results.** The card shows the stars and, when the save has earned a
   stamp it has not shown (decision 36: a barri's core walks and, past
   Gràcia, its Llista core), the stamp and the stations it opened, with
   the validator film. A stamp earned in the free walk lands when the map
   next opens. The save keeps the stamps shown (version 5); an older save
   takes the stamps it has earned as shown. Its T button goes back to the
   map.
5. **Next line.** The map shows the new stamp and the opened stations.

Quitting anywhere and launching again lands on the title with Continue,
which opens the map where it was left.

## The network

`data/network.json` is the map as data: stations (id, name, where on the
diagram, line), routes (each line's stops in order) and barris (the
station a barri sits at, its walks, its core walks). `Progression`
(`app/progression.gd`) reads it.

- **Open.** The start barri (Gràcia) is open. A stamped barri opens, on
  every line through its station, the nearest station with a barri in each
  direction; stations with no barri are passed through, so a line keeps
  going past them.
- **Stamped.** A barri is stamped when every one of its core walks is
  finished (any stars). Stamps are worked out from the walks the save
  holds, never stored, so a change to the network data never strands a
  save.
- **Stars stay a score** (decision 19): they gate nothing. Finishing is
  what counts.
- **A boss** (`docs/specs/bosses.md`, On the map) wakes at a stamped barri's
  station. It gates nothing.
- Gràcia's core is the first walk; each other barri's core is its one
  walk. Free Walk is always open.
- `--unlock=1` opens every station, for testing and playtests; a
  `--mission` or `--layout` on the command line skips the loop as before.

## Each walk its own day

Santtu, 2026-12-27 (backlog 84): "each individual walk could have different
weather, different time of day". A barri's first walk is at noon, the plain day
others are measured by. Later ones may set `light`, `weather`, `wind`,
`season` or `festival` in the mission. A walk's title keeps its word: "Matinada a la
Sagrada Família" is at dawn, "The Beach at Sunset" at sunset.

The metro map says which beside the walk's name, in a word (`app/walk_day.gd`):
the festival, or else the weather, the season or the hour. The light a player chose
with K is for walks that have none of their own.

## The save

`SaveProgress` version 3 adds `last_station`, the station the map opens
on; versions 1 and 2 migrate to it with Gràcia (`docs/PROCESS.md`, Saves
are a promise; fixtures in `tests/fixtures/saves/`). The session saves to
`--save=<path>` when given, everywhere it saves.

## The postcards

`python tools/postcards.py [station ...]` takes them in the game itself, the
overview's own view (`docs/specs/skyline.md`), into `ui/postcards/`. A small card shows
the part round the name (`taken.json`), so it can be read and needs no caption.
Take a barri's again when it looks different. When it has grown,
`tests/unit/test_postcards.gd` asks for it.

## Tests

- `tests/unit/test_progression.gd`: open, stamped and newly opened
  stations from walks, the pass-through, the network data's integrity
  (every walk a mission file, every station on a route, every route stop a
  station, every barri reachable from the start, the start the save's
  default).
- `tests/unit/test_transit_map.gd`: a barri's count line and a walk's
  stars as text; the session counts every barri's walks and list from the
  save, and every barri has a second walk.
- `tests/unit/test_transit_map.gd`: a stamp lands once, waits for the
  Llista core past Gràcia, and an older save takes its stamps as shown;
  `tests/unit/test_progression.gd`: the rule itself.
- `tests/unit/test_mission_menu_lock.gd`: a locked walk's key and button
  start nothing.
- `tests/unit/test_save_progress.gd`: version 3 and the migrations.
- `tools/loop_walk.gd` (`tests/tools/test_loop.py`, full tier): the whole
  loop through the real session and its overlays. A new save clicks Play
  on the title, sees the intro and is in the first walk, and the
  mission bot (backlog T13) plays the walk to its end through the
  session's input. The results card must name the stamp, the map must open
  Park Güell, Eixample and the Sagrada Família, and a new session over the
  same save must offer Continue and open the map on Gràcia with the stamp.
  It then rides to Park Güell, launches again, and the map must open
  there.

## The ground under the map

`MapGround` (`ui/map_ground.gd`) draws the sea at the bottom, the coast, the Llobregat, the
Besòs and the hills under the lines, as a transport map does (Santtu, 2026-12-28). A diagram,
not a survey: the stations keep their places in `data/network.json`, all of them on land.
