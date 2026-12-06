# Process

How PoLR 2 is made, and the numbers that govern it. Draft 2, 2026-12-06,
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
| Player-facing changes awaiting Santtu's acceptance | about 8 |
| Santtu's play time per week (sets the budget below) | to be stated by Santtu |
| Player-facing changes started per week | roughly what Santtu can play that week |
| Open pull requests at once | 2 |
| Pull requests per day | 6 |
| File size cap (lines of GDScript) | 600 |
| CI minutes per pull request | 10 |
| Outside playtesters per milestone check | none required; any friend is a bonus |

Changing a number takes a short note in the retro log at the end of this
file (what happened, why it changes). Never a quiet edit.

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

## Retro log

- **2026-12-06, draft 2.** Santtu: the limits should not bottleneck
  development, and recruiting outside testers is not practical. The WIP
  limit goes from 4 to about 8; outside playtests are optional; milestone
  checks inform instead of block; the up-front content cap and kill rule
  are replaced by consistent, data-built levels in large numbers.
