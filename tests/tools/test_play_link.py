"""tools/play_link.py: the polr2:// link takes a pull request number or
nothing, never options, and play.py's link mode refuses anything else.
Run: python -m unittest discover -s tests/tools"""

import html
import sys
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import play  # noqa: E402
import play_link  # noqa: E402


class ParseTest(unittest.TestCase):
    def test_pull_request_numbers(self):
        for url in ("polr2://pr/7", "polr2://pr/7/", "POLR2://PR/7", "polr2:pr/7", "polr2://pr/7?x=1", " polr2://pr/7 "):
            self.assertEqual(play_link.parse(url), 7, url)
        self.assertEqual(play_link.parse("polr2://pr/123456"), 123456)

    def test_the_picker(self):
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
        # a pull request page gives polr2://pr/<n>, any other page polr2:// (the picker)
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

    def test_the_bare_link_opens_the_picker(self):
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
