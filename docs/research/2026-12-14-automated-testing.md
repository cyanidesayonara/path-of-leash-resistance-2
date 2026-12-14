# Testing more by machine, playing less by hand (research, 2026-12-14)

Santtu: manual playtesting is now the biggest bottleneck. Many playtests
seemed unnecessary, many caught bugs. Test as much as possible
automatically, keep manual testing but not after every pull request, and
learn from how similar games were tested.

This note has three parts. First, what our own playtests found. Second,
what other studios do. Third, a proposal for Santtu to accept, change or
reject. Lines marked [design read] are analysis, not sourced. The talks
were checked to exist; they were not watched.

## 1. What our playtests found

Source: every `out/playtest/*/verdicts.json` on the playtest laptop, PR 2
to PR 98. That is 77 pull requests played, 320 items, 302 passed, 12
failed and about 20 notes.

**62 of 77 played pull requests (80%) found nothing:** every item passed
and no note was left. The other 15 found something. Each finding falls
into one of five kinds:

| Kind | Found in | Could a machine have caught it? |
|---|---|---|
| Feel and tuning | 12, 13, 15 (whirl too easy and violent, the human tangles unpredictably), 57 (legs swing too fast), 44 (the phone will not break) | No, apart from 44, which is partly a reachability question |
| Readability at the camera's distance | 59 (labels tiny from above), 60 (landmarks not visible), 61 (clock faces too far away), 68 (diorama too far up for shadows) | Yes: projected size on screen in each camera mode |
| Input and UI state | 65 (Esc on the map ends the walk), 69 (Esc in photo mode does the same; the camera jumps when photo mode opens) | Yes: input sequences against invariants |
| Collision and the look disagree | 87 (the dog walks through the fountain basin) | Yes, and PR 91 added that audit |
| This laptop only | 17 (doctor missing packages), 26 (the rope budget fails on the laptop's CPU) | Yes, by running the suite on the laptop with nobody at it |
| Camera control | 29 (zoomed out, the keys do not steer by the picture) | Half: PR 31 made it a check after the fact |

So of about 16 findings, about 5 needed a human (feel, taste). About 11
were of kinds a check can catch, and none of those checks existed when
the pull request was played. Two of them (65 and 69) were the same bug
class turning up twice.

The playtests also produced decisions, which are not bugs: the day light
over golden hour (decision 25) and the gameplay camera (decision 26).
Those can only come from Santtu, and they are a reason to play choice
pull requests whatever else changes.

[design read] The per-PR play does find things, but it mostly finds them
in a few kinds of change. Barri and look pull requests (80-98, besides
87) passed almost silently. Mechanics, camera and new UI pull requests
are where the findings were.

## 2. How others test

### Rare, Sea of Thieves: tests as the default

Rare built Sea of Thieves with automated gameplay tests from the start,
after bad experiences relying on manual testing on earlier projects
(Robert Masella, GDC 2019, "Automated Testing of Gameplay Features in Sea
of Thieves", gdcvault.com/play/1026366). Their main tool is the **actor
test**: spawn a few game entities in a small test map, without the full
game running, drive them through the game's own functions, assert an
outcome. They report about 10,000 tests, core tests before every
check-in, longer tests on a schedule, and lower manual testing effort and
build verification time. Manual testers remained, for what automation
cannot judge. The method was later taken to Minecraft (GDC, "Lessons
Learned in Adapting the Sea of Thieves Automated Testing Methodology to
Minecraft", gdcvault.com/play/1027345).

Ours: the `tests/scenario/` files are actor tests already. What we lack is
the habit of writing one for each feel card's Expect line.

### Minecraft: the test is a small built world

Minecraft's GameTest framework (Bedrock and Java) makes each test a tiny
saved structure: a few blocks and entities, loaded into a running world,
with script that steps time and asserts success or failure. Tests run in
batches inside the real game (learn.microsoft.com/en-us/minecraft/creator/documents/gametestgettingstarted,
docs.neoforged.net/docs/misc/gametest).

Ours: a drive (`tools/drives/*.json`) is already a small scripted scene in
the real game. It takes shots and budget samples but asserts nothing. A
drive with `expect` steps would be our GameTest.

### Factorio: determinism makes the whole game testable

Factorio's integration tests run the whole game and double as determinism
regression tests; a "heavy mode" saves and reloads every tick and compares
a checksum. Dedicated test servers run the slow tests so developers do not
have to (Friday Facts #60, factorio.com/blog/post/fff-60; #315,
factorio.com/blog/post/fff-315).

Ours: determinism (T8), replays and goldens are this. Since replays are
exact, every interesting playtest try is already a candidate test
(`tools/replay_to_test.py`).

### Croteam, The Talos Principle: a bot plays the whole game

Croteam's bot played through every puzzle, solving, re-solving and
deliberately failing them, logging bugs through the in-game reporter and
cheating past them to continue. Several ran at once with rendering off;
Croteam estimated the equivalent of 80,000 hours of play, rerun after
level changes (blog.playstation.com/2015/09/25/the-talos-principle-on-ps4-designing-ai-to-test-a-game-about-ai/).
The bot was scripted, not learned.

Ours: every mission is data with goals. A scripted bot per mission that
proves each goal and star is reachable, run after every map change, would
have caught PR 44 before Santtu did.

### EA SEED and King: agents estimate what a player meets

EA SEED used reinforcement learning agents on Battlefield V and Dead Space
to raise coverage and find exploits and map problems, and reports that
the agents are hard to deploy and slow to train, with scripted bots
having their own limits (ea.com/seed/news/cog23-challenges-deploying-rl-agents-game-testing).
King trained a network on player moves to predict level difficulty in
Candy Crush before release (Gudmundsson et al. 2018, "Human-Like
Playtesting with Deep Learning").

[design read] Learned agents are too heavy for us now. The cheap part to
borrow is the question they answer: "can a player do this, and how
hard is it?". A scripted bot with a little randomness answers that well
enough for missions.

### Monkey testing: random input against invariants

Random input streams, seeded so a failure replays, checked against
invariants rather than expected outputs. The useful kind is state-aware:
it knows the menus and the keys (en.wikipedia.org/wiki/Monkey_testing;
for open-world games, BiFuzz, arxiv.org/html/2508.02144v1).

Ours: the soak (T6) is this for the sim. Nothing does it for menus,
overlays and keys, which is exactly where PR 65 and 69 failed.

### Smaller teams

Guides and a GodotCon 2026 talk (talks.godotengine.org/godotcon-ams-2026/talk/3YXU8Z/)
make the same point: unit tests are not enough for a game; add smoke
runs, screenshot tests, performance tests and bots, and keep manual
play for feel. We have all of these but bots and assertions on screen.

### What they share

1. Most bugs are caught by small tests in the real engine, not by people.
2. People are kept for feel, fun and judgment, and they play builds in
   rounds, not every change.
3. Long tests run on a schedule on their own machines.
4. When a person finds a bug, the bug class gets a test (ours already).

## 3. Proposal

Not settled: this amends decision 20 ("every pull request that touches
the game ... played") and PROCESS.md's "Playtesting every change", which
are Santtu's to change.

### 3a. Play by risk, not by pull request

Each pull request gets one of three play levels, which the pull request
states and `tools/pr_check.py` checks against the files it touches:

- **Feel:** mechanics, controls, camera, tuning numbers, a new mission's
  rules, new UI. Played per pull request, as now. These are the pull
  requests where most findings were.
- **Choice:** the pull request asks Santtu to pick (a light, a camera).
  Played per pull request, as now.
- **Look:** art, dressing, a new barri built from tested parts, sound
  mixes. No card of its own: merged on green checks and the agent's
  reading of the proof sheet, and gathered into a **look round**, one
  sitting a week or before a milestone check, that walks every barri
  changed since the last round with the sheets open.
- **None:** tools, tests, docs, site. Machine checks only. The laptop run
  (3c) stands in for Santtu running a tool.

The WIP limit then counts Feel and Choice pull requests only.

[design read] On the history above, this would have cut the per-PR plays
from 77 to about 35, and still caught every feel finding, every choice,
and the UI findings (65 and 69 are new UI). The readability findings
(59-61, 68) would have come in a look round instead, days later; 3b
would catch most of them sooner than that.

### 3b. The machine plays the card first

Before a card goes to Santtu, each Expect line that a number can say
becomes a check, and the card keeps only what needs a person ("feels
heavy", "is it funny", "can you tell where to go"). New checks, one per
kind of finding above:

1. **Drive expectations.** An `expect` step in drives: a state path and a
   condition (`"expect": {"walk.state": "walking"}`, `"phone.cracked":
   true`), failing the run. Drives become GameTest-style scenario tests in
   the full tier, and an agent can write one per Expect line. The cheapest
   and widest change.
2. **Overlay and key monkey.** A seeded run that opens every overlay
   (map, photo mode, pause, legend, results, menus) and presses real keys
   in random order, against invariants: Esc closes the top overlay and
   nothing else, a walk only ends from its own prompt, the camera does
   not jump on open or close, no key does nothing in every state. Catches
   65 and 69's class.
3. **Readable at a distance.** For every label, landmark and sign marked
   as something to read or see: its projected height in pixels at 1080p
   in each camera mode, and whether it is in frame and unoccluded from the
   spots a drive names. A floor per kind in ART_DIRECTION.md. Catches
   59-61 and 68's class.
4. **Mission bots.** A scripted bot per mission that walks the route,
   meets every goal and star and breaks the phone, with a few seeds of
   noise in its input; it reports ticks taken and attempts needed. A
   goal no bot can reach fails; a goal the bot needs many tries for is
   flagged for a feel item. Catches 44's class, and gives a first
   difficulty number for the many barris decision 17 wants.
5. **Collider versus mesh**, from PR 91: run it on every barri and every
   prop kind, not only the fountain.

### 3c. The laptop runs the suite on its own

A scheduled run on the playtest laptop (nightly, or when it is idle):
pull main and every open pull request, run the full tier and the budgets
on its real CPU and GPU, and post one line per pull request only when
something fails. PR 17 and PR 26's findings came from the laptop, not
from playing.

### 3d. Measure it

Keep counting what each play level finds, as section 1 did, in a small
`tools/play_stats.py` over `out/playtest/`. A level that finds nothing for
a milestone is played less; a bug that reaches a look round or a
milestone check that a feel play would have caught moves that kind of
change up a level, and gets its missing check.

## Suggested order

1. 3a, as a PROCESS.md change, if Santtu accepts it (no code beyond
   `pr_check.py`).
2. 3b.1, drive expectations: everything after builds on it.
3. 3b.2, the overlay monkey: a known, repeated bug class.
4. 3b.4, mission bots, before more barris land.
5. 3b.3, readability, with ART_DIRECTION.md's floors.
6. 3c and 3d.
