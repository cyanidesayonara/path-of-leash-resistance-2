"""Scratch commits ignore a global demand to sign. Run with the tool tests."""

import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from scratch_git import argv, run  # noqa: E402


class ScratchGitTest(unittest.TestCase):
    def test_a_commit_ignores_a_global_demand_to_sign(self):
        root = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, root, ignore_errors=True)
        cfg = root / "gitconfig"
        cfg.write_text("[commit]\n\tgpgsign = true\n[gpg]\n\tprogram = /bin/false\n", encoding="utf-8")
        env = os.environ.copy()
        env["GIT_CONFIG_GLOBAL"] = str(cfg)
        env["GIT_CONFIG_NOSYSTEM"] = "1"
        env.pop("GIT_CONFIG_COUNT", None)
        repo = root / "repo"
        repo.mkdir()
        run(repo, "init", "-q", env=env)
        run(repo, "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "--allow-empty", "-m", "x", env=env)
        hostile = [
            "git", "-C", str(repo), "-c", "user.name=t", "-c", "user.email=t@t",
            "commit", "-q", "--allow-empty", "-m", "would sign",
        ]
        bad = subprocess.run(hostile, env=env, capture_output=True, text=True, timeout=15)
        self.assertNotEqual(bad.returncode, 0, bad.stderr)
        self.assertIn("commit.gpgsign=false", argv(repo, "commit"))
