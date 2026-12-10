## 2026-12-10 - Off-game checks run on the pull request's code

- Fixed: a feel card's "(no game)" items run in the playtester's checkout,
  not the build, and nothing said which commit that was. PR 26's rope test
  items ran on main and failed a change that held. `play.py` now says when
  the checkout is not at the pull request's commit, offers to switch to it
  and back after, and prints the way back in case the walk stops early.
  Declined, or with uncommitted edits in the checkout, each such result
  notes where it really ran.
