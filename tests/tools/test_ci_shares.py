"""CI plays every share of the full tier (docs/PROCESS.md, draft 15): one that
run_tests.sh knows and ci.yml leaves out would be tests nobody runs."""

import re
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


class CiSharesTest(unittest.TestCase):
    def test_ci_has_a_job_for_every_share(self):
        script = (ROOT / "tools" / "run_tests.sh").read_text(encoding="utf-8")
        shares = set(re.findall(r"--share=(\w+)(?=[|)])", re.search(r"^ +--share=.*\).*$", script, re.M).group()))
        ci = (ROOT / ".github" / "workflows" / "ci.yml").read_text(encoding="utf-8")
        jobs = {s.strip() for s in re.search(r"share: \[(.*)\]", ci).group(1).split(",")}
        self.assertEqual(shares, jobs)
        self.assertGreater(len(shares), 1)

    def test_a_share_nobody_knows_is_refused(self):
        run = subprocess.run(["bash", "tools/run_tests.sh", "--share=half"], cwd=ROOT, capture_output=True, text=True, check=False)
        self.assertEqual(run.returncode, 2, run.stdout + run.stderr)


if __name__ == "__main__":
    unittest.main()
