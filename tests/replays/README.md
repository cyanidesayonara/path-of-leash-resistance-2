# Replay cases

A playtest item that failed, kept as a regression test (backlog T4). Each
case is two files: `<name>.plr2`, the replay `tools/play.py` saved for the
item, and `<name>.json`, which says where the replay came from and what it
should reach. `tests/scenario/test_replays.gd` plays every case into
today's sim (`tests/lib/replay_case.gd`). A case passes when the replay is
unchanged (its sha256), the soak's invariants hold every tick
(`tests/lib/soak.gd`, without the camera) and every expectation is met.

## Adding one

    python tools/replay_to_test.py <pr> <item>

A PR number picks that pull request's newest playtest where the item
failed; the tool names the run and the item's card line before it plays,
since item numbers differ between cards. With no expectations it writes
nothing: it plays the replay and prints every pair's numbers
(`LeashProbe.summary`: `own_wrap_time`, `dog_pulled_back`, `whirls` and
the rest, columns in `docs/specs/leash.md`) and which leash promises the
run breaks. Pick what the failure was about and write it as an
expectation:

    python tools/replay_to_test.py 15 1 --expect "own_wrap_time <= 0.1"

An expectation is `metric op number` (`<=`, `<`, `>=`, `>`, `==`), held by
every pair, or by one pair as `metric/1 op number`. `--promises` adds
`leash promises`, every limit the leash matrix test holds, which tightens
as the matrix does. An item that did not fail is kept only with
`--any-result`; a case of the same name is replaced only with `--force`.

The tool plays the case before it writes anything to this folder, and
takes a script error, a timeout or an unfinished run as a case that never
ran. A case file without the replay's sha256 or without an expectation,
an expectation for a pair the replay does not have, and a run that stops
early all fail: a case never passes by holding nothing.

Write the case before the fix, on the branch that fixes it: it fails until
the fix lands. The fix starts with the check (AGENTS.md).

A moment found long before its fix (a flag on an item that passed) may be
kept sooner as a no-worse ceiling: expectations just above today's numbers,
a `why` in its file naming the backlog item, which tightens them to the
real limit when it lands.

## What a case can and cannot say

- The replay is the dog's input, tick by tick. Today's sim may answer it
  differently from the build it was played on, so after a sim change a
  case tests the same input, not the same moment: once the fix changes
  what happens, the player's later input no longer matches the situation.
  The tool and the test print the tick where today's sim leaves the
  recording. Expectations about the whole run (no tangle ever, no breach)
  survive that; ones about a single moment do not, so do not write them.
- Every leash promise is too strict for a free-play replay. Santtu passed
  PR 15 items with `dog_pulled_back` at 0.34 m over five whirls and
  `own_wrap_time` at 0.11 s with two pairs crossing. Hold the number the
  failure was about, with the matrix's limit or a looser one.
- A case is not a golden replay (`tests/goldens/`): it never pins a state
  hash. A failure becomes a case; a great moment becomes a golden.
- A replay over 1 MiB is refused; play the moment again in a shorter
  session.
