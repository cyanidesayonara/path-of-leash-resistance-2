"""Checks that this machine runs the tests the way CI does (backlog T5).
It looks through the bash `bash tools/run_tests.sh` runs in: Git Bash with
GNU timeout, the `python` that bash finds and the packages pinned in
tools/requirements.txt, the Godot 4.7 tools/godot.sh finds, the project
imported once, git, and gh signed in.

    python tools/doctor.py          check and say what is missing
    python tools/doctor.py --fix    also install what it can

--fix installs the packages into bash's python, downloads Godot from the
engine's GitHub release into godot/ (checked against the release's
SHA512-SUMS.txt) and imports the project. Git Bash, git and gh are
installed by hand: the doctor prints how. Exit 1 while anything is still
missing.
"""

from __future__ import annotations

import argparse
import functools
import hashlib
import io
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import time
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
FETCH_TRIES = 4  # a release download can fail for minutes at a time (.github/actions/godot)
FETCH_WAIT = 15  # s between tries
IMPORT_TIMEOUT = 900  # s: a first import of the project is slow
HINTS = {
    "bash": "install Git for Windows (git-scm.com), which brings Git Bash and its coreutils",
    "git": "install Git (git-scm.com)",
    "gh": "install the GitHub CLI (winget install GitHub.cli, or cli.github.com), then gh auth login",
}

Run = Callable[..., "tuple[int, str]"]


def run(cmd: list[str], timeout: int = 300) -> tuple[int, str]:
    """Exit code and output, run from the repository root; 127 when the
    program is not there or does not finish."""
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace",
                             timeout=timeout, cwd=ROOT)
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


def _stub(path: str) -> bool:
    """WSL's System32 bash and the WindowsApps alias: a bare "bash" from
    PowerShell or Python on Windows starts one of these, not Git Bash."""
    low = path.lower().replace("\\", "/")
    return "/windows/system32/" in low or "/windowsapps/" in low


def git_bash(which: Callable[[str], str | None] = shutil.which,
             env: dict[str, str] | None = None) -> str:
    """Git Bash where Git for Windows puts it: beside git, or in Program Files."""
    env = os.environ if env is None else env
    places = []
    git = which("git")
    if git:
        places.append(Path(git).resolve().parent.parent / "bin" / "bash.exe")
    for var in ("ProgramFiles", "ProgramW6432"):
        if env.get(var):
            places.append(Path(env[var]) / "Git" / "bin" / "bash.exe")
    return next((str(p) for p in places if p.is_file()), "")


def find_bash(which: Callable[[str], str | None] = shutil.which,
              env: dict[str, str] | None = None) -> tuple[str, bool]:
    """(the bash to look through, whether a bare `bash` here starts it).
    When `bash` here is WSL's, Git Bash is still used for the other checks."""
    found = which("bash") or ""
    if found and not _stub(found):
        return found, True
    return git_bash(which, env), False


def check_bash(bash: str, on_path: bool, runner: Run = run) -> Check:
    """Git Bash, and the GNU timeout every test script wraps Godot in
    (Windows' own timeout.exe takes other arguments)."""
    if not bash:
        return Check("bash", False, "no Git Bash (WSL's bash does not count)", hint=HINTS["bash"])
    code, text = runner([bash, "--version"])
    if code != 0:
        return Check("bash", False, f"{bash} does not run", hint=HINTS["bash"])
    first = text.splitlines()[0] if text else ""
    code, text = runner([bash, "-c", "timeout --version"])
    if code != 0 or "GNU coreutils" not in text:
        return Check("bash", False, f"{first}, but no GNU timeout", hint=HINTS["bash"])
    if not on_path:
        return Check("bash", False, f"Git Bash is at {bash}, but `bash` here is WSL's",
                     hint="run the tests from Git Bash, or put Git's bin before System32 on PATH")
    return Check("bash", True, first)


def bash_python(bash: str, runner: Run = run) -> str:
    """The interpreter bash runs for `python`, as run_tests.sh calls it, or
    this one when there is no bash to ask."""
    if not bash:
        return sys.executable
    code, text = runner([bash, "-c", "python -c 'import sys; print(sys.executable)'"])
    lines = text.splitlines()
    return lines[-1].strip() if code == 0 and lines else ""


def check_python(py: str, runner: Run = run) -> Check:
    if not py:
        return Check("python", False, "bash finds no python", hint=f"install Python {PYTHON_MIN[0]}.{PYTHON_MIN[1]}+"
                     " and put it on PATH")
    code, text = runner([py, "-c", "import sys; print('%d.%d.%d' % sys.version_info[:3])"])
    version = text.splitlines()[-1] if code == 0 and text else ""
    try:
        ok = tuple(int(v) for v in version.split(".")[:2]) >= PYTHON_MIN
    except ValueError:
        ok = False
    where = "" if os.path.normcase(py) == os.path.normcase(sys.executable) else f", bash's {py}"
    return Check("python", ok, f"{version or 'does not run'} (CI runs 3.12{where})",
                 hint=f"install Python {PYTHON_MIN[0]}.{PYTHON_MIN[1]} or newer")


def versions(py: str, names: list[str], runner: Run = run) -> dict[str, str]:
    """Installed version per package in that interpreter, "" when absent."""
    script = ("import json, sys\nfrom importlib import metadata\nout = {}\n"
              "for n in sys.argv[1:]:\n"
              "    try: out[n] = metadata.version(n)\n"
              "    except metadata.PackageNotFoundError: out[n] = ''\n"
              "print(json.dumps(out))")
    code, text = runner([py, "-c", script, *names])
    try:
        return json.loads(text.splitlines()[-1]) if code == 0 and text else {}
    except ValueError:
        return {}


def check_packages(want: dict[str, str], have: dict[str, str], py: str) -> list[Check]:
    out = []
    for name, version in want.items():
        got = have.get(name, "")
        detail = f"{got or 'not installed'}, pinned {version}"
        out.append(Check(name, got == version, detail, fix=functools.partial(pip_install, py), key="pip"))
    return out


def find_godot(bash: str, runner: Run = run, env: dict[str, str] | None = None) -> str:
    """The Godot tools/godot.sh picks ($GODOT, godot/, the root binary CI
    uses), as a path that runs from here; "" when it finds none."""
    env = os.environ if env is None else env
    if bash:
        code, text = runner([bash, "tools/godot.sh"])
        lines = text.splitlines()
        if code != 0 or not lines:
            return ""
        name = lines[-1].strip()
    elif env.get("GODOT"):
        name = env["GODOT"]
    else:
        name = next((str(p) for p in godot_files() if p.is_file()), "")
    if not name:
        return ""
    if (ROOT / name).is_file():
        return str(ROOT / name)
    return shutil.which(name) or name


def check_godot(godot: str, runner: Run = run, env: dict[str, str] | None = None) -> Check:
    env = os.environ if env is None else env
    set_by_env = bool(env.get("GODOT"))
    if not godot:
        return Check("godot", False, "no Godot 4.7 where tools/godot.sh looks", fix=install_godot, key="godot")
    code, text = runner([godot, "--headless", "--version"])
    version = text.splitlines()[-1] if text else ""
    if code == 0 and version.startswith(GODOT_VERSION):
        return Check("godot", True, version)
    detail = f"{godot} reports {version or f'nothing ({code})'}"
    if set_by_env:
        return Check("godot", False, f"GODOT points to {godot}, which reports {version or 'nothing'}",
                     hint="fix or unset GODOT")
    return Check("godot", False, detail, fix=install_godot, key="godot")


def check_import(godot: str, root: Path = ROOT) -> Check:
    ok = (root / ".godot" / "global_script_class_cache.cfg").is_file()
    fix = functools.partial(import_project, godot) if godot else None
    return Check("import", ok, "class cache built" if ok else "the project was never imported", fix=fix,
                 key="import", hint="" if godot else "needs Godot first")


def check_program(name: str, cmd: list[str], runner: Run = run) -> Check:
    code, text = runner(cmd)
    first = text.splitlines()[0] if text else ""
    return Check(name, code == 0, first if code == 0 else "not found", hint=HINTS.get(name, ""))


def check_gh(runner: Run = run) -> Check:
    code, _ = runner(["gh", "--version"])
    if code != 0:
        return Check("gh", False, "not found (play.py and pull requests need it)", hint=HINTS["gh"])
    code, _ = runner(["gh", "auth", "status"])
    return Check("gh", code == 0, "signed in" if code == 0 else "not signed in", hint="gh auth login")


def pip_install(py: str) -> None:
    subprocess.run([py, "-m", "pip", "install", "-r", str(REQUIREMENTS)], check=True)


def sums_line(sums: str, name: str) -> str:
    """The SHA-512 the release lists for `name`."""
    for line in sums.splitlines():
        bits = line.split()
        if len(bits) == 2 and bits[1].lstrip("*") == name:
            return bits[0].lower()
    raise ValueError(f"SHA512-SUMS.txt has no {name}")


def unpack_godot(data: bytes, want_sha: str, names: list[str], dest: Path) -> None:
    """Checks the download against the release's sum, then puts `names` in
    dest: each written beside its target first and moved in only once all
    are written, so a failure never leaves a half-written Godot."""
    got = hashlib.sha512(data).hexdigest()
    if got != want_sha:
        raise ValueError(f"the download's SHA-512 is {got[:16]}..., the release says {want_sha[:16]}...")
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        by_name = {Path(n).name: n for n in z.namelist()}
        missing = [n for n in names if n not in by_name]
        if missing:
            raise ValueError(f"the zip has no {', '.join(missing)}")
        dest.mkdir(parents=True, exist_ok=True)
        parts = []
        try:
            for name in names:
                part = dest / (name + ".part")
                part.write_bytes(z.read(by_name[name]))
                part.chmod(0o755)
                parts.append(part)
            for part in parts:
                os.replace(part, dest / part.name[:-len(".part")])
        finally:
            for part in parts:
                part.unlink(missing_ok=True)


def fetch(url: str, tries: int = FETCH_TRIES, wait: float = FETCH_WAIT) -> bytes:
    for attempt in range(1, tries + 1):
        try:
            with urllib.request.urlopen(url, timeout=600) as r:
                return r.read()
        except Exception:
            if attempt == tries:
                raise
            time.sleep(wait)
    raise AssertionError("unreachable")


def install_godot(system: str = "", get: Callable[[str], bytes] = fetch, dest: Path = ROOT / "godot") -> None:
    """Downloads the release's zip for this system into godot/."""
    system = system or platform.system()
    if system not in GODOT_ZIPS:
        raise ValueError(f"no Godot download for {system}: put Godot 4.7 in godot/ or set GODOT")
    zip_name, names = GODOT_ZIPS[system]
    print(f"     downloading {zip_name} from the Godot release")
    want = sums_line(get(f"{RELEASE}/SHA512-SUMS.txt").decode("utf-8"), zip_name)
    unpack_godot(get(f"{RELEASE}/{zip_name}"), want, names, dest)


def godot_files(system: str = "") -> list[Path]:
    system = system or platform.system()
    if system not in GODOT_ZIPS:
        return []
    return [ROOT / "godot" / f for f in GODOT_ZIPS[system][1]]


def import_project(godot: str, runner: Run = run) -> None:
    print("     importing the project (builds the class cache)")
    code, text = runner([godot, "--headless", "--path", str(ROOT), "--import"], timeout=IMPORT_TIMEOUT)
    if code != 0:
        raise RuntimeError(f"the import ended with {code}: {text[-500:]}")


def checks() -> list[Check]:
    bash, on_path = find_bash()
    py = bash_python(bash)
    godot = find_godot(bash)
    want = pins()
    return [
        check_bash(bash, on_path),
        check_python(py),
        *check_packages(want, versions(py, list(want)) if py else {}, py),
        check_godot(godot),
        check_import(godot),
        check_program("git", ["git", "--version"]),
        check_gh(),
    ]


def fix(found: list[Check], say: Callable[[str], None] = print) -> None:
    """Runs each missing check's fix once per key, in check order (Godot
    before the import that needs it). A fix that fails is reported and the
    rest still run."""
    done: set[str] = set()
    for c in found:
        if c.ok or c.fix is None or (c.key or c.name) in done:
            continue
        done.add(c.key or c.name)
        say(f"fix  {c.name}")
        try:
            c.fix()
        except Exception as e:  # noqa: BLE001  every failure is reported, none stops the rest
            say(f"     failed: {type(e).__name__}: {e}")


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
        # a fresh Godot is only found, and only imports, on a second look
        found = checks()
        fix([c for c in found if c.key == "import"])
        found = checks()
    print(report(found))
    missing = [c.name for c in found if not c.ok]
    if missing:
        print(f"\nnot ready: {', '.join(missing)}")
        return 1
    print("\nready: bash tools/run_tests.sh runs here with CI's pins and Godot")
    return 0


if __name__ == "__main__":
    sys.exit(main())
