"""The test tiers (tools/run_tests.sh): run_tests.sh --fast sets
POLR2_TIER=fast, and a test class or method marked @full_tier is skipped
then. Mark what takes over a second or starts Godot."""

import os
import unittest

FAST = os.environ.get("POLR2_TIER") == "fast"

full_tier = unittest.skipIf(FAST, "full tier only (run_tests.sh without --fast)")
