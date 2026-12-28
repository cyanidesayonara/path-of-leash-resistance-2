"""Do the commits carry Santtu Nykänen's name only (AGENTS.md)?

  python tools/attribution.py [REVISION]    every commit up to it (HEAD)

A co-author line of his own passes: GitHub writes one into every squash merge
(#136 and #137). Any other co-author, and any tool's name, fails. CI's
`attribution` job runs this; a local hook does not travel with a clone.
"""

from __future__ import annotations

import re
import subprocess
import sys

TRAILER = re.compile(r"^(co-authored-by|generated-by|assisted-by|made-with):|noreply@anthropic|cursoragent@", re.I)
HIS = re.compile(r"^co-authored-by: [^<>]*<29153474\+cyanidesayonara@users\.noreply\.github\.com>\s*$", re.I)


def foreign(message: str) -> list[str]:
    """The lines of a commit message that name anyone but him."""
    return [ln for ln in message.splitlines() if TRAILER.search(ln) and not HIS.match(ln)]


def main(rev: str = "HEAD") -> int:
    log = subprocess.run(
        ["git", "log", "--format=%h %s%x00%B%x01", rev], capture_output=True, encoding="utf-8", check=True
    ).stdout
    bad = 0
    for entry in log.split("\x01"):
        head, _, body = entry.strip("\n").partition("\0")
        for line in foreign(body):
            bad += 1
            print(f"{head}\n    {line}")
    if bad:
        print("Attribution to anyone but Santtu Nykänen is not allowed in this repo.")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:2]))
