## 2026-12-31 - Couch Co-op Audit & Pause-Menu 2P Toggle

- Added a one-click **"Two dogs (couch co-op)" / "One dog (solo)"** toggle in `PauseMenu` (`ui/pause_menu.gd`, `app/session_ui.gd`) so players can switch between solo and 2-player co-op on any walk or 2.5D Dollhouse stage without returning to the title screen.
- Added `tests/unit/test_coop_systems.gd` verifying 2-player compatibility across all three 2.5D Dollhouse stages (`SideLock` shared-screen framing), Aimed Super Whirl + Street Pests cross-pair rescues, per-pair `HumanMoodSim` isolation, pair-2 Bell-Rope ringing, and cooperative `L-E-A-S-H` letter collection.
