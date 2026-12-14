"""Checks a pull request against the feature ladder (docs/PROCESS.md, Adding
a feature): the rungs its files and its description can show. A rung
skipped on purpose passes when the description says so in one line:
"- Skipped <rung>: <why>" (rungs: spec, tests, proof, budget, review, play).
Feel card items must take the shape play.py shows: "Do: ... Expect: ...".
The "Play: feel|choice|look|none" line must be at least the level the
files call for (docs/PROCESS.md, Playtesting by risk).

    python tools/pr_check.py --body-file pr.md --base origin/main   before opening one
    python tools/pr_check.py                                       in CI (reads the event)

Exit 1 with one line per missing rung. CI shows it as a red check; merging
stays Santtu's call (rules are guides, docs/PROCESS.md).
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CODE = re.compile(r"^(sim|world|view|app|ui|tools)/.*\.(gd|py|sh)$")
GAME = re.compile(r"^(sim|world|view|app|ui|data)/")
VISIBLE = re.compile(r"^(view|world|ui|app)/.*\.(gd|tscn|tres|gdshader)$|^data/.*\.json$")
SKIPPED = re.compile(r"^[ \t]*(?:[-*][ \t]*)?skipped[ \t]+(spec|tests|proof|budget|review|play)[ \t]*:[ \t]*\S", re.I | re.M)
PLAY = re.compile(r"^[ \t]*(?:[-*][ \t]*)?play[ \t]*:[ \t]*(feel|choice|look|none)\b", re.I | re.M)
LEVELS = {"none": 0, "look": 1, "feel": 2, "choice": 2}
# Files a player feels: rules, controls, the camera, missions and new UI.
FELT = re.compile(r"^(sim|ui)/|^data/missions/|^app/(input_setup|session|session_ui|main)\.|camera", re.I)
# app/ files that serve the tools, not the player.
TOOLING = re.compile(r"^app/(drive|playtest_runner|replay_files|build_info)\.")
DRIVE_REF = re.compile(r"tools/drives/[\w-]+\.json")
SPEC_REF = re.compile(r"docs/specs/[\w-]+\.md")
BUDGET = re.compile(r"^[ \t]*(?:[-*][ \t]*)?budget[ \t]*:[^\n]*\d+(?:\.\d+)?[ \t]*ms", re.I | re.M)
REVIEW = re.compile(r"^[ \t]*(?:[-*][ \t]*)?review[ \t]*:[ \t]*\S", re.I | re.M)
OTHER_ITEM = re.compile(r"\bitems? \d", re.I)
ITEM_CHARS = 240  # one action and one thing to see fit in two lines

sys.path.insert(0, str(Path(__file__).resolve().parent))
import play  # noqa: E402  (one card parser for the check and the playtest)
import golden  # noqa: E402  (a golden's pin changes only with a blessing)


def feel_range(root: Path) -> tuple[int, int]:
    """'Feel card items per pull request | 3-5' from docs/PROCESS.md."""
    text = (root / "docs" / "PROCESS.md").read_text(encoding="utf-8")
    m = re.search(r"^\|\s*Feel card items per pull request\s*\|\s*(\d+)\s*-\s*(\d+)", text, re.M | re.I)
    return (int(m.group(1)), int(m.group(2))) if m else (3, 5)


def feel_items(body: str) -> int:
    return len(play.feel_card(body))


def item_problems(body: str) -> list[str]:
    """Each item is one thing to do and one thing to see (docs/PROCESS.md,
    Writing a feel card), readable on its own."""
    out = []
    for i, it in enumerate(play.feel_card(body), 1):
        if not (it.do and it.expect):
            out.append(f"feel card item {i}: write it as 'Do: <one action>. Expect: <one thing to see>.'")
        elif len(re.findall(r"\bexpect:", it.text, re.I)) > 1:
            out.append(f"feel card item {i}: one Expect per item; split it")
        if OTHER_ITEM.search(it.text):
            out.append(f"feel card item {i}: refers to another item; each item stands alone")
        if len(it.text) > ITEM_CHARS:
            out.append(f"feel card item {i}: {len(it.text)} characters, keep it under {ITEM_CHARS}")
    return out


def play_level(body: str) -> str | None:
    m = PLAY.search(re.sub(r"<!--.*?-->", "", body, flags=re.S))
    return m.group(1).lower() if m else None


def level_needed(paths: list[str]) -> tuple[str, str]:
    """The lowest play level these files allow, and the file that sets it."""
    game = [p for p in paths if GAME.match(p) and not TOOLING.match(p)]
    felt = [p for p in game if FELT.search(p)]
    if felt:
        return "feel", felt[0]
    if game:
        return "look", game[0]
    return "none", ""


def check(body: str, changes: list[tuple[str, str]], feel: tuple[int, int], exists) -> list[str]:
    """changes: (git status letter, path). exists(path) -> bool for the head tree."""
    body = body or ""
    skipped = {m.group(1).lower() for m in SKIPPED.finditer(re.sub(r"<!--.*?-->", "", body, flags=re.S))}
    paths = [p for _, p in changes]
    problems: list[str] = []
    n = feel_items(body)
    level = play_level(body)
    need, why = level_needed(paths)
    if level is None:
        problems.append("play: no 'Play: feel|choice|look|none' line (docs/PROCESS.md, Playtesting by risk)")
    elif LEVELS[level] < LEVELS[need] and "play" not in skipped:
        problems.append(f"play: '{level}' but {why} calls for '{need}' or higher")
    if (level != "none" or n) and not feel[0] <= n <= feel[1]:
        problems.append(f"feel card: {n} items, docs/PROCESS.md asks for {feel[0]}-{feel[1]}")
    problems += item_problems(body)
    code = [p for p in paths if CODE.match(p)]
    game = [p for p in paths if GAME.match(p)]
    visible = [p for p in paths if VISIBLE.match(p)]
    if code and not any(p.startswith("tests/") for p in paths) and "tests" not in skipped:
        problems.append(f"tests: code changed ({code[0]}{' ...' if len(code) > 1 else ''}) but nothing in tests/")
    new_sim = [p for s, p in changes if s == "A" and p.startswith("sim/") and p.endswith(".gd")]
    if new_sim and "spec" not in skipped:
        spec_changed = any(p.startswith("docs/specs/") for p in paths)
        spec_named = any(exists(r) for r in SPEC_REF.findall(body))
        if not (spec_changed or spec_named):
            problems.append(f"spec: new sim file {new_sim[0]} but no spec in docs/specs/ changed or named")
    if visible and "proof" not in skipped:
        drive_changed = any(p.startswith("tools/drives/") for p in paths)
        drive_named = any(exists(r) for r in DRIVE_REF.findall(body))
        if not (drive_changed or drive_named):
            problems.append("proof: visible change but no drive in tools/drives/ changed or named")
    if visible and "budget" not in skipped and not BUDGET.search(body):
        problems.append("budget: visible change but no 'Budget: ... ms' line (bash tools/capture.sh, both targets)")
    if game and "review" not in skipped and not REVIEW.search(body):
        problems.append("review: game change but no 'Review:' line (a reviewer agent on the diff and sheet)")
    if game and not any(p.startswith("changelog.d/") for p in paths):
        problems.append("changelog: game change but no fragment in changelog.d/")
    return problems


def changed_files(base: str, repo: Path = ROOT) -> list[tuple[str, str]]:
    """What the branch changes against base, uncommitted and untracked work
    included: run before a commit, a diff to HEAD alone saw no change and let
    a missing budget rung through (PR 93's CI caught it)."""
    def git(*args: str) -> str:
        return subprocess.run(["git", *args], cwd=repo, check=True, text=True, capture_output=True).stdout
    fork = git("merge-base", base, "HEAD").strip()
    seen: dict[str, str] = {}
    for ln in git("diff", "--name-status", "--no-renames", fork).splitlines():
        if ln.strip():
            seen[ln.split("\t")[-1]] = ln.split("\t")[0][0]
    for path in git("ls-files", "--others", "--exclude-standard").splitlines():
        if path.strip():
            seen.setdefault(path, "A")
    return [(status, path) for path, status in seen.items()]


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--body-file", type=Path)
    ap.add_argument("--base")
    a = ap.parse_args(argv)
    body, base = "", a.base
    event = os.environ.get("GITHUB_EVENT_PATH")
    if a.body_file is not None:
        body = a.body_file.read_text(encoding="utf-8")
    elif event:
        pr = json.loads(Path(event).read_text(encoding="utf-8")).get("pull_request", {})
        body = pr.get("body") or ""
        base = base or pr.get("base", {}).get("sha")
    problems = check(body, changed_files(base or "origin/main"), feel_range(ROOT),
                     lambda p: (ROOT / p).exists())
    problems += golden.audit_tree(ROOT, base or "origin/main")
    for p in problems:
        print(f"MISSING  {p}")
    if not problems:
        print("ok   every rung the files can show is there (docs/PROCESS.md, Adding a feature)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
