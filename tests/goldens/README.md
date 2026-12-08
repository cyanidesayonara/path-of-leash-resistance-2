# Golden replays

The best moments the game has made, kept so that tuning and refactors
cannot quietly kill them (backlog T7, `docs/PROCESS.md`, Golden moments).
Each golden is two files: `<name>.plr2`, the replay, and `<name>.json`:
what makes the moment golden, its expectations, its pin and every time it
was blessed. `tests/scenario/test_goldens.gd` plays every golden into
today's sim (`tests/lib/golden.gd`). It holds when:

- the replay is unchanged (its sha256) and the soak's invariants hold every
  tick, as for a replay case (`tests/replays/`);
- its expectations are met, on every platform: by default each pair's
  whirls, flings and yanks, the events the moment is made of;
- on Windows, where goldens are blessed (One platform, for now, below), the
  pin is met: the state hash every 600 ticks and at the last tick, and
  every pair's leash numbers (`tests/lib/leash_probe.gd`, summary),
  exactly.

## Keeping a moment

    python tools/golden.py add <pr> <item> --name whirl-off-post --moment "..."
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

## One platform, for now

The pin holds only where it was blessed. The Windows and Linux builds of
Godot 4.7 differ by the last bit of a float from tick 3 of PR 15's
playtest replays (`HumanSim.follow_leash`: `Vector2.angle_to` and
`rotated`, which call the C library's trigonometry), and a free-play
replay grows that into
centimeters and different leash numbers within seconds. The whirls,
flings and yanks matched in every replay measured. So goldens are blessed
on Windows, where every change is tested before its commit
(`tools/run_tests.sh`), and CI's Linux run holds their expectations and
invariants only. `golden.py` refuses to add or bless anywhere else, and the
check refuses a pin from anywhere else. Backlog T8 makes the sim the same
on both; then every platform holds the pin.
