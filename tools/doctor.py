"""Checks that this machine runs the tests the way CI does (backlog T5):
Python, the pinned packages in tools/requirements.txt, Godot 4.7 in godot/,
bash with timeout, git, gh signed in, and the project imported once.

    python tools/doctor.py          check and say what is missing
    python tools/doctor.py --fix    also install what it can

--fix installs the packages with pip, downloads Godot from the engine's
GitHub release into godot/ (checked against the release's SHA512-SUMS.txt)
and imports the project. Git Bash, git and gh are installed by hand: the
doctor prints how. Exit 1 while anything is still missing.
"""

from __future__ import annotations

import argparse
import hashlib
import io
import os
import platform
import re
import shutil
import subprocess
import sys
import urllib.request
import zipfile
from dataclasses import dataclass
from pathlib import Path
from typing import Callable

ROOT = Path(__file__).resolve().parent.parent
REQUIREMENTS = ROOT / "tools" / "requirements.txt"
PYTHON_MIN = (3, 10)
GODOT_VERSION = "4.7.stable"
RELEASE = "https://github.com/godotengine/godot/releases/download/4.7-stable"
# zip on the release -> the files it holds that godot/ needs
GODOT_ZIPS = {
    "Windows": ("Godot_v4.7-stable_win64.exe.zip",
                ["Godot_v4.7-stable_win64.exe", "Godot_v4.7-stable_win64_console.exe"]),
    "Linux": ("Godot_v4.7-stable_linux.x86_64.zip", ["Godot_v4.7-stable_linux.x86_64"]),
}
HINTS = {
    "bash": "install Git for Windows (git-scm.com), which brings Git Bash and its coreutils",
    "git": "install Git (git-scm.com)",
    "gh": "install the GitHub CLI (winget install GitHub.cli, or cli.github.com), then gh auth login",
}

Run = Callable[[list[str]], "tuple[int, str]"]


def run(cmd: list[str]) -> tuple[int, str]:
    """Exit code and output, or 127 when the program is not there."""
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace",
                             timeout=300)
    except (OSError, subprocess.TimeoutExpired) as e:
        return 127, str(e)
    return out.returncode, (out.stdout + out.stderr).strip()


@dataclass
class Check:
    name: str
    ok: bool
    detail: str
    fix: Callable[[], None] | None = None
    hint: str = ""
    # checks sharing a key share one fix (one pip run installs every package)
    key: str = ""


def pins(path: Path = REQUIREMENTS) -> dict[str, str]:
    """Package name (lower case) -> pinned version."""
    out = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.split("#", 1)[0].strip()
        if not line:
            continue
        m = re.fullmatch(r"([A-Za-z0-9_.-]+)==([\w.]+)", line)
        if not m:
            raise ValueError(f"{path.name}: '{line}' is not name==version")
        out[m.group(1).lower()] = m.group(2)
    return out


def installed(name: str) -> str:
    """The installed version of a package, or "" when it is not."""
    from importlib import metadata
    try:
        return metadata.version(name)
    except metadata.PackageNotFoundError:
        return ""


def godot_files(system: str = "") -> list[Path]:
    system = system or platform.system()
    if system not in GODOT_ZIPS:
        return []
    return [ROOT / "godot" / f for f in GODOT_ZIPS[system][1]]


def check_python(version: tuple[int, ...] = tuple(sys.version_info[:3])) -> Check:
    text = ".".join(str(v) for v in version)
    return Check("python", tuple(version[:2]) >= PYTHON_MIN, f"{text} (CI runs 3.12)",
                 hint=f"install Python {PYTHON_MIN[0]}.{PYTHON_MIN[1]} or newer")


def check_packages(want: dict[str, str], have: Callable[[str], str] = installed) -> list[Check]:
    out = []
    for name, version in want.items():
        got = have(name)
        detail = f"{got or 'not installed'}, pinned {version}"
        out.append(Check(name, got == version, detail, fix=pip_install, key="pip"))
    return out


def check_godot(files: list[Path], runner: Run = run) -> Check:
    if not files:
        return Check("godot", False, f"no Godot download for {platform.system()}",
                     hint="put Godot 4.7 in godot/ or set GODOT")
    if os.environ.get("GODOT"):
        files = [Path(os.environ["GODOT"])]
    missing = [f.name for f in files if not f.is_file()]
    if missing:
        return Check("godot", False, f"{', '.join(missing)} not in godot/", fix=install_godot, key="godot")
    code, text = runner([str(files[-1]), "--headless", "--version"])
    version = text.splitlines()[-1] if text else ""
    ok = code == 0 and version.startswith(GODOT_VERSION)
    return Check("godot", ok, version or f"does not run ({code})", fix=None if ok else install_godot,
                 key="godot")


def check_program(name: str, cmd: list[str], runner: Run = run) -> Check:
    code, text = runner(cmd)
    first = text.splitlines()[0] if text else ""
    return Check(name, code == 0, first if code == 0 else "not found", hint=HINTS.get(name, ""))


def find_bash(which: Callable[[str], str | None] = shutil.which) -> str:
    """The bash on PATH, as the user's shell finds it. Windows would start
    WSL's System32 stub for a bare "bash"; that one and the WindowsApps
    alias are not Git Bash."""
    found = which("bash") or ""
    low = found.lower().replace("\\", "/")
    if "/windows/system32/" in low or "/windowsapps/" in low:
        return ""
    return found


def check_bash(runner: Run = run, bash: str | None = None) -> Check:
    """bash and the coreutils timeout every test script wraps Godot in."""
    bash = find_bash() if bash is None else bash
    if not bash:
        return Check("bash", False, "not found (WSL's bash does not count)", hint=HINTS["bash"])
    code, text = runner([bash, "--version"])
    if code != 0:
        return Check("bash", False, "does not run", hint=HINTS["bash"])
    first = text.splitlines()[0] if text else ""
    code, _ = runner([bash, "-c", "command -v timeout"])
    if code != 0:
        return Check("bash", False, f"{first}, but no timeout command", hint=HINTS["bash"])
    return Check("bash", True, first)


def check_gh(runner: Run = run) -> Check:
    code, _ = runner(["gh", "--version"])
    if code != 0:
        return Check("gh", False, "not found (play.py and pull requests need it)", hint=HINTS["gh"])
    code, text = runner(["gh", "auth", "status"])
    return Check("gh", code == 0, "signed in" if code == 0 else "not signed in", hint="gh auth login")


def check_import(root: Path = ROOT) -> Check:
    ok = (root / ".godot" / "global_script_class_cache.cfg").is_file()
    return Check("import", ok, "class cache built" if ok else "the project was never imported",
                 fix=import_project, key="import")


def pip_install() -> None:
    subprocess.run([sys.executable, "-m", "pip", "install", "-r", str(REQUIREMENTS)], check=True)


def sums_line(sums: str, name: str) -> str:
    """The SHA-512 the release lists for `name`."""
    for line in sums.splitlines():
        bits = line.split()
        if len(bits) == 2 and bits[1].lstrip("*") == name:
            return bits[0].lower()
    raise ValueError(f"SHA512-SUMS.txt has no {name}")


def unpack_godot(data: bytes, want_sha: str, names: list[str], dest: Path) -> None:
    """Checks the download against the release's sum, then puts `names` in dest."""
    got = hashlib.sha512(data).hexdigest()
    if got != want_sha:
        raise ValueError(f"the download's SHA-512 is {got[:16]}..., the release says {want_sha[:16]}...")
    dest.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        by_name = {Path(n).name: n for n in z.namelist()}
        for name in names:
            if name not in by_name:
                raise ValueError(f"the zip has no {name}")
            target = dest / name
            target.write_bytes(z.read(by_name[name]))
            target.chmod(0o755)


def fetch(url: str) -> bytes:
    with urllib.request.urlopen(url, timeout=600) as r:
        return r.read()


def install_godot(system: str = "", get: Callable[[str], bytes] = fetch) -> None:
    """Downloads the release's zip for this system into godot/."""
    system = system or platform.system()
    zip_name, names = GODOT_ZIPS[system]
    print(f"     downloading {zip_name} from the Godot release")
    want = sums_line(get(f"{RELEASE}/SHA512-SUMS.txt").decode("utf-8"), zip_name)
    unpack_godot(get(f"{RELEASE}/{zip_name}"), want, names, ROOT / "godot")


def import_project() -> None:
    files = godot_files()
    if not files or not files[-1].is_file():
        return
    print("     importing the project (builds the class cache)")
    run([str(files[-1]), "--headless", "--path", str(ROOT), "--import"])


def checks() -> list[Check]:
    return [
        check_python(),
        *check_packages(pins()),
        check_godot(godot_files()),
        check_import(),
        check_bash(),
        check_program("git", ["git", "--version"]),
        check_gh(),
    ]


def fix(found: list[Check], say: Callable[[str], None] = print) -> None:
    """Runs each missing check's fix once per key, in check order (Godot
    before the import that needs it)."""
    done: set[str] = set()
    for c in found:
        if c.ok or c.fix is None or (c.key or c.name) in done:
            continue
        done.add(c.key or c.name)
        say(f"fix  {c.name}")
        try:
            c.fix()
        except (OSError, ValueError, subprocess.CalledProcessError) as e:
            say(f"     failed: {e}")


def report(found: list[Check]) -> str:
    rows = []
    for c in found:
        tag = "ok  " if c.ok else "MISS"
        rows.append(f"{tag} {c.name:10} {c.detail}")
        if not c.ok:
            how = "python tools/doctor.py --fix" if c.fix else c.hint
            if how:
                rows.append(f"     -> {how}")
    return "\n".join(rows)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--fix", action="store_true", help="install the packages and Godot, import the project")
    args = ap.parse_args(argv)
    found = checks()
    if args.fix:
        fix(found)
        found = checks()
    print(report(found))
    missing = [c.name for c in found if not c.ok]
    if missing:
        print(f"\nnot ready: {', '.join(missing)}")
        return 1
    print("\nready: bash tools/run_tests.sh runs here as it runs in CI")
    return 0


if __name__ == "__main__":
    sys.exit(main())
