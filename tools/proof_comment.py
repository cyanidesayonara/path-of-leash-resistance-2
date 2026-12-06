"""Posts a pull request's proof: each drive's before | after sheet, as one
comment that every push updates. Run by CI's proof job after tools/proof.sh
and tools/contact_sheet.py --before.

    python tools/proof_comment.py --pr 3 --head <sha> --base <sha> --proof out/proof/after

The sheets go to the `pr-media` branch as JPEG, at pr-<n>/<sha7>/<drive>.jpg,
so the comment can show them inline (the repository is private, so artifacts
cannot be). The branch is one commit, rebuilt each time with only the latest
sheets of each open pull request (and this one), so it never grows a
history; a closed pull request's sheets go with the next rebuild. Its
commits carry the pull request head's author (AGENTS.md: commits are
Santtu's).
Needs git, the gh CLI and GH_TOKEN; GITHUB_REPOSITORY names the repo.
"""

from __future__ import annotations

import argparse
import json
import os
import re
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
        "**Play it:** the \"Playtest PoLR 2\" desktop shortcut, or `python tools/play.py " + str(pr) + "` "
        "in the repository folder, downloads this commit's Windows build (`polr2-windows`, "
        "kept 14 days) and walks the feel card.",
    ]
    return "\n".join(lines) + "\n"


def git(*args: str, cwd: Path | None = None, check: bool = True) -> subprocess.CompletedProcess[str]:
    return subprocess.run(["git", *args], cwd=cwd, check=check, text=True, capture_output=True)


def open_prs(repo: str) -> set[int]:
    out = subprocess.run(["gh", "pr", "list", "--repo", repo, "--state", "open", "--limit", "200",
                          "--json", "number", "--jq", ".[].number"],
                         check=True, text=True, capture_output=True).stdout
    return {int(n) for n in out.split()}


def push_url(repo: str) -> str:
    """The checkout keeps no credentials (persist-credentials: false), so the
    token reaches git only for this push."""
    return f"https://x-access-token:{os.environ['GH_TOKEN']}@github.com/{repo}.git"


def build_tree(work: Path, pr: int, head: str, proof: Path, found: list[tuple[str, list[dict]]],
               keep: set[int]) -> None:
    """This pull request's sheets, plus the latest of every other open one."""
    for p in work.iterdir():
        if p.name == ".git":
            continue
        n = re.fullmatch(r"pr-(\d+)", p.name)
        if p.is_dir() and n and int(n.group(1)) in keep and int(n.group(1)) != pr:
            continue
        shutil.rmtree(p) if p.is_dir() else p.unlink()
    dest = work / f"pr-{pr}" / head[:7]
    dest.mkdir(parents=True)
    for drive, _ in found:
        Image.open(proof / drive / "sheet.png").convert("RGB").save(dest / f"{drive}.jpg", quality=JPEG_QUALITY)


def publish(repo: str, pr: int, head: str, proof: Path, found: list[tuple[str, list[dict]]]) -> None:
    """Rebuilds the media branch as one commit; retries when another pull
    request's job pushed in between (the lease is the commit fetched)."""
    author = git("log", "-1", "--format=%an%n%ae", head).stdout.splitlines()
    ident = ["-c", f"user.name={author[0]}", "-c", f"user.email={author[1]}"]
    url = push_url(repo)
    keep = open_prs(repo)
    for attempt in range(1, PUSH_TRIES + 1):
        work = Path(tempfile.mkdtemp()) / "media"
        work.mkdir()
        try:
            git("init", "-q", str(work))
            fetched = git("fetch", "-q", url, f"refs/heads/{BRANCH}", cwd=work, check=False).returncode == 0
            lease = git("rev-parse", "FETCH_HEAD", cwd=work).stdout.strip() if fetched else ""
            if fetched:
                git("checkout", "-q", "--detach", lease, cwd=work)
            build_tree(work, pr, head, proof, found, keep)
            git("add", "-A", cwd=work)
            tree = git("write-tree", cwd=work).stdout.strip()
            commit = git(*ident, "commit-tree", tree, "-m", f"Proof sheets (latest: PR {pr} at {head[:7]})",
                         cwd=work).stdout.strip()
            push = git("push", f"--force-with-lease=refs/heads/{BRANCH}:{lease}", url,
                       f"{commit}:refs/heads/{BRANCH}", cwd=work, check=False)
            if push.returncode == 0:
                return
            print(f"push attempt {attempt} lost a race or failed")
        except subprocess.CalledProcessError as e:
            print(f"attempt {attempt}: {' '.join(e.cmd[:3])} failed")
        finally:
            shutil.rmtree(work.parent, ignore_errors=True)
    raise SystemExit(f"could not push {BRANCH} after {PUSH_TRIES} tries")


def upsert_comment(repo: str, pr: int, text: str) -> None:
    """Updates this job's own comment (the Actions bot's, with the marker)."""
    ids = subprocess.run(
        ["gh", "api", f"repos/{repo}/issues/{pr}/comments", "--paginate", "--jq",
         f'.[] | select(.user.login == "github-actions[bot]") | select(.body | contains("{MARKER}")) | .id'],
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
        publish(repo, a.pr, a.head, a.proof, found)
    upsert_comment(repo, a.pr, text)
    print(f"proof posted on PR {a.pr} ({len(found)} drives)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
