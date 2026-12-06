# Process

How PoLR 2 is made, and the numbers that govern it. Draft 1, 2026-12-06,
from the PoLR 1 review (`docs/research/2026-12-06-polr1-review.md`) and
LESSONS.md. **Every process number lives in this file and nowhere else**;
other docs point here, and a lint (M1 item 13) fails any doc that states a
different number.

## The numbers

| Rule | Value |
|---|---|
| Player-facing changes awaiting Santtu's acceptance | 4 at most |
| Santtu's play time per week (sets the budget below) | to be stated by Santtu |
| Player-facing changes started per week | no more than Santtu can play that week |
| Open pull requests at once | 2 |
| Pull requests per day | 6 |
| File size cap (lines of GDScript) | 600 |
| CI minutes per pull request | 10 |
| Outside playtesters per milestone gate | 3-5 people new to the game |

Changing a number takes a short written retro in this file (what happened,
why the number changes). Never a quiet edit.

## Gates: nothing moves on until they pass

PoLR 1 skipped its phase gates and grew 55 walks on an untested core. So:

- **M2 (the toy) passes only when** Santtu fools around with the rope for ten
  minutes, and 3 people new to it play unprompted and laugh at least once.
  Each session is recorded (a replay plus a screen capture) with a fixed
  sheet: time to first laugh, retries after a failure, where they stopped,
  what they say the game is about.
- **M3 (the slice) passes only when** the same test holds for a whole barri,
  and strangers shown the trailer cut react to it.
- **No new content during a failing gate:** only fixes to what failed it.

## Scope is capped up front

- The number of barris and missions for launch is decided at M4 and locked
  once announced. Changing it is a decision with a reason (DECISIONS.md).
- **Kill rule:** each season, every mission is ranked blind by Santtu and
  playtesters. A new mission must beat the median existing one or it is cut.
- Fewer, more different things beat more of the same.

## Readability is a gate

Every mechanic and gag ships with a short clip at the target resolution and
camera. If it does not read without a caption, it is not done. The clips
double as trailer and devlog material.

## Golden moments

10-20 recorded replays of the best emergent moments (a perfect fling, a
triple wrap, a chain reaction) are kept as regression tests: the replay must
still play out the same way, or the change explains why it should not.
Refactors and tuning cannot quietly kill the feel.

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

## Hygiene, weekly and automated

A weekly check reports stale worktrees and branches, untracked files in the
root, docs over a size limit, handover files, and docs that disagree with
this file. Its findings become backlog items.

## The devlog

A development blog from the start, on the portfolio site
(`portfolio-site`, its blog, drafts until Santtu approves each post). One
post per milestone or notable discovery: what we tried, what we learned,
with clips. It doubles as the marketing trail a Steam page will need. The
game's repository stays private; the devlog shows what Santtu chooses.

## Carried from PoLR 1

Feel cards on every pull request; acceptance means Santtu played it; Santtu
plays for feel, and a bug he finds means a missing check; changelog
fragments; commits by Santtu only, no AI attribution; small CI; skills for
recurring jobs; no handover files.
