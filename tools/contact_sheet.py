"""Turns a drive's report.json into a contact sheet and a budget report.

    python tools/contact_sheet.py out/capture/test_street [--target high|low]
    python tools/contact_sheet.py out/proof/after/test_street --before out/proof/before/test_street

Writes sheet.png (every shot, captioned with its name, tick and note) and
budget.md (each budget spot against the frame budget for the target) into
the same folder. Budgets are DECISIONS.md 14: high = 60 fps on the
discrete GPU, low = 30 fps on the integrated GPU.

With --before, sheet.png pairs each shot with the shot of the same name from
the other run (before | after, one row a shot) and marks the ones that
changed, and changes.json lists them. CI posts that sheet on the pull
request (tools/proof.sh).
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

TARGETS = {"high": 1000.0 / 60.0, "low": 1000.0 / 30.0}  # frame ms
THUMB_W = 640
COLUMNS = 3
CAPTION_H = 64
PAD = 12
BG = (24, 24, 28)
FG = (235, 235, 235)
DIM = (160, 160, 168)
CHANGED = (245, 165, 36)
# A shot changed when more than CHANGED_SHARE percent of its pixels moved by
# at least CHANGED_LEVEL (0-255, grey). Eased fades and lighting noise stay
# below; a dog-sized capsule at 1280x720 is about 0.1 percent.
CHANGED_LEVEL = 32
CHANGED_SHARE = 0.05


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


def thumb(img: Image.Image) -> Image.Image:
    return img.resize((THUMB_W, round(img.height * THUMB_W / img.width)), Image.LANCZOS)


def load(path: Path) -> Image.Image:
    return Image.open(path).convert("RGB")


def difference(a: Image.Image, b: Image.Image) -> float:
    """Percent of pixels that moved by at least CHANGED_LEVEL."""
    if a.size != b.size:
        b = b.resize(a.size, Image.LANCZOS)
    hist = ImageChops.difference(a.convert("L"), b.convert("L")).histogram()
    return 100.0 * sum(hist[CHANGED_LEVEL:]) / max(sum(hist), 1)


def compare(folder: Path, report: dict, before_dir: Path) -> tuple[Path | None, list[dict]]:
    """Before | after, one row per shot of this run. Returns the sheet and
    one entry per shot: name, status (changed, same, new) and difference."""
    before_path = before_dir / "report.json"
    before = json.loads(before_path.read_text(encoding="utf-8")) if before_path.exists() else {}
    old = {s["name"]: s for s in before.get("shots", []) if s.get("file")}
    shots = [s for s in report.get("shots", []) if s.get("file")]
    if not shots:
        return None, []
    rows, changes = [], []
    for s in shots:
        full = load(folder / s["file"])
        after = thumb(full)
        prev = old.get(s["name"])
        prev_full = load(before_dir / prev["file"]) if prev else None
        img = thumb(prev_full) if prev_full is not None else None
        diff = difference(full, prev_full) if prev_full is not None else None
        status = "new" if img is None else ("changed" if diff > CHANGED_SHARE else "same")
        rows.append((s, img, after, status))
        changes.append({"name": s["name"], "status": status, "changed_percent": round(diff or 0.0, 2)})
    cell_h = max(r[2].height for r in rows) + CAPTION_H
    header = 48
    out = Image.new("RGB", (2 * (THUMB_W + PAD) + PAD, header + len(rows) * (cell_h + PAD) + PAD), BG)
    d = ImageDraw.Draw(out)
    d.text((PAD, 12), f"{report.get('layout', '?')}: before | after", fill=FG, font=font(22))
    big, small = font(18), font(14)
    for i, (s, img, after, status) in enumerate(rows):
        y = header + i * (cell_h + PAD)
        if img is not None:
            out.paste(img, (PAD, y))
        else:
            d.text((PAD + 12, y + 12), "(no shot of this name before)", fill=DIM, font=big)
        x = PAD + THUMB_W + PAD
        out.paste(after, (x, y))
        if status != "same":
            d.rectangle([x - 3, y - 3, x + THUMB_W + 2, y + after.height + 2], outline=CHANGED, width=3)
        colour = CHANGED if status != "same" else FG
        d.text((PAD, y + after.height + 6), f"{s['name']}  (tick {s['tick']})  {status}", fill=colour, font=big)
        d.text((PAD, y + after.height + 32), s.get("note", "")[:120], fill=DIM, font=small)
    path = folder / "sheet.png"
    out.save(path)
    (folder / "changes.json").write_text(json.dumps(changes, indent=2), encoding="utf-8")
    return path, changes


def lens_cell(b: dict) -> str:
    """The tilt-shift lens's own GPU time (Look), or a dash where it was off."""
    lens = b.get("lens_ms")
    if not lens or lens["max"] <= 0:
        return "-"
    return f"{lens['mean']:.2f} / {lens['p95']:.2f}"


def budget(folder: Path, report: dict, target: str) -> Path:
    limit = TARGETS[target]
    lines = [
        f"# Budget: {report.get('layout', '?')} ({target}, {limit:.1f} ms a frame)",
        "",
        f"Adapter: {report.get('adapter', '?')}. Window: {report.get('window', '?')}. "
        f"Version {report.get('version', '?')}.",
        "",
        "| Spot | Frame ms mean / p95 | GPU ms mean / p95 | CPU render ms mean | Draw calls | Primitives | Lens ms mean / p95 | Verdict |",
        "|---|---|---|---|---|---|---|---|",
    ]
    if report.get("headless"):
        lines.append("| (headless run: no rendering, nothing measured) | | | | | | | |")
    if report.get("proof"):
        lines.append("| (proof run: software rendering, nothing measured) | | | | | | | |")
    for b in report.get("budgets", []):
        f, g, c = b["frame_ms"], b["gpu_ms"], b["cpu_ms"]
        ok = f["p95"] <= limit and g["p95"] <= limit
        lines.append(
            f"| {b['name']} | {f['mean']:.2f} / {f['p95']:.2f} | {g['mean']:.2f} / {g['p95']:.2f} "
            f"| {c['mean']:.2f} | {b['draw_calls']['max']:.0f} | {b['primitives']['max']:.0f} "
            f"| {lens_cell(b)} | {'ok' if ok else 'OVER'} |"
        )
    path = folder / "budget.md"
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return path


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("folder", type=Path)
    ap.add_argument("--target", choices=sorted(TARGETS), default="high")
    ap.add_argument("--before", type=Path, help="the same drive's folder from the base commit")
    a = ap.parse_args(argv)
    report = json.loads((a.folder / "report.json").read_text(encoding="utf-8"))
    if a.before is not None:
        s, changes = compare(a.folder, report, a.before)
        changed = [c["name"] for c in changes if c["status"] != "same"]
        print(f"sheet:  {s or '(no shots)'}")
        print(f"changed: {', '.join(changed) if changed else 'nothing'}")
        return 0
    s = sheet(a.folder, report)
    b = budget(a.folder, report, a.target)
    print(f"sheet:  {s or '(no shots)'}")
    print(f"budget: {b}")
    print(b.read_text(encoding="utf-8"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
