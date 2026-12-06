---
name: add-check
description: Add a machine check to PoLR 2's tools/check.py for a rule or a bug class, with a test that plants a violation. Use when a rule in the docs is not enforced, or when Santtu finds a bug (the first fix is the missing check).
---

# Add a check

1. **Name the rule** in one sentence and where it is written (AGENTS.md,
   ARCHITECTURE.md, PROCESS.md, a spec). If it is not written anywhere, write
   it there first.
2. **Pick the level.** A static rule over files goes in `tools/check.py` as a
   `check_<name>(root) -> list[str]` returning "path:line: message" problems,
   registered in `CHECKS`. A rule about running game state goes in a GDScript
   test or an audit like `world/layout_audit.gd`.
3. **Test it both ways** in `tests/tools/test_check.py` (or the GDScript
   test): plant the violation in a temp tree and assert it is reported; build
   a clean tree and assert it is not.
4. **Run it on the real tree.** Fix every existing violation in the same
   change, or the check is noise.
5. **Keep it fast and quiet.** A check runs on every `run_tests.sh`; no
   network, no Godot launch unless unavoidable.
6. For a bug Santtu found: label the issue `missing-check`, land the check
   failing first, then the fix.
