"""Posts a pull request's proof: what changed in each drive, as one text
comment that every push updates, and each drive's before | after sheet as a
small JPEG for the `proof-sheets` artifact. Run by CI's proof job after
tools/proof.sh and tools/contact_sheet.py --before.

    python tools/proof_comment.py --pr 3 --head <sha> --base <sha> \
        --proof out/proof/after --sheets out/proof/sheets

No pictures go into git or into comments (docs/PROCESS.md, What we ask of
GitHub). `python tools/play.py <pr>` downloads the sheets with the build and
opens them.
Needs the gh CLI and GH_TOKEN; GITHUB_REPOSITORY names the repo and
GITHUB_RUN_ID the run whose artifacts hold the sheets.
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

MARKER = "<!-- polr2-proof -->"
ARTIFACT = "proof-sheets"
JPEG_QUALITY = 80
SHEET_WIDTH = 1600  # px; wider sheets are scaled down
DRIVES = Path(__file__).resolve().parent / "drives"
KEEP_DAYS = 5  # matches retention-days in .github/workflows/ci.yml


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


def body(repo: str, pr: int, head: str, base: str, found: list[tuple[str, list[dict]]], run: str = "",
         missing: list[str] | None = None) -> str:
    lines = [
        MARKER,
        "## Proof: before and after",
        "",
        f"The drives in `tools/drives/`, played on `{base[:7]}` (before) and "
        f"`{head[:7]}` (after). Rendered in software on CI, so colours and shadows are "
        "approximate and no budget is measured here (`bash tools/capture.sh` on the laptop does that).",
        "",
    ]
    if not found:
        lines.append("No drive produced a sheet; see the proof job's log.")
    for drive, changes in found:
        changed = [c["name"] for c in changes if c.get("status") == "changed"]
        new = [c["name"] for c in changes if c.get("status") == "new"]
        if new and len(new) == len(changes):
            text = "no before run (a new drive, or the base commit could not play it)."
        else:
            text = f"changed: {', '.join(changed)}." if changed else "nothing changed."
            if new:
                text += f" New shots: {', '.join(new)}."
        lines.append(f"- **{drive}**: {text}")
    if missing:
        lines += ["", f"**No pictures this time** (the job ran out of time, or the drive failed): "
                  f"{', '.join(missing)}. The drives this change touches are played first, the others from a "
                  "different one on every push."]
    where = f"[this run](https://github.com/{repo}/actions/runs/{run})" if run else "this run"
    lines += [
        "",
        f"**Play it:** the \"Play this PR\" bookmark on this page, or Win+R and `polr2://pr/{pr}` "
        "(set up once with `python tools/play.py --install`).",
        "",
        f"**See and play it:** the sheets (orange frames mark changed shots) are the `{ARTIFACT}` "
        f"artifact of {where}. The \"Playtest PoLR 2\" desktop shortcut, or "
        f"`python tools/play.py {pr}` in the repository folder, downloads them with this commit's "
        f"Windows build (`polr2-windows`), opens the sheets and walks the feel card. Both are kept "
        f"{KEEP_DAYS} days, for this branch's latest push only.",
    ]
    return "\n".join(lines) + "\n"


def write_sheets(proof: Path, found: list[tuple[str, list[dict]]], dest: Path) -> None:
    """Each drive's sheet as a JPEG no wider than SHEET_WIDTH."""
    dest.mkdir(parents=True, exist_ok=True)
    for drive, _ in found:
        img = Image.open(proof / drive / "sheet.png").convert("RGB")
        if img.width > SHEET_WIDTH:
            img = img.resize((SHEET_WIDTH, round(img.height * SHEET_WIDTH / img.width)))
        img.save(dest / f"{drive}.jpg", quality=JPEG_QUALITY)


def upsert_comment(repo: str, pr: int, text: str) -> None:
    """Updates this job's own comment (the Actions bot's, with the marker)."""
    ids = subprocess.run(
        ["gh", "api", f"repos/{repo}/issues/{pr}/comments", "--paginate", "--jq",
         f'.[] | select(.user.login == "github-actions[bot]") | select(.body | contains("{MARKER}")) | .id'],
        check=True, text=True, capture_output=True,
    ).stdout.split()
    with tempfile.NamedTemporaryFile("w", suffix=".md", delete=False, encoding="utf-8") as f:
        f.write(text)
    try:
        if ids:
            cmd = ["gh", "api", "-X", "PATCH", f"repos/{repo}/issues/comments/{ids[0]}", "-F", f"body=@{f.name}"]
        else:
            cmd = ["gh", "api", f"repos/{repo}/issues/{pr}/comments", "-F", f"body=@{f.name}"]
        subprocess.run(cmd, check=True, capture_output=True)
    finally:
        if os.path.exists(f.name):
            os.unlink(f.name)


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--pr", type=int, required=True)
    ap.add_argument("--head", required=True)
    ap.add_argument("--base", required=True)
    ap.add_argument("--proof", type=Path, required=True)
    ap.add_argument("--sheets", type=Path, required=True, help="where the JPEG sheets go")
    ap.add_argument("--dry-run", action="store_true", help="print the comment, post nothing")
    a = ap.parse_args(argv)
    repo = os.environ.get("GITHUB_REPOSITORY", "")
    found = drives(a.proof)
    write_sheets(a.proof, found, a.sheets)
    shown = {name for name, _ in found}
    missing = sorted(p.stem for p in DRIVES.glob("*.json") if p.stem not in shown)
    text = body(repo, a.pr, a.head, a.base, found, os.environ.get("GITHUB_RUN_ID", ""), missing)
    if a.dry_run:
        print(text)
        return 0
    upsert_comment(repo, a.pr, text)
    print(f"proof posted on PR {a.pr} ({len(found)} drives)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
