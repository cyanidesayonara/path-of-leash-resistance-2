# Process

How PoLR 2 is made, and the numbers that govern it. Draft 6, 2026-12-06,
from the PoLR 1 review (`docs/research/2026-12-06-polr1-review.md`) and
LESSONS.md. **Every process number lives in this file and nowhere else**;
other docs point here, and a lint (M1 item 13) fails any doc that states a
different number.

**These are guides, not locks.** Development never stops to wait for a
step. When a rule would block progress, work continues and the skipped or
deferred step goes on the backlog with a note. The rules exist so that
problems surface early, not to slow anything down.

## The numbers

| Rule | Value |
|---|---|
| Feel and choice changes awaiting Santtu's acceptance | about 8 |
| Santtu's play time (sets the budget below) | about 15 minutes a day, shared across all his games |
| Player-facing changes started per week | roughly what PoLR 2's share of that time can play |
| Open pull requests at once | 2 |
| Pull requests per day | 6 |
| File size cap (lines of GDScript) | 600 |
| CI minutes per pull request | 10 |
| Outside playtesters per milestone check | none required; any friend is a bonus |
| Feel card items per pull request | 3-5 |
| Look rounds | one a week, and one before each milestone check |
| Days CI keeps a pull request's build and proof | 5 |
| Seconds for the fast test tier (run_tests.sh --fast) | 30 |

Changing a number takes a short note in the retro log at the end of this
file (what happened, why it changes). Never a quiet edit.

## Adding a feature: the ladder

PoLR 1 was fun and vibe coded: features went in on "it seems to work" and
each one brought bugs with it. In PoLR 2 a feature climbs a ladder, and
each rung leaves something a check or a person can see. A pull request
says which rungs it climbed in its Ladder section; `tools/pr_check.py`
checks what files can show, on every pull request and before one is
opened. A rung skipped on purpose says why, in the pull request, in one
line. That is a decision on record, not a vibe.

1. **Spec.** `docs/specs/<feature>.md` before code: what it does, its
   tuning constants and their units, how it fails, which tests will prove
   it, what it may cost a frame. A new file in `sim/` needs a spec.
2. **Tests first.** Scenario tests from the spec, written to fail, then
   the code that passes them. Game code changes come with test changes.
3. **Sim, then view.** Rules in `sim/` (deterministic, replayable), the
   look in `view/`. A bug report is a replay; a replay is a test.
4. **Proof.** A drive in `tools/drives/` that shows the feature, so CI's
   before and after comment shows it. Agents read the sheet.
5. **Budget.** A visible change runs `bash tools/capture.sh` on both
   targets (`--target low` on the integrated GPU) and puts the numbers in
   the pull request. Over budget is a bug.
6. **Review.** A reviewer agent with only the diff and the sheet (Adversarial
   review, below). Every finding is fixed or answered in the pull request.
7. **Feel card and playtest.** Santtu plays it at its play level
   (Playtesting by risk): a feel or choice change merges after
   `playtested`, a look change goes into the next look round.
8. **Polish.** "Works" is not done. Before a feature is called finished:
   its readability clip, its feedback (sound, animation, camera), its edge
   cases from the playtest notes, and its golden replay if it made a great
   moment. Polish can be its own pull request; the feature stays open on
   the backlog until it lands.

A bug Santtu finds after all that is a missing check: the fix starts with
the check that would have caught it (skill `add-check`).

## Playtesting by risk

PoLR 1's biggest bottleneck: features merged that nobody had played. PoLR
2's first answer was to play every change; its playtests then showed where
playing pays (`docs/research/2026-12-14-automated-testing.md`): of 77 pull
requests played, 62 found nothing, and the findings came from mechanics,
camera, tuning and new UI. Of about 16 findings, about 11 were of kinds a
check can catch. So Santtu's play time goes where only he can judge, feel,
fun and choices, and the machine plays everything else first (decision 28).

### Play levels

Every pull request names its play level in a `Play:` line. The files
decide the lowest level it may name; `tools/pr_check.py` checks it, and a
lower level passes only with "- Skipped play: <why>".

| Level | What changes | Played |
|---|---|---|
| **Feel** | `sim/`, `ui/`, missions, controls, input, the camera, tuning numbers | every pull request, by Santtu, as below |
| **Choice** | Santtu is asked to pick (a light, a camera) | every pull request, by Santtu, as below |
| **Look** | art, dressing, styles, layouts, a barri built from tested parts, sound mixes | in the next look round, not on its own |
| **None** | tools, tests, docs, the site | not played; the machine checks it, and the laptop run stands in for Santtu running a tool |

When in doubt, the higher level. A look change that also moves a number a
player feels (a collider, a walk speed, a camera height) is a feel change.

**Feel and choice** changes count against the limit above. They merge
after `playtested` (the steps below).

**Look** changes merge on green checks and the agent's reading of the
proof sheet, labelled `look`, with a feel card of 3-5 things to look at
(Writing a feel card). A **look round** (The numbers), `python
tools/play.py --look-round`, plays the cards of every merged look change
not yet played, on main, with the sheets CI still keeps; each pull request
gets its results and a `playtested` or `needs-work` label, and a failed
item opens a bug labelled `missing-check`. The queue leaves look and none
changes out.
Decisions about the look (decision 27's "names the barri" test) are made
in the round.

**None** needs no feel card; one it has is played only if Santtu asks.

### The machine plays the card first

Before a card goes to Santtu, every Expect line a number can say is a
check, in the pull request: an `expect` step in a drive (the drive then
runs as a test, `app/drive_expect.gd`), a scenario test, an audit. The
card keeps what only a person can say: it feels heavy, it is funny, it
reads from up there, you can tell where to go. The machine checks that
grew from playtests (BACKLOG.md, Testing by machine) cover the kinds of
finding that playtests kept making; a finding of a new kind gets its
check (AGENTS.md).

### The laptop runs the suite

`python tools/laptop_run.py` runs the full tier and the Gràcia budgets
(`tools/drives/gracia_budgets.json`, in a real window) on the playtest
laptop, for main and each of the owner's own open pull requests, once per
head commit. It runs in a worktree beside the project and never runs a
fork's or a stranger's code. A pull request that fails gets one line on
GitHub (`--post`); a pass says nothing. It steps aside while Godot runs
(a playtest, a capture) or another run holds its lock, so it measures an
idle machine. `--schedule` prints the Task Scheduler command that starts
it when the laptop has idled for 15 minutes; registering it is Santtu's
call. Logs and what ran stay in `out/laptop_run/`.

### Playing a feel or choice change

1. **The pull request carries its feel card** (template): 3-5 numbered
   items, each one concrete thing to try, what should happen, and the game
   options in backticks that start the game right there
   (`--players=2 --overlay=1`). Each item takes under a minute. The card
   ends with `Fun 1-5, and why:`.
2. **CI builds it and shows it.** A pull request that touches the game gets
   a Windows build (`polr2-windows`) and a proof: every drive in
   `tools/drives/` played before and after the change, side by side, with
   the changed shots framed. The sheets are a small artifact
   (`proof-sheets`); the comment on the pull request is text only and says
   which shots changed. A visible change adds or extends a drive so the
   comment shows it. Agents read the sheet before asking for a playtest.
3. **Santtu plays it:** the "Play this PR" bookmark on the pull request
   page, `polr2://pr/<n>`, `python tools/play.py <pr>` or the desktop
   shortcut (set up once: `python tools/play.py --install`) downloads the
   build and the sheets, offers to open the sheets, and starts the game,
   which walks the card itself (`docs/specs/playtest.md`): each item runs
   with its options and shows in a corner (F1 hides it); Esc ends a try and
   asks pass, fail or skip and a note. It runs mostly on Enter: Enter plays
   the next item and passes it; a note alone asks pass or fail. Every try keeps
   its replay and log in `out/playtest/`. With no number (`python
   tools/play.py`, the shortcut or a bare `polr2://`) it opens **the
   queue**: every open pull request and every local branch ahead of main
   that is not a pull request's head, oldest pull request first; Enter
   plays it and the list comes back, so a sitting clears the queue. A play
   that fails is marked and the sitting goes on; offline it lists the
   local branches. A local branch plays from source, its feel card the
   newest commit message on it with a `Feel card:` heading, in the pull
   request's format; its results stay in `out/playtest/`. Agents with a
   playable local branch and no pull request yet put the card there.
4. **The result goes on the pull request** as a comment and a label:
   `playtested` when every item passed, `needs-work` when one failed. A
   failed item comes back with its replay: the fix starts with the missing
   check (AGENTS.md), then the item is played again. When the failure is
   something a number can say (a tangle, a breach), the check is the
   replay itself: `python tools/replay_to_test.py <pr> <item>` keeps it in
   `tests/replays/` with what it should reach (README.md there).
5. **Merge after `playtested`.** A guide, not a lock: a change can merge
   unplayed when waiting would block other work, and the pull request says
   so; it then stays on the backlog until played. Open feel and choice
   pull requests labelled `player-facing` without `playtested` are the
   changes awaiting acceptance, counted against the limit above.

### Measuring it

Each look round and each milestone check counts what each play level
found, as the 2026-12-14 note did. A level that finds nothing for a whole
milestone is played less; a bug that reaches a look round or a milestone
check and that a feel play would have caught moves that kind of change up
a level, and gets its missing check. The findings change this section,
in the retro log.

### Writing a feel card

Santtu reads one item at a time, in the game's corner, with the dog
already moving. So each item is one line he can act on without reading
anything else:

    1. Do: run both dogs into the lamppost. Expect: they stop cleanly, no jitter. `--players=2`

    Fun 1-5, and why:

- **One action, one thing to see.** Two checks are two items; a pass or
  fail on a compound item says nothing.
- **Stands alone.** No "item 3", no "as above": regression rounds deal
  items out of order, months later.
- **In the game where possible.** A check outside the game (a PR comment,
  a tool) starts `(no game)`; play.py asks it without launching. It runs
  in Santtu's checkout, not the build, so play.py first offers to put the
  checkout at the pull request's commit, and back after; declined, each
  such result says where it ran.
- **Options in backticks** get there fastest; the controls are shown with
  every item, so the item does not repeat them.
- **Under 240 characters.** `tools/pr_check.py` flags items that break the
  shape, refer to another item, or run long.
- **Fun 1-5, and why.** The card ends with that line, unnumbered, and
  Santtu fills in the number and the reason after he plays. It is not an
  item: a pass or a fail does not say whether it was fun. On a pull
  request the reason goes in the playtest note; a milestone check writes
  it on its script.

The first playtest (PR 2) taught this: four of five items were not things
to do in the game, one pointed at the wrong item, and one asked for a
fail-then-pass round that the menu could not run.

Old features rot too. `python tools/play.py --regression` deals random
items from merged, playtested pull requests and plays them on main; a round
before each milestone check, or whenever there is a spare ten minutes.

## Milestone checks

PoLR 1 never ran its phase checks, and grew 55 walks on a core nobody
outside had tried. PoLR 2 runs them, but they inform rather than block:

- **M2 (the toy):** Santtu fools around with the rope for ten minutes and
  still wants to keep going. If a friend happens to be around, they play
  unprompted and we note whether they laugh.
- **M3 (the slice):** the same for a whole barri.
- Each check is a recorded session (a replay plus a screen capture) and a
  short note: what was fun, where it dragged, what read badly.
- A failing check does not stop content work. It puts its fixes at the top
  of the backlog.

Santtu is the main human tester. Agents cover what a fresh pair of eyes
would: readability clips, first-time-player runs through the test API, and
adversarial review.

## Lots of content, made consistently

More is more: many barris and many missions are the goal. Barcelona has
plenty to show. The aim is that each new level is reliably good, not that
there are few of them:

- Levels are data built from shared, tested parts (set pieces, routes,
  crowds), not hand-written code, so quality and challenge stay even.
- Each level states its challenge (what is new, how hard) against a
  difficulty curve kept in one place.
- A level that plays clearly worse than its neighbours gets reworked.

## Readability clips

Every mechanic and gag ships with a short clip at the target resolution and
camera. If it does not read without a caption, it goes back on the backlog
as unfinished. The clips
double as trailer and devlog material.

## Golden moments

10-20 recorded replays of the best emergent moments (a perfect fling, a
triple wrap, a chain reaction) are kept as regression tests: the replay must
still play out the same way, or the change explains why it should not.
Refactors and tuning cannot quietly kill the feel. `python tools/golden.py
add <pr> <item> --name ... --moment ...` keeps one in `tests/goldens/`;
a change that moves one fails `tests/scenario/test_goldens.gd` until
`python tools/golden.py bless <name> --reason ...` pins it again, and the
reason stays in the golden for the pull request to show (README.md
there).

## Adversarial review

- A separate reviewer agent gets only the diff, the clips and the
  screenshots, never the implementer's summary, with the brief "find what is
  wrong".
- Audits have numeric thresholds. A "no finding" must cite its evidence.
- Agents never grade their own work as accepted.

## Saves are a promise

After the first build anyone outside the project plays, no save wipes.
Every save version has a migration, tested against real old saves kept in
`tests/fixtures/saves/`.

## What we ask of GitHub

GitHub disabled PoLR 1's repository for a few hours on 2026-11-25 without
saying why (PoLR 1 `docs/ci-budget.md`: about 250 runner-hours that day,
and pictures in branches). So PoLR 2 stays lean:

- **No dev captures in git or in comments.** No media branches, no committed
  test captures, no images posted by CI. Proof sheets travel as an artifact and
  open on the playtest machine; captures stay in `out/`. The only exception is
  a small set of curated, compressed JPEGs in `site/img/` for the public README
  and project website.
- **The website is the game's, not a template's:** big pictures from the game
  itself, its own typeface and colors, plain sentences. No numbered cards
  (01, 02), badges, rows of figures or a small line over every heading
  (Santtu, 2026-12-25; `tests/tools/test_site_page.py`). Its pictures come
  from the live version or go up with the one they show.
- **Artifacts are small and short-lived:** kept the number of days in the
  table above, and a pull request keeps only its latest push's (the build
  job drops the branch's older ones). A build is about 37 MB; sheets are
  JPEGs no wider than 1600 px.
- **Few runs:** drafts run nothing, docs-only changes run the quick checks,
  a merge to main runs nothing, and a branch is pushed when its work is
  believed done, not after every commit.
- **Main takes no change until `tests` passes.** A ruleset on the default
  branch ("main: tests must pass") requires CI's `tests` check, from GitHub
  Actions only, with no bypass. Every change reaches main through a pull
  request, and `gh pr merge --auto` waits for that check. Without it, #98
  (retargeted onto main from a stacked branch) merged while its suite was
  still running.
- **Check the cost** when a day felt busy: add up the day's job times
  (`gh api repos/OWNER/REPO/actions/runs?created=YYYY-MM-DD`, then each
  run's jobs). Over 10 runner-hours in a day without a release, stop and
  find out why.

## When it is private

Decision 58. A private repository's Actions minutes are few and shared with
every other private one of the account, and they run out. So nothing may
depend on them:

- **CI turns itself off.** Every workflow asks `github.event.repository.private`
  and skips (`python tools/check.py private-ci` enforces this on every job); a
  skipped job costs nothing and mails nobody.
- **The `"main: tests must pass"` ruleset comes off with the switch.** While
  public, GitHub requires CI's `tests` status check before a merge; once
  private, `tests` is skipped and an active ruleset would block every pull
  request. Disable or delete it in Settings -> Rules -> Rulesets when flipping
  the repository to private.
- **The full tier before a push is the gate**, run locally by whoever made the
  change (`bash tools/run_tests.sh`, bots included, plus `check.py privacy`).
  The pull request says that it passed and on which commit.
- **Playtests run from source.** With no CI build, `python tools/play.py <pr>`
  offers it; `--source` goes straight there. Before and after sheets are made
  with `tools/proof.sh` when a change is one to look at.
- **The page moves out first.** GitHub takes a page down when its repository
  goes private on a free plan. The site and the three-barri demo go to a small
  public repository of their own, which holds nothing else, staged and audited
  locally with `python tools/public_site.py <dest> --url <public-url>` (it
  writes `.nojekyll`, so GitHub Pages serves from a branch with zero Actions
  minutes, and verifies that no `.gd` source or non-demo barri files enter the
  pack).
- Then: the switch itself (Santtu, in the repository's settings), `AGENTS.md`,
  `LICENSE` and `README.md` stop saying "public", and one push proves that no
  workflow ran.

## Hygiene, weekly and automated

A weekly check reports stale worktrees and branches, untracked files in the
root, docs over a size limit, handover files, and docs that disagree with
this file. Its findings become backlog items.

## The devlog

A development blog from the start, on the portfolio site
(`portfolio-site`, its blog, drafts until Santtu approves each post). One
post per milestone or notable discovery: what we tried, what we learned,
with clips. It doubles as the marketing trail a Steam page will need. The
game's repository is public and ships a project page via GitHub Pages; the
devlog shows what Santtu chooses.

## Carried from PoLR 1

Feel cards on every feel, choice and look pull request; acceptance means
Santtu played it; Santtu plays for feel, and a bug he finds means a missing check; changelog
fragments; commits by Santtu only, no AI attribution; small CI; skills for
recurring jobs; no handover files.

## Retro log

- **2026-12-27, draft 15.** CI's "rest" job reached 13 to 14 minutes of its 15 and then
  ran out, and one test process in it ran past its 300 s, with no test failing. The tool
  tests start Godot too, beside four test processes on four cores. They are a job
  of their own now: CI runs the full tier as three shares, `run_tests.sh
  --share=bouts`, `tools` and `game`, and a test checks that CI has all of them.
  Nothing is left out. New number: none.

- **2026-12-26, draft 14.** On a slow runner every test took 1.4 times as long
  and the pull request job was cut off at its 15 minutes, with 10 to 12 the
  usual by then. CI now runs the full tier as two jobs side by side, the boss
  fights and the rest (`run_tests.sh --half=`), and `tests` is green only when
  both are. El Gegant's bout with every dog, near its own 300 s, is a file of its
  own. Nothing is left out. New number: none.

- **2026-12-25, draft 13.** Each new barri brings tests, and Sitges took the
  full tier past its 300 s and CI's test job past its 15 minutes. The job
  has four cores and used one. The tool tests now run beside the boss
  fights, and the full-tier files are dealt over three processes. A file
  that measures time says `const TIER := "timed"` and runs last, alone. New
  number: none.

- **2026-12-22, draft 12.** Santtu would rather play a package of features
  later than each one now (decision 41). The WIP limit on feel and choice
  changes is lifted until he asks for the package; cards, checks and bots
  stay as they are. The boss fights, each played whole by a bot once per
  dog, had filled the full tier's 300 s: they now run side by side in
  processes of their own, before the timed tests. New number: none.

- **2026-12-15, draft 11.** The mission bots (BACKLOG T13) take about
  5 minutes on 12 processes, too long for CI's 15-minute pull request job
  on a small runner. Locally the full tier runs them before every commit;
  in CI a `mission-bots` job runs them on a version tag, weekly and by
  hand, as the soak runs weekly. New number: none.

- **2026-12-14, draft 10.** Santtu: manual playtesting is the biggest
  bottleneck; many playtests seemed unnecessary, many caught bugs. The
  count (`docs/research/2026-12-14-automated-testing.md`): 62 of 77 played
  pull requests found nothing; most findings were of kinds a check can
  catch. Playing every change becomes playing by risk (decision 28): feel
  and choice changes per pull request, look changes in a weekly look round,
  none for tools and docs. The WIP limit now counts feel and choice
  changes. New number: one look round a week and one before each milestone
  check.

- **2026-12-11, draft 9.** Santtu stated his play time (BACKLOG 3e): about
  15 minutes a day, shared across all his games, PoLR 1 and the Roblox
  project (DECISIONS.md 24) included. Changes started per week now follow
  PoLR 2's share of it. The WIP limit (decision 17) and the feel card size
  are not tied to the play time and stay as they are, though at a few
  minutes a card a full queue is now several days of play.
- **2026-12-09, draft 8.** The full suite had grown to over two minutes,
  too long to run after every edit (BACKLOG T9). `run_tests.sh --fast`
  runs, side by side, everything but the tests marked full (goldens,
  replays, soak, rope budget, whirl and fling, leash matrix, and the
  Python tests that play a drive or build git repos) and the smoke runs.
  New number: 30 seconds for the fast tier, a warning when exceeded, held
  to `FAST_BUDGET` in `run_tests.sh` by `check.py process`. The full tier
  still runs before every commit.
- **2026-12-07, draft 7.** Santtu: make testing a priority; a playtest
  should open with one click. A `polr2://` link and a "Play this PR"
  bookmark start `play.py` from the pull request page (decision 22, BACKLOG
  T1-T9). No number changes.

- **2026-12-06, draft 6.** Santtu: careful with images and media on
  GitHub; PoLR 1 was briefly blocked. The proof stops pushing sheets to a
  `pr-media` branch and posting them inline: the comment is text, the
  sheets an artifact play.py opens. Build and proof retention goes from 14
  days to 5, and a pull request keeps only its latest push's artifacts
  (What we ask of GitHub).

- **2026-12-06, draft 5.** Santtu, after the first playtest (PR 2): the
  feel card instructions need to be clear. Items take one shape, "Do: ...
  Expect: ...", one check each, standing alone; `(no game)` marks checks
  outside the game; play.py shows the controls and asks with the Expect
  line; `tools/pr_check.py` flags items that break the shape (Writing a
  feel card).
- **2026-12-06, draft 4.** Santtu: no room for vibes this time; features
  must be well tested, optimized and polished. Adds the feature ladder and
  `tools/pr_check.py`, a red check on a pull request that skips a rung
  without saying why.
- **2026-12-06, draft 3.** Santtu: not playtesting every feature was PoLR
  1's big bottleneck. Every game change now gets a one-command Windows
  build, a before and after proof comment, and a recorded playtest with a
  label (Playtesting every change). New numbers: 3-5 feel card items, 14
  days of build and proof retention.
- **2026-12-06, draft 2.** Santtu: the limits should not bottleneck
  development, and recruiting outside testers is not practical. The WIP
  limit goes from 4 to about 8; outside playtests are optional; milestone
  checks inform instead of block; the up-front content cap and kill rule
  are replaced by consistent, data-built levels in large numbers.
