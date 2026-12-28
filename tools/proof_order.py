"""Which drive the proof plays first (tools/proof.sh --since). The job has
less time than all of them take, so: the drives this change touches (their own
file, or the mission, layout or barri style they play), then the others, begun at
a different one for every commit, so none is always the one left out.

    python tools/proof_order.py --since <base sha> [--head <sha>] [drive ...]

Prints the names, one a line; every drive in tools/drives/ with none given.
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DRIVES = "tools/drives"


def _read(root: Path, path: str) -> dict:
    try:
        return json.loads((root / path).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}


def plays(root: Path, drive: str) -> set[str]:
    """The files that make a drive's picture its own: itself, its mission, its
    layout and that layout's style."""
    out = {f"{DRIVES}/{drive}.json"}
    doc = _read(root, f"{DRIVES}/{drive}.json")
    mission = str(doc.get("mission", "")).removeprefix("res://")
    layout = str(doc.get("layout", "")).removeprefix("res://")
    if mission:
        out.add(mission)
        layout = str(_read(root, mission).get("layout", layout)).removeprefix("res://")
    if layout:
        out.add(layout)
        style = _read(root, layout).get("manifest", {}).get("style", "")
        out.add(f"data/styles/{style}.json")
    return out


def order(root: Path, names: list[str], changed: set[str], head: str) -> list[str]:
    names = sorted(names)
    if not names:
        return []
    start = int(head or "0", 16) % len(names)
    turned = names[start:] + names[:start]
    return sorted(turned, key=lambda n: not plays(root, n) & changed)  # sorted is stable


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--since", required=True)
    ap.add_argument("--head", default="")
    ap.add_argument("names", nargs="*")
    a = ap.parse_args(argv)

    def git(*args: str) -> str:
        return subprocess.run(["git", *args], cwd=ROOT, check=True, text=True, capture_output=True).stdout

    head = a.head or git("rev-parse", "HEAD").strip()
    changed = set(git("diff", "--name-only", f"{a.since}...{head}").splitlines())
    names = a.names or [p.stem for p in (ROOT / DRIVES).glob("*.json")]
    print("\n".join(order(ROOT, names, changed, head)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
