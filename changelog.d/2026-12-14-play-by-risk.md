## 2026-12-14 - Play by risk

- Every pull request names a play level in a `Play:` line: feel, choice, look or none
  (docs/PROCESS.md, Playtesting by risk; decision 28). Feel and choice changes are played one by
  one as before; look changes merge on green checks and are played together in a weekly look round;
  tools, tests and docs are not played.
- `tools/pr_check.py` fails a level lower than the changed files call for, unless the pull request
  says "- Skipped play: <why>", and a "none" pull request needs no feel card.
- The research behind it, and the machine checks that come next (BACKLOG T10-T17):
  docs/research/2026-12-14-automated-testing.md.
