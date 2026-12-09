"""Golden replays: great moments kept as regression tests (backlog T7,
tests/goldens/README.md, docs/PROCESS.md Golden moments).

    python tools/golden.py                      list the goldens
    python tools/golden.py add <run> <item> --name <name> --moment "..."
    python tools/golden.py add <run> <item> --flag <n> --name <name> --moment "..."
    python tools/golden.py add <file.plr2> --name <name> --moment "..."
    python tools/golden.py bless <name>... --reason "..."
    python tools/golden.py bless --all --reason "..."
    python tools/golden.py trim <name> --seconds <s> --reason "..."

`add` keeps a playtest item's replay (or any .plr2) in tests/goldens/ with
its pin: the state hash every 600 ticks and at the last tick, and every
pair's leash numbers, as today's sim plays it, the same on Windows and Linux
(docs/specs/determinism.md). Its expectations, which must hold to bless it
again, default to each pair's whirls, flings and yanks; --expect replaces
them. tests/scenario/test_goldens.gd fails when a change moves the
pin, until `bless` pins it again with the reason, kept in the golden's
blessings. `bless` without --reason only shows what moved. `trim` cuts
a golden's replay after its moment and pins it again: a short golden holds
its moment, where a long one's tail drifts into another (README.md).
"""

from __future__ import annotations

import argparse
import datetime
import hashlib
import json
import re
import shutil
import struct
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import replay_to_test as rt  # noqa: E402

ROOT = rt.ROOT
GOLDENS = ROOT / "tests" / "goldens"
SCRATCH = ROOT / "out" / "golden"
COUNTS = ("whirls", "flings", "yanks")
HZ = 120  # sim/sim_clock.gd, HZ
NAME = re.compile(r"^[a-z0-9][a-z0-9-]*$")


def play(name: str, data: bytes, doc: dict) -> dict:
    """Plays `doc` as a golden from the scratch folder, never from
    tests/goldens/: a golden that cannot run is never written there."""
    shutil.rmtree(SCRATCH, ignore_errors=True)
    SCRATCH.mkdir(parents=True)
    (SCRATCH / f"{name}.plr2").write_bytes(data)
    write_json(SCRATCH / f"{name}.json", doc)
    lines = rt.run_cases(SCRATCH, name, golden=True)
    if len(lines) != 1:
        raise SystemExit(f"{name} did not play: {len(lines)} lines from the runner.")
    return lines[0]


def write_json(path: Path, doc: dict) -> None:
    path.write_text(json.dumps(doc, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")


def default_expects(pairs: list[dict]) -> list[str]:
    """Each pair's whirls, flings and yanks as they are today: the events a
    moment is made of, which outlast a small change in the sim that moves its
    pin (the leash numbers in seconds and meters do not)."""
    return [f"{k}/{i} == {p[k]}" for i, p in enumerate(pairs) for k in COUNTS if k in p]


def final_hash(hashes: dict) -> str:
    if not hashes:
        return ""
    return hashes[max(hashes, key=int)]


def commit() -> str:
    """HEAD's short hash, with + when the tree has changes (a blessing is
    usually made on a branch before its commit)."""
    try:
        head = subprocess.run(["git", "-C", str(ROOT), "rev-parse", "--short", "HEAD"], capture_output=True,
                              text=True, timeout=30).stdout.strip()
        dirty = subprocess.run(["git", "-C", str(ROOT), "status", "--porcelain"], capture_output=True,
                               text=True, timeout=30).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""
    return head + ("+" if dirty else "")


def pin(line: dict) -> dict:
    hashes = dict(sorted(line["hashes"].items(), key=lambda kv: int(kv[0])))
    return {"platform": line["platform"], "hashes": hashes, "numbers": line["pairs"]}


def blessing(line: dict, reason: str, on: str, today: str = "") -> dict:
    return {"date": today or datetime.date.today().isoformat(), "commit": on, "platform": line["platform"],
            "reason": reason, "final": final_hash(line["hashes"])}


def changes(doc: dict, line: dict) -> list[str]:
    """What moved since the pin, in words: the first checkpoint whose hash
    differs, then every number. Empty when nothing did."""
    old = doc.get("pin") or {}
    out = []
    was = old.get("hashes") or {}
    ticks = sorted(set(was) | set(line["hashes"]), key=int)
    moved = next((t for t in ticks if was.get(t) != line["hashes"].get(t)), None)
    if moved is not None:
        out.append(f"moved by tick {moved} ({int(moved) / HZ:.1f} s), the first checkpoint that differs")
    pinned = old.get("numbers") or []
    if len(pinned) != len(line["pairs"]):
        out.append(f"{len(pinned)} pairs pinned, {len(line['pairs'])} played")
        return out
    for i, (a, b) in enumerate(zip(pinned, line["pairs"])):
        for k in sorted(set(a) | set(b)):
            if a.get(k) != b.get(k):
                out.append(f"pair {i}: {k} {a.get(k, '-')} -> {b.get(k, '-')}")
    return out


def audit(new: dict, old: dict | None = None) -> list[str]:
    """What is wrong with a golden file as committed, against `old`, the same
    golden at the merge base (None when it is new): every blessing has a
    reason, the newest is of this pin, and a
    changed pin, expectation or replay comes with a new blessing appended to
    the old ones. tools/check.py runs this, also on CI."""
    out = []
    blessings = new.get("blessings") or []
    pinned = new.get("pin") or {}
    if not blessings:
        return ["never blessed"]
    if any(not str(b.get("reason", "")).strip() for b in blessings):
        out.append("a blessing without a reason")
    last = blessings[-1]
    if last.get("final") != final_hash(pinned.get("hashes") or {}) or last.get("platform") != pinned.get("platform"):
        out.append("the pin is not the one last blessed")
    if old is None:
        return out
    before = old.get("blessings") or []
    if blessings[:len(before)] != before:
        out.append("an earlier blessing was changed or removed")
    keys = ("pin", "expect", "replay", "sha256")
    if any(new.get(k) != old.get(k) for k in keys) and len(blessings) <= len(before):
        out.append("its pin, expectations or replay changed without a new blessing: "
                   "python tools/golden.py bless <name> --reason \"...\"")
    return out


def audit_tree(root: Path, base: str | None) -> list[str]:
    """audit() for every golden in root/tests/goldens/, each against its file
    at `base` (a commit; None audits the files alone)."""
    out = []
    for path in sorted((root / "tests" / "goldens").glob("*.json")):
        rel = path.relative_to(root).as_posix()
        try:
            new = json.loads(path.read_text(encoding="utf-8"))
        except ValueError as e:
            out.append(f"{rel}: not JSON ({e})")
            continue
        old = None
        if base:
            shown = subprocess.run(["git", "-C", str(root), "show", f"{base}:{rel}"], capture_output=True,
                                   text=True, encoding="utf-8", timeout=30)
            if shown.returncode == 0:
                try:
                    old = json.loads(shown.stdout)
                except ValueError:
                    old = None
        out += [f"{rel}: {p}" for p in audit(new, old)]
    return out


def merge_base(root: Path, other: str = "origin/main") -> str | None:
    """Where this branch left `other`, or None without that history (a
    shallow clone)."""
    try:
        r = subprocess.run(["git", "-C", str(root), "merge-base", "HEAD", other], capture_output=True, text=True,
                           timeout=30)
    except (OSError, subprocess.TimeoutExpired):
        return None
    return r.stdout.strip() or None if r.returncode == 0 else None


def flag_of(folder: Path, item: int, replay: str) -> dict:
    """The flag in results.json whose replay is `replay` (docs/specs/playtest.md,
    Flagging a moment); {} when results.json does not list it."""
    try:
        results = json.loads((folder / "results.json").read_text(encoding="utf-8"))
        flags = results[item - 1].get("flags") or []
    except (OSError, ValueError, IndexError, AttributeError):
        return {}
    return next((f for f in flags if isinstance(f, dict) and f.get("replay") == replay), {})


def add(args: argparse.Namespace) -> int:
    if not NAME.match(args.name or ""):
        raise SystemExit("Name it: --name with lower-case letters, digits and dashes (whirl-off-post).")
    if not args.moment.strip():
        raise SystemExit("Say what makes it golden: --moment \"the human whirls clear of the post\".")
    if (GOLDENS / f"{args.name}.json").exists() and not args.force:
        raise SystemExit(f"tests/goldens/{args.name}.json exists: --force replaces it, --name picks another.")
    if args.flag is not None and (args.flag < 1 or args.run.endswith(".plr2")):
        raise SystemExit("--flag <n> picks a run's item's flag, from 1; a .plr2 file is played as it is.")
    if args.run.endswith(".plr2"):
        replay = Path(args.run)
        src: dict = {"file": replay.name}
    else:
        if args.item is None:
            raise SystemExit("Which item? python tools/golden.py add <run> <item> --name ... --moment ...")
        folder = rt.find_run(args.run)
        replay = folder / f"item-{args.item}.plr2"
        src = rt.item_of(folder, args.item)
        print(f"{folder.name}, item {args.item} ({src['result'] or 'not played'}): {src['text']}")
        if args.flag is not None:
            replay = folder / f"item-{args.item}-flag-{args.flag}.plr2"
            src["flag"] = flag_of(folder, args.item, replay.name)
            if not src["flag"]:
                raise SystemExit(f"{folder.name}: results.json lists no flag {args.flag} on item {args.item}.")
            print(f"flagged at {src['flag'].get('seconds', '?')} s: {src['flag'].get('note') or '(no note)'}")
    if not replay.is_file():
        raise SystemExit(f"No replay at {replay}.")
    data = replay.read_bytes()
    if len(data) > rt.MAX_BYTES:
        raise SystemExit(f"{replay} is {len(data)} bytes, over {rt.MAX_BYTES}: keep a shorter moment.")
    try:
        head = rt.header(data)
    except (ValueError, struct.error) as e:
        raise SystemExit(f"{replay}: {e}") from e
    expects = rt.check_expects(args.expect, head["players"])
    print(f"{head['ticks']} ticks ({head['ticks'] / HZ:.1f} s), played on every test run: keep goldens short "
          "(trim cuts one after its moment).")
    doc = {
        "replay": f"{args.name}.plr2",
        "sha256": hashlib.sha256(data).hexdigest(),
        "moment": args.moment.strip(),
        "source": src,
        "recorded": head,
        "expect": expects or ["seconds >= 0"],
    }
    line = play(args.name, data, doc)
    if not line["pairs"]:
        raise SystemExit("It did not play:\n" + "\n".join(line["case_failures"]))
    doc["expect"] = expects or default_expects(line["pairs"])
    if not expects and not any(p.get(k) for p in line["pairs"] for k in COUNTS):
        print(rt.report(line))
        raise SystemExit("No whirl, fling or yank in it, so the default expectations say nothing about the "
                         "moment once a change moves its pin: hold what it is about with --expect, from the "
                         "numbers above.")
    doc["pin"] = pin(line)
    doc["blessings"] = [blessing(line, f"added: {doc['moment']}", commit())]
    line = play(args.name, data, doc)
    if line["failures"]:
        raise SystemExit("It does not hold as a golden today:\n  " + "\n  ".join(line["failures"]))
    GOLDENS.mkdir(parents=True, exist_ok=True)
    (GOLDENS / f"{args.name}.plr2").write_bytes(data)
    write_json(GOLDENS / f"{args.name}.json", doc)
    print(f"Wrote tests/goldens/{args.name}.json and its replay, pinned on {line['platform']}.")
    print(rt.report(line))
    print("Expectations, which outlast a blessing: " + ", ".join(doc["expect"]))
    return 0


def bless(args: argparse.Namespace) -> int:
    names = sorted(p.stem for p in GOLDENS.glob("*.json")) if args.all else args.names
    if not names:
        raise SystemExit("Which goldens? python tools/golden.py bless <name>... (or --all) --reason \"...\"")
    reason = (args.reason or "").strip()
    refused = moved = 0
    for name in names:
        path = GOLDENS / f"{name}.json"
        if not path.is_file():
            raise SystemExit(f"No golden {name} in tests/goldens/.")
        doc = json.loads(path.read_text(encoding="utf-8"))
        data = (GOLDENS / str(doc.get("replay", f"{name}.plr2"))).read_bytes()
        expect_was = doc.get("expect")
        if args.expect:
            doc["expect"] = rt.check_expects(args.expect, rt.header(data)["players"])
        line = play(name, data, doc)
        if line["case_failures"]:
            refused += 1
            print(f"{name}: not blessed, the moment itself fails:\n  " + "\n  ".join(line["case_failures"]))
            print("  Fix the change, or say what it should reach now with --expect.")
            continue
        what = changes(doc, line)
        if doc.get("expect") != expect_was:
            what.append(f"expectations {expect_was} -> {doc['expect']}")
        if not what and not line["file_problems"]:
            print(f"{name}: nothing moved.")
            continue
        moved += 1
        print(f"{name}:\n  " + "\n  ".join(what + line["file_problems"]))
        if not reason:
            continue
        doc["pin"] = pin(line)
        doc.setdefault("blessings", []).append(blessing(line, reason, commit()))
        write_json(path, doc)
        print(f"  blessed: {reason}")
    if moved and not reason:
        print("Nothing written. If the change should move them, bless them with the reason: --reason \"...\"")
    if refused:
        return 1
    return 2 if moved and not reason else 0


def cut(data: bytes, ticks: int) -> bytes:
    """The replay's first `ticks` ticks, with the checkpoints inside them
    (sim/replay.gd, to_bytes)."""
    head = rt.header(data)
    if not 0 < ticks < head["ticks"]:
        raise SystemExit(f"Cut it inside its {head['ticks']} ticks ({head['ticks'] / HZ:.1f} s).")
    at = 6 + 9
    for _ in range(2):
        (n,) = struct.unpack_from("<I", data, at)
        at += 4 + n
    start = at
    (checks,) = struct.unpack_from("<I", data, at)
    at += 4
    kept = []
    for _ in range(checks):
        (t,) = struct.unpack_from("<I", data, at)
        (n,) = struct.unpack_from("<I", data, at + 4)
        if t <= ticks:
            kept.append(data[at:at + 8 + n])
        at += 8 + n
    size = ticks * head["players"] * 3  # InputFrame.BYTES
    frames = data[at + 4:at + 4 + size]
    return data[:start] + struct.pack("<I", len(kept)) + b"".join(kept) + struct.pack("<I", size) + frames


def trim(args: argparse.Namespace) -> int:
    reason = (args.reason or "").strip()
    if not reason:
        raise SystemExit("Say why: --reason \"keep it to the moment\".")
    path = GOLDENS / f"{args.name}.json"
    if not path.is_file():
        raise SystemExit(f"No golden {args.name} in tests/goldens/.")
    doc = json.loads(path.read_text(encoding="utf-8"))
    replay = GOLDENS / str(doc.get("replay", f"{args.name}.plr2"))
    data = cut(replay.read_bytes(), round(args.seconds * HZ))
    doc["sha256"] = hashlib.sha256(data).hexdigest()
    doc["recorded"] = rt.header(data)
    if args.expect:
        doc["expect"] = rt.check_expects(args.expect, doc["recorded"]["players"])
    else:
        line = play(args.name, data, {**doc, "expect": ["seconds >= 0"]})
        if not line["pairs"]:
            raise SystemExit("It did not play:\n" + "\n".join(line["case_failures"]))
        doc["expect"] = default_expects(line["pairs"])
    line = play(args.name, data, doc)
    if line["case_failures"]:
        raise SystemExit("Not trimmed, the moment fails:\n  " + "\n  ".join(line["case_failures"]))
    doc["pin"] = pin(line)
    doc.setdefault("blessings", []).append(blessing(line, reason, commit()))
    replay.write_bytes(data)
    write_json(path, doc)
    print(f"Trimmed {args.name} to {doc['recorded']['ticks']} ticks: {reason}")
    print(rt.report(line))
    print("Expectations: " + ", ".join(doc["expect"]))
    return 0


def listing() -> int:
    for path in sorted(GOLDENS.glob("*.json")):
        doc = json.loads(path.read_text(encoding="utf-8"))
        last = (doc.get("blessings") or [{}])[-1]
        print(f"{path.stem}: {doc.get('moment', '')}\n  pinned on {(doc.get('pin') or {}).get('platform', '-')}, "
              f"blessed {len(doc.get('blessings') or [])}x, last {last.get('date', '-')}: {last.get('reason', '-')}")
    return 0


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd")
    a = sub.add_parser("add", help="keep a replay as a golden")
    a.add_argument("run", help="playtest folder, PR number, or a .plr2 file")
    a.add_argument("item", nargs="?", type=int, help="the card item, from 1")
    a.add_argument("--name", required=True, help="lower-case letters, digits and dashes")
    a.add_argument("--moment", required=True, help="what makes it golden")
    a.add_argument("--expect", action="append", default=[], help="'metric op number', repeatable")
    a.add_argument("--force", action="store_true", help="replace a golden of the same name")
    a.add_argument("--flag", type=int, help="the item's flagged moment, from 1, instead of its try")
    b = sub.add_parser("bless", help="pin goldens again, with the reason")
    b.add_argument("names", nargs="*")
    b.add_argument("--all", action="store_true")
    b.add_argument("--reason", default="", help="why the change should move them")
    b.add_argument("--expect", action="append", default=[], help="replace the expectations")
    t = sub.add_parser("trim", help="cut a golden's replay after its moment, pinned again")
    t.add_argument("name")
    t.add_argument("--seconds", type=float, required=True, help="where to cut")
    t.add_argument("--reason", default="", help="why")
    t.add_argument("--expect", action="append", default=[], help="replace the expectations")
    args = ap.parse_args(argv)
    if args.cmd == "add":
        return add(args)
    if args.cmd == "bless":
        return bless(args)
    if args.cmd == "trim":
        return trim(args)
    return listing()


if __name__ == "__main__":
    sys.exit(main())
