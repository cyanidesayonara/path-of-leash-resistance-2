# Where you are and where to go

Decision 60, Santtu, 2027-01-01: "I think the HUD should do most of the work in terms of
telling you where you are and where to go. Maybe we could have a mini map and some kind
of arrows and lines directing you where to go. And then just keep the real world clean
of these kind of signs."

## Where you are

The banner at the top says the square or street the dog is in, not the nearest name: a
square is its own paving, a street is the strip between its houses. Between two it keeps
the last one, so that it does not flicker.

## The small map

A round map in the bottom left corner, 60 m across, turned so that up is where the
camera looks. Houses are blocks, streets the light between them, parks green, water
blue. On it: you, the other dog in co-op, your human and the goal.

- **The line.** From you to the goal along the streets, never through a house.
- **The arrow.** When the goal is off the map, an arrow on its rim points along the
  line, with how many meters are left to walk.
- A walk without a goal has neither.

The line leads to the nearest thing left to do and stays with it until another is 12 m
nearer; on a first walk, to the lesson's turn; when all is done, to where the walk ends.
What else there is to do is a smaller mark. Hidden on the title, in photo mode, in films
and zoomed out (V), where the big map says it all, and in a walk with no named streets.

It is one picture drawn when the barri loads and one shader, so a frame costs two draw
calls and no search: the way is found again only when the dog has left it or the goal
has moved. Settings turn it off.

Nothing of it is drawn in the world. `view/street_map.gd` makes the picture and finds the
way (0.1 to 0.2 s at load), `ui/mini_map.gd` draws, `app/session_way.gd` tells it where
everybody is. `tests/unit/test_street_map.gd` walks from the start to every goal of every
walk and through no house.
