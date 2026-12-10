"""tools/play_link.py: the polr2:// link takes a pull request number or
nothing, never options, and play.py's link mode refuses anything else.
Run: python -m unittest discover -s tests/tools"""

import html
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import play  # noqa: E402
import play_link  # noqa: E402

sys.path.insert(0, str(Path(__file__).resolve().parent))
from tiers import full_tier  # noqa: E402

TOOLS = Path(__file__).resolve().parents[2] / "tools"


class ParseTest(unittest.TestCase):
    def test_pull_request_numbers(self):
        for url in ("polr2://pr/7", "polr2://pr/7/", "POLR2://PR/7", "polr2:pr/7", "polr2://pr/7?x=1", " polr2://pr/7 "):
            self.assertEqual(play_link.parse(url), 7, url)
        self.assertEqual(play_link.parse("polr2://pr/123456"), 123456)

    def test_the_queue(self):
        for url in ("polr2://", "polr2:", "polr2://open", "polr2:///", "polr2://pick/"):
            self.assertIsNone(play_link.parse(url), url)

    def test_anything_else_is_refused(self):
        for url in (
            "polr2://pr/0", "polr2://pr/-1", "polr2://pr/1234567", "polr2://pr/7/files",
            "polr2://pr/7 --here", 'polr2://pr/7" --shortcut "', "polr2://pr/7&calc",
            "polr2://here", "polr2://regression", "https://pr/7", "pr/7", "",
            "polr2://pr/%37",
        ):
            self.assertIs(play_link.parse(url), False, url)


class CommandTest(unittest.TestCase):
    def test_python_runs_play_py_directly_with_the_link_quoted(self):
        cmd = play_link.command(Path("C:/repo/tools/play.py"))
        self.assertNotIn("cmd.exe", cmd.lower(), "cmd would run & and | inside a link")
        self.assertTrue(cmd.endswith('--url "%1"'))
        self.assertIn('"C:', cmd)

    def test_never_pythonw(self):
        with mock.patch.object(play_link.sys, "executable", r"C:\Py\pythonw.exe"):
            self.assertTrue(play_link.python_exe().lower().endswith("python.exe"))


class BookmarkTest(unittest.TestCase):
    def test_page_holds_the_bookmarklet_escaped(self):
        import re
        href = re.search(r'<a class="bm" href="([^"]*)"', play_link.bookmark_page()).group(1)
        self.assertEqual(html.unescape(href), play_link.BOOKMARKLET)

    def test_bookmarklet_reads_the_pull_request_number(self):
        self.assertIn(r"\/pull\/(\d+)", play_link.BOOKMARKLET)
        # a pull request page gives polr2://pr/<n>, any other page polr2:// (the queue)
        self.assertIn("location.href='polr2://'+(m?'pr/'+m[1]:'')", play_link.BOOKMARKLET)
        self.assertNotIn("alert(", play_link.BOOKMARKLET)

    def test_clicking_the_button_on_the_setup_page_says_drag_it(self):
        page = play_link.bookmark_page()
        self.assertIn("return false;", page)
        self.assertIn("Drag it, do not click it here", page)


class LauncherTest(unittest.TestCase):
    def test_the_copied_launcher_runs_outside_the_checkout(self):
        import subprocess
        import tempfile
        tools = Path(__file__).resolve().parents[2] / "tools"
        root = Path(tempfile.mkdtemp()) / "Nykänen repo"
        dest = Path(tempfile.mkdtemp()) / "launcher"
        entry = play_link.copy_launcher(tools, root, dest)
        self.assertEqual(sorted(p.name for p in dest.iterdir()),
                         ["launch.py", "play.py", "play_link.py", "play_queue.py"])
        # a bare polr2:// link opens the queue, so the copy must import it alone
        probe = subprocess.run([sys.executable, "-c", "import play_queue"], cwd=dest, capture_output=True,
                               text=True, timeout=60)
        self.assertEqual(probe.returncode, 0, probe.stderr)
        compile(entry.read_text(encoding="utf-8"), str(entry), "exec")
        self.assertIn(repr(str(root)), entry.read_text(encoding="utf-8"))
        run = subprocess.run([sys.executable, str(entry), "--url", "polr2://pr/7&calc"], input="\n",
                             text=True, capture_output=True, cwd=dest.parent, timeout=60)
        self.assertEqual(run.returncode, 2, run.stderr)
        self.assertIn("Not a playtest link", run.stdout)
        extra = subprocess.run([sys.executable, str(entry), "--url", "polr2://pr/7", "--here"],
                               text=True, capture_output=True, timeout=60)
        self.assertEqual(extra.returncode, 2, extra.stderr)


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo), *args], check=True, capture_output=True, text=True,
                          encoding="utf-8").stdout


@full_tier
class FollowMainTest(unittest.TestCase):
    """The installed launch.py takes main's launcher files before it plays:
    the PR 24 playtest ran a copy from before flags, and the flag it made
    was never posted. It holds its own code, so no main can break it."""

    def setUp(self):
        self.repo = self.tmp() / "Nykänen repo"
        self.dest = self.tmp() / "launcher"
        (self.repo / "tools").mkdir(parents=True)
        git(self.repo, "init", "-q", "-b", "main")
        git(self.repo, "config", "user.email", "t@example.com")
        git(self.repo, "config", "user.name", "T")
        git(self.repo, "config", "core.autocrlf", "false")
        self.commit_main(play_extra="\nNEWER_THAN_THE_COPY = 1\n")
        self.entry = play_link.copy_launcher(TOOLS, self.repo, self.dest)

    def tmp(self):
        d = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, d, ignore_errors=True)
        return d

    def commit_main(self, play_extra="", link=None):
        for name in play_link.LAUNCHER_FILES:
            shutil.copyfile(TOOLS / name, self.repo / "tools" / name)
        with open(self.repo / "tools" / "play.py", "a", encoding="utf-8", newline="\n") as f:
            f.write(play_extra)
        if link is not None:
            (self.repo / "tools" / "play_link.py").write_text(link, encoding="utf-8", newline="\n")
        git(self.repo, "add", "tools")
        git(self.repo, "commit", "-q", "--allow-empty", "-m", "main's tools")

    def launch(self, env=None):
        run = subprocess.run([sys.executable, str(self.entry), "--url", "polr2://pr/7&calc"], input="\n",
                             text=True, capture_output=True, cwd=self.dest.parent, timeout=60, env=env)
        self.assertEqual(run.returncode, 2, run.stdout + run.stderr)
        self.assertEqual(run.stdout.count("Not a playtest link"), 1, run.stdout)
        return run.stdout

    def copy(self, name="play.py"):
        return (self.dest / name).read_text(encoding="utf-8")

    def test_a_stale_copy_takes_mains_files_once(self):
        self.assertIn("launcher: took main's play.py", self.launch())
        self.assertIn("NEWER_THAN_THE_COPY", self.copy())
        self.assertNotIn("launcher:", self.launch())

    def test_line_endings_alone_are_no_change(self):
        for name in play_link.LAUNCHER_FILES:
            blob = git(self.repo, "show", f"refs/heads/main:tools/{name}").encode("utf-8")
            (self.dest / name).write_bytes(blob.replace(b"\n", b"\r\n"))
        self.assertNotIn("launcher:", self.launch())

    def test_a_main_without_the_launcher_version_never_breaks_it(self):
        old = (TOOLS / "play_link.py").read_text(encoding="utf-8")
        old = old.replace("LAUNCHER_VERSION = ", "OLDER_NAME = ")
        self.commit_main(link=old)
        launch_py = self.entry.read_text(encoding="utf-8")
        self.assertIn("took main's", self.launch())
        self.assertIn("OLDER_NAME", self.copy("play_link.py"))
        self.launch()
        self.assertEqual(self.entry.read_text(encoding="utf-8"), launch_py, "launch.py was not downgraded")

    def test_a_newer_launcher_on_main_renews_launch_py(self):
        newer = (TOOLS / "play_link.py").read_text(encoding="utf-8")
        newer = newer.replace(f"LAUNCHER_VERSION = {play_link.LAUNCHER_VERSION}\n",
                              f"LAUNCHER_VERSION = {play_link.LAUNCHER_VERSION + 1}\n")
        self.commit_main(link=newer)
        self.assertIn("launcher: renewed launch.py", self.launch())
        self.assertIn(f"VERSION = {play_link.LAUNCHER_VERSION + 1}", self.entry.read_text(encoding="utf-8"))
        self.assertNotIn("renewed", self.launch())

    def test_only_main_counts_never_a_branch_or_a_tag(self):
        git(self.repo, "switch", "-q", "-c", "side")
        (self.repo / "tools" / "play.py").write_text("FROM_A_BRANCH = (\n", encoding="utf-8")
        git(self.repo, "commit", "-q", "-am", "a branch with a broken play.py")
        git(self.repo, "tag", "main")
        git(self.repo, "branch", "origin/main")
        self.launch()
        self.assertIn("NEWER_THAN_THE_COPY", self.copy())

    def test_without_git_it_says_so_and_plays_the_copy(self):
        env = {**os.environ, "PATH": str(self.tmp())}
        out = self.launch(env)
        self.assertIn("launcher: could not read main's tools/", out)
        self.assertNotIn("NEWER_THAN_THE_COPY", self.copy())

    def test_without_main_it_says_so_and_plays_the_copy(self):
        git(self.repo, "branch", "-m", "main", "trunk")
        self.assertIn("could not read main's tools/ (no tools/play.py on main", self.launch())


class FromLinkTest(unittest.TestCase):
    def run_link(self, url):
        with mock.patch.object(play, "main", return_value=0) as main, \
                mock.patch("builtins.input", return_value=""), \
                mock.patch("builtins.print"):
            rc = play.from_link(url)
        return rc, main

    def test_a_pull_request_link_plays_that_pull_request(self):
        rc, main = self.run_link("polr2://pr/7")
        self.assertEqual(rc, 0)
        main.assert_called_once_with(["7"])

    def test_the_bare_link_opens_the_queue(self):
        _, main = self.run_link("polr2://")
        main.assert_called_once_with([])

    def test_a_bad_link_runs_nothing(self):
        rc, main = self.run_link("polr2://pr/7&calc")
        self.assertEqual(rc, 2)
        main.assert_not_called()

    def test_an_error_keeps_the_window_open(self):
        with mock.patch.object(play, "main", side_effect=RuntimeError("gh missing")), \
                mock.patch("builtins.input", return_value="") as pause, \
                mock.patch("builtins.print"):
            self.assertEqual(play.from_link("polr2://pr/7"), 1)
        pause.assert_called_once()


if __name__ == "__main__":
    unittest.main()
