# Spec: small scenes

Status: draft 1, 2027-01-02. Backlog 105 d (with 89 and 90): 231 of 342 goals
were of five kinds, and a sniff at a table is over before it is funny. A scene
is a few people busy with something of their own, and one thing a dog can do to
it. The Barceloneta has the first four, for Santtu to play before any other
barri gets one.

## What it must do

1. **It runs by itself.** Nobody waits for the dog: the cook cooks and the gull
   steals whether she is there or not. Each is there on every walk in the barri
   and in the free walk, asked for or not. None is out for a boss, for a walk
   through empty streets or for a walk of lessons.
2. **One idea each, seen from across the street.** What they are about to do
   is shown before they do it, for at least 0.7 s.
3. **Nobody is hurt and nothing is lost.** Done wrong, it starts over.
4. **It stands within a leash of the walk**, so she has to hold her human there
   or be quick.
5. **A goal**, kind `scene`, with `what` the scene and `count` how often
   (default 1). The trick in the combo is the scene's own, worth 300 each.

## The four

| `what` | Who | What she does | Trick |
|---|---|---|---|
| `grill` | a cook and his sardines, by the beach bar | takes one while his back is turned | SARDINE |
| `bury` | a child and a father asleep on the sand | digs the three heaps round him, and the sand lands on him | SAND NAP |
| `lunch` | a fisherman asleep by his sandwich, and a gull | sees the gull off three times | GUARD DOG |
| `photo` | a couple and a phone on a tripod | is in the picture when it goes off | PHOTOBOMB |

### The grill (`sim/scenes/grill_scene.gd`)

His back is turned for 1.8 to 3.6 s, he looks round over 0.7 s, and he looks for
2 s. Her nose at the grill (1.25 m from its middle) for 0.6 s with his back
turned and the sardine is hers. Within 2.2 m while he looks and he shouts, she
starts over, and he minds the grill for 3 s. Then he goes back to his talk. After a theft he counts them for 6 s.

### The father (`sim/scenes/bury_scene.gd`)

Three heaps (kind `sand_heap`) are ordinary spots to dig
(`dog-business.md`). Each one dug covers a third of him. At the third he is all
sand but his head and his toes, and 1.2 s later he wakes up. Once a walk.

### The sandwich (`sim/scenes/lunch_scene.gd`)

With a dog within 10 m the gull comes down 3.4 m from the sandwich on one of
three sides, and hops to it at 1.1 m/s. A dog within 1.8 m of her, or one who
barks within 6 m, and she is off; 1.2 s later she tries another side. Three
times and she gives up: he wakes up to a good dog. If she gets there, it takes
her 1 s to have it: he unwraps another in 6 s and the count starts over.

**The dog can have it herself**: Sniff held at it for 0.8 s. That is a SNACK, and
no help with the goal.

### The photo (`sim/scenes/photo_scene.gd`)

They take their places (2 s), the phone counts three beeps (3 s), and it goes
off. They look at it for 3 s and take another. In the picture is whoever
stands between the phone and 2.5 m behind them, inside its angle. She has to be
there at the flash. If her human is in it too, they say so.

## Where they live

- `sim/scenes/`: `StreetScene`, the base of each (its place, its phase, how
  often it was won and by whom), and `StreetScenes`, the ones a layout has,
  `SimWorld.scenes`. In the state hash. Each has a stream of its own of the
  seed (`scene_<what>`).
- A layout gets one with its anchors, of kind `scene`: `scene_<what>` and what
  `StreetScenes.NEEDS` lists for it. A mission that asks for one the layout has
  not got does not load.
- `view/scenes/`: who is in them, people of the player's own human's make
  (`HumanBody`) and a small gull of La Gavina's. Drawn within 55 m.

## Numbers

In the scenes' own constants; the trick's points in `ComboSim.POINTS`. All are
first guesses for play.

## Cost

Six people of the human's make. Budget: under 0.1 ms of sim, and no more than
0.5 ms of the main thread with one scene in sight. Nobody is posed past 55 m.

## Tests

- `tests/unit/test_street_scenes.gd`: each scene won as the table says, and not
  won done wrong; the state in the hash; no scenes for a boss; a mission that
  asks for a scene that is not there fails.
- `tests/unit/test_street_scenes_view.gd`: everybody is there and nobody stands
  in anybody.
- The mission bots play Barceloneta's three walks to three stars.
- Drive `tools/drives/street_scenes.json`: each scene before and after, with its
  expects.
