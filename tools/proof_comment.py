"""Posts a pull request's proof: each drive's before | after sheet, as one
comment that every push updates. Run by CI's proof job after tools/proof.sh
and tools/contact_sheet.py --before.

    python tools/proof_comment.py --pr 3 --head <sha> --base <sha> --proof out/proof/after

The sheets go to the `pr-media` branch as JPEG, at pr-<n>/<sha7>/<drive>.jpg,
so the comment can show them inline (the repository is private, so artifacts
cannot be). The branch is one commit, rebuilt each time with only the latest
sheets of each pull request, so it never grows a history. Its commits carry
the pull request head's author (AGENTS.md: commits are Santtu's).
Needs git, the gh CLI and GH_TOKEN; GITHUB_REPOSITORY names the repo.
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

MARKER = "<!-- polr2-proof -->"
BRANCH = "pr-media"
JPEG_QUALITY = 85
PUSH_TRIES = 3


def drives(proof: Path) -> list[tuple[str, list[dict]]]:
    """(drive, changes) for every drive folder that has a sheet."""
    out = []
    for d in sorted(p for p in proof.iterdir() if p.is_dir()):
        if not (d / "sheet.png").exists():
            continue
        changes_path = d / "changes.json"
        changes = json.loads(changes_path.read_text(encoding="utf-8")) if changes_path.exists() else []
        out.append((d.name, changes))
    return out


def image_url(repo: str, pr: int, head: str, drive: str) -> str:
    return f"https://github.com/{repo}/blob/{BRANCH}/pr-{pr}/{head[:7]}/{drive}.jpg?raw=true"


def body(repo: str, pr: int, head: str, base: str, found: list[tuple[str, list[dict]]]) -> str:
    lines = [
        MARKER,
        "## Proof: before and after",
        "",
        f"Every drive in `tools/drives/`, played on `{base[:7]}` (before, left) and "
        f"`{head[:7]}` (after, right). Orange frames mark shots that changed. "
        "Rendered in software on CI, so colours and shadows are approximate and no "
        "budget is measured here (`bash tools/capture.sh` on the laptop does that).",
        "",
    ]
    if not found:
        lines.append("No drive produced a sheet; see the proof job's log.")
    for drive, changes in found:
        changed = [c["name"] for c in changes if c.get("status") == "changed"]
        new = [c["name"] for c in changes if c.get("status") == "new"]
        lines.append(f"### {drive}")
        lines.append("")
        if new and len(new) == len(changes):
            lines.append("No before run (a new drive, or the base commit could not play it).")
        else:
            lines.append(f"Changed: {', '.join(changed)}." if changed else "Nothing changed.")
            if new:
                lines.append(f"New shots: {', '.join(new)}.")
        lines += ["", f"![{drive}]({image_url(repo, pr, head, drive)})", ""]
    lines += [
        "**Play it:** `python tools/play.py " + str(pr) + "` downloads this commit's "
        "Windows build (`polr2-windows`, kept 14 days) and walks the feel card.",
    ]
    return "\n".join(lines) + "\n"


def git(*args: str, cwd: Path | None = None, check: bool = True) -> subprocess.CompletedProcess[str]:
    return subprocess.run(["git", *args], cwd=cwd, check=check, text=True, capture_output=True)


def publish(pr: int, head: str, proof: Path, found: list[tuple[str, list[dict]]]) -> None:
    """Rebuilds the media branch with this pull request's new sheets."""
    author = git("log", "-1", "--format=%an%n%ae", head).stdout.splitlines()
    ident = ["-c", f"user.name={author[0]}", "-c", f"user.email={author[1]}"]
    for attempt in range(1, PUSH_TRIES + 1):
        work = Path(tempfile.mkdtemp()) / "media"
        remote = git("ls-remote", "--heads", "origin", BRANCH).stdout.split()
        lease = remote[0] if remote else ""
        git("worktree", "add", "--detach", str(work), "HEAD")
        try:
            git("checkout", "--orphan", f"{BRANCH}-new", cwd=work)
            git("rm", "-rfq", "--cached", ".", cwd=work)
            for p in work.iterdir():
                if p.name != ".git":
                    shutil.rmtree(p) if p.is_dir() else p.unlink()
            if lease:
                git("fetch", "-q", "origin", BRANCH, cwd=work)
                git("checkout", "FETCH_HEAD", "--", ".", cwd=work)
            shutil.rmtree(work / f"pr-{pr}", ignore_errors=True)
            dest = work / f"pr-{pr}" / head[:7]
            dest.mkdir(parents=True)
            for drive, _ in found:
                Image.open(proof / drive / "sheet.png").convert("RGB").save(
                    dest / f"{drive}.jpg", quality=JPEG_QUALITY
                )
            git("add", "-A", cwd=work)
            git(*ident, "commit", "-qm", f"Proof sheets (latest: PR {pr} at {head[:7]})", cwd=work)
            push = git(
                "push", f"--force-with-lease={BRANCH}:{lease}", "origin", f"HEAD:refs/heads/{BRANCH}",
                cwd=work, check=False,
            )
            if push.returncode == 0:
                return
            print(f"push attempt {attempt} lost a race: {push.stderr.strip()}")
        finally:
            git("worktree", "remove", "--force", str(work), check=False)
    raise SystemExit(f"could not push {BRANCH} after {PUSH_TRIES} tries")


def upsert_comment(repo: str, pr: int, text: str) -> None:
    ids = subprocess.run(
        ["gh", "api", f"repos/{repo}/issues/{pr}/comments", "--paginate", "--jq",
         f'.[] | select(.body | contains("{MARKER}")) | .id'],
        check=True, text=True, capture_output=True,
    ).stdout.split()
    with tempfile.NamedTemporaryFile("w", suffix=".md", delete=False, encoding="utf-8") as f:
        f.write(text)
    if ids:
        cmd = ["gh", "api", "-X", "PATCH", f"repos/{repo}/issues/comments/{ids[0]}", "-F", f"body=@{f.name}"]
    else:
        cmd = ["gh", "api", f"repos/{repo}/issues/{pr}/comments", "-F", f"body=@{f.name}"]
    subprocess.run(cmd, check=True, capture_output=True)
    os.unlink(f.name)


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--pr", type=int, required=True)
    ap.add_argument("--head", required=True)
    ap.add_argument("--base", required=True)
    ap.add_argument("--proof", type=Path, required=True)
    ap.add_argument("--dry-run", action="store_true", help="print the comment, push and post nothing")
    a = ap.parse_args(argv)
    repo = os.environ.get("GITHUB_REPOSITORY", "")
    found = drives(a.proof)
    text = body(repo, a.pr, a.head, a.base, found)
    if a.dry_run:
        print(text)
        return 0
    if found:
        publish(a.pr, a.head, a.proof, found)
    upsert_comment(repo, a.pr, text)
    print(f"proof posted on PR {a.pr} ({len(found)} drives)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
