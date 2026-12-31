"""Stages the public page and the three-barri browser demo into a standalone
directory for the small public site repository (docs/PROCESS.md, When it is
private; docs/specs/demo.md).

    python tools/public_site.py <dest> [--url https://...]
    python tools/public_site.py <dest> --install-templates
    python tools/public_site.py <dest> --no-play

It copies site/ (without .gdignore), writes .nojekyll so GitHub Pages serves
the public repository straight from a branch with zero Actions minutes, exports
the "Web (demo)" preset into <dest>/play/, and audits the exported pack so no
non-demo level data or uncompiled .gd source ever enters <dest>. It never
commits or pushes: publishing stays Santtu's call.
"""

from __future__ import annotations

import argparse
import datetime
import io
import os
import platform
import shutil
import struct
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import demo_files  # noqa: E402
import doctor  # noqa: E402

OLD_SITE_URL = "https://cyanidesayonara.github.io/path-of-leash-resistance-2/"
TEMPLATES_TPZ = "Godot_v4.7-stable_export_templates.tpz"
TEMPLATES_DIR_VERSION = "4.7.stable"
FORBIDDEN_PREFIXES = ("tools/", "tests/", "docs/", "addons/", "data/playtests/", "out/", "build/")
KEEP_IN_DEST = {".git", "CNAME"}


def templates_dir(system: str = "", env: dict[str, str] | None = None, home: Path | None = None) -> Path:
    """Where Godot 4.7 looks for its export templates on this OS."""
    system = system or platform.system()
    env = os.environ if env is None else env
    home = home or Path.home()
    if system == "Windows":
        base = Path(env.get("APPDATA") or (home / "AppData" / "Roaming")) / "Godot"
    elif system == "Darwin":
        base = home / "Library" / "Application Support" / "Godot"
    else:
        xdg = env.get("XDG_DATA_HOME")
        base = (Path(xdg) if xdg else home / ".local" / "share") / "godot"
    return base / "export_templates" / TEMPLATES_DIR_VERSION


def have_web_template(tdir: Path | None = None) -> bool:
    tdir = tdir or templates_dir()
    return (tdir / "web_nothreads_release.zip").is_file()


def install_web_templates(tdir: Path | None = None, get=doctor.fetch) -> Path:
    """Downloads the 4.7-stable export templates archive, checks its SHA-512
    against SHA512-SUMS.txt, and unpacks the web templates."""
    tdir = tdir or templates_dir()
    sums = get(f"{doctor.RELEASE}/SHA512-SUMS.txt").decode("utf-8")
    want = doctor.sums_line(sums, TEMPLATES_TPZ)
    print(f"downloading {TEMPLATES_TPZ} from the Godot 4.7 release...")
    data = get(f"{doctor.RELEASE}/{TEMPLATES_TPZ}")
    import hashlib

    got = hashlib.sha512(data).hexdigest()
    if got != want:
        raise ValueError(f"SHA-512 mismatch for {TEMPLATES_TPZ}: {got[:16]}... != {want[:16]}...")
    tdir.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        for entry in z.namelist():
            name = Path(entry).name
            if not name or not (name == "version.txt" or name.startswith("web_")):
                continue
            part = tdir / (name + ".part")
            part.write_bytes(z.read(entry))
            os.replace(part, tdir / name)
    if not have_web_template(tdir):
        raise RuntimeError(f"{TEMPLATES_TPZ} did not contain web_nothreads_release.zip")
    return tdir


def safe_dest(dest: Path, root: Path = ROOT) -> Path:
    """Refuses a destination that would overwrite the game repository itself."""
    resolved = dest.resolve()
    root_resolved = root.resolve()
    if resolved == root_resolved or root_resolved in resolved.parents:
        allowed = (root_resolved / "out", root_resolved / "build")
        if not any(resolved == a or a in resolved.parents for a in allowed):
            raise ValueError(f"refusing to stage into {dest}: pick a folder outside the repo (or under out/)")
    return resolved


def pck_paths(data: bytes) -> list[str]:
    """Reads every packed file path from a Godot 4 PCK (format v2..v4)."""
    if len(data) < 40 or data[:4] != b"GDPC":
        raise ValueError("not a Godot PCK file")
    ver, _maj, _min, _pat, _flags, _base = struct.unpack_from("<IIIIIQ", data, 4)
    if ver >= 3:
        off = struct.unpack_from("<Q", data, 32)[0]
    elif ver == 2:
        off = 4 + 4 * 5 + 8 + 16 * 4
    else:
        raise ValueError(f"unsupported Godot PCK format version {ver}")
    (count,) = struct.unpack_from("<I", data, off)
    off += 4
    out: list[str] = []
    for _ in range(count):
        (plen,) = struct.unpack_from("<I", data, off)
        off += 4
        raw = data[off : off + plen].rstrip(b"\x00").decode("utf-8")
        out.append(raw.removeprefix("res://"))
        off += plen + 8 + 8 + 16 + 4
    return out


def audit_pck(data: bytes, excluded: set[str] | None = None, root: Path = ROOT) -> list[str]:
    """Problems found in an exported demo PCK; empty when safe to publish."""
    excluded = set(demo_files.left_out(root)) if excluded is None else excluded
    paths = pck_paths(data)
    problems: list[str] = []
    gd = [p for p in paths if p.endswith(".gd")]
    gdc = [p for p in paths if p.endswith(".gdc")]
    if gd:
        problems.append(f"raw .gd source in pack ({len(gd)} files, e.g. {gd[0]})")
    if not gdc:
        problems.append("no compiled .gdc scripts in pack")
    leaked = sorted(p for p in paths if p in excluded)
    if leaked:
        problems.append(f"non-demo barri files in pack ({len(leaked)}, e.g. {leaked[0]})")
    internal = sorted(p for p in paths if p.startswith(FORBIDDEN_PREFIXES))
    if internal:
        problems.append(f"internal files in pack ({len(internal)}, e.g. {internal[0]})")
    for must in ("data/missions/first_walk.json", "data/layouts/gracia_loop.json", "data/layouts/gotic.json",
                 "data/layouts/barceloneta.json"):
        if must not in paths:
            problems.append(f"missing demo file {must}")
    return problems


def audit_tree(dest: Path) -> list[str]:
    """Problems found in the staged site directory itself."""
    problems: list[str] = []
    for must in ("index.html", "style.css", "play.version", ".nojekyll"):
        if not (dest / must).is_file():
            problems.append(f"missing {must}")
    for f in sorted(dest.rglob("*")):
        if ".git" in f.parts or not f.is_file():
            continue
        rel = f.relative_to(dest).as_posix()
        if rel == ".gdignore" or f.suffix in {".gd", ".py", ".sh", ".uid", ".import"}:
            problems.append(f"source or project file in public site: {rel}")
    return problems


def build_label(root: Path = ROOT, today: str = "") -> str:
    version = (root / "site" / "play.version").read_text(encoding="utf-8").strip()
    proc = subprocess.run(["git", "-C", str(root), "rev-parse", "--short=7", "HEAD"],
                          capture_output=True, text=True, check=False)
    sha = proc.stdout.strip() if proc.returncode == 0 and proc.stdout.strip() else "unknown"
    day = today or datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d")
    return f"{version}, {sha}, {day}\n"


def stage_static(dest: Path, site_url: str = "", root: Path = ROOT) -> None:
    """Clears dest (keeping .git and CNAME) and copies site/ + .nojekyll."""
    dest = safe_dest(dest, root)
    dest.mkdir(parents=True, exist_ok=True)
    for child in list(dest.iterdir()):
        if child.name in KEEP_IN_DEST:
            continue
        if child.is_dir():
            shutil.rmtree(child)
        else:
            child.unlink()
    src = root / "site"
    for item in sorted(src.rglob("*")):
        rel = item.relative_to(src)
        if rel.parts[0] in {".gdignore", "play"}:
            continue
        target = dest / rel
        if item.is_dir():
            target.mkdir(parents=True, exist_ok=True)
        else:
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(item, target)
    if site_url:
        clean_url = site_url.rstrip("/") + "/"
        index = dest / "index.html"
        index.write_text(index.read_text(encoding="utf-8").replace(OLD_SITE_URL, clean_url),
                         encoding="utf-8", newline="\n")
    (dest / ".nojekyll").write_text("", encoding="utf-8", newline="\n")


def export_demo(dest: Path, godot_bin: str = "", root: Path = ROOT) -> None:
    """Exports 'Web (demo)' into <dest>/play/ and audits its PCK."""
    if not godot_bin:
        bash, _ = doctor.find_bash()
        godot_bin = doctor.find_godot(bash)
    if not godot_bin:
        raise RuntimeError("no Godot 4.7 binary found; run python tools/doctor.py --fix")
    play_dir = dest / "play"
    play_dir.mkdir(parents=True, exist_ok=True)
    label_path = root / "build_label.txt"
    had_label = label_path.read_bytes() if label_path.exists() else None
    try:
        label_path.write_text(build_label(root), encoding="utf-8", newline="\n")
        out_html = play_dir / "index.html"
        proc = subprocess.run(
            [godot_bin, "--headless", "--path", str(root), "--export-release", demo_files.PRESET, str(out_html)],
            capture_output=True, text=True, timeout=600,
        )
        pck = play_dir / "index.pck"
        wasm = play_dir / "index.wasm"
        if proc.returncode != 0 or not pck.is_file() or not wasm.is_file():
            tail = (proc.stdout + "\n" + proc.stderr).strip()[-1500:]
            raise RuntimeError(f"Web (demo) export failed:\n{tail}")
    finally:
        if had_label is None:
            label_path.unlink(missing_ok=True)
        else:
            label_path.write_bytes(had_label)
    problems = audit_pck(pck.read_bytes(), root=root)
    if problems:
        raise RuntimeError("refusing exported demo pack:\n  - " + "\n  - ".join(problems))


def stage(dest: Path, site_url: str = "", include_play: bool = True, godot_bin: str = "", root: Path = ROOT) -> int:
    """Stages the public site (and demo unless include_play is False). Returns total bytes."""
    stage_static(dest, site_url=site_url, root=root)
    if include_play:
        export_demo(dest, godot_bin=godot_bin, root=root)
    problems = audit_tree(dest)
    if problems:
        raise RuntimeError("staged site failed audit:\n  - " + "\n  - ".join(problems))
    return sum(f.stat().st_size for f in dest.rglob("*") if f.is_file() and ".git" not in f.parts)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("dest", type=Path, help="target folder (for example a clone of the public demo repo)")
    ap.add_argument("--url", default="", help="public site URL for og:image (e.g. https://user.github.io/repo/)")
    ap.add_argument("--no-play", action="store_true", help="stage the static page only, without exporting Web (demo)")
    ap.add_argument("--install-templates", action="store_true",
                    help="download and verify Godot 4.7 web export templates if missing")
    args = ap.parse_args(argv)
    if not args.no_play and not have_web_template():
        if not args.install_templates:
            print(f"missing Godot 4.7 web export template in {templates_dir()}", file=sys.stderr)
            print("run again with --install-templates (or --no-play to stage only the page)", file=sys.stderr)
            return 1
        install_web_templates()
    size = stage(args.dest, site_url=args.url, include_play=not args.no_play)
    what = "page only (--no-play)" if args.no_play else "page + 3-barri demo (/play/)"
    print(f"staged {what} into {args.dest} ({size / 1e6:.1f} MB); nothing pushed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
