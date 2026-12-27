"""Takes the metro map's postcards: each barri from above with its name in
front of it, as the overview (V) shows it, one picture a station in
ui/postcards/ (docs/specs/loop.md). Take a barri's again when it has grown or
looks different; tests/unit/test_postcards.gd finds the grown ones. Needs a
window (xvfb-run is used where there is none) and Pillow.

Run: python tools/postcards.py [station ...], all of them with none named"""

import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "ui" / "postcards"
TAKEN = OUT / "taken.json"  # how far each barri went when its picture was taken
SHOT = (1600, 900)
CROP = (0.05, 0.07, 0.95, 0.97)  # of the shot: the barri and its name
CARD = (720, 405)
INK = (1.25, 1.05)  # more color and contrast than the haze leaves: it is print
IMPORT = {"compress/mode": "1", "compress/lossy_quality": "0.8", "mipmaps/generate": "true"}


def layout_of(station: str) -> str:
    """The layout a barri's first walk is on."""
    network = json.loads((ROOT / "data" / "network.json").read_text(encoding="utf8"))
    walk = next(b["walks"][0] for b in network["barris"] if b["station"] == station)
    mission = json.loads((ROOT / walk.removeprefix("res://")).read_text(encoding="utf8"))
    return mission["layout"]


def stations() -> list[str]:
    network = json.loads((ROOT / "data" / "network.json").read_text(encoding="utf8"))
    return [b["station"] for b in network["barris"]]


def godot(*args: str) -> None:
    exe = subprocess.run(["bash", "tools/godot.sh"], cwd=ROOT, capture_output=True, text=True, check=True)
    cmd = [exe.stdout.strip(), "--path", str(ROOT), *args]
    if sys.platform == "linux" and "--headless" not in args and not os.environ.get("DISPLAY"):
        cmd = ["xvfb-run", "-a", "-s", "-screen 0 1920x1080x24", *cmd]
    subprocess.run(cmd, cwd=ROOT, timeout=300, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)


def take(station: str) -> None:
    work = ROOT / "out" / "postcards" / station
    shutil.rmtree(work, ignore_errors=True)
    work.mkdir(parents=True)
    layout = layout_of(station)
    steps = [
        {"do": "overview", "on": True, "bare": True},
        {"do": "hold", "move": [0, 0], "ticks": 4},
        {"do": "shot", "name": "card", "note": "the postcard"},
        {"do": "quit"},
    ]
    drive = work / "drive.json"
    drive.write_text(json.dumps({"notes": "postcard", "layout": layout, "steps": steps}), encoding="utf8")
    size = "%dx%d" % SHOT
    godot("--audio-driver", "Dummy", "--fixed-fps", "60", "--resolution", size, "--",
          f"--drive={drive}", f"--out={work}", "--proof=1", "--fps=60", "--time=day")
    develop(station, work / "card.png")
    there = json.loads((ROOT / layout.removeprefix("res://")).read_text(encoding="utf8"))
    taken = json.loads(TAKEN.read_text(encoding="utf8")) if TAKEN.exists() else {}
    bounds = there["manifest"]["worldBounds"]
    taken[station] = [bounds[k] for k in ("x0", "x1", "z0", "z1")]
    rows = ",\n".join(f"  {json.dumps(k)}: {v}" for k, v in sorted(taken.items()))
    TAKEN.write_text("{\n" + rows + "\n}\n", encoding="utf8", newline="\n")


def develop(station: str, shot_at: Path) -> None:
    from PIL import Image, ImageEnhance

    shot = Image.open(shot_at).convert("RGB")
    box = [round(c * shot.size[n % 2]) for n, c in enumerate(CROP)]
    OUT.mkdir(exist_ok=True)
    card = shot.crop(box).resize(CARD, Image.LANCZOS)
    card = ImageEnhance.Contrast(ImageEnhance.Color(card).enhance(INK[0])).enhance(INK[1])
    card.save(OUT / f"{station}.webp", quality=92)


def settle_imports() -> None:
    """Small, and smooth when drawn small: not Godot's defaults."""
    godot("--headless", "--import")
    for path in OUT.glob("*.import"):
        lines = path.read_text(encoding="utf8").splitlines()
        for n, line in enumerate(lines):
            key = line.split("=")[0]
            lines[n] = f"{key}={IMPORT[key]}" if key in IMPORT else line
        path.write_text("\n".join(lines) + "\n", encoding="utf8", newline="\n")
    godot("--headless", "--import")


if __name__ == "__main__":
    for name in sys.argv[1:] or stations():
        take(name)
        print(f"took {name}", flush=True)
    settle_imports()
