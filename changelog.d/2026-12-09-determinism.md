## 2026-12-09 - The same sim on Windows and Linux

- Fixed: a replay played to a different state on Windows and Linux from
  its third tick, because the sim's trigonometry came from each system's C
  library. It now comes from `SimMath` (`sim/sim_math.gd`), the same bits
  everywhere, and `tools/check.py determinism` keeps it so (backlog T8).
- Changed: the golden replays hold their pins on every platform, so CI
  checks them exactly on every pull request. Every pin moved in the last
  bits and was blessed again; `whirl-off-post` now whirls three times, not
  five, its recorded laps no longer fitting after 21 s.
- Changed: each solid works out the cos and sin of its yaw once, which
  keeps the sim's step time where it was.
