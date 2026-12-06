## What

<!-- One or two sentences. Link the backlog item or issue. -->

## Why

<!-- Which pillar, spec or decision this serves. -->

## Proof

<!-- What machine checks show it works: tests added, audits, budgets,
     replays. A new mechanic needs a spec in docs/specs/ and scenario tests.
     A visible change adds or extends a drive in tools/drives/: CI then
     posts before and after shots of it on this pull request. -->

## Feel card

<!-- 3-5 numbered items, each under a minute: one concrete thing to try and
     what should happen. Game options in backticks start the game right
     there: `--players=2 --overlay=1`. Santtu plays them with
     `python tools/play.py <pr>` (docs/PROCESS.md, Playtesting every change).
     Tooling and docs PRs get one too. -->

1.

## Checklist

- [ ] Tests and checks pass locally (CI is not where we find out)
- [ ] Changelog fragment in `changelog.d/`
- [ ] Player-facing? Labelled `player-facing` (counts against the WIP limit)
- [ ] Read the proof comment's sheet; the changed shots are the intended ones
- [ ] No file over the size cap, no `sim/` import of nodes or input
- [ ] No emoji, no AI attribution, tuning values in named constants
