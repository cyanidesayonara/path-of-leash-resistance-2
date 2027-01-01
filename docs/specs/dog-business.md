# Spec: dog business

Status: draft 1, 2026-12-12 (backlog 25). Sniff, mark and dig: the dog's
own errands, each on its own button with a prompt where one fits (decision
19), and goal kinds for missions (docs/specs/missions.md). Sources: PoLR 1's
`main.gd` (hydrant sniffs, marking with the pee button, over-marking) and
`systems/buried_finds.gd` (digs). Numbers are PoLR 1's where it had them;
lines marked [inference] are our own design reasoning.

## What it must do

1. **Three buttons.** Sniff, mark and dig are held, each on its own button
   (InputFrame bits SNIFF, MARK, DIG). Holding one stops the dog where she
   is: she does not walk while she is busy, as when planted, but she does
   not brace either, so the leash can still drag her off.
2. **Spots come from the registry.** A kind lists what a dog can do at it
   (`"business": ["sniff", "mark", "dig"]`): poles worth a sniff and a mark
   (lampposts, trees, bollards, the hydrant), things worth a sniff (benches,
   bins, the kiosk, cafe tables) and soft ground worth a dig (a tree's pit,
   a flower bed). Every solid of such a kind is a spot; no layout changes.
3. **Doing it.** Held within REACH (0.45 m) of a spot's edge that offers it
   and that this dog has not done there yet, while she is nearly still
   (under STILL, 0.6 m/s), the act fills: sniff 0.8 s, mark 0.7 s, dig
   1.3 s (PoLR 1). Full, it is done at that spot for that dog for the rest
   of the walk. Let go, or get dragged faster than STILL, and it empties:
   a yank interrupts it (PoLR 1). The nearest fitting spot is the one.
4. **The bladder.** Marking draws on a per-walk tank: full at the start,
   0.16 a second while marking (PoLR 1: about nine marks). Empty, a mark
   cannot start. [inference: no refill until drinking comes.]
5. **The prompt.** Near a spot with something left to do, the screen says
   which key does what there ("E sniff, Q mark: the lamppost"), and while
   an act fills it shows how far along it is. The keys are drawn as key caps
   and the filling as a bar (`ui/hud_kit.gd`).
6. **The dog shows it.** While busy the dog's body dips its nose (sniff,
   dig) or tips to one side (mark) in the capsule view; poses proper come
   with the rigged dog (ART_DIRECTION.md, hero actions).
7. **Goals.** Missions gain kinds `sniff`, `mark` and `dig`: `count`
   (default 1) acts of that kind by any dog since the start, or, with
   `solid`, that act done at that one solid by any dog.
8. **In the sim, in the hash.** `DogBusiness` steps per dog in
   `SimWorld.step` before the dogs move, and writes its state into the
   hash: the act, its progress, its spot, the bladder, the done bits per
   spot and the counts of each act.

## Keys

| | Sniff | Mark | Dig |
|---|---|---|---|
| Player 1 (keyboard) | E | Q | F |
| Player 2 at a shared keyboard | . (period) | , (comma) | / (slash) |
| Pad | X | Y | B |

Q, E and F sit by WASD; the playtest hub takes Q and F only on its own
screen, never in play. Player 2's keys sit by the arrows. Keys are
physical, so the layout does not matter.

## Tests

- `tests/unit/test_dog_business.gd`: the spots from the registry; each act
  fills in its time and is done once per dog per spot; letting go or being
  dragged empties it; a spot that does not offer it, or one too far,
  does nothing; the bladder runs out; holding stops the dog; the state is
  in the hash.
- `tests/unit/test_mission.gd`: the three goal kinds, by count and by solid.
- `tests/scenario/test_dog_business.gd`: on the plaza, with inputs only, a
  dog walks to a lamppost and sniffs and marks it, and a yank mid-mark
  interrupts it.
- Drive `tools/drives/business.json`: the prompt by a lamppost, a sniff
  filling, a mark, a dig at a tree.

## In the open

Loose earth is a spot to dig, and sometimes there is something under it
(`buried-find.md`). Away from any spot the buttons only stop the dog, but for three of them:
Perla digs anywhere, Millie smells what is where, and Pep barks on Mark
(`docs/specs/dog-traits.md`). None of it counts as business done.

## Out of scope here

Bark, poop and bag, pick up and drink (backlog 25 names sniff, mark and
dig); over-marking other dogs' marks (with free dogs); puddles and marks drawn on the ground.
