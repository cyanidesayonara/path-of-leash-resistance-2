"""Playtest a pull request in one command: fetch its Windows build and proof
sheets from CI, offer the sheets,
then walk its feel card item by item, recording pass or fail, a note, and
the replay of every try. At the end the results can go on the pull request
as a comment, with a `playtested` or `needs-work` label (docs/PROCESS.md).

    python tools/play.py                 the playtest queue: open feel and choice
                                         pull requests and local branches ahead
                                         of main (play_queue.py)
    python tools/play.py 3               pull request 3
    python tools/play.py 3 --source      run it from source (no CI build yet)
    python tools/play.py 3 --console     walk the card in this terminal, not in the game
    python tools/play.py --here          this checkout from source, no PR
    python tools/play.py --regression 5  5 random items from merged, playtested
                                         pull requests, on main
    python tools/play.py --look-round    the look round: the cards of merged look
                                         pull requests not yet played, on main
                                         (look_round.py)
    python tools/play.py --shortcut      put "Playtest PoLR 2" on the desktop
    python tools/play.py --install       the shortcut, the polr2:// link and a
                                         "Play this PR" bookmark (play_link.py)
    python tools/play.py --uninstall     remove the polr2:// link

Feel card items come from the pull request's "## Feel card" section, one
per line: "Do: <one action>. Expect: <one thing to see>." Game options in
backticks (`--players=2 --overlay=1`) start the game with them; an item that
starts "(no game)" is checked without starting the game.
Results, replays and logs stay in out/playtest/. Needs the gh CLI. Windows.
"""

from __future__ import annotations

import argparse
import datetime
import json
import os
import random
import re
import shutil
import subprocess
import sys
from dataclasses import dataclass, field
from pathlib import Path

import play_link

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "out"
EDITOR_NAME = "Godot_v4.7-stable_win64.exe"


def find_editor(root: Path) -> Path:
    """Godot for running from source: $GODOT, else godot/ here, else godot/
    in the main checkout. A git worktree has no godot/ of its own (found in
    playtest: run from a worktree, play.py crashed looking for it)."""
    if os.environ.get("GODOT"):
        return Path(os.environ["GODOT"].replace("_console.exe", ".exe"))
    here = root / "godot" / EDITOR_NAME
    if here.exists():
        return here
    try:
        common = subprocess.run(["git", "-C", str(root), "rev-parse", "--path-format=absolute", "--git-common-dir"],
                                capture_output=True, text=True, timeout=30).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        common = ""
    main = Path(common).parent / "godot" / EDITOR_NAME if common else here
    return main if main.exists() else here


EDITOR = find_editor(ROOT)
EXE = "PathOfLeashResistance2.exe"
ARTIFACT = "polr2-windows"
SHEETS = "proof-sheets"  # the before | after sheets, tools/proof_comment.py
APP_NAME = "Path of Leash Resistance 2"  # project.godot config/name: the user:// folder
PLAYTEST_MARKER = "<!-- polr2-playtest -->"
LABELS = {
    "playtested": ("2da44e", "Santtu played every feel card item and it passed"),
    "needs-work": ("d29922", "A feel card item failed in a playtest"),
}
HEADING = re.compile(r"^#{2,3}\s*feel card\b", re.I)
NEXT_HEADING = re.compile(r"^#{1,3}\s")
ITEM = re.compile(r"^(?:\d+[.)]|[-*])[ \t]+(?:\[[ xX]\][ \t]+)?(.*\S)")  # top level only
OPTION = re.compile(r"^--([a-z][\w-]*)=\S+$")
# Game options a feel card may set (app/session.gd); output paths stay play.py's.
ALLOWED = {"title", "layout", "players", "seed", "replay", "overlay", "camera", "lens", "gi", "outline", "view",
           "leash", "mission", "part", "unlock", "light", "lang", "save"}
PATH_OPTIONS = {"layout", "replay", "mission", "save"}
TICK = re.compile(r"`([^`]+)`")
PLAY = re.compile(r"^[ \t]*(?:[-*][ \t]*)?play[ \t]*:[ \t]*(feel|choice|look|none)\b", re.I | re.M)
DO_EXPECT = re.compile(r"\bdo:\s*(?P<do>.*?)\s*\bexpect:\s*(?P<expect>.*)", re.I | re.S)
NO_GAME = re.compile(r"^\(no game\)\s*", re.I)
# app/input_setup.gd
CONTROLS = (
    "WASD, arrows or left stick: move. Shift or RB: sprint. Space or A: plant. C: camera. "
    "V: zoom out. L: lens. G: light. O: outline."
)


@dataclass
class Item:
    text: str
    options: list[str] = field(default_factory=list)
    result: str = ""  # pass, fail, skip
    note: str = ""
    source: str = ""  # "PR 3" for regression items
    # moments flagged in the game: replay (file name), tick, seconds, from, note
    flags: list[dict] = field(default_factory=list)

    @property
    def no_game(self) -> bool:
        return bool(NO_GAME.match(self.text))

    @property
    def do(self) -> str:
        """The action; the whole text for an item written before Do/Expect."""
        m = DO_EXPECT.search(self.text)
        return plain(NO_GAME.sub("", m.group("do") if m else self.text))

    @property
    def expect(self) -> str:
        m = DO_EXPECT.search(self.text)
        return plain(m.group("expect")) if m else ""


def plain(text: str) -> str:
    """Item text without its option spans, which the card shows on their own line."""
    def keep(m: re.Match[str]) -> str:
        return "" if all(OPTION.match(t) for t in m.group(1).split()) else m.group(0)
    return re.sub(r"\s+", " ", TICK.sub(keep, text)).strip().rstrip(" .")


def card_text(title: str, n: int, total: int, it: Item) -> str:
    """What the game shows in its corner and the terminal prints before a try."""
    lines = [title, f"Item {n} of {total}", "", f"Do: {it.do}"]
    if it.expect:
        lines.append(f"Expect: {it.expect}")
    if it.options:
        lines.append(f"Starts with: {' '.join(it.options)}")
    if not it.no_game:
        lines += ["", CONTROLS, "Close the game window when you have checked it."]
    return "\n".join(lines)


def play_level(body: str) -> str | None:
    """The "Play: feel|choice|look|none" line outside comments
    (docs/PROCESS.md, Playtesting by risk), None when there is none."""
    m = PLAY.search(re.sub(r"<!--.*?-->", "", body, flags=re.S))
    return m.group(1).lower() if m else None


def feel_card(body: str) -> list[Item]:
    """The items under the "Feel card" heading, each with its game options."""
    body = re.sub(r"<!--.*?-->", "", body or "", flags=re.S)
    items: list[Item] = []
    inside = fence = False
    for line in body.splitlines():
        if line.lstrip().startswith("```"):
            fence = not fence
            continue
        if fence:
            continue
        if HEADING.match(line):
            inside = True
            continue
        if not inside:
            continue
        if NEXT_HEADING.match(line):
            break
        m = ITEM.match(line)
        if m:
            items.append(Item(m.group(1)))
        elif items and line.strip() and line[:1].isspace():
            items[-1].text += " " + line.strip()
    for it in items:
        it.options = options(it.text)
    return [it for it in items if it.text]


def options(text: str) -> list[str]:
    """Allowed game options (--key=value) inside backticks, in order, once."""
    out: list[str] = []
    for span in TICK.findall(text):
        for tok in span.split():
            m = OPTION.match(tok)
            if not m or m.group(1) not in ALLOWED or tok in out:
                continue
            value = tok.split("=", 1)[1]
            if m.group(1) in PATH_OPTIONS and not value.startswith(("res://", "user://")):
                continue  # a card's paths stay in the game's folders (ui/playtest_card.gd)
            out.append(tok)
    return out


def summary(items: list[Item]) -> str:
    """pass when every item passed, fail when any failed, else partial."""
    results = {it.result for it in items}
    if "fail" in results:
        return "fail"
    if items and results == {"pass"}:
        return "pass"
    return "partial"


def clock(seconds: float) -> str:
    """83.4 s as 1:23, as the game shows it (PlaytestHub.clock)."""
    whole = int(seconds)
    return f"{whole // 60}:{whole % 60:02d}"


def flag_lines(items: list[Item], free: list[dict]) -> list[str]:
    """The flagged moments as a table, items first, then free play."""
    rows = [(f"{i}", f) for i, it in enumerate(items, 1) for f in it.flags] + [("free play", f) for f in free]
    if not rows:
        return []
    lines = ["", "### Flagged moments", "", "| Item | At | Note | Replay |", "|---|---|---|---|"]
    for where, f in rows:
        at = clock(float(f.get("seconds", 0)))
        note = str(f.get("note", "")).replace("|", "/")
        replay = str(f.get("replay", "")).replace("|", "/")
        lines.append(f"| {where} | {at} (from {clock(float(f.get('from', 0)))}) | {note} | {replay} |")
    lines += ["", "Each replay plays the try up to the flag; the moment is its last 20 s. They are in "
              "`out/playtest/` on the playtest machine: `python tools/golden.py add <folder> <item> --flag <n>` "
              "keeps one as a golden."]
    return lines


def results_markdown(title: str, build: str, items: list[Item], when: str, free: list[dict] | None = None) -> str:
    verdict = {"pass": "every item passed", "fail": "needs work", "partial": "partly played"}[summary(items)]
    lines = [
        PLAYTEST_MARKER,
        f"## Playtest: {verdict}",
        "",
        f"{title}. Build: {build}. Played {when}.",
        "",
        "| # | Item | Result | Note |",
        "|---|---|---|---|",
    ]
    for i, it in enumerate(items, 1):
        text = it.text.replace("|", "\\|")
        src = f" ({it.source})" if it.source else ""
        lines.append(f"| {i} | {text}{src} | {it.result or 'not played'} | {it.note.replace('|', '/')} |")
    failed = [i for i, it in enumerate(items, 1) if it.result == "fail"]
    if failed:
        lines += ["", "Replays and logs of the failed items are in `out/playtest/` on the playtest machine; "
                  "a failure is a missing check first (AGENTS.md)."]
    lines += flag_lines(items, free or [])
    return "\n".join(lines) + "\n"


# ---- everything below talks to gh, git and the game -------------------------


def gh(*args: str) -> str:
    return subprocess.run(["gh", *args], cwd=ROOT, check=True, text=True,
                          capture_output=True, encoding="utf-8").stdout


def ask(prompt: str, choices: str = "", default: str = "") -> str:
    """One of `choices` by its first letter; Enter gives `default`."""
    while True:
        a = input(prompt).strip().lower() or default
        if not choices or (a and a[0] in choices):
            return a
        print(f"  one of: {', '.join(choices)}")


def yes(prompt: str, default: bool = True) -> bool:
    """A y/n question; Enter takes the default, shown in capitals."""
    hint = "(Y/n)" if default else "(y/N)"
    return ask(f"{prompt} {hint} ", "yn", "y" if default else "n") == "y"


RESULTS = {"p": "pass", "f": "fail", "s": "skip", "r": "retry"}


def answer(text: str, retry: bool = True) -> tuple[str, str]:
    """(result, note) from one line after a try. Enter passes; p, f, s, r
    alone or before a note pass, fail, skip or retry. Any other text is a
    note without a result, ("note", text): a note may say what went wrong, so
    it never passes by itself (in a playtest three failure notes were
    recorded as passes). ("", "") when r is not on offer."""
    text = text.strip()
    if not text:
        return "pass", ""
    head, _, rest = text.partition(" ")
    key = head.lower()
    if key in RESULTS and (len(head) == 1):
        result = RESULTS[key]
        if result == "retry" and not retry:
            return "", ""
        return result, rest.strip()
    return "note", text


def note_result(text: str, retry: bool = True) -> str:
    """The result for a note typed on its own, from the answer to "pass or
    fail?": exactly p, f, s or r, or the whole word. "" for anything else,
    Enter included, so neither a reflex nor a sentence answers it ("fine,
    it was the layout" is not a fail)."""
    word = text.strip().lower()
    for result in ("pass", "fail", "skip", "retry"):
        if word in (result, result[0]) and (retry or result != "retry"):
            return result
    return ""


def ask_note_result(note: str, retry: bool = True) -> str:
    """Asks until note_result has an answer: no default."""
    choices = "p = pass, f = fail, s = skip" + (", r = retry" if retry else "")
    while True:
        result = note_result(input(f'  "{note}": {choices}? '), retry)
        if result:
            return result


def user_dir() -> Path:
    return Path(os.environ.get("APPDATA", "")) / "Godot" / "app_userdata" / APP_NAME


def _download_sheets(run_id: str, dest: Path) -> None:
    try:
        gh("run", "download", run_id, "-n", SHEETS, "-D", str(dest / "sheets"))
    except subprocess.CalledProcessError:
        print("No proof sheets in that run (the proof job failed or is still running).")


def ci_build(pr: int, head: str) -> Path | None:
    """The CI build of this commit, downloaded once into out/play/."""
    dest = OUT / "play" / f"pr-{pr}-{head[:7]}"
    have_exe = (dest / EXE).exists()
    have_sheets = any((dest / "sheets").glob("*.jpg")) if (dest / "sheets").exists() else False
    if have_exe and have_sheets:
        return dest / EXE
    runs = json.loads(gh("run", "list", "--workflow", "CI", "--commit", head, "--limit", "20",
                         "--json", "databaseId,status,conclusion"))
    if have_exe:
        for run in runs:
            _download_sheets(str(run["databaseId"]), dest)
            if any((dest / "sheets").glob("*.jpg")):
                break
        return dest / EXE
    if not runs:
        print("CI has not run on this commit (a draft, or not pushed yet).")
        return None
    # newest first; a rerun or a cancelled run may lack the build an older one has
    for run in runs:
        print(f"CI run {run['databaseId']}: {run['status']} {run['conclusion'] or ''}".rstrip())
        try:
            gh("run", "download", str(run["databaseId"]), "-n", ARTIFACT, "-D", str(dest))
        except subprocess.CalledProcessError:
            shutil.rmtree(dest, ignore_errors=True)
            continue
        if (dest / EXE).exists():
            _download_sheets(str(run["databaseId"]), dest)
            return dest / EXE
    print("No Windows build for this commit yet (still building, failed, or a docs-only change).")
    return None


def show_sheets(folder: Path) -> None:
    """Opens the before | after sheets CI made, if the user wants them."""
    sheets = sorted(folder.glob("*.jpg"))
    if not sheets or not yes(f"Open the {len(sheets)} before | after sheets first?", default=False):
        return
    for sheet in sheets:
        os.startfile(sheet)  # type: ignore[attr-defined]  # Windows only, like this tool


def need_editor() -> None:
    """Stops with what to do, not a traceback, when there is no Godot to run from source."""
    if not EDITOR.exists():
        raise SystemExit(f"No Godot at {EDITOR}: put Godot 4.7 in godot/ or set GODOT to its path.")


def source_tree(ref: str, name: str) -> Path:
    """A worktree of `ref` in out/play/<name>, imported once."""
    need_editor()
    tree = OUT / "play" / name
    subprocess.run(["git", "worktree", "remove", "--force", str(tree)], cwd=ROOT, capture_output=True)
    subprocess.run(["git", "worktree", "add", "--force", "--detach", str(tree), ref], cwd=ROOT,
                   check=True, capture_output=True)
    print("importing (first run of a tree takes a minute)...")
    subprocess.run([str(EDITOR).replace("win64.exe", "win64_console.exe"), "--headless", "--path",
                    str(tree), "--import"], capture_output=True, timeout=600)
    return tree


def launch(game: list[str], item: Item, card: str, folder: Path, n: int) -> None:
    card_file = folder / f"card-{n}.txt"
    card_file.write_text(card, encoding="utf-8", newline="\n")  # Godot reads \r as a line too
    replay = folder / f"item-{n}.plr2"
    cmd = [*game, "--", *item.options, f"--card={card_file}", f"--save-replay={replay}"]
    subprocess.run(cmd, cwd=ROOT)
    log = user_dir() / "logs" / "godot.log"
    if log.exists():
        shutil.copy(log, folder / f"item-{n}.log")


def plays_in_game(game: list[str], folder: Path) -> bool:
    """Whether this build walks a card itself (docs/specs/playtest.md). It
    is asked headless; a build before the in-game playtest just quits."""
    folder.mkdir(parents=True, exist_ok=True)
    answer_file = folder / "capabilities.json"
    answer_file.unlink(missing_ok=True)
    try:
        # An old build ignores --capabilities and starts a session; a missing
        # replay makes it quit before it records, so the player's last replay
        # (user://replays/last.plr2) is not overwritten.
        no_replay = (folder / "no-such-replay.plr2").as_posix()
        subprocess.run([*game, "--headless", "--quit-after", "60", "--",
                        f"--capabilities={answer_file.as_posix()}", f"--replay={no_replay}"],
                       cwd=ROOT, capture_output=True, timeout=120)
        return json.loads(answer_file.read_text(encoding="utf-8")).get("playtest", 0) >= 1
    except (OSError, ValueError, subprocess.TimeoutExpired):
        return False


def card_json(items: list[Item], title: str, build: str) -> str:
    """The card the game walks: tools/play.py's items, game options only."""
    return json.dumps({
        "title": title,
        "build": build,
        "items": [{"do": it.do, "expect": it.expect, "no_game": it.no_game, "options": it.options}
                  for it in items],
    }, indent=2)


def take_results(items: list[Item], text: str, free: list[dict] | None = None) -> bool:
    """Folds the game's verdicts.json into the items, and its free-play flags
    into `free`; False if it is unreadable or is not one entry per item."""
    try:
        doc = json.loads(text)
        got = doc["items"]
    except (ValueError, KeyError, TypeError):
        return False
    if not isinstance(got, list) or len(got) != len(items):
        return False
    for it, r in zip(items, got):
        if not isinstance(r, dict):
            continue
        if r.get("result") in ("pass", "fail", "skip"):
            it.result = r["result"]
            it.note = str(r.get("note", ""))
        it.flags = _flags(r.get("flags"))
    if free is not None:
        free[:] = _flags(doc.get("free_flags"))
    return True


def _flags(raw: object) -> list[dict]:
    """The well-formed flags of a verdicts.json list; anything else is dropped."""
    if not isinstance(raw, list):
        return []
    number = (int, float)
    return [f for f in raw if isinstance(f, dict) and isinstance(f.get("replay"), str)
            and isinstance(f.get("seconds"), number) and not isinstance(f.get("seconds"), bool)
            and isinstance(f.get("from", 0), number) and not isinstance(f.get("from", 0), bool)
            and isinstance(f.get("note", ""), str)]


def walk_in_game(items: list[Item], game: list[str], title: str, build: str, folder: Path,
                 free: list[dict] | None = None) -> bool:
    """One game window walks the card. False when it left no verdicts."""
    folder.mkdir(parents=True, exist_ok=True)
    card = folder / "card.json"
    card.write_text(card_json(items, title, build), encoding="utf-8", newline="\n")
    results = folder / "verdicts.json"  # finish() writes results.json
    results.unlink(missing_ok=True)
    print("The game walks the card: Enter plays and passes, Esc ends a try.")
    subprocess.run([*game, "--", f"--playtest={card.as_posix()}", f"--playtest-out={folder.as_posix()}"], cwd=ROOT)
    log = user_dir() / "logs" / "godot.log"
    if log.exists():
        shutil.copy(log, folder / "session.log")
    return results.exists() and take_results(items, results.read_text(encoding="utf-8"), free)


def play_card(items: list[Item], game: list[str], title: str, build: str, folder: Path,
              console: bool = False, free: list[dict] | None = None) -> None:
    """In the game when the build can; else, or with --console, in this terminal."""
    if not console and plays_in_game(game, folder):
        if walk_in_game(items, game, title, build, folder, free):
            left = sum(1 for it in items if not it.result)
            if not left:
                return
            print(f"\n{left} item(s) were not played in the game.")
        else:
            print("\nThe game closed without a single verdict (closed early or crashed).")
            print("In the game: Enter plays an item, Esc ends it and opens the verdict line, Q finishes.")
        # The terminal walk cannot do what an in-game item may ask (Esc, the
        # verdict line), so it is never a silent fallback.
        if not yes("Play them here in the terminal instead?", default=False):
            return
    walk(items, game, title, build, folder)


def walk(items: list[Item], game: list[str], title: str, build: str, folder: Path) -> None:
    folder.mkdir(parents=True, exist_ok=True)
    while True:
        print(f"\n{title}  ({build})")
        for i, it in enumerate(items, 1):
            mark = {"pass": "pass", "fail": "FAIL", "skip": "skip"}.get(it.result, "    ")
            where = "  (no game)" if it.no_game else ""
            print(f"  [{mark}] {i}. {it.do}{where}")
        nxt = next((i for i, it in enumerate(items, 1) if not it.result), None)
        hint = f"Enter = item {nxt}" if nxt else "Enter = done"
        a = input(f"{hint}. Or a number, f = free play, q = done: ").strip().lower()
        if a == "q" or (a == "" and nxt is None):
            return
        if a == "f":
            launch(game, Item("free play"), f"{title}\nFree play\n\n{CONTROLS}", folder, 0)
            continue
        n = nxt if a == "" else (int(a) if a.isdigit() else None)
        if n is None or not 1 <= n <= len(items):
            continue
        it = items[n - 1]
        card = card_text(title, n, len(items), it)
        print("\n" + "\n".join("  " + ln for ln in card.splitlines()[1:]))
        seen = f"  Did you see it? {it.expect}." if it.expect else "  Did it work?"
        retry = "" if it.no_game else ", r = retry"
        while True:
            if not it.no_game:
                print("  starting the game...")
                launch(game, it, card, folder, n)
            while True:
                a = input(f"{seen}\n  Enter = pass. p = pass, f = fail, s = skip{retry}; "
                          "a note may follow the letter: ")
                result, note = answer(a, retry=not it.no_game)
                if result == "note":
                    result = ask_note_result(note, retry=not it.no_game)
                if result:
                    break
            if result != "retry":
                break
        if result == "fail" and not note:
            note = input("  what felt wrong? ").strip()
        it.result, it.note = result, note


def post(pr: int, items: list[Item], text: str) -> None:
    for name, (color, desc) in LABELS.items():
        gh("label", "create", name, "--color", color, "--description", desc, "--force")
    gh("pr", "comment", str(pr), "--body", text)
    verdict = summary(items)
    if verdict == "pass":
        gh("pr", "edit", str(pr), "--add-label", "playtested", "--remove-label", "needs-work")
    elif verdict == "fail":
        gh("pr", "edit", str(pr), "--add-label", "needs-work", "--remove-label", "playtested")
    else:  # partly played: whatever label this build had no longer stands
        gh("pr", "edit", str(pr), "--remove-label", "playtested")
    print(f"posted on PR {pr} ({verdict})")


def finish(items: list[Item], title: str, build: str, folder: Path, pr: int | None,
           free: list[dict] | None = None) -> str:
    """Saves and offers to post the results; returns the verdict, "" if nothing was played."""
    played = [it for it in items if it.result]
    flagged = any(it.flags for it in items) or bool(free)
    if not played and not flagged:
        print("Nothing played; nothing saved.")
        return ""
    when = datetime.date.today().isoformat()
    text = results_markdown(title, build, items, when, free)
    (folder / "results.md").write_text(text, encoding="utf-8")
    (folder / "results.json").write_text(json.dumps(
        [{"text": it.text, "options": it.options, "result": it.result, "note": it.note, "source": it.source,
          "flags": it.flags} for it in items], indent=2), encoding="utf-8")
    if free:
        (folder / "free_flags.json").write_text(json.dumps(free, indent=2), encoding="utf-8")
    print("\n" + text)
    print(f"saved to {folder.relative_to(ROOT)}")
    if pr is not None and not played:
        # flags alone are no verdict: posting them must not take away a label
        if yes(f"Post the flagged moments on PR {pr}? Its label stays as it is."):
            gh("pr", "comment", str(pr), "--body", text)
            print(f"posted on PR {pr}, label unchanged")
    elif pr is not None and yes(f"Post this on PR {pr} and set its label?"):
        post(pr, items, text)
    return summary(items)


def play_pr(pr: int, source: bool = False, console: bool = False) -> str:
    """One pull request's feel card, from its CI build or from source."""
    info = json.loads(gh("pr", "view", str(pr), "--json", "number,title,body,headRefOid"))
    head = info["headRefOid"]
    items = feel_card(info["body"])
    if not items:
        print("This pull request has no feel card items; free play only.")
        items = [Item("free play")]
    title = f"PR {pr}: {info['title']}"
    exe = None if source else ci_build(pr, head)
    if exe is not None:
        game, build = [str(exe)], f"CI build of {head[:7]}"
        show_sheets(exe.parent / "sheets")
    else:
        if not source and not yes("Run it from source instead?"):
            return ""
        subprocess.run(["git", "fetch", "-q", "origin", f"pull/{pr}/head"], cwd=ROOT, check=True)
        tree = source_tree(head, f"src-pr-{pr}")
        game, build = [str(EDITOR), "--path", str(tree)], f"source at {head[:7]}"
    folder = OUT / "playtest" / f"pr-{pr}-{head[:7]}-{stamp()}"
    free: list[dict] = []
    mark, back = at_head(items, head, f"pull/{pr}/head")
    try:
        play_card(items, game, title, build, folder, console, free)
        marked(items, mark)
        return finish(items, title, build, folder, pr, free)
    finally:
        go_back(back)


def play_branch(branch: str, subject: str, card: str, console: bool = False) -> str:
    """A local branch from source, its feel card from its commit messages
    (play_queue.py). Results stay in out/playtest/: there is no PR to post on."""
    head = subprocess.run(["git", "rev-parse", f"refs/heads/{branch}"], cwd=ROOT, check=True,
                          capture_output=True, text=True).stdout.strip()
    items = feel_card(card)
    if not items:
        print("This branch has no feel card in its commit messages; free play only.")
        items = [Item("free play")]
    title = f"Branch {branch}: {subject}"
    safe = re.sub(r"[^\w.-]+", "-", branch)
    tree = source_tree(head, f"src-branch-{safe}")
    build = f"source at {head[:7]}"
    folder = OUT / "playtest" / f"branch-{safe}-{head[:7]}-{stamp()}"
    free: list[dict] = []
    mark, back = at_head(items, head, "")
    try:
        play_card(items, [str(EDITOR), "--path", str(tree)], title, build, folder, console, free)
        marked(items, mark)
        return finish(items, title, build, folder, None, free)
    finally:
        go_back(back)


def git_out(*args: str) -> str:
    """A git command's output in the checkout, "" when it fails."""
    got = subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True)
    return got.stdout.strip() if got.returncode == 0 else ""


def at_head(items: list[Item], head: str, fetch_ref: str) -> tuple[str, str]:
    """A "(no game)" item runs in this checkout, not in the build: offers to
    put the checkout at `head` first. Returns the mark for those items'
    notes ("" when they run on `head` alone) and the branch or commit to go
    back to after ("" for none). Uncommitted edits ride along a switch and
    go in the mark."""
    if not any(it.no_game for it in items):
        return "", ""
    here = git_out("rev-parse", "HEAD")
    edits = " with local changes" if git_out("status", "--porcelain", "--untracked-files=no") else ""
    if here == head:
        if edits:
            print("\n(no game) items run in this checkout, which has local changes.")
        return f"checkout at {head[:7]}{edits}" if edits else "", ""
    branch = git_out("branch", "--show-current")
    where = f"{branch} at {here[:7]}" if branch else (here[:7] or "an unknown commit")
    print(f"\n(no game) items run in this checkout, which is on {where}{edits}, not {head[:7]}.")
    if yes(f"Switch the checkout to {head[:7]} for them (and back after)?"):
        if fetch_ref:
            got = subprocess.run(["git", "fetch", "-q", "origin", fetch_ref], cwd=ROOT,
                                 capture_output=True, text=True)
            if got.returncode != 0:
                print(f"Could not fetch {fetch_ref}: {got.stderr.strip()}")
        got = subprocess.run(["git", "switch", "-q", "--detach", head], cwd=ROOT, capture_output=True, text=True)
        if got.returncode == 0:
            back = branch or here
            print(f"Checkout at {head[:7]}; if this stops early, go back with: git switch "
                  f"{'' if branch else '--detach '}{back}")
            return f"checkout at {head[:7]}{edits}" if edits else "", back
        print(f"Could not switch: {got.stderr.strip()}")
    return f"checkout on {where}{edits}, not {head[:7]}", ""


def marked(items: list[Item], mark: str) -> None:
    """Says on each played "(no game)" item where it really ran."""
    if not mark:
        return
    for it in items:
        if it.no_game and it.result:
            it.note = f"({mark}) {it.note}".strip()


def go_back(back: str) -> None:
    """Returns the checkout to where at_head found it."""
    if not back:
        return
    commit = re.fullmatch(r"[0-9a-f]{40}", back) is not None
    got = subprocess.run(["git", "switch", "-q", *(["--detach"] if commit else []), back],
                         cwd=ROOT, capture_output=True, text=True)
    if got.returncode == 0:
        print(f"Checkout back on {back[:7] if commit else back}.")
    else:
        print(f"Could not switch back to {back}: {got.stderr.strip()}")


def stamp() -> str:
    return datetime.datetime.now().strftime("%Y%m%d-%H%M")


def regression(count: int) -> list[Item]:
    prs = json.loads(gh("pr", "list", "--state", "merged", "--label", "playtested", "--limit", "200",
                        "--json", "number,body"))
    pool = [Item(it.text, it.options, source=f"PR {p['number']}") for p in prs for it in feel_card(p["body"])]
    random.shuffle(pool)
    return pool[:count]


def shortcut(script_path: Path | None = None) -> int:
    target = shutil.which("python") or sys.executable
    run = script_path or ROOT / "tools" / "play.py"
    script = (
        "$s = (New-Object -ComObject WScript.Shell).CreateShortcut("
        "[Environment]::GetFolderPath('Desktop') + '\\Playtest PoLR 2.lnk'); "
        f"$s.TargetPath = 'cmd.exe'; $s.Arguments = '/k \"\"{target}\" \"{run}\"\"'; "
        f"$s.WorkingDirectory = '{ROOT}'; $s.Save()"
    )
    subprocess.run(["powershell", "-NoProfile", "-Command", script], check=True)
    print("Desktop shortcut 'Playtest PoLR 2' created.")
    return 0


def install() -> int:
    here = Path(__file__).resolve().parent
    launcher = play_link.copy_launcher(here, ROOT, play_link.launcher_dir())
    print(f"Launcher copied to {launcher.parent}; it takes main's play.py at each launch.")
    shortcut(launcher)
    play_link.install(launcher)
    print(f"{play_link.SCHEME}:// now runs: {play_link.installed_command()}")
    page = OUT / "play" / "bookmark.html"
    page.parent.mkdir(parents=True, exist_ok=True)
    page.write_text(play_link.bookmark_page(), encoding="utf-8")
    os.startfile(page)  # type: ignore[attr-defined]  # Windows only, like this tool
    print(f"Opened {page.relative_to(ROOT)}: drag its button to the bookmarks bar.")
    return 0


def from_link(url: str) -> int:
    """A polr2:// link from the browser or Win+R. The console window closes
    when this returns, so it waits for Enter first."""
    target = play_link.parse(url)
    try:
        if target is False:
            print(f"Not a playtest link: {url!r}. Expected {play_link.SCHEME}://pr/<number>.")
            return 2
        return main([] if target is None else [str(target)])
    except (KeyboardInterrupt, EOFError):
        return 1
    except Exception as e:  # the window must stay open long enough to read it
        print(f"play.py stopped: {e!r}")
        return 1
    finally:
        try:
            input("\nEnter closes this window.")
        except (KeyboardInterrupt, EOFError):
            pass


def main(argv: list[str]) -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("pr", nargs="?", type=int)
    ap.add_argument("--source", action="store_true", help="run the pull request from source")
    ap.add_argument("--console", action="store_true", help="walk the card in this terminal, not the game")
    ap.add_argument("--here", action="store_true", help="this checkout from source, no pull request")
    ap.add_argument("--regression", type=int, nargs="?", const=5, help="random items from merged PRs")
    ap.add_argument("--look-round", action="store_true", help="merged look changes not yet played")
    ap.add_argument("--shortcut", action="store_true")
    ap.add_argument("--install", action="store_true", help="shortcut, polr2:// link and bookmark")
    ap.add_argument("--uninstall", action="store_true", help="remove the polr2:// link")
    a = ap.parse_args(argv)
    if a.shortcut:
        return shortcut()
    if a.install:
        return install()
    if a.uninstall:
        play_link.uninstall()
        print(f"{play_link.SCHEME}:// removed.")
        return 0
    if a.here:
        items = [Item("free play")]
        need_editor()
        game = [str(EDITOR), "--path", str(ROOT)]
        folder = OUT / "playtest" / f"here-{stamp()}"
        free: list[dict] = []
        play_card(items, game, "This checkout", "source", folder, a.console, free)
        if any(it.flags for it in items) or free:  # the moments flagged in free play
            finish(items, "This checkout", "source", folder, None, free)
        return 0
    if a.regression is not None:
        items = regression(a.regression)
        if not items:
            print("No merged, playtested pull request has a feel card yet.")
            return 0
        subprocess.run(["git", "fetch", "-q", "origin", "main"], cwd=ROOT)
        tree = source_tree("origin/main", "src-main")
        folder = OUT / "playtest" / f"regression-{stamp()}"
        free = []
        play_card(items, [str(EDITOR), "--path", str(tree)], "Regression round", "main from source", folder,
                  a.console, free)
        finish(items, "Regression round", "main from source", folder, None, free)
        return 0
    if a.look_round:
        import look_round  # it imports `play`, like play_queue

        return look_round.run(a.console)
    if a.pr is None:
        import play_queue  # it imports `play`; kept out of the top to avoid a cycle

        return play_queue.run(a.console)
    play_pr(a.pr, a.source, a.console)
    return 0


def entry(argv: list[str]) -> int:
    """The command line. A link is the whole of it: `--url <link>` and nothing
    else, so a web page cannot slip options in."""
    if argv[:1] == ["--url"]:
        return from_link(argv[1]) if len(argv) == 2 else 2
    return main(argv)


if __name__ == "__main__":
    # Run as `play`, the module play_queue imports, not as a second copy
    # under __main__ (launch.py does the same).
    import play

    sys.exit(play.entry(sys.argv[1:]))
