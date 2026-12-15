# Path of Leash Resistance 2: vision

Status: draft for Santtu, 2026-12-06. Nothing here is decided unless it says
so. Decisions move to `docs/DECISIONS.md` once made.

## The game in one line

The same game, a generation on: you are the dog, your human walks on
autopilot with their phone, the leash is a real rope. Now in 3D, in a living
miniature Barcelona you can walk around.

## Pillars (carried over from PoLR 1, unchanged)

Every feature serves at least one. If it serves none, cut it.

1. **The comedy is the mechanic.** Physics and situations make the jokes.
2. **Temptation vs duty.** Joy and score on one side, safety on the other.
3. **The human is a payload, not an AI.** Dumb, heavy, predictable, telegraphed.
4. **Soft failure.** The phone breaks, nobody dies. Instant retry.
5. **The leash is an honest rope, exaggerated.** Winding, cinching,
   tetherballing and flinging the human are core verbs.

Proposed sixth, for the sequel:

6. **A place worth walking.** The city is dense, lived in and reactive. Every
   few seconds there is something to see, sniff or get tangled in.

## What "next gen" means, aspect by aspect

| Aspect | PoLR 1 | PoLR 2 |
|---|---|---|
| Rope | 2D verlet on a plane | 3D verlet with height: over benches, round kerbs, snagged on a café chair, under a parked scooter |
| Characters | vector drawings | animated, rigged dog and human; the human staggers, is yanked, windmills, sits down hard (physical animation blended over clips) |
| World | 55 separate corridor walks | compact, dense, free-walking neighbourhoods (see below) with people, traffic, weather, day and night |
| Camera | fixed top-down | follow camera that keeps the leash readable (proven on the portfolio walk), plus a high "street" view |
| Physics comedy | scripted props | real rigid bodies: knock over a terrace, roll a melon down the market, topple a scooter row |
| Set pieces | statue bosses, chases, the correfoc and more | every PoLR 1 boss, chase and set piece that worked, rebuilt for 3D (height, real bodies, the camera), plus new ones only 3D allows (decision 18) |
| Players | one pair | N pairs from day one; local couch co-op, online through Steam Remote Play Together |
| Audio | synthesized | recorded CC0 effects with spatial sound, adaptive music by area and tension |
| Content flow | a carousel of walks | missions anchored in each neighbourhood, plus free walks in the same streets, played like a skateboarding game of old (decision 29) |
| Cutscenes | 2D films | in-engine 3D with the animated characters and the diorama lens (decision 30) |
| Landmarks | drawn backdrops | hero models of the real sights, detailed enough to stand under (decision 31) |

## How it plays (decided: DECISIONS.md 29)

A barri is played like a level of a Tony Hawk game of the early 2000s:
learn it by heart, roam it, meet its goals, find its secrets, chain
tricks, and open the next. Here the tricks are the leash's verbs chained
into combos, the timed run is the human's errand, the goal list is the
Llista, and the next level is the next metro line. Each barri also holds
its chases, bosses and minigames.

## World structure (decided: barris, see DECISIONS.md 4)

The options Santtu raised, from tightest to loosest:

- **A. Corridors in 3D** (the original PoLR 2 note): most focused, least new.
- **B. Barris** (recommended): each neighbourhood is a compact, seamless,
  free-walking area of a few blocks (roughly 250 x 250 m at game scale).
  Missions are authored walks through it: a start, a route your human
  wants, goals, a signature event, a finish. The same barri hosts several
  missions at different times and weather, and a free walk with no goal.
  Barris link by metro and train, so the load is part of the fiction.
- **C. One seamless miniature Barcelona**: the most charming for leisurely
  walks, the most expensive, and the portfolio walk's lesson is that open
  is not the same as big: v2's larger map mostly added empty paving.

Why B: it keeps every mission focused (the human always has somewhere to be,
which is the core tension), it lets us finish one barri to full quality
before starting the next, and it leaves C open. Adjacent barris can later be
stitched together with streaming, as the portfolio walk does, if the
leisurely walk turns out to be what people love.

Candidate barris (all have PoLR 1 walks to borrow from): Gràcia (tight
streets, plazas, terraces), Barceloneta (grid, beach, boardwalk), El Born
and Gòtic (alleys, a market), Poblenou (superblocks, wide, good for chases),
Montjuïc (slopes, gardens, stairs), Sant Antoni (market, Carrer de Blai).

## Out of scope until the vertical slice says otherwise

Online multiplayer, a web build, mobile, procedural missions, voice acting.

## Questions for Santtu

1. ~~World structure~~: decided, barris (B).
2. ~~Which barri first~~: decided, Gràcia.
3. ~~Tone~~: decided, a mix (DECISIONS.md 6).
4. Which PoLR 1 walks or ideas must come back?
5. ~~Co-op~~: decided, couch only, Remote Play Together on Steam (DECISIONS.md 8).
6. ~~Look~~: decided, toy-town diorama with the Trencadis palette (DECISIONS.md 7).
7. Where does PoLR 2 find its first players and money before Steam
   (DECISIONS.md 21)? itch.io, the Microsoft Store, PoLR 1 on CrazyGames as
   the funnel, a Roblox spin-off (a separate project, DECISIONS.md 24),
   something else. Paid from day one, or a
   free demo first?
8. ~~The gameplay camera~~: decided, B for play with A built as a mode to
   compare (DECISIONS.md 26). The question as it was (DECISIONS.md 23):
   A, B or both? Santtu's two
   options, as he defined them on 2026-12-11:
   - **A. Stationary (surveillance) cameras:** views as if from
     surveillance cameras placed strategically round the level, which can
     swivel and zoom when needed to show everything you need to see.
   - **B. A traditional GTA-style third person:** the follow camera built
     now (`docs/specs/camera.md`).

   Open under A: can the player override or nudge the chosen camera?

   Our reading of A against the camera spec's rules, with B for
   comparison:
   - **The leash and its coils readable.** A: good from a high camera (the
     pole modes already rise to 60-65 degrees); a cut can put the pole
     between camera and coils, so cameras sit high. B: frames the rope by
     design and rises in pole modes.
   - **Circling a pole easy.** A: the main risk. A cut mid-wrap flips which
     way the keys turn the dog, so cuts must wait out winding and whirls,
     the held control frame must carry across a cut, and cameras need
     hysteresis; a swivel is a slow yaw and is fine. B: passes the scenario
     test (under 90 degrees of automatic yaw over 5 laps; the walk
     prototype managed 39).
   - **Controls never yanked.** A: every cut re-maps the keys once a
     direction is let go, and swivels turn them, as the overview did in PR
     29's playtest (item 2). B: yaw capped at 60 degrees per second, frozen
     in pole modes, the control frame held while a key is held.
   - **Hazards seen in time (1.5 s).** A: only what the chosen camera
     faces; a scooter from behind it is unseen unless placement covers
     every approach or the swivel and zoom take hazards in. B: the hazard
     pull frames threats inside 2.5 s.
   - **Occlusion.** A: the spec's order (yaw to the street axis, go over,
     then dither) needs a moving rig; a fixed camera can only dither, and a
     dog crossing its view in a 6-10 m street behind 14 m facades fades
     whole facades, against the diorama. B: the full order.
   - **Zoom.** A: a fixed camera zooms by field of view, which the spec
     fixes so nothing pulses in size (Nesky #16); it breaks that rule or
     needs a dolly. B: zooms by distance.
   - **Couch co-op, two pairs.** A: good while both pairs share a camera,
     since one view with no auto-yaw is what co-op's shared camera already
     asks; otherwise a wide zoom or a split, as with B, and a split no
     longer means anything spatially when each half picks its own camera.
     B: the shared street camera and the dynamic split.
   - **Accessibility.** A: cuts and swivels must keep the 45 degrees per
     second reduced-motion cap and the camera speed setting; auto-centre
     and the "street camera always" preset mean nothing. B: as specified.
   - **Cost per level.** A: camera spots, swivel limits and hysteresis
     volumes authored for every level, and a coverage check that some
     camera sees every walkable point and the seven sample points. B: zone
     hints only.
   - **The diorama level shape (WORLD_MAP.md).** Neutral: the overview fits
     the open front, but play in the side and back streets needs cameras
     there under A, which see the same plain dressing B does.

   Recommendation: B for play, with A built as a camera mode so the two are
   compared by playing (camera.md, modes by situation; a debug key and a
   launch flag, as backlog 18 built the others). A is viable only if cuts
   never land mid-wrap, which a test can check before Santtu plays it, and
   placement covers hazards and occlusion. A is also a candidate for co-op's
   shared camera, which would change backlog 21 (now the shared street
   camera).
