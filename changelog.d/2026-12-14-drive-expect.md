## 2026-12-14 - Drives that expect

- A drive can check what it plays: an `expect` step names a path in the state a `state` step
  records and a condition (`is`, `not`, `min`, `max`), such as
  `{"do": "expect", "path": "mission.cracks.0", "is": 0}`. A failed expect prints the tick, the
  value and why, and the drive exits 1.
- Drives with an expect run in the full test tier, and CI's proof fails when one of them does.
- PR 89's feel card is now checks: a yank leaves the phone whole (drive `yank_keeps_phone`), a
  bonk cracks it once and a hard fall breaks it and fails the walk (drive `human_autopilot`).
