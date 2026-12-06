# A strict review of PoLR 1 (2026-12-06)

Written from about ten screenshots and before/after sheets, the design and
process docs, and repo statistics. The game was not played for this, and the
audio was not judged. Its purpose is to make PoLR 2 better, so it is blunt.

## Verdict: 6/10

A real one-line hook over an honest rope simulation with more depth than
most physics comedies. Cohesive, often handsome code-drawn art. But the game
measures itself in quantity (55 walks, 15 goals each, 7 dogs, wardrobe,
dares, letter tokens, par times, training), while the thing its pillars say
matters most, readable physical comedy, is small on screen and samey from
walk to walk. As a free or cheap web and Windows game it beats most of itch:
polished, generous, original. It is not yet a game people send to friends.
Cut to its best 15-20 walks with the camera pulled in, it could be a 7.5.

## What is genuinely good

- **The honest rope and the leash conversation.** The verlet rope is the
  physics: wraps, stick-slip, whirl and fling, written down and tested.
  Steady pulling leads your human; hauling drains patience and earns a
  telegraphed "Hey!". Systemic comedy, exactly pillar 1.
- **Sharp pillars, enforced in code.** Payload not AI, soft failure, every
  human event telegraphed 0.8 s ahead.
- **Art that holds together.** The Trencadis palette, night light spilling
  from shopfronts, panot tiles, Catalan signage, El Metro, the Montserrat
  rack railway: a sense of place few code-art games reach. Three languages.
- **Shipping discipline.** 1.0 in July, 1.79 now, released from tags to itch
  (web and Windows) and the Microsoft Store.
- **Tooling far beyond hobby level.** About 300 test files, shot sweeps with
  pixel diffs, behaviour snapshots, audits, text lint, draw-call budgets.

## What to improve most, ranked

1. **The comedy does not read at that camera distance.** The dog is about
   25 px, the human a disc with a phone, under a heavy HUD. The human's
   acting lives in the films, not on the walk.
2. **55 walks, one structure.** Every walk is a vertical corridor out to a
   gate and back; every chapter is four walks, a chase, four walks, a chase,
   a boss; every walk opens on the same banner and "GOALS 0/15". 825 goals of
   checklist: the dressing changes, the play mostly does not.
3. **The world is not reliably solid** (265 of 351 hydrants walked through;
   chase threats through 91 things), fixed only after the campaign was
   declared complete. Physics comedy needs a solid world.
4. **Too many systems at once.** Five meters, fifteen goals, letter tokens,
   dares, banners and bubbles, all at the start. Much of it serves
   completionism, not a pillar.
5. **The difficulty curve was never decided.** "The current build is easy"
   sat in the open questions; bosses and chases were tuned late.
6. **Save wipes and churn.** The plan went 41, 51, 55 walks; progress was
   reset twice in three days in November.
7. **Audio is unverified by outside ears.**
8. **The human's character lives in speech bubbles,** not in their body.

## Process: what worked

AGENTS.md as a map; feel cards and "acceptance means Santtu played it";
audits as machine checks; changelog fragments; the CI budget after the
GitHub incident; behaviour snapshots making a 13,700-line file refactorable.

## Process: what did not

- **Output outran the only real test, playing by hand.** About 1,940 of
  2,385 commits landed in October and November, peaking at 128 in a day.
  The WIP limit drifted from 5 to 8 instead of production slowing down.
- **Phase gates were skipped.** Phase 1's exit test ("a friend plays
  unprompted and laughs at least once") was never marked met; the Phase 2
  vertical slice and the 2D-versus-3D spike were never done, yet content grew
  to 55 walks. No outside playtest notes exist. The biggest miss.
- **Agent audits rubber-stamped.** One audit gave 14 of 16 walks "no
  finding" while its own notes described props walked through.
- **Docs drifted.** Limits disagreed between files; handover files kept
  appearing despite "write none"; 29 stale worktrees; stray files in the
  root; a 9,690-line changelog.
- **Content as code.** 127 per-walk branches in main.gd; 2,000-3,500-line
  walk modules; the single pair assumed in about 1,900 places.
- **What can be counted won.** Walks, goals, tests and ghost totals have
  counters; fun has none, so it lost.

The process changes this review led to are in `docs/PROCESS.md`. Santtu
disagrees with point 2 as a reason for fewer levels: he finds PoLR 1 varied
enough and wants many levels in PoLR 2, made more consistent (decision 17).
