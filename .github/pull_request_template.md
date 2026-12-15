## What

<!-- One or two sentences. Link the backlog item or issue. -->

## Why

<!-- Which pillar, spec or decision this serves. -->

## Proof

<!-- What machine checks show it works: tests added, audits, budgets,
     replays. A new mechanic needs a spec in docs/specs/ and scenario tests.
     A visible change adds or extends a drive in tools/drives/: CI then
     posts before and after shots of it on this pull request. An Expect
     a number can say is an `expect` step in a drive (app/drive_expect.gd),
     not a feel card item. -->

## Play

<!-- The play level (docs/PROCESS.md, Playtesting by risk), one word:
       feel    sim/, ui/, missions, controls, input, the camera, tuning:
               Santtu plays this pull request
       choice  Santtu is asked to pick: he plays this pull request
       look    art, dressing, styles, layouts, sound: played in the weekly
               look round; label it `look`
       none    tools, tests, docs, the site: not played, no card needed
     pr_check.py fails a level lower than the files call for, unless
     "- Skipped play: <why>". Before asking for a play, turn every Expect
     a number can say into a check. -->

Play:

## Ladder

<!-- The rungs this climbed (docs/PROCESS.md, Adding a feature). CI's
     PR check (tools/pr_check.py) reads these lines. A rung skipped on
     purpose: "- Skipped <spec|tests|proof|budget|review>: <why>".
     Run it before opening: python tools/pr_check.py --body-file <file> -->

- Spec: docs/specs/
- Tests:
- Proof: tools/drives/
- Budget: high ... ms, low ... ms (bash tools/capture.sh, both targets)
- Review:
- Polish left:

## Feel card

<!-- 3-5 numbered items, each under a minute, each one line:
       1. Do: <one action in the game>. Expect: <one thing to see>. `--players=2`
     One Expect per item (two checks are two items). No "item 3" references:
     each item is read alone, in the game's corner. Game options in
     backticks start the game with them. A check outside the game starts
     "(no game)" and play.py asks it without launching. Santtu plays them
     with `python tools/play.py <pr>` (docs/PROCESS.md, Writing a feel card).
     Feel, choice and look PRs need one; a "none" PR may leave it out.
     Keep the items only a person can judge (feel, fun, readability, a
     choice). End the card with the unnumbered line below; fill in the
     number and the reason after play. -->

1. Do: . Expect: .

Fun 1-5, and why:

## Checklist

- [ ] Tests and checks pass locally (CI is not where we find out)
- [ ] Changelog fragment in `changelog.d/`
- [ ] Player-facing? Labelled `player-facing` (feel and choice count against the WIP limit), and `look` if its level is look
- [ ] Read the proof comment's sheet; the changed shots are the intended ones
- [ ] No file over the size cap, no `sim/` import of nodes or input
- [ ] No emoji, no AI attribution, tuning values in named constants
