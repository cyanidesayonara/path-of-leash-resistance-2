"""A failed playtest item's replay becomes a regression test (backlog T4,
tests/replays/README.md).

    python tools/replay_to_test.py <run> <item> --expect "own_wrap_time <= 0.1"
    python tools/replay_to_test.py <file.plr2> --expect ... --name <name>

<run> is a playtest folder in out/playtest/, or a PR number (its newest
folder there). Without --expect or --promises nothing is written: the tool
plays the replay into today's sim and prints the numbers an expectation can
hold (tests/lib/leash_probe.gd, summary). With them it copies the replay to
tests/replays/<name>.plr2, writes <name>.json (the replay's sha256, where it
came from, what it should reach) and says whether the case holds today. A
case written before the fix fails until the fix lands: the fix starts with
the check. tests/scenario/test_replays.gd runs every case.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLAYTESTS = ROOT / "out" / "playtest"
CASES = ROOT / "tests" / "replays"
SCRATCH = ROOT / "out" / "replay_to_test"
VERSION = 3  # sim/replay.gd, VERSION; every version shares the header read here
MAX_BYTES = 1 << 20  # a replay over 1 MiB is too long to keep in git: trim the session
PROMISES = "leash promises"  # tests/lib/replay_case.gd, PROMISES
EXPECT = re.compile(r"^[a-z_]+(/\d+)? (?:<=|>=|==|<|>) -?\d+(?:\.\d+)?$")
GODOTS = ["godot/Godot_v4.7-stable_win64_console.exe", "Godot_v4.7-stable_linux.x86_64",
          "godot/Godot_v4.7-stable_linux.x86_64"]


def godot(root: Path = ROOT) -> Path:
    """The headless Godot, found the way tools/godot.sh finds it."""
    if os.environ.get("GODOT"):
        return Path(os.environ["GODOT"])
    for name in GODOTS:
        if (root / name).exists():
            return root / name
    try:
        common = subprocess.run(["git", "-C", str(root), "rev-parse", "--path-format=absolute",
                                 "--git-common-dir"], capture_output=True, text=True, timeout=30).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        common = ""
    if common and Path(common).parent != root:
        return godot(Path(common).parent)
    raise SystemExit("No Godot 4.7: set GODOT or put it in godot/.")


def header(data: bytes) -> dict:
    """The replay's header (sim/replay.gd, to_bytes): seed, players, layout,
    version and its length in ticks."""
    if data[:4] != b"PLR2":
        raise ValueError("not a replay")
    (version,) = struct.unpack_from("<H", data, 4)
    if not 1 <= version <= VERSION:
        raise ValueError(f"a version {version} replay; this build reads version {VERSION}")
    at = 6
    seed, players = struct.unpack_from("<qB", data, at)
    if players < 1:
        raise ValueError("a replay with no players")
    at += 9
    texts = []
    for _ in range(2):
        (n,) = struct.unpack_from("<I", data, at)
        texts.append(data[at + 4:at + 4 + n].decode("utf-8"))
        at += 4 + n
    (checks,) = struct.unpack_from("<I", data, at)
    at += 4
    for _ in range(checks):
        at += 4
        (n,) = struct.unpack_from("<I", data, at)
        at += 4 + n
    (frames,) = struct.unpack_from("<I", data, at)
    frame_bytes = 3  # InputFrame.BYTES
    return {"seed": seed, "players": players, "layout": texts[0], "version": texts[1],
            "ticks": frames // (players * frame_bytes)}


def find_run(run: str, item: int = 0, root: Path = PLAYTESTS) -> Path:
    """A playtest folder by path, or for a PR number the newest of its runs
    where `item` failed (the newest run when it never did)."""
    path = Path(run)
    if path.is_dir():
        return path
    if (root / run).is_dir():
        return root / run
    if run.isdigit():
        runs = sorted((p for p in root.glob(f"pr-{run}-*") if p.is_dir()), key=lambda p: p.name[-13:],
                      reverse=True)
        for folder in runs:
            if item and _result(folder, item) == "fail":
                return folder
        if runs:
            return runs[0]
    raise SystemExit(f"No playtest run {run} in {root}.")


def _result(folder: Path, item: int) -> str:
    try:
        results = json.loads((folder / "results.json").read_text(encoding="utf-8"))
        return str(results[item - 1].get("result", ""))
    except (OSError, ValueError, IndexError, AttributeError):
        return ""


def item_of(folder: Path, n: int) -> dict:
    """The item's card line, verdict and note from results.json, and where
    the run came from (the folder name pr-<n>-<sha>-<when>)."""
    results = json.loads((folder / "results.json").read_text(encoding="utf-8"))
    if not 1 <= n <= len(results):
        raise SystemExit(f"{folder.name} has items 1-{len(results)}, not {n}.")
    it = results[n - 1]
    bits = folder.name.split("-")
    build = bits[2] if len(bits) > 2 and bits[0] == "pr" else ""
    pr = bits[1] if len(bits) > 1 and bits[0] == "pr" else ""
    return {"pr": pr, "build": build, "item": n, "text": it.get("text", ""),
            "result": it.get("result", ""), "note": it.get("note", "")}


def case_name(src: dict) -> str:
    if src.get("pr"):
        return f"pr{src['pr']}-{src['build']}-item{src['item']}"
    raise SystemExit("Name the case: --name <name>.")


def check_expects(expects: list[str], players: int = 1) -> list[str]:
    bad = [e for e in expects if e != PROMISES and not EXPECT.match(e)]
    if bad:
        raise SystemExit(f"Cannot read {bad}: write 'metric op number', for example "
                         "'own_wrap_time <= 0.1' or 'whirls/1 == 0'.")
    for e in expects:
        m = EXPECT.match(e)
        if m and m.group(1) and int(m.group(1)[1:]) >= players:
            raise SystemExit(f"'{e}': the replay has {players} pair(s), numbered from 0.")
    return expects


SCRIPT_ERROR = re.compile(r"SCRIPT ERROR|Parse Error|Failed to load script")


def run_cases(folder: Path, case: str = "", golden: bool = False) -> list[dict]:
    """Plays the cases in `folder` (tools/replay_case.gd; golden replays with
    `golden`) and returns each one's line: failures, numbers per pair, drift,
    hashes. A script error, a timeout or a run that stops before its last
    line is a case that never ran."""
    cmd = [str(godot()), "--headless", "--path", str(ROOT), "-s", "tools/replay_case.gd", "--",
           f"--dir={folder.resolve().as_posix()}"]
    if case:
        cmd.append(f"--case={case}")
    if golden:
        cmd.append("--golden")
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace",
                             timeout=300)
    except subprocess.TimeoutExpired as e:
        raise SystemExit("The replay did not finish in 300 s: a script error hangs headless Godot.") from e
    return read_lines(out.stdout + out.stderr)


def read_lines(text: str) -> list[dict]:
    """The CASE lines of tools/replay_case.gd, or SystemExit when it did not
    run to its end."""
    if SCRIPT_ERROR.search(text) or "CASES DONE" not in text:
        raise SystemExit("The replay did not play:\n" + text[-2000:])
    return [json.loads(line[5:]) for line in text.splitlines() if line.startswith("CASE ")]


def report(line: dict) -> str:
    rows = []
    if not line["pairs"]:
        rows += [f"it did not play: {f}" for f in line["failures"]]
    for i, pair in enumerate(line["pairs"]):
        nums = ", ".join(f"{k} {v}" for k, v in sorted(pair.items()))
        rows.append(f"pair {i}: {nums}")
    if line["drifts_at"] >= 0:
        rows.append(f"today's sim has left the recording by tick {line['drifts_at']}: "
                    "the same input, not the same moment")
    return "\n".join(rows)


def write_case(dest: Path, name: str, data: bytes, src: dict, expects: list[str]) -> Path:
    dest.mkdir(parents=True, exist_ok=True)
    (dest / f"{name}.plr2").write_bytes(data)
    head = header(data)
    case = {
        "replay": f"{name}.plr2",
        "sha256": hashlib.sha256(data).hexdigest(),
        "source": src,
        "recorded": head,
        "expect": expects,
    }
    path = dest / f"{name}.json"
    path.write_text(json.dumps(case, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
    return path


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("run", help="playtest folder, PR number, or a .plr2 file")
    ap.add_argument("item", nargs="?", type=int, help="the card item, from 1")
    ap.add_argument("--expect", action="append", default=[], help="'metric op number', repeatable")
    ap.add_argument("--promises", action="store_true", help="hold every leash promise as well")
    ap.add_argument("--name", default="", help="the case's name (default pr<n>-<build>-item<k>)")
    ap.add_argument("--note", default="", help="what went wrong, in your words")
    ap.add_argument("--force", action="store_true", help="replace a case of the same name")
    ap.add_argument("--any-result", action="store_true", help="keep an item that did not fail")
    args = ap.parse_args(argv)

    if args.run.endswith(".plr2"):
        replay = Path(args.run)
        src = {"file": replay.name}
    else:
        if args.item is None:
            raise SystemExit("Which item? python tools/replay_to_test.py <run> <item>")
        folder = find_run(args.run, args.item)
        replay = folder / f"item-{args.item}.plr2"
        src = item_of(folder, args.item)
        print(f"{folder.name}, item {args.item} ({src['result'] or 'not played'}): {src['text']}")
    if not replay.is_file():
        raise SystemExit(f"No replay at {replay}.")
    data = replay.read_bytes()
    if len(data) > MAX_BYTES:
        raise SystemExit(f"{replay} is {len(data)} bytes, over {MAX_BYTES}: too long a session to keep.")
    try:
        players = header(data)["players"]
    except (ValueError, struct.error) as e:
        raise SystemExit(f"{replay}: {e}") from e
    if args.note:
        src["note"] = args.note
    name = args.name or case_name(src)
    expects = check_expects(args.expect + ([PROMISES] if args.promises else []), players)

    # Played from the scratch folder first: a case that cannot run is never
    # left in tests/replays/.
    shutil.rmtree(SCRATCH, ignore_errors=True)
    write_case(SCRATCH, name, data, src, expects or [PROMISES])
    line = run_cases(SCRATCH, name)[0]
    if not line["pairs"]:
        print(report(line))
        return 1
    if not expects:
        print(f"{name}, played into today's sim:\n{report(line)}\n")
        for f in line["failures"]:
            print(f"  against the leash promises: {f}")
        print("Nothing written. Say what it should reach, from the numbers above: "
              "--expect 'metric op number' (repeatable) and/or --promises.")
        return 2
    if src.get("result", "fail") != "fail" and not args.any_result:
        raise SystemExit(f"Item {src['item']} was not a fail: --any-result keeps it anyway.")
    if (CASES / f"{name}.json").exists() and not args.force:
        raise SystemExit(f"tests/replays/{name}.json exists: --force replaces it, --name picks another.")
    path = write_case(CASES, name, data, src, expects)
    print(f"Wrote {path.relative_to(ROOT).as_posix()} and its replay.\n{report(line)}\n")
    if line["failures"]:
        print("It fails today, as a case written before its fix should:")
        for f in line["failures"]:
            print(f"  {f}")
        print("The fix is done when tests/scenario/test_replays.gd passes.")
    else:
        print("It holds today: tests/scenario/test_replays.gd keeps it that way.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
