## 2026-12-31 - Two-Leash Couch Co-op Mechanics & Bonus Goals

- Added `CoopSim` (`sim/coop_sim.gd`), active only when `players > 1`, tracking four collaborative two-leash tricks: **Maypole** (both leashes wrap the same pole), **Sync-Whirl** (both pairs whirl simultaneously), **Team Save** (one pair rescues the other pair's human from a pickpocket), and **Cross-Hold** (crossed leashes held under tension).
- Added `MAYPOLE` (450 pts), `SYNC WHIRL` (550 pts), and `TEAM SAVE` (600 pts) shared combo tricks to `ComboSim`.
- Added optional `coop_goals` (`MissionGoal.Kind.COOP`) to `volta_de_gracia`, `gotic_walk`, `barceloneta_walk`, `dollhouse_gracia`, `dollhouse_sagrada`, and `dollhouse_metro` — hidden in solo play and automatically appended when `players == 2`.
