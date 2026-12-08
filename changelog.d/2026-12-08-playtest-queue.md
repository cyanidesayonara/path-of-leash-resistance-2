## 2026-12-08 - The playtest queue

- Added: the playtest queue (backlog T3). `python tools/play.py` with no
  number, the desktop shortcut and a bare `polr2://` link list every open
  pull request and every local branch ahead of main in one list, next up
  first. Enter plays it; the list comes back with what was played this
  sitting. A local branch plays from source with the feel card from its
  newest commit message that has one; its results stay in `out/playtest/`.
- Changed: the copied launcher includes `play_queue.py`; rerun
  `python tools/play.py --install` after this lands.
