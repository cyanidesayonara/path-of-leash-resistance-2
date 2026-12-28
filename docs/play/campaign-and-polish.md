# Campaign and polish: what to play on this branch

Everything built on `claude/tender-mendel-dws61s`, in the order worth
playing it. Each section says how to get there fastest, what to try, and
what you should see. The machine already checked what a number can say
(full tier ALL OK, the mission bots at three stars on every walk), so this
is for feel, fun and look. Write a line under each Result as you go.

## Before you start

    git fetch origin claude/tender-mendel-dws61s
    git checkout claude/tender-mendel-dws61s
    python tools/doctor.py
    godot/Godot_v4.7-stable_win64_console.exe --headless --path . --import

All game commands below are:

    godot/Godot_v4.7-stable_win64_console.exe --path . -- <options>

Use a throwaway save so first-time films play and your real save is kept:
add `--save=user://test.json`. It lives in
`%APPDATA%\Godot\app_userdata\Path of Leash Resistance 2\`; delete
`test.json` there to start over.

Keys: `Esc` pause, `T` metro map, `L` the Llista, `H` controls, `K` light,
`J` rain, `C` camera, `V` overview, `P` photo mode, `R` restart a walk.

## 1. Menus and settings (look)

Run bare: `--save=user://test.json`.

- The title: logo with the rope flourish, the menu, the version.
- Settings (title or pause): every slider and switch, full screen, vsync,
  3D resolution. Quit and relaunch: they stay.
- Pause menu, the walks menu (scrolls now: 23 walks), the results card
  (finish any walk), the metro map on paper.

Expect: one theme everywhere, saffron focus, nothing clipped at 1280x720
or at full screen. Result:

## 2. Streets and facades (look)

`--mission=res://data/missions/volta_de_gracia.json`, then `K` for golden
hour, `V` for the overview.

- Roads: gutters, dashed lane line, zebra crossings, patches, manholes.
- Facades: the stone cornice at the roof and the string course over shops.
- Travessera de Gràcia now has a pavement on the promenade side.

Expect: streets that read as Barcelona at a glance, no seams at corners.
Result:

## 2b. Plaza furniture and the beach (look)

`--mission=res://data/missions/barceloneta_walk.json`, then
`gotic_walk.json` for the fountain and `el_barri.json` for a terrace.
Press `K` in each: both lights changed on the beach.

- The beach: walk down to the waterline, along the towels, past the net.
- The xiringuito and the plaza kiosk: circle each one.
- Plaça Reial's fountain, close enough to see the water fall.
- A terrace: tug your human through the chairs.

Expect: nothing left that looks like a placeholder box, sand that is not
white at noon, and a leash that wraps and slips on the new shapes exactly
as it did on the old ones.
Result:

## 2c. Millie, Tofu and everyone else (look)

`--mission=res://data/missions/el_barri.json`. `P` for photo mode gets you
close.

- Millie standing, trotting, sprinting, planted, digging; then leave her
  alone for five seconds.
- `B` opens the dog picker (also on the title and in the pause menu). Look
  at all nine (add `--unlock=1`, or most are still strangers): Pipa, Duna, Mochi, Bruna, Tito, Perla, Pep and Lola should
  each be recognizable, the first six from PoLR 1, from the play camera too.
- Your human through a stop, a selfie, a whirl round a pole and a bonk.
- Find Tofu. Walk past her, then right up to her.
- Walkies? from a new save, to the end: they leave by the door.

Expect: Millie is Millie, Tofu is a cat, no fur through a collar or in an
eye, the leash always in the human's hand. Note the frame rate if it drops
when Millie fills the screen.
Result:

## 2d. Mochi's plant (feel)

`--mission=res://data/missions/first_walk.json --dog=bulldog`. Space plants.

1. Do: plant as Mochi while your human walks on. Expect: he does not slide
   an inch, and they stop as if the leash were tied to a post.
2. Do: keep planting until they yank. Expect: they come to him, stumbling,
   and say so. The phone is not cracked.
3. Do: press `B`, pick Millie, and do the same. Expect: she skids and is
   reeled in; the two feel like different dogs.
4. Do: trot and sprint as Mochi. Expect: a little slower, never a slog.

Fun 1-5, and why:
Result:

## 2e. La Gavina, the first boss (feel)

`--mission=res://data/bosses/la_gavina.json`, and `--dog=bulldog` for
Mochi. R starts again.

1. Do: when a red ring fills on the sand, run so the leash lies tight
   across it. Expect: she lands on the leash and falls over.
2. Do: when she beats her wings, plant, then run and boop her. Expect: you
   both hold, and she is caught out of breath.
3. Do: when she has your human, plant. Expect: a tug of war you can feel,
   and a stumble when she drops them.
4. Do: run rings round her leg, then to her beak. Expect: your human stops
   to film it, the leash winds up, one boop ends it.
5. Do: play it again as Mochi. Expect: she cannot shift him.

Fun 1-5, and why:
Result:

## 2f. Tito, under things (feel)

`--mission=res://data/missions/first_walk.json --dog=chihuahua`.

1. Do: run at a bench, then a cafe table. Expect: he goes under, and the
   leash slides under after him.
2. Do: plant as your human walks on. Expect: he gives ground, more than
   Millie would.
3. Do: hold out until they yank. Expect: he comes back a long way, fast.
4. Do: press `B`, pick Millie, and run at the same bench. Expect: she
   stops, and the leash snags on it.

Fun 1-5, and why:
Result:

## 2g. El Gegant, the second boss (feel)

`--mission=res://data/bosses/el_gegant.json`. Any dog. R starts
again.

1. Do: when a red lane fills, step off it so the leash lies tight across.
   Expect: he trips on it, flat on his face.
2. Do: stand with a lamppost between you when he aims. Expect: he runs into
   it.
3. Do: when he twirls, drag your human clear, then boop him. Expect: time
   enough to get out, and to get back.
4. Do: when he dances with your human, run round the way the arrows go.
   Expect: a race you can feel yourself winning, then a crash.
5. Do: wind him up, then find his nose. Expect: he bows to you.

Fun 1-5, and why:
Result:

## 2h. Pipa's run-up (feel)

`--mission=res://data/missions/first_walk.json --dog=galgo`. Shift sprints.

1. Do: sprint flat out across a plaza, then plant. Expect: she skids for
   meters in her own dust, and you see it coming.
2. Do: drop well behind your human, sprint past them to the end of the
   leash. Expect: they are hauled along after you, on their feet, just.
3. Do: sprint and turn sharply. Expect: the gallop goes, and you feel it go.
4. Do: trot. Expect: nothing special. She is saving it.

Fun 1-5, and why:
Result:

## 2i. Losing to a boss (choice)

`--mission=res://data/bosses/el_gegant.json --part=2`.

1. Do: stand still until the phone breaks. Expect: the card offers "Back to
   part two", and R does it, with a whole phone.
2. Do: win from there. Expect: three stars. Say whether a second try should
   cost one.

Fun 1-5, and why:
Result:

## 2j. Duna's leap (feel)

`--mission=res://data/missions/first_walk.json --dog=podenco`. Shift sprints.

1. Do: sprint at a bench, then at a bollard. Expect: over, and the leash
   comes down across it behind her.
2. Do: trot at the same bench. Expect: she stops at it, and can sniff it.
3. Do: leap a bench and keep going. Expect: your human has to come round,
   or the leash holds you to it.
4. Do: sprint about a cafe terrace for a minute. Expect: no leap you did
   not want. Say where, if there was one.

Fun 1-5, and why:
Result:

## 2k. Bruna's herding (feel)

`--mission=res://data/missions/first_walk.json --dog=gos`. Do not sprint.

1. Do: trot close along one side of your human. Expect: she goes low, and
   they turn away from you.
2. Do: weave behind them. Expect: they walk faster and do not know why.
3. Do: when they drift at a lamppost, get between. Expect: they miss it.
4. Do: walk along at arm's length for a while. Expect: no herding you did
   not mean.

Fun 1-5, and why:
Result:

## 2l. Perla's digging (feel)

`--mission=res://data/missions/first_walk.json --dog=ratonero`

1. Do: get ahead of your human, face away and hold F. Expect: dirt flies at
   them, they stop and wipe their phone.
2. Do: turn your back on the pigeons, 2 m off, and dig. Expect: they leave,
   and the combo counts it.
3. Do: when "Typing..." comes up, dig in front of them. Expect: they forget
   it and never reach the lamppost.
4. Do: dig one hole for a while, then walk off. Expect: a hole, a heap and
   some paving left behind.

Fun 1-5, and why:
Result:

## 2m. Millie's nose (feel)

`--mission=res://data/missions/first_walk.json`

1. Do: hold E in the middle of the plaza. Expect: ribbons drift to her nose,
   saffron for errands, cream for the Llista, pink for the cat.
2. Do: follow the pink one. Expect: Tofu, on a bench, unimpressed.
3. Do: put the list out of your mind and play a walk by nose. Expect: you
   find every errand that has a place.
4. Do: trot past an errand you have left. Expect: a faint ribbon, and none
   at a sprint.

Fun 1-5, and why:
Result:

## 2n. Pep's bark (feel)

`--mission=res://data/missions/first_walk.json --dog=corgi`

1. Do: press Q in the open, near some people. Expect: a woof, and they jump
   back and stare.
2. Do: bark when your human is about to meet a lamppost. Expect: "What?
   What is it?", and they step round it.
3. Do: bark again at once. Expect: your human does not care.
4. Do: press Q at a lamppost, then again. Expect: a mark, then a bark.

Fun 1-5, and why:
Result:

## 2o. Lola's admirers (feel)

`--mission=res://data/missions/first_walk.json --dog=bichon`

1. Do: stand still where people pass. Expect: they come over, bend down and
   coo.
2. Do: do it just ahead of your human. Expect: "Sorry. Can I just...", and
   they have to edge round.
3. Do: stand by the road while people coo in the lane. Expect: the scooter
   waits.
4. Do: trot off. Expect: they go back to where they were going.

Fun 1-5, and why:
Result:

## 2p. Meeting the dogs (feel)

`--save=user://meet.json` (a new save, so nobody is met yet)

1. Do: play the first walk, and between the plazas look for a white dog.
   Expect: she gets up and wags when you come near.
2. Do: stand nose to nose with her. Expect: a card says you have met Lola.
3. Do: press B. Expect: Millie and Lola by name, the rest Somebody, with a
   line on where to look.
4. Do: hold Sniff near a dog you have not met (first walk, or `T` to another
   barri). Expect: a teal ribbon that leads to them.

Fun 1-5, and why:
Result:

## 2q. The bosses' films and sounds (choice)

`--mission=res://data/bosses/la_gavina.json`, then `el_gegant.json`. Sound on.

1. Do: watch each fight's first film without skipping. Expect: who it is and
   what is wrong with it, without a word of explanation.
2. Do: press R. Expect: straight to the fight, no film.
3. Do: fight with your eyes off the red shapes for a while. Expect: you can
   tell from the sound what is coming, and when.
4. Do: get ahead in El Gegant's dance. Expect: the tune hurries with you.
5. Do: win. Expect: a second film, then the walk home. Say which sound you
   would throw in the sea first.

Fun 1-5, and why:
Result:

## 2r. The bosses' bodies and the map (look)

`--unlock=1`, then the metro map (T).

1. Do: open the map. Expect: a gull by Barceloneta and a crowned head by
   Gràcia, each with a red ring that will not keep still.
2. Do: pick Barceloneta, then La Gavina. Expect: a gull you believe in, and
   do not like the look of.
3. Do: watch her wings as she lands. Expect: they fold like a wing, not like
   a door.
4. Do: pick El Gegant and get close. Expect: painted paper, a hand-made king.
5. Do: win one and open the map. Expect: the ring is gone and there is a star.

Fun 1-5, and why:
Result:

## 2s. Catalan and Spanish (look)

Settings, Language, or `--lang=ca` and `--lang=es`.

1. Do: pick Català in the settings, from the pause menu. Expect: the menu
   changes under you, and the walk behind it too.
2. Do: play the first walk in Catalan. Expect: goals and mutterings that sound
   said, not translated. Note any that do not.
3. Do: the same in Spanish, and open the dog picker. Expect: still dry, still
   fond, still the dog talking.
4. Do: take the metro in English. Expect: accents on every place, and the next
   stop announced in Catalan.

Fun 1-5, and why:
Result:

## 2t. The camera in your hand (feel)

`--mission=res://data/missions/first_walk.json`

1. Do: roll the wheel, or press - and =. Expect: a smooth glide in and out,
   and from far out you can see where the pigeons are.
2. Do: hold the right button and drag. Expect: the camera turns and tilts with
   the mouse, never upside down, never under the street.
3. Do: turn it, then walk on. Expect: it stays yours for about two seconds,
   then swings back behind the pair without a jerk.
4. Do: stand under a tree and zoom out. Expect: the crown fades and the dog
   stays in sight.
5. Do: walk into Plaça del Sol. Expect: the goal ticks at the edge of the
   paving, not in the middle.

Fun 1-5, and why:
Result:

## 2u. What the streets are paved with (look)

`--layout=res://data/layouts/eixample.json`, then `gotic`, `gracia_loop`,
`barceloneta` and `sagrada_familia` in its place

1. Do: in the Eixample, stand by the shops and zoom right in. Expect: one
   flower tile, cut into a flat face, nothing standing up. Say which part is
   off: petals, middle, grooves, size, color.
2. Do: zoom out and walk. Expect: panot by the houses only, granite down the
   middle, and no flicker as the camera moves.
3. Do: walk the Rambla in the Gòtic. Expect: long brown and beige waves, dark
   strips each side, and old stone with a gutter in the lanes.
4. Do: cross the squares of Gràcia. Expect: stone, not panot, Plaça del Sol in
   buff and blue-grey. Say which square is wrong: four are guesses.
5. Do: walk the seafront in the Barceloneta. Expect: granite, then boards along
   the sand.

Fun 1-5, and why:
Result:

## 2v. The HUD as one set (look)

`--mission=res://data/missions/first_walk.json`

1. Do: walk from one plaza into a street. Expect: the name at the top changes
   on a pale street plaque that drops into place.
2. Do: stand by a lamppost, then hold E. Expect: the keys drawn as key caps,
   then a bar that fills as she sniffs.
3. Do: wind the leash round a lamppost and whirl your human. Expect: a combo
   bar with the multiplier, the tricks and a line running out, then BANKED.
4. Do: start with `--mission=res://data/bosses/la_gavina.json`. Expect: her
   name, a row of dots for what she has left, and one plain hint.

Fun 1-5, and why:
Result:

## 2w. The web's light (look)

`--rendering-method gl_compatibility` before the `--`, then
`--mission=res://data/missions/first_walk.json`

1. Do: play a minute at noon, then the same without the flag. Expect: the same
   street twice; pale ground keeps its pattern in both.
2. Do: press K for golden hour. Expect: warm pink ground in the sun, blue
   shade, and whole buildings' shadows across the street.
3. Do: look at the ground of the first square, still and walking. Expect:
   flecked stone, no stripes and no shimmer, in both.
4. Do: turn the camera until a building stands in the way. Expect: it goes,
   balconies and all, its shadow stays, and it comes back behind you.

Fun 1-5, and why:
Result:

## 2x. The title's view (look)

No flags.

1. Do: leave the title alone for a minute and a half. Expect: the camera
   circles Plaça de la Vila low over the ground: long shadows, the clock
   tower, the giant and your dog with your human, never only roofs.
2. Do: look at the logo. Expect: nothing lies over it.

Fun 1-5, and why:
Result:

## 2y. The films (look)

A save with nothing played, then Play on the title.

1. Do: watch Walkies? to its end. Expect: a cartoon, not puppets: you know
   what each of the three is thinking without a word.
2. Do: watch the front door. Expect: it opens into the flat, against the
   right wall, once Millie has hit the handle.
3. Do: look round the flat. Expect: a lived-in Barcelona piso: tiles, kilim,
   Millie's portrait, Tofu on the arm of the sofa.
4. Do: finish a walk or two, and lose one; leave each results card for the
   map. Expect: a short film at home, a different one each time, never twice.
5. Do: look at your human in play. Expect: the same person as in the films,
   easy to read from the play camera.
6. Do: in play, stop, start and turn, watching her head and paws. Expect: no
   part of her ever jumps; she still answers the stick at once.

Fun 1-5, and why:
Result:

## 2z. Tofu (look)

`--mission=res://data/missions/el_barri.json`. With Millie, holding `E`
shows the way to her (the pink ribbon).

1. Do: come slowly up to the bench Tofu sleeps on. Expect: she is curled up
   asleep, and wakes when you are a few steps away.
2. Do: walk past her, then right up to her. Expect: her eyes and head follow
   first, the rest of her only when it must; ears flat when you are too close.
3. Do: go ten meters off and wait. Expect: she washes, then curls up again.
4. Do: look at her face in photo mode (`P`). Expect: a cat, and that cat.

Fun 1-5, and why:
Result:

## 2aa. People and traffic (look)

`--mission=res://data/missions/plaza_lap.json`. Photo mode (`P`) gets close.

1. Do: stand in the plaza and look at faces. Expect: people who belong in the
   same film as your human, no two alike, some of them reading a phone.
2. Do: follow a dog walker. Expect: the leash runs from the dog's collar to
   their hand, and nobody's feet slide.
3. Do: watch the street until all three have passed. Expect: a scooter, a
   bicycle whose rider pedals, a van. You see each in time to get away.
4. Do: with Lola (`--dog=bichon`), stand still near people. Expect: they bend
   down to her, delighted.
5. Do: note the frame rate with the most people in view.

Fun 1-5, and why:
Result:

## 2ab. Eight dogs' eyes (look)

The main menu, DOGS.

1. Do: go through all nine. Expect: every one is looking at something, blinks,
   and nobody seems to be plotting.
2. Do: compare each with Millie. Expect: the same family of drawing.
3. Do: walk a while as your second favorite. Expect: the eyes hold up from
   where the camera usually is.

Fun 1-5, and why:
Result:

## 2ac. Tibidabo (feel)

    --save=user://test.json --mission=res://data/missions/tibidabo_walk.json

The eighth barri, after PoLR 1's walk 21. On the map it is on the FGC line,
opened by Gracia's stamp; `--unlock` opens it at once.

- Walk to the balustrade and turn the camera south: the city, the Diagonal
  and the sea. Is it worth stopping for?
- Wait at the fence by the striped signal for the funicular (every 20 s or
  so). Expect the signal to flash first. Is the wait right?
- Lead your human past the juggler on his unicycle. He knocks the phone
  (one crack), he does not break it. Did you see him in time?
- Look at the carousel's dogs, and listen: the organ should fade as you leave.
- `V`: the whole mountaintop, with slopes under it and no wooden board.

Then `tibidabo_back.json` and `tibidabo_far.json` the same way.

Expect: a place unlike any before it. Say whether the first walk is too
long. Result:

## 2ad. Badalona (feel)

    --save=user://test.json --mission=res://data/missions/badalona_walk.json

The ninth barri, after PoLR 1's walks 4 and 27. On the map it is at the end of
L2, opened by the Sagrada Familia's stamp; `--unlock` opens it at once.

- Walk down Carrer del Mar. The firecrackers light when your human gets near:
  hold them back until the smoke clears, or run them through. Which did you do,
  and did you see it in time?
- Sniff the Dimoni on the beach. Does he make you laugh or shudder?
- Wait under the railway bridge for the train (every 34 s). Is the noise right?
- Walk out to the end of the pier and mark the bronze dog.
- Pull your human round a building, past a corner they meant to take. They
  should go on from where they are, not walk into the wall.

Then `badalona_back.json` and `badalona_far.json` the same way.

Expect: the sea opening up as you come out from under the railway. Result:

## 2ae. Santa Coloma (feel)

    --save=user://test.json --mission=res://data/missions/santa_coloma_walk.json

The tenth barri, after PoLR 1's walk 47, and the first on a hill. On the map it
is at the end of L1, opened by the Gòtic's stamp; `--unlock` opens it at once.

- Climb the first stairs beside your human, then at a run. Do you both look as
  if you climb them?
- In the square an elder holds up a domino when your human comes near. Get them
  out of the chalk ring before it comes down. Was there time?
- Go on up through the garden and look back from the lookout's viewfinder.
- Come down again with `santa_coloma_back.json`. Does the camera cope with a
  street that falls away?

Then `santa_coloma_far.json` the same way.

Expect: a hill you feel, and a view you earned. Result:

## 2af. The buildings (look)

    --save=user://test.json --unlock

Every barri now builds in its own way: rows of houses with their own widths,
heights, colours and roofs in place of one long box, and landmarks that look
like themselves.

- Ride the metro to Santa Coloma, Barceloneta, the Gòtic and Montjuïc one after
  another. Would you know each without its name?
- Look at the roofs from the overview camera.
- Write down the frame rate in Gràcia, which has the most houses.

Park Güell, Montjuïc and the Sagrada Família are filled in
(`docs/specs/park-guell.md`, `montjuic.md`, `sagrada-familia.md`).

- Climb Park Güell from the dragon to the bench, then walk back through the hall
  under the square. Does the leash ever catch or jump?
- Walk round the Sagrada Família. Does it feel as tall as it should from the
  street, and does the camera let you look up at it?
- Take Montjuïc's stairs to the castle. Do the human and the leash manage
  them?

Expect: no two alike. Say which one is still the dullest. Result:

## 2ag. Sant Adrià (feel)

    --save=user://test.json --mission=res://data/missions/sant_adria_walk.json

The eleventh barri: the big Three Chimneys, on the beach by the Besòs. On the
map it is on the R1 between Poblenou and Badalona; `--unlock` opens it at once.

- Walk in at the gate and between two silos. Is it as big as it should be, and
  can you still see your dog?
- The muralist is behind the hall. Listen for the can: hold your human back
  while she sprays and hurry them past while she looks. Did you see it in time?
- Walk into the cloud yourself. Do you like your new color?
- Look at the walls, the yard and the windows. Run down enough, or too much?

Then `sant_adria_back.json` and `sant_adria_far.json` the same way.

Expect: to feel small, and to know at once which building this is. Result:

## 2ah. Sitges (feel)

    --save=user://test.json --mission=res://data/missions/sitges_walk.json

The twelfth barri, a train ride away: on the map it is on the R2 from the
Passeig de Gràcia; `--unlock` opens it at once.

- Walk along the palms to the bend. Listen: the sea roars before it comes over
  the wall. Hold your human back, or hurry them through once it has drained.
  Did you see it in time?
- Walk into the wave yourself.
- Climb the stairs to the church, then look for the quiet corner behind it.
- Look out from the cannons, then take the other stairs to the little beach.

Then `sitges_back.json` and `sitges_far.json` the same way.

Expect: a day at the sea, and a church you would know from a postcard. Result:

## 2ai. Tarragona (feel)

    --save=user://test.json --mission=res://data/missions/tarragona_walk.json

The thirteenth barri, down the coast from Sitges on the R16; `--unlock` opens it
at once.

- Down the Rambla to the Balcó and along the railing. Look over it.
- Up through the wall to the square. When the gralla plays, everybody on the
  square runs to its middle: hold your human back, or hurry them past before.
  Did you know it was coming?
- Run in among the legs yourself.
- Climb to the cathedral, then find your way down to the sand of the arena.

Then `tarragona_back.json` and `tarragona_far.json` the same way.

Expect: old gold stone everywhere, three heights and the sea from two of them.
Result:

## 2aj. El Gat, the third boss (feel)

`--mission=res://data/bosses/el_gat.json`. Any dog. R starts again at the part
you lost; `--part=2` or `--part=3` skips ahead. Sound on.

1. Do: watch him wake, then stand still. Expect: you know which ring is the
   paw's and get out of it on your second try without being told.
2. Do: boop him while he looks at his paw. Expect: it is funny that he is
   sulking about it, and there is time to get there.
3. Do: when he turns his back, hold the leash tight behind him. Expect: the
   tail catches on it. Say if you only ever run away from it instead.
4. Do: `--part=2`, and have him land on a palm once and on the leash once.
   Expect: you choose which. Say if the ring follows you too long to set
   anything up.
5. Do: `--part=3`, wind the leash round his tail and meet him nose to nose.
   Expect: a statue again, mostly.

Say if he ever stands between you and the dog: he is long, and the camera
does not go round him. Result:

## 2ak. El Drac, the fourth boss (feel)

`--mission=res://data/bosses/el_drac.json`. Any dog. R starts again at the part
you lost; `--part=2` or `--part=3` skips ahead. Sound on.

1. Do: watch him wake, then have him spit at you with a column in between.
   Expect: you work out by yourself that the column is what does it.
2. Do: let him lie down in your human's way, then boop him. Expect: it is
   funny that he thinks he is a statue, and there is time to get to his nose.
3. Do: `--part=2`, and run round a column with him after you. Expect: tight,
   and yours when he ties himself up. Say if he catches you when you did
   nothing wrong.
4. Do: look for him while he chases you. Expect: you always know where his
   nose is. Say if the roof or the columns hide it.
5. Do: `--part=3`, wind the leash round his column and boop him. Expect: you
   knew which column was his without being told.

He is the longest thing in the game and one skin of tiles: say if they ever
crawl or tear. Result:

## 2al. A pad, and your own keys (feel)

`--mission=res://data/missions/first_walk.json`, and once with no options.

1. Do: put the keyboard away and play from the title with a gamepad. Expect:
   you never miss it. Say on which screen you looked for a button.
2. Do: in Settings, Keys and buttons, put running on another key. Expect: it
   is obvious how, and the lessons say the new key.
3. Do: click another window in the middle of a walk. Expect: it waits for you,
   and that is welcome, not in the way.

## 2am. Poblenou, and a tower of chairs (feel, look)

`--mission=res://data/missions/poblenou_walk.json`

1. Do: stop near the tower of chairs. When it leans, run round the far side
   and dig in. Expect: you work out what to do before it falls the second time,
   and holding it up feels like holding something up.
2. Do: let it come down on purpose. Expect: you knew where it would land. If it
   ever hits your human and that is not your fault, say so.
3. Do: walk on through the mill to the sea. Expect: four different places, and
   you would know Els Encants from a picture.

## 2an. A city round the barri, and its name (look)

`--layout=res://data/layouts/santa_coloma.json`, then the Gòtic, Park Güell and
Tibidabo at night (`--light=night`). Press `V`.

1. Do: zoom out and in a few times. Expect: the letters come up as you rise, you
   read the name at once, and the swing of the camera does not turn your stomach.
2. Do: look past the barri's edge. Expect: a city that belongs to that
   neighborhood and never takes your eye off the barri.
3. Do: look for the river, the sea and La Rambla. Expect: all where they are on
   the map in your head.
4. Do: look at the blur. Expect: the barri is sharp to its corners. `L` switches
   it off to compare.

## 2ao. The bigger Gòtic (feel)

`--mission=res://data/missions/gotic_far.json`

1. Do: walk it to the end. Expect: you never wonder whether you have been in
   this street before, and it does not feel long.
2. Do: go under the bridge on Carrer del Bisbe, the camera as you like it.
   Expect: the bridge never hides the dog.
3. Do: leave the route and find your own way from the cathedral to La Rambla.
   Expect: you get a little lost, and like it.
4. Do: stand in Plaça Sant Jaume. Expect: a big empty square, as it is. Say if
   it is too empty.

## 3. The Llista (feel)

Any walk, press `L`.

- The list on paper, about fifteen items a barri, core items marked.
- Meet one (a whirl, two turns round a lamp): a toast names it.
- Three hidden finds a barri show as hints until her nose finds them.

Expect: you want to tick the next one. Result:

## 4. Films: arrival, stamp, finale (look)

Fresh save, `--save=user://test.json --unlock=1`. Open the map (`T`) and
ride to any barri past Gràcia: the arrival film plays once (any key
skips). Finish `The first walk` for the Gràcia stamp film: the human taps
the phone on a contactless validator without noticing, Millie rears, it
beeps green, "Validated: Gràcia".

The finale only plays on the last stamp, so watch it in a window:

    bash tools/capture.sh finale
    bash tools/capture.sh stamp
    bash tools/capture.sh arrival

Expect: each film short, readable without words, and dry. Result:

## 5. The campaign: stamps, second and third walks (choice)

Rules now (decisions 36 and 37):

- Gràcia is stamped by its first walk (the tutorial opens the map).
- Every other barri is stamped by its first walk plus its Llista core
  (five items: a plaza, a landmark, two turns round a lamp, two pigeon
  scatters, a whirl), met in any of its walks or the free walk. The
  stamp lands at the end of a walk, or when the map opens after a free
  walk, never mid-walk.
- Each barri past Gràcia has three walks: the first, a second (the first
  backwards) and a third through streets the first never takes. Second
  and third walks break the phone at two cracks, not three.

Try: `--save=user://test.json --unlock=1`, then in Gòtic play
`Laberint del Gòtic`, then `La Tornada pel Gòtic`, then
`Carrers Amagats del Gòtic`. Open the map between them.

- The map shows "2 of 3 walks · La Llista 7 of 15" per barri, stars on
  each walk, the city total in the heading.
- Finish the first walk without the core: no stamp yet, and the Llista's
  foot says the core and the first walk stamp the card.
- Meet the rest of the core in the second or third walk: the stamp film
  plays at that walk's end.

Expect: the third walks feel like new ground (Gòtic's back alleys, the
length of Mallorca, Montjuïc's mirador, the whole Barceloneta beach). Two
cracks is hard but fair. Result:

## 6. Leash types (feel)

    --mission=res://data/missions/el_barri.json --leash=chain
    --mission=res://data/missions/el_barri.json --leash=bungee

- Chain: short (4 m), steel, gives nothing. A pull drags him at once; he
  never gets to warn or yank, since the chain never stretches.
- Bungee: 4.5 m that stretches to 7, thinning as it goes, and pulls her
  back when she stops. A hard pull may slip its wraps off a lamp.

Expect: each a different game for a minute. Say whether the chain feels
heavy or unfair, and whether the bungee wants a fling. Result:

## 7. A web build (look)

    godot/Godot_v4.7-stable_win64_console.exe --headless --path . --export-release "Web" build/web/index.html
    cd build/web
    python -m http.server 8000

Open http://localhost:8000 in Chrome. The first export needs the web
templates (Editor, Manage Export Templates, or the 4.7 template package).

- It loads (about 20 MB), the title appears, a click starts the sound.
- Play the first walk. Note the frame rate (`docs/research/2026-12-21-web-build.md`
  says what to look for): day and golden hour (`K`)
  should both look close to the desktop.
- Key names in the controls (`H`) read QWERTY on every layout.
- Resize the browser window to about 1280x720: the title, the map and the
  pause menu still fit, and there is no Quit.

The CrazyGames build is the same plus the portal's SDK
(`docs/specs/portal.md`). Export it with
`--export-release "Web (CrazyGames)" build/crazygames/index.html` (make the
folder first), zip the folder's contents and try it in CrazyGames' QA Tool:
the tool should see gameplay start when a walk begins, stop on pause, and
its mute switch should silence the game.

Expect: playable at the low-end budget on your laptop. Result:

## 2ap. The bigger Barceloneta (feel)

`--mission=res://data/missions/barceloneta_far.json`

1. Do: walk it to the end. Expect: harbor, thin streets, market and square feel
   like four places, and it does not feel long.
2. Do: wrap a palm on the harbor side. Expect: the human comes along without
   walking into it.
3. Do: pull your human out on the fishermen's dock. Expect: you want to sniff
   everything, and they find their way back.
4. Do: after the walk, go down to the beach and find the golden fish. Expect:
   you know it at once.

## 2ar. The metro map's postcards (choice)

`--unlock=1`, then T

1. Do: open the map and look at the small cards. Expect: you know your way
   round without reading a name.
2. Do: pick a few barris. Expect: the large card makes you want to go there.
3. Do: pick one with the arrow keys or a pad. Expect: you always see which one
   you are on.
4. Do: open the map on a new save, without `--unlock=1`. Expect: the faded cards
   make you curious, and it is clear that they are locked.

## 2aq. The bigger Park Güell (feel)

`--mission=res://data/missions/park_guell_far.json`

1. Do: walk it to the end. Expect: you feel the climb, and the way down through
   the square feels like coming home.
2. Do: walk under the porch, the camera as you like it. Expect: the roof never
   hides the dog.
3. Do: cross the viaduct, then go down and walk under it. Expect: the leash and
   the camera behave in both places.
4. Do: find the three crosses on your own. Expect: worth the climb.

## 2as. The lower camera, the light and the shapes (feel)

`--mission=res://data/missions/el_barri.json`

1. Do: walk round Gràcia for five minutes without touching the camera. Expect:
   you always see where you are going, and the dog never gets lost behind you.
2. Do: wind the leash round a lamp, then whirl your human off it. Expect: the
   camera rises by itself and you can count the coils.
3. Do: go down the narrowest street you find, both ways. Expect: no wall jumps
   in between, and the camera never makes you wait.
4. Do: read the shop signs. Expect: at least one makes you smile.
5. Do: walk round Gràcia and the Raval and look at the walls. Expect: the paint
   makes the place feel lived in, not vandalized, and you find Millie.
6. Do: pull him off his line for the food you see, once in the middle of a
   chain of tricks. Expect: you want to go for it, and it keeps the chain open.
7. Do: zoom out (`V`) at the beach in Barceloneta. Expect: nothing looks drawn
   with a ruler. `--mission=res://data/missions/barceloneta_walk.json`

Fun 1-5, and why:

## 2at. Gràcia on two different days (feel)

`--mission=res://data/missions/festa_de_gracia.json`, then
`--mission=res://data/missions/volta_de_gracia.json`

1. Do: walk the Festa with sound, under all four decorated streets. Expect: you hear
   the giants before you see them, and their band does not get on your nerves. You look up,
   and you can say what each street is about. The dog is never lost under it.
2. Do: snatch a rosette while both giants spin. Expect: you can time it, and
   having two of them makes it better, not only harder.
3. Do: walk the Volta in the rain straight after. Expect: it feels like another
   day in the same place, and you can still see everything you need to.
4. Do: open the map (T, `--unlock=1`) and pick a walk by its day: the Raval at
   night, the Sagrada Família at dawn, Collserola in the rain. Expect: you can
   see where you are going in all of them, and you want to try more.
5. Do: walk El Barri slowly and look up now and then. Expect: you notice the
   neighbors on the balconies without looking for them, and they do not repeat
   too often. Then say which hour, weather or festival you would like next.

Fun 1-5, and why:

## 2au. Gràcia's streets and squares (feel)

`--mission=res://data/missions/el_barri.json`

1. Do: walk all of El Barri and look where you are going. Expect: a street that
   bends makes you want to see what is round it, and the leash does not catch on
   the walls more than it did.
2. Do: stop in each square. Expect: you can tell the five apart by their floor
   alone, and you read the square's name in it without looking for it.
3. Do: find out the name of the street you are in. Expect: you look at the corner
   house, as you would in Barcelona.
4. Do: press V. Expect: the plates on poles look like they belong with the barri's
   big one, and you can read them all.
5. Do: watch the ground for a minute. Expect: the clouds' shadows make the light
   livelier and never look like dirt or like something to step round.

Fun 1-5, and why:

## 2av. Surprises in the street (feel)

`--mission=res://data/missions/el_barri.json`, and one kind after another with
`--surprise=ball`, `bubbles`, `plane`, `sheet` or `swifts`

1. Do: walk El Barri for five minutes without knowing what comes. Expect: you smile at
   least twice, and nothing gets on your nerves.
2. Do: play with the football (`--surprise=ball`). Expect: you run after it by yourself,
   and forget the walk for a moment.
3. Do: get under a falling sheet (`--surprise=sheet`). Expect: you laugh, and want to do it
   again. Then say whether the human should react to the cape.
4. Do: listen to the swifts (`--surprise=swifts`). Expect: a summer evening in Barcelona,
   not a noise.

Fun 1-5, and why:

## 2aw. The big-heads at the Festa (feel)

`--mission=res://data/missions/festa_de_gracia.json`

1. Do: go near the giants in Plaça de la Vila. Expect: a big-head comes after you with a
   broom, and you want to run.
2. Do: pull the leash tight across one's shins. Expect: they sit down with the head on
   backwards, and you want to do it to the other two.
3. Do: walk the rest of the Festa. Expect: they add to the square without getting in the
   way of the rosette and the giants' legs.

## 2ax. The lanes of El Gòtic (feel)

`--mission=res://data/missions/gotic_far.json`

1. Do: walk it all and look down each lane as you turn into it. Expect: they bend like
   an old town's, no two the same, and you want to see what is round the next one.
2. Do: pull hard where a lane swings. Expect: the leash slides along the walls as it
   does in a straight street, and your human does not get stuck.
3. Do: zoom out (`V`) and find the lane you are in by its name, then zoom back in and
   find that name on a corner. Expect: both are quick.
4. Do: walk close by a wall with the camera behind a house. Expect: you still see
   yourself, and the floor inside the house does not catch your eye.

## 2ay. The streets of El Raval (feel)

`--mission=res://data/missions/raval_far.json`

1. Do: walk it all. Expect: every stretch turns its own way, and it feels like El Raval,
   not like El Gòtic with other colors.
2. Do: run down Carrer d'en Robador with the leash tight. Expect: no wall stops you where
   you see none, and none lets you in.

## 2az. La Nit de la Cremada (feel)

`--mission=res://data/missions/badalona_cremada.json`

1. Do: walk down Carrer del Mar toward the first devil. Expect: the fork going up and the
   glowing disc give you time to hold your human back.
2. Do: leave your human outside and dance under the sparks. Expect: it is worth it, and
   nobody is hurt.
3. Do: pull the leash tight across a devil's shins. Expect: they sit down and the sparks stop.
4. Do: walk down to the sand, press Y (LB) when it says so, and stay till he falls in. Expect:
   the drones, the fire and the crowd make it the high point of Badalona.

## 2ba. The look button (feel)

`--mission=res://data/missions/gotic_far.json`

1. Do: press Y (LB) at the cathedral, once with a tap and once held. Expect: the camera is there
   before you wonder where it went, and back as soon.
2. Do: keep walking while you look. Expect: the dog goes where you were steering, with no jerk.
3. Do: walk on past a few more sights. Expect: the prompt is a tip and not a nag.

## 2bb. Floors for the squares (look)

`--mission=res://data/missions/gotic_far.json`, then the same in Barceloneta and El Raval.

1. Do: zoom out over a few squares. Expect: each has its own floor, and none looks like a
   carpet laid on top.

## 8. Co-op (feel)

`--players=2 --mission=res://data/missions/gotic_far.json`: the new walks
with two pairs. Expect: both pairs fit through every street. Result:

## If something is wrong

A bug you find is a missing check (`AGENTS.md`). Note the walk, the flags
and what you did; the replay is in `user://replays/`.

## 2bc. Badalona's seafront (feel)

`--mission=res://data/missions/badalona_port.json`

1. Do: walk to the port over the red bridge. Expect: the shore is in the order you know, and you
   could say where you are at any point of it.
2. Do: stop on the bridge till a train comes. Expect: it goes under your feet and is worth waiting
   for.
3. Do: take the steps with the leash taut. Expect: neither of you catches on a wall or a rail.
4. Do: walk out to the lighthouse. Expect: a good end to a walk, with the whole shore behind you.
5. Do: look round the port's square, the monkey by the pier and the painted underpasses. Expect: it
   is Badalona to somebody who knows it, and nothing there is in the way.

## 2bd. A swim at Badalona (feel)

`--mission=res://data/missions/badalona_bany.json`

1. Do: go past the pools to the dogs' beach, through its gate on the left, and straight in.
   Expect: it goes from walking to wading to swimming with no jolt, and you want to see their face.
2. Do: swim out to the floats and along them. Expect: slower than land but not dull, and it is
   clear how far you may go.
3. Do: get out and wait a second. Expect: she shakes herself, and you see the drops.
4. Do: wait for a train at either end of the promenade. Expect: it comes out of the haze and is
   lost in it again, with nothing across the tracks that looks painted on.
5. Do: play `badalona_far`, which has wind, and look up at the town hall. Expect: four real flags
   that stir in the breeze and stand out in a gust; no Dimoni on the beach.

## 2be. A more real Badalona (look)

`--mission=res://data/missions/badalona_walk.json`

1. Do: walk down Carrer del Mar from the square and look into the side streets. Expect: no two
   fronts alike, and a street you could have walked down.
2. Do: go along the Rambla both ways. Expect: palms on both sides, terraces, and flats and low
   houses mixed as they are in a real town.
3. Do: look at the station from the Rambla. Expect: brick, cream stone, a clock, and it reads as
   the station before you read its name.
4. Do: walk the human through a terrace and round the monument. Expect: the leash catches on
   the posts and boxes, and neither of you gets stuck.
5. Do: play De Plaça en Plaça (`badalona_places.json`): the metro, the park, the dancers, the
   court. Expect: every square tells itself apart, and the dancers let you in.
