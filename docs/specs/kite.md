# The kite over the beach

A man flies a stunt kite on Barceloneta's sand, after PoLR 1's Passeig
Marítim (its catalogue row says Keep). When the breeze drops it comes down
across the walk.

## What it must do

1. **By the clock**: it flies for 7 s, stalls and flutters for 1.2 s, dives
   for 1.3 s, skids along the sand for 3 s while he hauls it in, and climbs
   for 1.5 s (`sim/kite_sim.gd`).
2. **The warning is seen and heard**: it shivers, he shouts "Que baixa!", and a
   ring on the sand says where it will land.
3. **A human under it** below 1.3 m is wrapped in it: they stagger 1.6 m and
   the phone takes one crack, one a dive at most.
4. **The dog has three answers.** She keeps them out from under it. She pins
   it as it skids: it lies still for 2.4 s and wraps up nobody. Or, if she is a
   dog who barks, she barks within 7 m and he yanks it back up.
5. **The goal `kite`**: `count` pins (default 1). Barceloneta's Llista has it.

A layout gets one with the anchors `kite_flyer`, `kite_home` (in the air),
`kite_land` and `kite_haul`, and the prop `kite_man`, whom the leash can be
wound round.

## How it looks and sounds (`view/kite_view.gd`)

A red and yellow delta on dark spars, two tails of bows, two lines to the
handles in his hands. It flies a lazy figure of eight. Nylon flaps when it
stalls, then a rush and a slap on the sand. He wears a hooped shirt in green
and black, and no club's badge (`world/kite_flyer.gd`).

## Not yet

The kite's lines and the leash pass through each other.

## Checks

`tests/unit/test_kite.gd`; the bots walk Barceloneta under it; shots in
`tools/drives/barceloneta.json`.
