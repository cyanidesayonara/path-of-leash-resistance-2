"""What the demo leaves out (docs/specs/demo.md): every file of the barris not
in app/demo.gd's BARRIS, as the "Web (demo)" preset's exclude filter.

    python tools/demo_files.py          print the files
    python tools/demo_files.py --write  put them in export_presets.cfg

tests/tools/test_demo_files.py fails when the preset is out of date, so a new
barri or walk cannot slip into the demo."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRESET = "Web (demo)"
## Left out of every build, and what only a tester plays.
ALWAYS = ["tools/*", "tests/*", "docs/*", "out/*", "build/*", "addons/*", "data/playtests/*",
          "ui/postcards/taken.json"]
## Walks and streets for tests, in no barri of the network.
LOOSE = [
    "data/missions/plaza_lap.json",
    "data/layouts/placa_del_sol.json",
    "data/missions/dollhouse_gracia.json",
    "data/layouts/dollhouse_gracia.json",
    "data/missions/dollhouse_sagrada.json",
    "data/layouts/dollhouse_sagrada.json",
    "data/missions/dollhouse_metro.json",
    "data/layouts/dollhouse_metro.json",
]


def kept_barris(root: Path = ROOT) -> list[str]:
    text = (root / "app" / "demo.gd").read_text(encoding="utf-8")
    return re.findall(r'"(\w+)"', re.search(r"BARRIS[^=]*= \[([^\]]*)\]", text).group(1))


def _json(root: Path, path: str) -> dict:
    return json.loads((root / path).read_text(encoding="utf-8"))


def _style_of(root: Path, layout: str) -> str:
    """The style a layout is dressed in, by its manifest."""
    return str(_json(root, layout)["manifest"].get("style", ""))


def files_of(barri: dict, root: Path = ROOT) -> set[str]:
    """Every file that is this barri's: its walks, boss, map, list, look and picture."""
    at = barri["station"]
    walks = [w.removeprefix("res://") for w in [*barri["walks"], *([barri["boss"]] if "boss" in barri else [])]]
    layouts = {str(_json(root, w)["layout"]).removeprefix("res://") for w in walks}
    out = {*walks, *layouts}
    out |= {f"data/styles/{_style_of(root, lay)}.json" for lay in layouts}
    out |= {f"data/llista/{at}.json", f"data/cutscenes/sight_{at}.json", f"ui/postcards/{at}.webp"}
    if "boss" in barri:
        boss = Path(barri["boss"]).stem
        out |= {str(p.relative_to(root).as_posix()) for p in (root / "data/cutscenes").glob(f"{boss}_*.json")}
    return {f for f in out if (root / f).exists()}


def left_out(root: Path = ROOT) -> list[str]:
    keep = kept_barris(root)
    barris = _json(root, "data/network.json")["barris"]
    kept = set().union(*(files_of(b, root) for b in barris if b["station"] in keep))
    gone = set().union(*(files_of(b, root) for b in barris if b["station"] not in keep))
    return sorted((gone | {f for f in LOOSE if (root / f).exists()}) - kept)


def exclude_filter(root: Path = ROOT) -> str:
    return ", ".join([*ALWAYS, *left_out(root)])


def _written(text: str, value: str) -> str:
    """export_presets.cfg with the demo preset's filter set to `value`."""
    at = text.index(f'name="{PRESET}"')
    head, tail = text[:at], text[at:]
    return head + re.sub(r'exclude_filter="[^"]*"', f'exclude_filter="{value}"', tail, count=1)


def main() -> int:
    if "--write" not in sys.argv[1:]:
        print("\n".join(left_out()))
        return 0
    cfg = ROOT / "export_presets.cfg"
    cfg.write_text(_written(cfg.read_text(encoding="utf-8"), exclude_filter()), encoding="utf-8", newline="\n")
    print(f"{len(left_out())} files stay out of the demo")
    return 0


if __name__ == "__main__":
    sys.exit(main())
