"""tools/godot.sh, which every tool calls Godot through, refuses WSL's bash.
From PowerShell a bare `bash` may be WSL's (C:/Windows/System32/bash.exe):
it hands Windows Godot /mnt/c/... paths it cannot write, and capture.sh
then failed with a null-file script error and a missing PIL instead of
saying why (2026-12-15). A fake `uname` stands in for the WSL kernel.
Run: python -m unittest discover -s tests/tools"""

import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import doctor  # noqa: E402

# a bare "bash" from Python on Windows is WSL's (System32 comes before
# PATH), the very trap this guards against: ask for Git Bash by name
BASH = doctor.find_bash()[0] or "bash"


def godot_sh(kernel: str, godot: str) -> subprocess.CompletedProcess:
    with tempfile.TemporaryDirectory() as tmp:
        fake = Path(tmp) / "uname"
        fake.write_text(f"#!/usr/bin/env bash\necho '{kernel}'\n", encoding="utf-8", newline="\n")
        fake.chmod(0o755)
        path = Path(tmp).as_posix()
        return subprocess.run(
            [BASH, "-c", f'PATH="$(cygpath -u "{path}" 2>/dev/null || echo "{path}"):$PATH" bash tools/godot.sh'],
            cwd=ROOT, capture_output=True, text=True, encoding="utf-8",
            env=dict(os.environ, GODOT=godot))


WSL = ("5.15.153.1-microsoft-standard-WSL2", "4.4.0-19041-Microsoft")


@unittest.skipIf(sys.platform == "win32" and not doctor.find_bash()[0],
                 "no Git Bash: a bare bash here is WSL's, which this cannot fake")
class GodotShTest(unittest.TestCase):
    def test_wsl_running_windows_godot_is_refused(self):
        for kernel in WSL:
            with self.subTest(kernel=kernel):
                run = godot_sh(kernel, "godot/Godot_v4.7-stable_win64_console.exe")
                self.assertEqual(run.returncode, 1, run.stdout)
                self.assertIn("WSL", run.stderr)
                self.assertIn("Git Bash", run.stderr)
                self.assertEqual(run.stdout, "")

    def test_linux_godot_under_wsl_passes(self):
        run = godot_sh(WSL[0], "/opt/godot/Godot_v4.7-stable_linux.x86_64")
        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertEqual(run.stdout.strip(), "/opt/godot/Godot_v4.7-stable_linux.x86_64")

    def test_other_kernels_pass(self):
        for kernel in ("3.5.4-0bc1222b.x86_64", "6.5.0-1025-azure"):
            with self.subTest(kernel=kernel):
                run = godot_sh(kernel, "godot/Godot_v4.7-stable_win64_console.exe")
                self.assertEqual(run.returncode, 0, run.stderr)
                self.assertEqual(run.stdout.strip(), "godot/Godot_v4.7-stable_win64_console.exe")


if __name__ == "__main__":
    unittest.main()
