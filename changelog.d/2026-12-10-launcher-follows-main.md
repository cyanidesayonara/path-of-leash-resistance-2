## 2026-12-10 - The playtest link stays current

- Fixed: the polr2:// link and the desktop shortcut ran the copy of
  `play.py` made at install time, so a playtest could use an old one. PR
  24's ran a copy from before flagged moments, and the flag never reached
  the results or the pull request. The copy now takes main's version at
  each launch, and says so when it cannot read main. Run `python
  tools/play.py --install` once after this is on main to get it.
- Added: the leash wedged between a terrace chair and its table in the PR
  24 playtest is kept as a replay case and backlog item 19b, "The leash
  never traps you".
