"""One click from a pull request to its playtest: the `polr2://` link.

`python tools/play.py --install` registers `polr2://` for this Windows user
(HKCU only, no admin) to a copy of play.py in `%LOCALAPPDATA%/PoLR2/launcher`,
so switching branches never breaks it, puts the "Playtest PoLR 2" shortcut
on the desktop and opens a page with a "Play this PR" bookmark to drag to the browser's
bookmarks bar. Then:

    polr2://pr/7     playtest pull request 7 (CI build, sheets, feel card)
    polr2://         the playtest queue (play_queue.py)

work from the bookmark on any pull request page, from Win+R, or from a
browser's address bar. GitHub does not make `polr2://` clickable in comments
(it keeps http and https links only), so the bookmark reads the pull
request's number from the page instead.

Any web page can ask the browser to open a `polr2://` link, so the link is
parsed strictly: a pull request number or nothing, never options.

The copy keeps itself current: each launch first takes main's version of
each launcher file that differs (launch.py does it with its own code,
`launcher_source`), and says so when it cannot read main. The PR 24 playtest ran a copy from before flags existed, and
the flag it made never reached the results or the post.
"""

from __future__ import annotations

import html
import os
import re
import shutil
import sys
from pathlib import Path

SCHEME = "polr2"
KEY = rf"Software\Classes\{SCHEME}"
URL = re.compile(rf"^{SCHEME}:(?://)?(?P<path>[^?#]*)(?:[?#].*)?$", re.I)
PR_PATH = re.compile(r"^pr/(?P<n>[1-9]\d{0,5})$", re.I)
QUEUE_PATHS = {"", "open", "pick"}
LAUNCHER_FILES = ("play.py", "play_queue.py", "play_link.py", "look_round.py")
# The launcher follows main: the remote's when fetched, else the local
# branch. Full names, so no tag or stray branch called main can stand in.
MAIN_REFS = ("refs/remotes/origin/main", "refs/heads/main")
# Raise it whenever LAUNCHER_FILES or the template below changes: an
# installed launch.py renews itself from main's when main's is higher.
LAUNCHER_VERSION = 2
# Reads the number from github.com/<owner>/<repo>/pull/<n>[/files...]; on
# any other page it opens the playtest queue.
BOOKMARKLET = (
    "javascript:(()=>{const m=location.pathname.match(/\\/pull\\/(\\d+)/);"
    f"location.href='{SCHEME}://'+(m?'pr/'+m[1]:'');}})()"
)


def parse(url: str) -> int | None | bool:
    """A pull request number, None for the queue, False for a link to refuse."""
    m = URL.match(url.strip())
    if not m:
        return False
    path = m.group("path").strip("/")
    if path.lower() in QUEUE_PATHS:
        return None
    pr = PR_PATH.match(path)
    return int(pr.group("n")) if pr else False


def python_exe() -> str:
    """The console Python: a playtest asks questions, so never pythonw."""
    # by text, not Path: a Windows path read on Linux (CI) is one long name
    return re.sub(r"pythonw\.exe$", "python.exe", sys.executable, flags=re.I)


def command(play_py: Path) -> str:
    """The registry's open command. No cmd.exe: its & and | in a link would run."""
    return f'"{python_exe()}" "{play_py}" --url "%1"'


def launcher_dir() -> Path:
    """Where --install copies the launcher: outside the checkout, so a branch
    without this file (or an older play.py) never breaks the link."""
    return Path(os.environ.get("LOCALAPPDATA", str(Path.home()))) / "PoLR2" / "launcher"


def launcher_source(root: Path) -> str:
    """The launcher's entry, launch.py: before play.py runs it takes main's
    copy of each of LAUNCHER_FILES (from MAIN_REFS only, never a branch,
    tag or pull request), and it renews itself when main's play_link.py
    has a newer LAUNCHER_VERSION. It imports nothing of this file to do
    that, so an older or newer main can never break it."""
    return (LAUNCHER_TEMPLATE.replace("@ROOT@", repr(str(root)))
            .replace("@FILES@", repr(LAUNCHER_FILES))
            .replace("@REFS@", repr(MAIN_REFS))
            .replace("@VERSION@", str(LAUNCHER_VERSION)))


# launch.py as written by --install; @NAMES@ are filled in by launcher_source.
LAUNCHER_TEMPLATE = r'''"""Written by `python tools/play.py --install`. Plays from the checkout
below with the play.py beside this, first brought up to main's. It holds
its own code on purpose: it has to work whatever main's play_link.py is
(tools/play_link.py, the launcher)."""

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = Path(@ROOT@)
FILES = @FILES@
REFS = @REFS@
VERSION = @VERSION@


def main_file(name):
    import subprocess

    for ref in REFS:
        got = subprocess.run(["git", "-C", str(ROOT), "show", ref + ":tools/" + name],
                             capture_output=True, timeout=30)
        if got.returncode == 0:
            return got.stdout
    raise LookupError("no tools/%s on main in %s" % (name, ROOT))


def follow_main():
    """Takes main's copy of each of FILES that differs; returns their names."""
    wanted = {name: main_file(name) for name in FILES}
    changed = []
    for name, want in wanted.items():
        have = HERE / name
        old = have.read_bytes() if have.is_file() else b""
        if old.replace(b"\r\n", b"\n") != want.replace(b"\r\n", b"\n"):
            have.write_bytes(want)
            changed.append(name)
    return changed


def copy_date():
    import time

    try:
        return time.strftime("%Y-%m-%d", time.localtime((HERE / "play.py").stat().st_mtime))
    except OSError:
        return "an unknown day"


try:
    taken = follow_main()
    if taken:
        print("launcher: took main's " + ", ".join(taken))
except Exception as e:  # a playtest never stops over this: say so, play the copy
    print("launcher: could not read main's tools/ (%s); playing the copy from %s" % (e, copy_date()))

sys.path.insert(0, str(HERE))
try:
    import play_link  # noqa: E402

    if getattr(play_link, "LAUNCHER_VERSION", 0) > VERSION:
        (HERE / "launch.py").write_text(play_link.launcher_source(ROOT), encoding="utf-8", newline="\n")
        print("launcher: renewed launch.py")
        import runpy

        runpy.run_path(str(HERE / "launch.py"), run_name="__main__")
except Exception as e:
    print("launcher: could not renew launch.py (%s)" % e)
import play  # noqa: E402

play.ROOT, play.OUT, play.EDITOR = ROOT, ROOT / "out", play.find_editor(ROOT)
sys.exit(play.entry(sys.argv[1:]))
'''


def copy_launcher(tools: Path, root: Path, dest: Path) -> Path:
    """Copies play.py, its queue and this file to `dest` with an entry script; returns it."""
    dest.mkdir(parents=True, exist_ok=True)
    for name in LAUNCHER_FILES:
        shutil.copyfile(tools / name, dest / name)
    entry = dest / "launch.py"
    entry.write_text(launcher_source(root), encoding="utf-8", newline="\n")
    return entry


def install(play_py: Path) -> None:
    """Registers polr2:// to run `play_py` (the copied launcher)."""
    import winreg  # Windows only, like play.py

    with winreg.CreateKey(winreg.HKEY_CURRENT_USER, KEY) as k:
        winreg.SetValueEx(k, "", 0, winreg.REG_SZ, "URL:Path of Leash Resistance 2 playtest")
        winreg.SetValueEx(k, "URL Protocol", 0, winreg.REG_SZ, "")
    with winreg.CreateKey(winreg.HKEY_CURRENT_USER, KEY + r"\shell\open\command") as k:
        winreg.SetValueEx(k, "", 0, winreg.REG_SZ, command(play_py))


def installed_command() -> str:
    """What `polr2://` runs now, or "" when it is not registered."""
    try:
        import winreg

        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, KEY + r"\shell\open\command") as k:
            value, _ = winreg.QueryValueEx(k, "")
            return str(value)
    except OSError:
        return ""


def uninstall() -> None:
    import winreg

    for sub in (r"\shell\open\command", r"\shell\open", r"\shell", ""):
        try:
            winreg.DeleteKey(winreg.HKEY_CURRENT_USER, KEY + sub)
        except FileNotFoundError:
            pass
    shutil.rmtree(launcher_dir(), ignore_errors=True)


def bookmark_page() -> str:
    """A local page holding the bookmark to drag; the href is escaped for HTML."""
    href = html.escape(BOOKMARKLET, quote=True)
    return f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>Play this PR: bookmark</title>
<style>
body {{ font: 16px/1.5 system-ui, sans-serif; max-width: 40em; margin: 3em auto; color: #1c2541; }}
a.bm {{ display: inline-block; padding: .6em 1.2em; background: #f4a259; color: #1c2541;
       border-radius: .4em; font-weight: 600; text-decoration: none; }}
code {{ background: #eef; padding: 0 .3em; }}
</style></head><body>
<h1>Play this PR</h1>
<p>Drag this button to your browser's bookmarks bar
(Ctrl+Shift+B shows the bar if it is hidden):</p>
<p><a class="bm" href="{href}" onclick="document.getElementById('drag').hidden = false; return false;">Play this PR</a></p>
<p id="drag" hidden><strong>Drag it, do not click it here:</strong> hold the
button and drop it on the bookmarks bar.</p>
<p>On a pull request page of the repository, click the bookmark to playtest
that pull request; anywhere else it lets you pick one. The browser asks once
whether to open Python; allow it and tick "always". The playtest starts in a
console window: the build, the sheets, then the feel card.</p>
<p>Without the bookmark: press Win+R and type <code>{SCHEME}://pr/7</code>
(the pull request's number), or just <code>{SCHEME}://</code> to pick one.</p>
</body></html>
"""
