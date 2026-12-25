# Spec: leash types (chain, bungee)

Status: draft 1, 2026-12-21. Source: `docs/IDEAS.md` (Leash types as play
styles, Santtu 2026-12-20). A session option for now: how a kind is
unlocked (a Llista reward, found in a barri) is not decided.

## What it must do

1. **A kind is a set of rope numbers.** `LeashKind` (`sim/leash_kind.gd`)
   holds each kind's reel, stiffness stretched and compressed, stretch cap
   and damping. `RopeSim` keeps them per rope; they default to its
   constants, so `standard` is the rope as it always was, and every golden,
   replay and hash is unchanged.
2. **Chosen before the walk.** `SimWorld.use_leash(kind)` sets every
   pair's rope and the tug's reel before tick 0. `--leash=standard|chain|bungee`
   chooses it for a session; a drive may name a top-level `"leash"`; an
   unknown kind walks standard. A re-clip keeps the kind.
3. **The replay carries it.** Replay version 3 writes the kind after the
   mission; older files read as standard.
4. **Each kind reads at a glance.** The chain is a thicker steel tube
   tinted by its pair's color; the bungee is a fat cord that thins as it
   stretches. The tension, yank and whirl colors are unchanged.

## The kinds

| Kind | Reel | Stretched k | Compressed k | Stretch cap | Damping | Reach in the street pull |
|---|---|---|---|---|---|---|
| standard | 5.0 m | 0.9 | 0.05 | 1.15 | 0.94 | 5.7 m |
| chain | 4.0 m | 1.0 | 0.12 | 1.03 | 0.88 | 4.1 m |
| bungee | 4.5 m | 0.35 | 0.05 | 1.6 | 0.97 | 7.2 m |

Reach is the farthest collar-to-hand distance in two seconds of a pull
across the test street (`tests/scenario/test_leash_kinds.gd`).

- **Chain.** Short, stiff and heavy: it gives nothing and settles at once.
  It never stretches far enough for the human to warn or yank: the stretch
  cap moves both ends instead, so a pull on a chain drags him at once.
  Whether that reads as heavy or as unfair is the first thing to play.
- **Bungee.** Soft and long-reaching: it stores the pull and gives it back
  when she stops. Past 1.35 stretch a segment may cross a pole
  (`SIDE_LOCK_STRETCH`), so a hard-pulled bungee slips its wraps.

## Not yet

- The chain's clank and the bungee's twang (LeashSound reads tension only).
- The bungee's fling: a launch speed from stored stretch.
- The retractable leash (a held button changes the reel) and the double
  leash (two dogs, one human).
- Unlocks, and a pick in the walks menu.

## Tests and drives

- `tests/scenario/test_leash_kinds.gd`: standard hashes as before; an
  unknown kind is standard; each kind's numbers on both pairs and the tug;
  the chain holds her closer and the bungee lets her farther than standard;
  a re-clip keeps the kind; ten seconds of wild two-pair input stays finite
  and within each cap.
- `tests/unit/test_replay.gd`: the kind survives a round trip and a cut;
  a version 2 file reads as standard.
- `tools/drives/leash_chain.json`, `tools/drives/leash_bungee.json`: the
  pull, its shots and expects on the reel and the stretch.
