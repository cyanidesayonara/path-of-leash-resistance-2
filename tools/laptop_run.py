"""The laptop runs the suite (backlog T16): main and every open pull request,
the full tier and the budgets on this machine's own CPU and GPU, each head
commit once. A pull request whose run fails gets one line on GitHub (with
--post); nothing is said when everything passes.

    python tools/laptop_run.py              run what has not run at its head yet
    python tools/laptop_run.py --post       and post one line on a failed PR
    python tools/laptop_run.py --dry-run    list what would run, run nothing
    python tools/laptop_run.py --only main  run one of them (main, pr-123)
    python tools/laptop_run.py --again      run heads that ran already, too
    python tools/laptop_run.py --schedule   write the Task Scheduler task and
                                            print the command that registers it

Only pull requests from this repository's own branches by its owner run,
at the head commit listed: the laptop never runs a stranger's code. Drafts
run nothing, as on CI. It steps aside when Godot or the game is running
(a playtest, a capture) or another run holds the lock. Started by the
scheduler (--idle), it also waits for the laptop to be idle and stops
cleanly, recording nothing, the moment someone uses it again, so it never
measures a busy machine or opens a window on a person.

Logs, the state of what ran, the lock and last.txt (the last run's
summary, main's failures included) live in out/laptop_run/; the checkout
under test is a worktree beside the project, removed afterwards.
"""

from __future__ import annotations

import argparse
import ctypes
import datetime
import json
import os
import re
import shutil
import subprocess
import sys
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Callable

import doctor
import play

ROOT = Path(__file__).resolve().parent.parent
HOME = ROOT / "out" / "laptop_run"
# The checkout under test sits beside the project, never inside it: a copy
# of a class_name script under the project can take over that class at the
# next import (AGENTS.md).
TREE = ROOT.parent / f"{ROOT.name}-laptop-run"
STATE = HOME / "state.json"
LOCK = HOME / "lock"
LOGS = HOME / "logs"
LAST = HOME / "last.txt"
TASK_XML = HOME / "task.xml"
LOCK_HOURS = 12.0  # a lock older than this, or whose process is gone, is stale
IMPORT_SECONDS = 600
TIER_SECONDS = 3600
BUDGET_SECONDS = 900
BUDGET_DRIVE = "gracia_budgets"
TASK = "PoLR2 laptop run"
IDLE_MINUTES = 15  # the scheduler starts it after this long without input
BACK_SECONDS = 30  # input this recent means someone is back
POLL_SECONDS = 5
# The editor, its console build and the exported game (play.py plays it).
RUNNING = ("godot_v4", "pathofleashresistance2")
FAILURE = re.compile(r"^(FAIL\b.*|FAILED\b.*|.*\bSCRIPT ERROR\b.*)$", re.M)


class UserBack(Exception):
    """Someone used the laptop during an idle run."""


@dataclass
class Target:
    name: str  # "main" or "pr-123"
    ref: str  # what to fetch
    sha: str
    pr: int | None = None


def targets(owner: str, main_sha: str, prs: list[dict], state: dict, again: bool = False) -> list[Target]:
    """Main and the owner's own open pull requests, each only if its head has
    not run yet (or every one, `again`)."""
    out = [Target("main", "main", main_sha)]
    for p in sorted(prs, key=lambda d: d["number"]):
        if p.get("isDraft") or p.get("isCrossRepository"):
            continue
        if p.get("author", {}).get("login", "") != owner:
            continue
        out.append(Target(f"pr-{p['number']}", f"pull/{p['number']}/head", p["headRefOid"], p["number"]))
    return [t for t in out if again or t.sha not in state]


def first_failure(log: str) -> str:
    """The first line of a step's log that says what failed, or its last line."""
    m = FAILURE.search(log)
    if m:
        return m.group(1).strip()
    lines = [x for x in log.splitlines() if x.strip()]
    return lines[-1].strip() if lines else "no output"


def budget_over(budget_md: str) -> list[str]:
    """The spots of a budget.md whose verdict is not ok; a table that measured
    nothing (a headless or proof run) is a failure too."""
    over = []
    measured = 0
    for row in budget_md.splitlines():
        cells = [c.strip() for c in row.strip().strip("|").split("|")]
        if len(cells) != 8 or cells[0] in ("Spot", "---") or cells[0].startswith("("):
            continue
        measured += 1
        if cells[7] != "ok":
            over.append(f"{cells[0]} {cells[7]} (frame p95 {cells[1].split('/')[-1].strip()} ms)")
    return over if measured else ["nothing measured"]


def scrub(text: str, places: list[str]) -> str:
    """Log text fit for a public comment: no local paths (they name the
    user), no backticks (they would end the code span and let @mentions
    through)."""
    for place in sorted(places, key=len, reverse=True):
        if place:
            text = text.replace(place, "<local>").replace(place.replace("\\", "/"), "<local>")
    return text.replace("`", "'")


def comment(t: Target, what: str, line: str, log: Path) -> str:
    """The one line a failed pull request gets."""
    clean = scrub(line, [str(ROOT.parent), str(Path.home())])
    return (f"Laptop run on {t.sha[:7]}: {what} failed: `{clean[:200]}` "
            f"(log on the laptop: out/laptop_run/logs/{log.name}).")


def busy(tasks: str) -> bool:
    """Whether Godot or the game runs already, from `tasklist` output."""
    low = tasks.lower()
    return any(name in low for name in RUNNING)


def lock_stale(text: str, age_seconds: float, alive: Callable[[int], bool]) -> bool:
    """A lock is stale when its process is gone or it is very old."""
    if age_seconds > LOCK_HOURS * 3600:
        return True
    try:
        return not alive(int(text.strip()))
    except ValueError:
        return True


def take_lock(lock: Path, alive: Callable[[int], bool]) -> bool:
    """Creates the lock with this pid, atomically; False when a live run holds it."""
    lock.parent.mkdir(parents=True, exist_ok=True)
    for _ in range(2):
        try:
            fd = os.open(lock, os.O_CREAT | os.O_EXCL | os.O_WRONLY)
        except FileExistsError:
            age = time.time() - lock.stat().st_mtime
            if not lock_stale(lock.read_text(encoding="utf-8", errors="replace"), age, alive):
                return False
            lock.unlink(missing_ok=True)
            continue
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(str(os.getpid()))
        return True
    return False


def pid_alive(pid: int) -> bool:
    if os.name != "nt":
        try:
            os.kill(pid, 0)
            return True
        except OSError:
            return False
    out = subprocess.run(["tasklist", "/FI", f"PID eq {pid}", "/NH"], capture_output=True, text=True).stdout
    return str(pid) in out


def idle_seconds() -> float:
    """Seconds since the last keyboard or mouse input (Windows); 1e9 elsewhere."""
    if os.name != "nt":
        return 1e9

    class LastInput(ctypes.Structure):
        _fields_ = [("cbSize", ctypes.c_uint), ("dwTime", ctypes.c_uint)]

    info = LastInput()
    info.cbSize = ctypes.sizeof(info)
    if not ctypes.windll.user32.GetLastInputInfo(ctypes.byref(info)):
        return 1e9
    return ((ctypes.windll.kernel32.GetTickCount() - info.dwTime) & 0xFFFFFFFF) / 1000.0


def task_xml(python: str, script: Path) -> str:
    """The scheduled task: start after IDLE_MINUTES idle, on mains power, and
    let the run itself stop when someone is back (it cleans up; a scheduler
    kill would not)."""
    return f"""<?xml version="1.0" encoding="UTF-16"?>
<Task version="1.4" xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task">
  <Triggers><IdleTrigger><Enabled>true</Enabled></IdleTrigger></Triggers>
  <Settings>
    <MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy>
    <DisallowStartIfOnBatteries>true</DisallowStartIfOnBatteries>
    <StopIfGoingOnBatteries>true</StopIfGoingOnBatteries>
    <RunOnlyIfIdle>true</RunOnlyIfIdle>
    <IdleSettings>
      <Duration>PT{IDLE_MINUTES}M</Duration>
      <WaitTimeout>PT1H</WaitTimeout>
      <StopOnIdleEnd>false</StopOnIdleEnd>
      <RestartOnIdle>false</RestartOnIdle>
    </IdleSettings>
    <ExecutionTimeLimit>PT8H</ExecutionTimeLimit>
    <Enabled>true</Enabled>
  </Settings>
  <Actions>
    <Exec>
      <Command>{python}</Command>
      <Arguments>"{script}" --post --idle</Arguments>
      <WorkingDirectory>{script.parent.parent}</WorkingDirectory>
    </Exec>
  </Actions>
</Task>
"""


def schedule_command(xml: Path) -> list[str]:
    return ["schtasks", "/Create", "/TN", TASK, "/XML", str(xml), "/F"]


def _kill_tree(proc: subprocess.Popen) -> None:
    if os.name == "nt":
        subprocess.run(["taskkill", "/T", "/F", "/PID", str(proc.pid)], capture_output=True)
    else:
        proc.kill()
    proc.wait()


def _run(cmd: list[str], cwd: Path, log: Path, timeout: int, watch: bool,
         env: dict[str, str] | None = None) -> tuple[int, str]:
    """Runs one step into the log: (its return code, its own part of the log).
    A step that times out, or that someone interrupts by coming back during an
    idle run, has its whole process tree killed."""
    with log.open("a", encoding="utf-8") as f:
        f.write(f"$ {' '.join(cmd)}\n")
        f.flush()
        start = f.tell()
        proc = subprocess.Popen(cmd, cwd=cwd, stdout=f, stderr=subprocess.STDOUT, env=env)
        began = time.monotonic()
        while proc.poll() is None:
            time.sleep(POLL_SECONDS)
            if watch and idle_seconds() < BACK_SECONDS:
                _kill_tree(proc)
                raise UserBack()
            if time.monotonic() - began > timeout:
                _kill_tree(proc)
                f.write(f"\nFAILED: timed out after {timeout} s\n")
                break
        code = proc.returncode if proc.returncode is not None else 124
    with log.open("r", encoding="utf-8", errors="replace") as f:
        f.seek(start)
        return code, f.read()


def _fresh_tree(sha: str) -> None:
    git = ["git", "-C", str(ROOT)]
    subprocess.run([*git, "worktree", "remove", "--force", str(TREE)], capture_output=True)
    shutil.rmtree(TREE, ignore_errors=True)
    subprocess.run([*git, "worktree", "prune"], capture_output=True)
    subprocess.run([*git, "worktree", "add", "--force", "--detach", str(TREE), sha], check=True,
                   capture_output=True)


def run_one(t: Target, bash: str, editor: Path, stamp: str, watch: bool) -> tuple[str, str, Path]:
    """Runs one target in the worktree beside the project: ("ok" | what
    failed, the line that says why, the log)."""
    LOGS.mkdir(parents=True, exist_ok=True)
    log = LOGS / f"{t.name}-{t.sha[:7]}-{stamp}.log"
    subprocess.run(["git", "-C", str(ROOT), "fetch", "-q", "origin", t.ref], check=True, capture_output=True)
    _fresh_tree(t.sha)
    console = str(editor).replace("win64.exe", "win64_console.exe")
    env = {**os.environ, "GODOT": console}
    code, text = _run([console, "--headless", "--path", str(TREE), "--import"], TREE, log, IMPORT_SECONDS, watch)
    if code != 0:
        return "the import", first_failure(text), log
    code, text = _run([bash, "tools/run_tests.sh"], TREE, log, TIER_SECONDS, watch, env)
    if code != 0:
        return "the full tier", first_failure(text), log
    env["GODOT"] = str(editor)
    code, text = _run([bash, "tools/capture.sh", BUDGET_DRIVE], TREE, log, BUDGET_SECONDS, watch, env)
    if code != 0:
        return "the budget capture", first_failure(text), log
    md = TREE / "out" / "capture" / BUDGET_DRIVE / "budget.md"
    over = budget_over(md.read_text(encoding="utf-8")) if md.exists() else ["no budget.md"]
    if over:
        return "the budgets", "; ".join(over), log
    return "ok", "", log


def main(argv: list[str], gh: Callable[..., str] = play.gh) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--post", action="store_true", help="post one line on a failed pull request")
    ap.add_argument("--dry-run", action="store_true", help="list what would run")
    ap.add_argument("--only", help="run only this one: main or pr-<number>")
    ap.add_argument("--again", action="store_true", help="run heads that ran already, too")
    ap.add_argument("--idle", action="store_true", help="run only while nobody uses the laptop")
    ap.add_argument("--schedule", action="store_true", help="write the scheduled task, print how to register it")
    a = ap.parse_args(argv)
    if a.schedule:
        HOME.mkdir(parents=True, exist_ok=True)
        pythonw = Path(sys.executable).with_name("pythonw.exe")
        python = str(pythonw if pythonw.exists() else Path(sys.executable))
        TASK_XML.write_text(task_xml(python, Path(__file__).resolve()), encoding="utf-16")
        print(subprocess.list2cmdline(schedule_command(TASK_XML)))
        return 0
    if a.idle and idle_seconds() < IDLE_MINUTES * 60:
        return 0
    if os.name == "nt" and busy(subprocess.run(["tasklist"], capture_output=True, text=True).stdout):
        print("Godot or the game is running (a playtest or a capture); stepping aside")
        return 0
    repo = json.loads(gh("repo", "view", "--json", "owner"))
    owner = repo["owner"]["login"]
    main_sha = gh("api", "repos/{owner}/{repo}/commits/main", "--jq", ".sha").strip()
    prs = json.loads(gh("pr", "list", "--state", "open", "--json",
                        "number,headRefOid,isDraft,isCrossRepository,author"))
    state: dict = json.loads(STATE.read_text(encoding="utf-8")) if STATE.exists() else {}
    todo = [t for t in targets(owner, main_sha, prs, state, a.again) if a.only in (None, t.name)]
    if a.dry_run or not todo:
        for t in todo:
            print(f"would run {t.name} at {t.sha[:7]}")
        if not todo:
            print("nothing new to run")
        return 0
    bash, _ = doctor.find_bash()
    if not bash:
        raise SystemExit("no Git Bash: python tools/doctor.py says how to get it")
    editor = play.find_editor(ROOT)
    if not editor.exists():
        raise SystemExit(f"no Godot at {editor}: put Godot 4.7 in godot/ or set GODOT")
    if not take_lock(LOCK, pid_alive):
        print("another laptop run holds the lock; stepping aside")
        return 0
    stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M")
    summary = [f"laptop run {stamp}"]
    failed = 0
    try:
        for t in todo:
            try:
                what, line, log = run_one(t, bash, editor, stamp, a.idle)
            except UserBack:
                summary.append(f"{t.name}: stopped, someone is using the laptop")
                break
            except (subprocess.CalledProcessError, OSError) as e:
                summary.append(f"{t.name}: could not start ({e}); it runs again next time")
                continue
            entry = {"name": t.name, "result": what, "line": line, "log": log.name, "at": stamp}
            if what != "ok":
                failed += 1
                summary.append(f"{t.name} at {t.sha[:7]}: {what} failed: {line} ({log.name})")
                if a.post and t.pr is not None:
                    gh("pr", "comment", str(t.pr), "--body", comment(t, what, line, log))
                    entry["posted"] = True
            else:
                summary.append(f"{t.name} at {t.sha[:7]}: ok")
            state[t.sha] = entry
            STATE.write_text(json.dumps(state, indent=1), encoding="utf-8")
    finally:
        LOCK.unlink(missing_ok=True)
        subprocess.run(["git", "-C", str(ROOT), "worktree", "remove", "--force", str(TREE)],
                       capture_output=True)
        shutil.rmtree(TREE, ignore_errors=True)
        subprocess.run(["git", "-C", str(ROOT), "worktree", "prune"], capture_output=True)
        LAST.write_text("\n".join(summary) + "\n", encoding="utf-8")
    print("\n".join(summary))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
