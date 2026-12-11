## What

<!-- One or two sentences. Link the backlog item or issue. -->

## Why

<!-- Which pillar, spec or decision this serves. -->

## Proof

<!-- What machine checks show it works: tests added, audits, budgets,
     replays. A new mechanic needs a spec in docs/specs/ and scenario tests.
     A visible change adds or extends a drive in tools/drives/: CI then
     posts before and after shots of it on this pull request. -->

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
     Tooling and docs PRs get one too. End the card with the unnumbered
     line below; fill in the number and the reason after play. -->

1. Do: . Expect: .

Fun 1-5, and why:

## Checklist

- [ ] Tests and checks pass locally (CI is not where we find out)
- [ ] Changelog fragment in `changelog.d/`
- [ ] Player-facing? Labelled `player-facing` (counts against the WIP limit)
- [ ] Read the proof comment's sheet; the changed shots are the intended ones
- [ ] No file over the size cap, no `sim/` import of nodes or input
- [ ] No emoji, no AI attribution, tuning values in named constants
