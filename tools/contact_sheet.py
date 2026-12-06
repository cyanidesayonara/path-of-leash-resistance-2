"""Turns a drive's report.json into a contact sheet and a budget report.

    python tools/contact_sheet.py out/capture/test_street [--target high|low]

Writes sheet.png (every shot, captioned with its name, tick and note) and
budget.md (each budget spot against the frame budget for the target) into
the same folder. Budgets are DECISIONS.md 14: high = 60 fps on the
discrete GPU, low = 30 fps on the integrated GPU.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

TARGETS = {"high": 1000.0 / 60.0, "low": 1000.0 / 30.0}  # frame ms
THUMB_W = 640
COLUMNS = 3
CAPTION_H = 64
PAD = 12
BG = (24, 24, 28)
FG = (235, 235, 235)
DIM = (160, 160, 168)


def font(size: int) -> ImageFont.ImageFont:
    for name in ("segoeui.ttf", "arial.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


def sheet(folder: Path, report: dict) -> Path | None:
    shots = [s for s in report.get("shots", []) if s.get("file")]
    if not shots:
        return None
    thumbs = []
    for s in shots:
        img = Image.open(folder / s["file"]).convert("RGB")
        h = round(img.height * THUMB_W / img.width)
        thumbs.append((s, img.resize((THUMB_W, h), Image.LANCZOS)))
    cell_h = max(t.height for _, t in thumbs) + CAPTION_H
    rows = (len(thumbs) + COLUMNS - 1) // COLUMNS
    header = 48
    out = Image.new(
        "RGB", (COLUMNS * (THUMB_W + PAD) + PAD, header + rows * (cell_h + PAD) + PAD), BG
    )
    d = ImageDraw.Draw(out)
    title = f"{report.get('layout', '?')}  v{report.get('version', '?')}  {report.get('adapter', '?')}  {report.get('window', '?')}"
    d.text((PAD, 12), title, fill=FG, font=font(22))
    big, small = font(18), font(14)
    for i, (s, t) in enumerate(thumbs):
        x = PAD + (i % COLUMNS) * (THUMB_W + PAD)
        y = header + (i // COLUMNS) * (cell_h + PAD)
        out.paste(t, (x, y))
        d.text((x, y + t.height + 6), f"{s['name']}  (tick {s['tick']})", fill=FG, font=big)
        d.text((x, y + t.height + 32), s.get("note", "")[:90], fill=DIM, font=small)
    path = folder / "sheet.png"
    out.save(path)
    return path


def budget(folder: Path, report: dict, target: str) -> Path:
    limit = TARGETS[target]
    lines = [
        f"# Budget: {report.get('layout', '?')} ({target}, {limit:.1f} ms a frame)",
        "",
        f"Adapter: {report.get('adapter', '?')}. Window: {report.get('window', '?')}. "
        f"Version {report.get('version', '?')}.",
        "",
        "| Spot | Frame ms mean / p95 | GPU ms mean / p95 | CPU render ms mean | Draw calls | Primitives | Verdict |",
        "|---|---|---|---|---|---|---|",
    ]
    if report.get("headless"):
        lines.append("| (headless run: no rendering, nothing measured) | | | | | | |")
    for b in report.get("budgets", []):
        f, g, c = b["frame_ms"], b["gpu_ms"], b["cpu_ms"]
        ok = f["p95"] <= limit and g["p95"] <= limit
        lines.append(
            f"| {b['name']} | {f['mean']:.2f} / {f['p95']:.2f} | {g['mean']:.2f} / {g['p95']:.2f} "
            f"| {c['mean']:.2f} | {b['draw_calls']['max']:.0f} | {b['primitives']['max']:.0f} "
            f"| {'ok' if ok else 'OVER'} |"
        )
    path = folder / "budget.md"
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return path


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("folder", type=Path)
    ap.add_argument("--target", choices=sorted(TARGETS), default="high")
    a = ap.parse_args(argv)
    report = json.loads((a.folder / "report.json").read_text(encoding="utf-8"))
    s = sheet(a.folder, report)
    b = budget(a.folder, report, a.target)
    print(f"sheet:  {s or '(no shots)'}")
    print(f"budget: {b}")
    print(b.read_text(encoding="utf-8"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
