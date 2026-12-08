## 2026-12-08 - The leash leaves the human and the dog alone

- Fixed: the leash wound round the human holding it, walking or whirling
  (PR 13 and PR 15 playtests). The leash hand now follows the leash round
  the body, held out on the side it leaves, so a leash round the waist
  unwinds. Even a dog at heel behind her human used to put half a turn of
  leash round them.
- Fixed: a whirl reeled the dog back to the post, a little each lap, and a
  fling dragged her after the human (PR 15 playtest). She is now the
  anchor: the human swings from her and goes where the leash lets them.
- Changed: the fling leaves 35 degrees outward of the orbit and clears the
  post. A leash lying on the pavement slides under a person's shoes (the
  bottom 0.25 m of the body lets it through), so slack cannot ring the
  human's feet. The dog's body still pushes it at any height.
- Added: the leash lab (`bash tools/leash_lab.sh`): eleven scripted leash
  scenarios measured tick by tick, with a report and per-tick traces, and
  a test holding the leash's promises across all of them
  (docs/specs/leash.md lists the moves, their costs and the numbers).
