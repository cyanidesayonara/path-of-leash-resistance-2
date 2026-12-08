"""The playtest queue (backlog T3): one list of everything awaiting a
playtest, played in one sitting.

    python tools/play.py                 the queue (also a bare polr2:// link)

Open pull requests play from their CI build, as `play.py <pr>` does. Local
branches ahead of origin/main play from source, unless they are an open
pull request's head, a merged or closed one's (a squash merge leaves the
branch "ahead" for good) or their upstream is gone;
their feel card is the newest commit message on the branch with a "Feel
card" heading (`## Feel card` or a line `Feel card:`), in the pull request
format. Their results stay in out/playtest/: there is nothing to post them
on. After each playtest the list comes back with what was played this
sitting; Enter takes the next one not yet played, oldest first. A play
that fails (no network, no Godot, a branch gone) is marked and the list
comes back. Offline the queue still lists the local branches.
"""

from __future__ import annotations

import json
import re
import subprocess
from dataclasses import dataclass

import play

# main itself, and branches other agent sessions keep for their worktrees
SKIP_BRANCH = re.compile(r"^(?:main|claude/.*)$")
COMMIT_HEADING = re.compile(r"^\s*feel card:?\s*$", re.I)
ORDER = {"to play": 0, "needs work": 1, "playtested": 2}


@dataclass
class Entry:
    kind: str  # "pr" or "branch"
    key: str  # the pull request's number or the branch's name
    title: str
    state: str  # to play, needs work, playtested
    draft: bool = False
    card: str = ""  # a branch's feel card source, as a pull request body
    result: str = ""  # this sitting: pass, fail or partial

    @property
    def name(self) -> str:
        return f"PR {self.key}" if self.kind == "pr" else self.key

    @property
    def number(self) -> int:
        return int(self.key) if self.kind == "pr" else 0


def pr_state(labels: set[str]) -> str:
    if "playtested" in labels:
        return "playtested"
    return "needs work" if "needs-work" in labels else "to play"


def from_prs(prs: list[dict]) -> list[Entry]:
    return [
        Entry("pr", str(p["number"]), p["title"], pr_state({lb["name"] for lb in p["labels"]}), p["isDraft"])
        for p in prs
    ]


def branch_card(messages: list[str]) -> str:
    """The newest message (first) with a feel card, as a pull request body."""
    for msg in messages:
        body = "\n".join("## Feel card" if COMMIT_HEADING.match(line) else line for line in msg.splitlines())
        if play.feel_card(body):
            return body
    return ""


def from_branches(branches: list[tuple[str, list[str]]], pr_heads: set[str]) -> list[Entry]:
    """Local branches (name, commit messages ahead of main, newest first)
    that are not main, not another session's and not a pull request's head.
    The title is the oldest message's subject: what the branch set out to do."""
    out: list[Entry] = []
    for name, messages in branches:
        if SKIP_BRANCH.match(name) or name in pr_heads or not messages:
            continue
        first = messages[-1].strip()
        subject = first.splitlines()[0] if first else name
        out.append(Entry("branch", name, subject, "to play", card=branch_card(messages)))
    return out


def ordered(entries: list[Entry]) -> list[Entry]:
    """To play first, then needs work, then played; drafts last; PRs before
    branches; the oldest pull request first (gh lists the newest first)."""
    return sorted(entries, key=lambda e: (e.draft, ORDER[e.state], e.kind != "pr", e.number))


def listing(entries: list[Entry]) -> str:
    lines = ["Awaiting a playtest:"]
    for i, e in enumerate(entries, 1):
        where = "CI build" if e.kind == "pr" else "from source"
        if e.kind == "branch" and not e.card:
            where += ", no feel card: free play"
        state = e.state + (", draft" if e.draft else "")
        now = f"  played now: {e.result}" if e.result else ""
        lines.append(f"  {i:>2}  {e.name}  {e.title}  [{state}; {where}]{now}")
    return "\n".join(lines)


def first_up(entries: list[Entry]) -> Entry | None:
    """The next to play this sitting: not played now, not a draft, not done."""
    for e in entries:
        if not e.result and not e.draft and e.state != "playtested":
            return e
    return None


def pick(entries: list[Entry], answer: str) -> Entry | None:
    """Enter takes the next one up; a position picks; anything else quits."""
    a = answer.strip().lower()
    if a == "":
        return first_up(entries)
    if a.isdigit() and 1 <= int(a) <= len(entries):
        return entries[int(a) - 1]
    return None


# ---- everything below talks to gh, git and the game -------------------------


def git(*args: str) -> str:
    return subprocess.run(["git", *args], cwd=play.ROOT, check=True, capture_output=True, text=True,
                          encoding="utf-8", errors="replace").stdout


def all_prs() -> list[dict]:
    """Open pull requests and the recent merged and closed ones (for their heads)."""
    return json.loads(play.gh("pr", "list", "--state", "all", "--limit", "200", "--json",
                              "number,title,labels,isDraft,headRefName,state"))


def base() -> str:
    """origin/main, or main when there is no remote copy (never fetched, offline)."""
    ok = subprocess.run(["git", "rev-parse", "--verify", "-q", "refs/remotes/origin/main"], cwd=play.ROOT,
                        capture_output=True)
    return "origin/main" if ok.returncode == 0 else "main"


def local_branches() -> list[tuple[str, list[str]]]:
    """(name, messages ahead of main, newest first); branches whose upstream
    is gone (deleted after a merge) are left out."""
    subprocess.run(["git", "fetch", "-q", "--prune", "origin"], cwd=play.ROOT, capture_output=True)
    since = base()
    out: list[tuple[str, list[str]]] = []
    for line in git("for-each-ref", "refs/heads", "--format=%(refname:lstrip=2)%09%(upstream:track)").splitlines():
        name, _, track = line.partition("\t")
        if not name or SKIP_BRANCH.match(name) or "gone" in track:
            continue
        log = git("log", f"{since}..refs/heads/{name}", "--format=%B%x00")
        out.append((name, [m.strip() for m in log.split("\x00") if m.strip()]))
    return out


def gather() -> list[Entry]:
    try:
        prs = all_prs()
    except (subprocess.CalledProcessError, OSError, ValueError):
        print("GitHub unreachable: local branches only.")
        prs = []
    open_prs = [p for p in prs if p.get("state", "OPEN") == "OPEN"]
    heads = {p["headRefName"] for p in prs}
    try:
        branches = local_branches()
    except (subprocess.CalledProcessError, OSError) as e:
        print(f"Could not read the local branches: {e}")
        branches = []
    return ordered(from_prs(open_prs) + from_branches(branches, heads))


def play_one(choice: Entry, console: bool) -> str:
    """Plays one entry; a failure is reported and marked, never the end of the sitting."""
    try:
        if choice.kind == "pr":
            verdict = play.play_pr(int(choice.key), console=console)
        else:
            verdict = play.play_branch(choice.key, choice.title, choice.card, console=console)
    except (subprocess.CalledProcessError, OSError, SystemExit) as e:
        print(f"{choice.name} could not be played: {e}")
        return "error"
    return verdict or "skipped"


def run(console: bool = False) -> int:
    played: dict[str, str] = {}
    while True:
        entries = gather()
        for e in entries:
            e.result = played.get(e.kind + ":" + e.key, "")
        if not entries:
            print("Nothing awaits a playtest: no open pull request, no local branch ahead of main.")
            return 0
        print("\n" + listing(entries))
        up = first_up(entries)
        hint = f"Enter = {up.name}, a number picks, q = quit" if up else "a number picks, Enter or q = quit"
        choice = pick(entries, input(f"Play which ({hint}): "))
        if choice is None:
            return 0
        played[choice.kind + ":" + choice.key] = play_one(choice, console)
