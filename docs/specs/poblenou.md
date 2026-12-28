# Spec: Poblenou and Els Encants

Status: built, 2026-12-26 (decision 50, backlog 78), awaiting his look. The
sixteenth barri. The Fòrum is not part of it: it is a flat square by the sea
with one blue triangle on it, and gets its own thing or none.

## What it is

The old factory quarter by the sea: brick mills with a chimney each and
nothing left to burn, half of them offices with table tennis in them; a
Rambla that belongs to whoever lives there, with old people on every bench;
crossings given back to people, painted yellow and set with picnic tables;
and at the top, under a roof like a dropped mirror, the flea market. *Encant*
is an old word for an auction, and the market still holds one three mornings
a week, from seven to nine. The human has not noticed that a nod is a bid.

Real places keep their names. The tower by the market is "the tower". Stalls,
bars, the horchata counter and the offices are made up.

## The map

160 x 250 m, level, north at the top, open to the sea in the south.

- **Els Encants** (north): stalls and rugs on the ground under a high roof in
  folded mirror, on thin poles. It shows the market upside down.
- **The tower** east of it: tall, round, rounded off at the top, in a skin of
  small panels from red at its feet to blue. After dark it glows.
- **The Superilla**: a street with no cars. Yellow paint, planters, picnic
  tables, two table-tennis tables.
- **The mill**: brick, saw-toothed roof, a yard with its chimney. The first
  walk goes in at its gate and out by its passage.
- **Rambla del Poblenou**: plane trees over the walk in the middle, benches,
  the horchata counter with its tables out.
- **The promenade and the Bogatell beach**, with the breakwater.
- **Two long streets**, one down either side, for the third walk.

## The chair tower

`sim/chair_tower.gd`. PoLR 1's stall had one that wobbled. The seller has put
every chair they own into one tower, higher than the stall, and is putting on
one more. **The leash can hold it up.**

It is a post to the leash, like a lamp. It stands quiet until somebody is
near, then every so often another chair goes on, and it starts to lean:

| The leash | What the tower does |
|---|---|
| not on it | leans on, slowly at first, and comes down after 5 s |
| round it and slack | the same |
| round it, tight, pulling against the lean | comes back up. Upright, it is saved: the goal |
| round it, tight, pulling with the lean | comes down sooner |

The pull is the leash's own: from the tower toward the dog and toward the
human, added, hers counted twice, because she leans back and they only stand
there. So she runs round the far side and digs in, and a slack leash is as
useless as a slack leash is.

- It only starts while somebody is within 6 m: a leash can get there.
- The strip it will fall on is drawn on the ground from the first wobble,
  chalk and then amber, and it creaks.
- A human under it when it lands is knocked down, and it is a crack where
  traffic breaks the phone. A dog is not hurt: chairs land round her.
- The seller, sitting in the one chair not in it, stacks it again, one chair
  at a time, 8 s, and says something.
- It never falls because the leash is on it, only because of which way it is
  pulled. No trap: the leash comes off as from any post.

## The walks

1. *Dels Encants a la platja*: hold the tower up once, the market, the
   Superilla, the Rambla, the sea.
2. *Rambla amunt*: back up from the beach, at the light of the evening.
3. *Les xemeneies*: the long way, by both streets and the mill's yard; two
   cracks and no more.

And its Llista, a sight film (the market upside down in its own roof) and the
L4 and L1 stops that are on the map already, shut.

## Checks

The table above, each row a test; the tower falls on nobody who left the
strip; both leashes of two pairs count; the map and its walks audit clean; a
barri recognized without its name (decision 46): the mirror, the tower and a
chimney are each in sight from the start; bots play the walks and the Llista;
a do-nothing pair by the stall is hit at most once a fall.
