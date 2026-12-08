"""tools/doctor.py says what a machine lacks to run the tests as CI does,
and installs Godot only when the release's sum matches.
Run: python -m unittest discover -s tests/tools"""

import hashlib
import io
import re
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import doctor  # noqa: E402


def godot_zip(names: list[str]) -> bytes:
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as z:
        for n in names:
            z.writestr(n, b"engine " + n.encode())
    return buf.getvalue()


class PinsTest(unittest.TestCase):
    def test_the_repo_pins_every_package_exactly(self):
        want = doctor.pins()
        self.assertEqual(set(want), {"gdtoolkit", "pillow"})

    def test_ci_installs_the_same_pins(self):
        ci = (ROOT / ".github" / "workflows" / "ci.yml").read_text(encoding="utf-8")
        installs = re.findall(r"pip install (.*)", ci)
        self.assertTrue(installs)
        for line in installs:
            self.assertEqual(line.strip(), "-r tools/requirements.txt", line)

    def test_an_unpinned_line_is_refused(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "requirements.txt"
            path.write_text("# tools\ngdtoolkit==4.5.0\npillow>=12\n", encoding="utf-8")
            with self.assertRaises(ValueError):
                doctor.pins(path)

    def test_a_package_at_another_version_is_missing(self):
        found = doctor.check_packages({"gdtoolkit": "4.5.0", "pillow": "12.3.0"},
                                      {"gdtoolkit": "4.5.0", "pillow": "11.0.0"}.get)
        self.assertEqual([c.ok for c in found], [True, False])
        self.assertEqual({c.key for c in found}, {"pip"})


class GodotTest(unittest.TestCase):
    def test_present_and_the_right_version(self):
        with tempfile.TemporaryDirectory() as tmp:
            exe = Path(tmp) / "Godot_v4.7-stable_linux.x86_64"
            exe.write_bytes(b"")
            ok = doctor.check_godot([exe], lambda cmd: (0, "4.7.stable.official.5b4e0cb0f"))
            old = doctor.check_godot([exe], lambda cmd: (0, "4.6.stable.official.aaaaaaa"))
            gone = doctor.check_godot([Path(tmp) / "nope"], lambda cmd: (0, ""))
            self.assertTrue(ok.ok)
            self.assertFalse(old.ok)
            self.assertEqual(old.key, "godot")
            self.assertFalse(gone.ok)
            self.assertIn("nope", gone.detail)

    def test_the_download_is_checked_against_the_release(self):
        names = ["Godot_v4.7-stable_win64.exe", "Godot_v4.7-stable_win64_console.exe"]
        data = godot_zip(names)
        sums = f"{'0' * 128}  Godot_v4.7-stable_linux.x86_64.zip\n" \
               f"{hashlib.sha512(data).hexdigest()}  Godot_v4.7-stable_win64.exe.zip\n"
        want = doctor.sums_line(sums, "Godot_v4.7-stable_win64.exe.zip")
        with tempfile.TemporaryDirectory() as tmp:
            dest = Path(tmp) / "godot"
            doctor.unpack_godot(data, want, names, dest)
            self.assertEqual(sorted(p.name for p in dest.iterdir()), sorted(names))
            with self.assertRaises(ValueError):
                doctor.unpack_godot(data + b"x", want, names, Path(tmp) / "bad")
            self.assertFalse((Path(tmp) / "bad").exists())
            with self.assertRaises(ValueError):
                doctor.sums_line(sums, "Godot_v4.7-stable_macos.universal.zip")


class ProgramsTest(unittest.TestCase):
    def test_bash_is_git_bash_not_the_wsl_stub(self):
        for stub in [r"C:\Windows\System32\bash.exe", r"C:\Users\me\AppData\Local\Microsoft\WindowsApps\bash.exe"]:
            self.assertEqual(doctor.find_bash(lambda _: stub), "")
        git = r"C:\Program Files\Git\usr\bin\bash.exe"
        self.assertEqual(doctor.find_bash(lambda _: git), git)
        self.assertEqual(doctor.find_bash(lambda _: "/usr/bin/bash"), "/usr/bin/bash")

    def test_bash_needs_timeout(self):
        def runner(cmd):
            return (1, "") if "timeout" in cmd[-1] else (0, "GNU bash, version 5.2")
        self.assertFalse(doctor.check_bash(runner, "/usr/bin/bash").ok)
        self.assertTrue(doctor.check_bash(lambda cmd: (0, "GNU bash, version 5.2"), "/usr/bin/bash").ok)
        self.assertFalse(doctor.check_bash(runner, "").ok)

    def test_gh_must_be_signed_in(self):
        def signed_out(cmd):
            return (1, "not logged in") if cmd[1] == "auth" else (0, "gh version 2.93.0")
        gh = doctor.check_gh(signed_out)
        self.assertFalse(gh.ok)
        self.assertIn("gh auth login", doctor.report([gh]))
        self.assertFalse(doctor.check_gh(lambda cmd: (127, "")).ok)


class FixTest(unittest.TestCase):
    def test_each_fix_runs_once_and_only_for_what_is_missing(self):
        ran = []
        found = [
            doctor.Check("gdtoolkit", False, "", fix=lambda: ran.append("pip"), key="pip"),
            doctor.Check("pillow", False, "", fix=lambda: ran.append("pip"), key="pip"),
            doctor.Check("godot", True, "", fix=lambda: ran.append("godot"), key="godot"),
            doctor.Check("import", False, "", fix=lambda: ran.append("import"), key="import"),
            doctor.Check("gh", False, "", hint="gh auth login"),
        ]
        doctor.fix(found, ran.append)
        self.assertEqual([r for r in ran if not r.startswith("fix")], ["pip", "import"])

    def test_a_failed_fix_is_reported_and_the_rest_go_on(self):
        ran = []

        def broken():
            raise OSError("no network")
        found = [doctor.Check("godot", False, "", fix=broken, key="godot"),
                 doctor.Check("import", False, "", fix=lambda: ran.append("import"), key="import")]
        doctor.fix(found, ran.append)
        self.assertIn("     failed: no network", ran)
        self.assertEqual(ran[-1], "import")


if __name__ == "__main__":
    unittest.main()
