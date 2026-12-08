"""tools/doctor.py looks at the machine through the bash run_tests.sh runs
in, and installs Godot only when the release's sum matches. Nothing here
reads the real machine's tools or environment, or the network.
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

WIN = ["Godot_v4.7-stable_win64.exe", "Godot_v4.7-stable_win64_console.exe"]


def godot_zip(names: list[str]) -> bytes:
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as z:
        for n in names:
            z.writestr(n, b"engine " + n.encode())
    return buf.getvalue()


def runner(answers: dict[str, tuple[int, str]]):
    """A fake run(): the first answer whose key is in the command line
    (order the keys most specific first)."""
    def go(cmd, timeout=300):
        line = " ".join(cmd)
        for key, answer in answers.items():
            if key in line:
                return answer
        return 127, "not found"
    return go


class PinsTest(unittest.TestCase):
    def test_the_repo_pins_every_package_exactly(self):
        self.assertEqual(set(doctor.pins()), {"gdtoolkit", "pillow"})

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

    def test_a_package_at_another_version_is_missing_in_bashs_python(self):
        found = doctor.check_packages({"gdtoolkit": "4.5.0", "pillow": "12.3.0"},
                                      {"gdtoolkit": "4.5.0", "pillow": "11.0.0"}, "/usr/bin/python")
        self.assertEqual([c.ok for c in found], [True, False])
        self.assertEqual({c.key for c in found}, {"pip"})
        self.assertEqual(found[1].fix.args, ("/usr/bin/python",))

    def test_versions_reads_the_interpreters_answer(self):
        got = doctor.versions("/py", ["pillow"], runner({"/py": (0, '{"pillow": "12.3.0"}')}))
        self.assertEqual(got, {"pillow": "12.3.0"})
        self.assertEqual(doctor.versions("/py", ["pillow"], runner({})), {})


class BashTest(unittest.TestCase):
    def test_the_wsl_stub_is_never_the_bash(self):
        for stub in [r"C:\Windows\System32\bash.exe", r"C:\Users\me\AppData\Local\Microsoft\WindowsApps\bash.exe"]:
            self.assertEqual(doctor.find_bash(lambda n, s=stub: s if n == "bash" else None, {}), ("", False))
        git = r"C:\Program Files\Git\usr\bin\bash.exe"
        self.assertEqual(doctor.find_bash(lambda n: git if n == "bash" else None, {}), (git, True))

    def test_git_bash_is_found_behind_wsl(self):
        with tempfile.TemporaryDirectory() as tmp:
            bash = Path(tmp) / "Git" / "bin" / "bash.exe"
            bash.parent.mkdir(parents=True)
            bash.write_bytes(b"")
            stub = lambda n: r"C:\Windows\System32\bash.exe" if n == "bash" else None  # noqa: E731
            self.assertEqual(doctor.find_bash(stub, {"ProgramFiles": tmp}), (str(bash), False))
            check = doctor.check_bash(str(bash), False, runner({
                "timeout": (0, "timeout (GNU coreutils) 9.4"), "--version": (0, "GNU bash, version 5.2")}))
            self.assertFalse(check.ok)
            self.assertIn("WSL", check.detail)
            self.assertIn("Git Bash", doctor.report([check]))
            self.assertNotIn("install Git", doctor.report([check]))

    def test_bash_needs_gnu_timeout(self):
        good = {"timeout": (0, "timeout (GNU coreutils) 9.4"), "--version": (0, "GNU bash, version 5.2")}
        self.assertTrue(doctor.check_bash("/usr/bin/bash", True, runner(good)).ok)
        windows = dict(good, timeout=(0, "ERROR: Invalid syntax. Default option is not allowed"))
        self.assertFalse(doctor.check_bash("/usr/bin/bash", True, runner(windows)).ok)
        self.assertFalse(doctor.check_bash("", False, runner(good)).ok)


class PythonTest(unittest.TestCase):
    def test_the_python_is_the_one_bash_runs(self):
        py = doctor.bash_python("/bin/bash", runner({"sys.executable": (0, "/c/Python315/python.exe")}))
        self.assertEqual(py, "/c/Python315/python.exe")
        self.assertEqual(doctor.bash_python("", runner({})), sys.executable)
        self.assertEqual(doctor.bash_python("/bin/bash", runner({})), "")

    def test_an_old_or_missing_python_is_missing(self):
        self.assertTrue(doctor.check_python("/py", runner({"/py": (0, "3.12.4")})).ok)
        self.assertFalse(doctor.check_python("/py", runner({"/py": (0, "3.9.1")})).ok)
        self.assertFalse(doctor.check_python("", runner({})).ok)


class GodotTest(unittest.TestCase):
    def test_godot_is_what_godot_sh_finds(self):
        sh = runner({"tools/godot.sh": (0, "godot/Godot_v4.7-stable_win64_console.exe")})
        with tempfile.TemporaryDirectory() as tmp:
            old = doctor.ROOT
            doctor.ROOT = Path(tmp)
            try:
                (Path(tmp) / "godot").mkdir()
                (Path(tmp) / "godot" / WIN[1]).write_bytes(b"")
                self.assertEqual(doctor.find_godot("/bin/bash", sh, {}), str(Path(tmp) / "godot" / WIN[1]))
                self.assertEqual(doctor.find_godot("/bin/bash", runner({"godot.sh": (1, "no Godot")}), {}), "")
            finally:
                doctor.ROOT = old

    def test_the_right_version_runs_and_a_wrong_one_is_fixed(self):
        ok = doctor.check_godot("/g", runner({"/g": (0, "4.7.stable.official.5b4e0cb0f")}), {})
        old = doctor.check_godot("/g", runner({"/g": (0, "4.6.stable.official.aaaaaaa")}), {})
        gone = doctor.check_godot("", runner({}), {})
        self.assertTrue(ok.ok)
        self.assertFalse(old.ok)
        self.assertEqual(old.key, "godot")
        self.assertIsNotNone(gone.fix)

    def test_a_broken_godot_env_is_named_and_never_downloaded_over(self):
        bad = doctor.check_godot("godot4", runner({}), {"GODOT": "godot4"})
        self.assertFalse(bad.ok)
        self.assertIsNone(bad.fix)
        self.assertIn("GODOT points to godot4", bad.detail)
        self.assertIn("unset GODOT", doctor.report([bad]))

    def test_the_download_is_checked_and_lands_whole(self):
        data = godot_zip(WIN)
        sums = (f"{'0' * 128}  Godot_v4.7-stable_linux.x86_64.zip\n"
                f"{hashlib.sha512(data).hexdigest()}  Godot_v4.7-stable_win64.exe.zip\n").encode()
        urls = []

        def get(url):
            urls.append(url)
            return sums if url.endswith("SUMS.txt") else data
        with tempfile.TemporaryDirectory() as tmp:
            dest = Path(tmp) / "godot"
            doctor.install_godot("Windows", get, dest)
            self.assertEqual(sorted(p.name for p in dest.iterdir()), sorted(WIN))
            self.assertTrue(all(u.startswith(doctor.RELEASE) for u in urls))
            with self.assertRaises(ValueError):
                doctor.unpack_godot(data + b"x", doctor.sums_line(sums.decode(), "Godot_v4.7-stable_win64.exe.zip"),
                                    WIN, Path(tmp) / "bad")
            self.assertFalse((Path(tmp) / "bad").exists())
            with self.assertRaises(ValueError):
                doctor.install_godot("Darwin", get, dest)

    def test_a_zip_missing_a_file_changes_nothing(self):
        data = godot_zip(WIN[:1])
        with tempfile.TemporaryDirectory() as tmp:
            dest = Path(tmp) / "godot"
            dest.mkdir()
            (dest / WIN[0]).write_bytes(b"the old one")
            with self.assertRaises(ValueError):
                doctor.unpack_godot(data, hashlib.sha512(data).hexdigest(), WIN, dest)
            self.assertEqual((dest / WIN[0]).read_bytes(), b"the old one")
            self.assertEqual([p.name for p in dest.iterdir()], [WIN[0]])

    def test_a_failed_import_says_why(self):
        with self.assertRaises(RuntimeError) as e:
            doctor.import_project("/g", runner({"--import": (1, "SCRIPT ERROR: broken")}))
        self.assertIn("SCRIPT ERROR", str(e.exception))
        doctor.import_project("/g", runner({"--import": (0, "")}))


class ProgramsTest(unittest.TestCase):
    def test_gh_must_be_signed_in(self):
        gh = doctor.check_gh(runner({"auth": (1, "not logged in"), "--version": (0, "gh version 2.93.0")}))
        self.assertFalse(gh.ok)
        self.assertIn("gh auth login", doctor.report([gh]))
        self.assertFalse(doctor.check_gh(runner({})).ok)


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

    def test_any_failure_is_reported_and_the_rest_go_on(self):
        ran = []

        def broken():
            raise zipfile.BadZipFile("truncated")
        found = [doctor.Check("godot", False, "", fix=broken, key="godot"),
                 doctor.Check("import", False, "", fix=lambda: ran.append("import"), key="import")]
        doctor.fix(found, ran.append)
        self.assertIn("     failed: BadZipFile: truncated", ran)
        self.assertEqual(ran[-1], "import")

    def test_a_download_is_tried_again(self):
        calls = []

        def flaky(url, timeout=600):
            calls.append(url)
            if len(calls) < 3:
                raise OSError("reset")
            return io.BytesIO(b"sums")
        old = doctor.urllib.request.urlopen
        doctor.urllib.request.urlopen = flaky
        try:
            self.assertEqual(doctor.fetch("u", tries=4, wait=0), b"sums")
            calls.clear()
            with self.assertRaises(OSError):
                doctor.fetch("u", tries=2, wait=0)
        finally:
            doctor.urllib.request.urlopen = old


if __name__ == "__main__":
    unittest.main()
