# The rising bollards

The posts that close an old-town street to cars, after PoLR 1's Gòtic
(its catalogue row says Keep). They rise after an amber strobe, and for nine
seconds the street has poles it did not have.

## What it must do

1. **By the clock**: 7.5 s sunk in the paving, 1.6 s of strobe and beeps,
   0.35 s up, 9 s standing, 0.9 s down, whoever is there. It depends on the
   tick alone (`sim/pilona_sim.gd`).
2. **Sunk, it is paving.** Bodies and the leash pass over it.
3. **Up, it is a pole** 1 m tall: bodies stop at it, the leash winds round it,
   a human whirls off it, and one with their eyes on the phone walks into it
   and cracks it, as into a lamppost.
4. **Rising under a human** it trips them: they stagger 1.4 m off it and the
   phone takes one crack. A dog is pushed aside.
5. **Sinking, it lets go** of a leash wound round it.
6. **The walk goes straight over the middle one.** Hold your human back, or
   steer them through a gap. The route audit leaves these posts out.

One kind, `pilona`, placed like any prop; a barri gets a row by placing them.
Three stand across Carrer de Ferran. The Gòtic's Llista asks for the leash to
be wound round the middle one before it sinks.

The posts are the only solids that move. `PilonaSim.own` gives the sim its own
copies, so the layout, the view and the next session keep theirs, and it
writes their height to the body grid and the leash's obstacles.

## How it looks and sounds (`view/pilona_view.gd`)

A steel tube with two white bands. A steel ring in the paving marks where each
sleeps. Its cap and the stone round it flash amber four times with a beep each,
then the cap glows red while it stands. A motor and a clunk, up and down.

## Checks

`tests/unit/test_pilones.gd`; the bots walk the Gòtic with them; shots in
`tools/drives/gotic.json`.
