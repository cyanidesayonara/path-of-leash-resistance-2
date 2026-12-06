"""Claude Code PostToolUse hook: format and lint every .gd an agent edits,
and regenerate docs/MAP.md.

Formats in place with gdformat, then lints; lint errors go back to the agent
(exit 2), so a file over the size cap or a naming slip is fixed at once.
Wired in .claude/settings.json.
"""

import json
import subprocess
import sys
from pathlib import Path


def main() -> int:
    try:
        event = json.load(sys.stdin)
    except json.JSONDecodeError:
        return 0
    path = (event.get("tool_input") or {}).get("file_path", "")
    if not path.endswith(".gd") or not Path(path).exists():
        return 0
    subprocess.run([sys.executable, "-m", "gdtoolkit.formatter", path], capture_output=True)
    root = Path(__file__).resolve().parents[2]
    subprocess.run([sys.executable, str(root / "tools" / "gen_map.py")], capture_output=True)
    lint = subprocess.run(
        [sys.executable, "-m", "gdtoolkit.linter", path], capture_output=True, text=True
    )
    if lint.returncode != 0:
        sys.stderr.write("gdlint found problems (fix before moving on):\n" + lint.stdout + lint.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
