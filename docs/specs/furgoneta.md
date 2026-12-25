# The Fur-goneta

A dog groomer's van that is a dog: an original design brought over from
PoLR 1 (its catalogue row says Keep). It is a gag, not a goal: nothing asks
for it and nothing is lost by walking past.

## What it is

- One kind, `fur-goneta`, a solid box 2.2 by 2.4 by 4.4 m that stops bodies
  and catches the leash. It can be sniffed and marked.
- It stands in Gràcia, near where the first walk ends, and in Badalona.
  Another barri gets one by placing the kind in its layout.
- It faces +z, turned by its yaw.

## How it looks (`world/furgoneta.gd`)

A gos d'atura, the Catalan sheepdog, on wheels: a pale snout over the bumper
with a black nose for a badge, a combed fringe over the windscreen, ears down
the front corners, a turquoise collar with a gold tag, and its name on a bone
on each side. The coat is real locks, silver as far as the wash has got and
muddy behind, with suds where the two meet. The hubcaps are paws. It must not
look like any van from a film: gray and silver, never one tan shag.

## What it does (`view/furgoneta_view.gd`)

- Asleep, lids down, until a dog comes within 9 m. Then it wakes, its eyes
  follow that dog, it pants and its tail goes faster the nearer the dog is.
- A sniff or a mark finished on it, or a bark within 6 m from a dog who
  barks, sets it off: the horn, "AWOOGA!", lamps flashing and the wipers,
  which are its eyebrows, going up and down. At most once in 1.4 s.
- It only reads the sim. Replays and goldens cannot tell that it honked.

## Not yet

The groomer's dare from PoLR 1 (tricks for a fresh coat) waits for dares.
Nobody can climb on it: that needs a jump every dog has.

## Checks

`tests/unit/test_furgoneta.gd`: it stands in both barris, its mesh fills its
collider and stays inside it, it sleeps and wakes, a sniff makes it honk once
and a far bark does not.
