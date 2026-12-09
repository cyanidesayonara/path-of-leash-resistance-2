# Golden replays

The best moments the game has made, kept so that tuning and refactors
cannot quietly kill them (backlog T7, `docs/PROCESS.md`, Golden moments).
Each golden is two files: `<name>.plr2`, the replay, and `<name>.json`:
what makes the moment golden, its expectations, its pin and every time it
was blessed. `tests/scenario/test_goldens.gd` plays every golden into
today's sim (`tests/lib/golden.gd`). It holds when:

- the replay is unchanged (its sha256) and the soak's invariants hold every
  tick, as for a replay case (`tests/replays/`);
- its expectations are met: by default each pair's
  whirls, flings and yanks, the events the moment is made of;
- the pin is met, exactly, on Windows and Linux (docs/specs/determinism.md):
  the state hash every 600 ticks and at the last tick, and every pair's
  leash numbers (`tests/lib/leash_probe.gd`, summary).

## Keeping a moment

    python tools/golden.py add <pr> <item> --name whirl-off-post --moment "..."
    python tools/golden.py add <pr> <item> --flag <n> --name ... --moment "..."
    python tools/golden.py add <file.plr2> --name ... --moment "..."

A PR number takes its newest playtest in `out/playtest/`; the item may have
passed or failed, what matters is the moment. `--moment` says, in a line,
what happens and why it is worth keeping. `--expect "metric op number"`
(the grammar of `tests/replays/README.md`) replaces the default counts:
hold what the moment is about, loosely enough for another platform. A
moment with no whirl, fling or yank needs its own `--expect`, since the
counts would all be zero and say nothing about it. The tool plays the
golden before it writes anything here. Aim for 10-20 short
moments: a perfect fling, a triple wrap, a chain reaction. `python
tools/golden.py` lists them.

`--flag <n>` takes the item's nth flagged moment instead of its whole try:
the replay Santtu kept with M while playing, which ends at the flag
(`docs/specs/playtest.md`, Flagging a moment). The golden's source keeps
the flag and its note. It is still the try from its start, since a replay
cannot start mid-session: a flag five minutes in is a five-minute golden,
which adds about 25 s to every test run, and its whirl, fling and yank
counts are the whole try's, not the flagged 20 s. `add` prints the
length. Prefer moments flagged early in a try. A moment flagged in free play is
`free-flag-<n>.plr2` in the run's folder: add it as a file.

## When a change moves one

The test fails with the first checkpoint that moved (the sim may have left
the pin at any tick before it) and every number that did.
If the change should not move it, the change is wrong. If it should (new
tuning, a fixed bug, a reworked system), bless it again:

    python tools/golden.py bless whirl-off-post            # what moved, writes nothing
    python tools/golden.py bless whirl-off-post --reason "the hand turns slower (backlog 23)"
    python tools/golden.py bless --all --reason "..."

The reason is kept in the golden's blessings, so the pull request shows it
next to the change. A golden is blessed only while its expectations hold:
when the moment itself is gone (no whirl any more), fix the change, or say
what it should reach now with `--expect`, which the reason must then
explain; `--expect` with a reason also tightens a golden that has not
moved. A blessing records the commit it was made on, with `+` when the
tree had changes, which it usually has: the blessing is part of the commit
that follows.

A golden's pin, expectations or replay change only with a new blessing
appended to the old ones, its reason non-empty and its `final` the pin's
last hash. `python tools/check.py goldens` (part of `run_tests.sh`) holds
that against HEAD and against the merge base with origin/main, and
`tools/pr_check.py` against every pull request's base, so a hand edit
fails there even where the pin is not played. A golden added on a branch
has no base to hold it against until it merges.

## Windows and Linux

The sim plays a replay to the same bits on Windows and Linux
(`docs/specs/determinism.md`, backlog T8), so a golden blessed on one
holds its pin exactly on the other: CI's Linux run checks every pin on
every pull request. A blessing records the platform it was made on. Other
platforms (ARM) are not measured yet.

## A long replay is fragile

Any change to the sim, down to the last bit of a float, can move a pin,
and the leash numbers are chaotic at single precision: a turn of the hand
one float32 ulp larger swings a golden's `reach_lost_max` by half a meter.
In a long free-play replay that grows into a different moment, the
recorded input no longer fitting where the bodies now are. T8 turned
`whirl-off-post`'s five whirls into three, its first three on the same
ticks and the last two gone, because by 21 s the human stood 0.3 m from
where the recorded laps expected.

Keep goldens short, a few seconds round the moment, so the moment is most
of what they hold. `trim` cuts one after its moment and pins it again:

    python tools/golden.py trim whirl-off-post --seconds 23.5 --reason "..."

Without `--expect` it takes today's whirls, flings and yanks as the
expectations; it refuses a cut that fails them. Play the cut replay on
`main` too (`tools/replay_case.gd --golden` in a worktree of it): if the
counts agree there, the expectations hold what the moment was, not what
one change made of it. `whirl-off-post` was cut at 23.5 s, after its third
whirl, where main and T8 both whirl and fling three times.
