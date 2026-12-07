"""One click from a pull request to its playtest: the `polr2://` link.

`python tools/play.py --install` registers `polr2://` for this Windows user
(HKCU only, no admin), puts the "Playtest PoLR 2" shortcut on the desktop and
opens a page with a "Play this PR" bookmark to drag to the browser's
bookmarks bar. Then:

    polr2://pr/7     playtest pull request 7 (CI build, sheets, feel card)
    polr2://         pick from the open pull requests

work from the bookmark on any pull request page, from Win+R, or from a
browser's address bar. GitHub does not make `polr2://` clickable in comments
(it keeps http and https links only), so the bookmark reads the pull
request's number from the page instead.

Any web page can ask the browser to open a `polr2://` link, so the link is
parsed strictly: a pull request number or nothing, never options.
"""

from __future__ import annotations

import html
import re
import sys
from pathlib import Path

SCHEME = "polr2"
KEY = rf"Software\Classes\{SCHEME}"
URL = re.compile(rf"^{SCHEME}:(?://)?(?P<path>[^?#]*)(?:[?#].*)?$", re.I)
PR_PATH = re.compile(r"^pr/(?P<n>[1-9]\d{0,5})$", re.I)
PICKER_PATHS = {"", "open", "pick"}
# Reads the number from github.com/<owner>/<repo>/pull/<n>[/files...]
BOOKMARKLET = (
    "javascript:(()=>{const m=location.pathname.match(/\\/pull\\/(\\d+)/);"
    f"if(m){{location.href='{SCHEME}://pr/'+m[1];}}"
    "else{alert('Open a pull request page first.');}})()"
)


def parse(url: str) -> int | None | bool:
    """A pull request number, None for the picker, False for a link to refuse."""
    m = URL.match(url.strip())
    if not m:
        return False
    path = m.group("path").strip("/")
    if path.lower() in PICKER_PATHS:
        return None
    pr = PR_PATH.match(path)
    return int(pr.group("n")) if pr else False


def python_exe() -> str:
    """The console Python: a playtest asks questions, so never pythonw."""
    exe = Path(sys.executable)
    if exe.name.lower() == "pythonw.exe":
        exe = exe.with_name("python.exe")
    return str(exe)


def command(play_py: Path) -> str:
    """The registry's open command. No cmd.exe: its & and | in a link would run."""
    return f'"{python_exe()}" "{play_py}" --url "%1"'


def install(play_py: Path) -> None:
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
<p><a class="bm" href="{href}">Play this PR</a></p>
<p>On any pull request page of the repository, click the bookmark. The
browser asks once whether to open Python; allow it and tick "always". The
playtest starts in a console window: the build, the sheets, then the feel
card.</p>
<p>Without the bookmark: press Win+R and type <code>{SCHEME}://pr/7</code>
(the pull request's number), or just <code>{SCHEME}://</code> to pick one.</p>
</body></html>
"""
