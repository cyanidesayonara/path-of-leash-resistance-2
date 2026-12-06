# Decisions

Settled. Newest last. Each entry gives the date, who decided, and why. To
change one, add a new entry that supersedes it; never edit an old one.

1. **Engine: Godot 4.7, typed GDScript, no C#.** Santtu, 2026-12-01. Windows
   and the Store come first, the 3D is heavier than the web walk carries, and
   PoLR 1's sim, tools, tests and release pipeline carry over. The walk's
   lessons and layout data carry over; its TypeScript is rewritten.
2. **Co-op belongs to PoLR 2.** Santtu (memory: coop-is-polr-2). So N pairs
   from day one.
3. **The game is 3D.** Santtu, 2026-12-06.
4. **World structure: barris.** Santtu, 2026-12-06. Each neighbourhood is a
   compact, seamless, free-walking area of a few blocks (about 250 x 250 m at
   game scale) with authored missions through it and a free walk in the same
   streets; barris link by metro and train. It keeps every mission focused,
   lets one barri reach full quality before the next, and leaves a stitched,
   seamless city open for later. Supersedes the corridor idea in PoLR 1's
   `docs/polr2.md`.
5. **First barri: Gràcia.** Santtu, 2026-12-06. The vertical slice (M3) is
   Gràcia: tight streets, small plazas, terraces and dense street furniture
   give the rope the most to wind round. It is built to full quality before
   any other barri starts.
6. **Tone: a mix.** Santtu, 2026-12-06. Set pieces are mostly everyday
   events grown big (a delivery rush, storm runoff, Gràcia's Festa Major with
   its decorated streets, correfoc and castells), with PoLR 1's cartoon statue
   bosses kept for rare, bigger moments.
7. **Look: toy-town diorama, with PoLR 1's Trencadis palette as the accent.**
   Santtu, 2026-12-06. Chunky, rounded shapes in soft, warm light (global
   illumination or baked, ambient occlusion, bloom) and stylized PBR
   materials: a clearly more polished 3D look than PoLR 1's vectors, not flat
   or unlit. Saffron, turquoise and magenta on navy stay for the rope, the UI
   and the signage, so the series reads as one. A tilt-shift lens is part of
   the look, to be proven in M2 (`docs/specs/tilt-shift.md`). Options page:
   https://claude.ai/artifact/J4Y4P1ySyh1uKkKJhL2k9D
8. **Co-op: local couch co-op only; no online netcode.** Santtu, 2026-12-06.
   Couch co-op for two pairs (more if it plays well) is enough for this game.
   On Steam, Remote Play Together streams couch co-op to a friend online on
   Valve's servers at no cost to us, so local co-op must work fully on
   controllers, with no shared keyboard assumptions. Real online play
   (rollback or lockstep over Steam networking) is left for an update or PoLR
   3. The deterministic, replayable sim (ARCHITECTURE.md rule 2) keeps that
   door open at no extra cost.
