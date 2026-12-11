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
| Content flow | a carousel of walks | missions anchored in each neighbourhood, plus free walks in the same streets |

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
8. The gameplay camera (DECISIONS.md 23): stationary cameras, a
   traditional GTA-style third-person view, or both? The recommendation is
   the third-person follow camera (`docs/specs/camera.md`), perhaps with a
   right-stick orbit: a cut between fixed cameras flips which way the dog
   turns mid-wrap, and two pairs share one screen.
