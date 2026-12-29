"""Static checks: every rule in docs/ARCHITECTURE.md that a machine can hold.

    python tools/check.py            # all checks, nonzero exit on any failure
    python tools/check.py layers     # one check by name

Checks: format, lint (incl. max-file-lines), layers, writes (view/ and ui/
never assign through the sim), autoloads (no [autoload] singleton), coords,
control-yaw, emoji, scenes, map (docs/MAP.md is current), process (no doc
contradicts docs/PROCESS.md), determinism, uids (every script has its .uid).
Each check is a function returning a list of problems ("path:line: message"),
so tests/tools/test_check.py can plant a violation and see it caught.
"""

from __future__ import annotations

import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIP_DIRS = {".git", ".godot", "godot", "build", "out", "shots", "__pycache__", "addons"}
TEXT_SUFFIXES = {
    ".gd", ".md", ".py", ".sh", ".json", ".tscn", ".tres", ".cfg", ".godot", ".yml", ".txt",
    ".html", ".css", ".gdshader", ".gdshaderinc",
}

# Allowed imports point down: app -> ui, view, world -> sim -> data.
# A layer may reference its own classes and the layers listed here.
LAYERS = ("app", "ui", "view", "world", "sim", "tools", "tests")
ALLOWED = {
    "app": {"app", "ui", "view", "world", "sim"},
    "ui": {"ui", "sim"},
    "view": {"view", "world", "sim"},
    "world": {"world", "sim"},
    "sim": {"sim"},
    "tools": set(LAYERS),
    "tests": set(LAYERS),
}
# Engine names the sim must never touch: it is plain data and rules.
SIM_FORBIDDEN = re.compile(
    r"(?<![.\w])(Node|Node2D|Node3D|CanvasItem|Control|Input|InputMap|SceneTree|get_tree|"
    r"get_node|Engine\.get_|PhysicsServer3D|PhysicsDirectSpaceState3D|RenderingServer|"
    r"Time\.get_ticks|randf|randi|randf_range|randi_range|randomize)\b"
)
VECTOR_LITERAL = re.compile(r"Vector3\(\s*-?\d+(\.\d+)?\s*,\s*-?\d+(\.\d+)?\s*,\s*-?\d+(\.\d+)?\s*\)")
CAMERA_YAW = re.compile(r"\b(rig|overview)\.yaw\b|\.to_world\(")
ZERO_VECTOR = re.compile(r"Vector3\(\s*0(\.0+)?\s*,\s*0(\.0+)?\s*,\s*0(\.0+)?\s*\)")
# An assignment through the sim the view is reading (world or _world),
# not a read, a comparison, or storing the reference (_world = world).
SIM_ASSIGN = re.compile(
    r"(?<![\w.])_?world(?:\.\w+|\[[^\]]*\])+\s*"
    r"(?:\+=|-=|\*=|/=|%=|&=|\|=|\^=|<<=|>>=|:=|(?<![<>!=])=(?!=))"
)
SRGB_ENCODE = re.compile(r"1(\.0?)?\s*/\s*2\.[24]\b|\b0\.45(45)+\d*\b|\b0\.4166\d*\b")
EMOJI = re.compile(
    "[\U0001F300-\U0001FAFF\U00002600-\U000027BF\U0001F000-\U0001F2FF\U0001F900-\U0001F9FF]"
)


def files(root: Path, suffixes: set[str]) -> list[Path]:
    """Files under root with these suffixes, skipping SKIP_DIRS and any nested
    checkout (a folder with its own .git, such as a worktree in
    .claude/worktrees): another checkout's files are not this one's."""
    out = []
    for here, dirs, names in os.walk(root):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS and not (Path(here, d) / ".git").exists()]
        out.extend(Path(here, n) for n in names if Path(n).suffix in suffixes)
    return sorted(out)


def rel(root: Path, p: Path) -> str:
    return p.relative_to(root).as_posix()


def code_lines(p: Path) -> list[tuple[int, str]]:
    """Lines with comments and string contents blanked, so prose is not code."""
    out = []
    for i, line in enumerate(p.read_text(encoding="utf-8").splitlines(), 1):
        line = re.sub(r'"(\\.|[^"\\])*"', '""', line)
        line = line.split("#", 1)[0]
        out.append((i, line))
    return out


def check_format(root: Path) -> list[str]:
    gd = [str(p) for p in files(root, {".gd"})]
    if not gd:
        return []
    r = subprocess.run(
        [sys.executable, "-m", "gdtoolkit.formatter", "--check", *gd], capture_output=True, text=True
    )
    out = [f"format: {line}" for line in r.stdout.splitlines() + r.stderr.splitlines() if "would reformat" in line]
    if r.returncode != 0 and not out:
        msg = (r.stderr or r.stdout or f"exit {r.returncode}").strip().splitlines()[-1]
        return [f"format: {msg}"]
    return out


def check_lint(root: Path) -> list[str]:
    gd = [str(p) for p in files(root, {".gd"})]
    if not gd:
        return []
    r = subprocess.run(
        [sys.executable, "-m", "gdtoolkit.linter", *gd], capture_output=True, text=True, cwd=root
    )
    out = [line for line in (r.stdout + r.stderr).splitlines() if ": Error:" in line]
    if r.returncode != 0 and not out:
        msg = (r.stderr or r.stdout or f"exit {r.returncode}").strip().splitlines()[-1]
        return [f"lint: {msg}"]
    return out


def class_layers(root: Path) -> dict[str, str]:
    """class_name -> the layer (top folder) that declares it."""
    out = {}
    for p in files(root, {".gd"}):
        top = p.relative_to(root).parts[0]
        if top not in LAYERS:
            continue
        m = re.search(r"^class_name\s+(\w+)", p.read_text(encoding="utf-8"), re.M)
        if m:
            out[m.group(1)] = top
    return out


def check_layers(root: Path) -> list[str]:
    problems = []
    owners = class_layers(root)
    for p in files(root, {".gd"}):
        layer = p.relative_to(root).parts[0]
        if layer not in LAYERS:
            continue
        allowed = ALLOWED[layer]
        raws = p.read_text(encoding="utf-8").splitlines()
        for i, line in code_lines(p):
            for name in re.findall(r"\b[A-Z]\w+\b", line):
                owner = owners.get(name)
                if owner and owner not in allowed:
                    problems.append(f"{rel(root, p)}:{i}: {layer}/ may not use {name} from {owner}/")
            raw = raws[i - 1]
            if raw.lstrip().startswith("#"):
                raw = ""  # a comment may name any path
            for m in re.findall(r'res://(\w+)/', raw):
                if m in LAYERS and m not in allowed:
                    problems.append(f"{rel(root, p)}:{i}: {layer}/ may not load res://{m}/")
            if layer == "sim":
                m = SIM_FORBIDDEN.search(line)
                if m:
                    problems.append(f"{rel(root, p)}:{i}: sim/ may not use {m.group(0)} (plain data and rules only)")
    return problems


# The C library's transcendental functions round differently on Windows and
# Linux, so a replay drifts apart (docs/specs/determinism.md): the sim calls
# SimMath for them instead. Built-ins by name, engine methods after a dot.
SIM_LIBM = re.compile(
    r"(?<![\w.])(sin|cos|tan|asin|acos|atan|atan2|sinh|cosh|tanh|exp|log|pow|ease|lerp_angle|"
    r"angle_difference|rotate_toward|randfn|db_to_linear|linear_to_db)\s*\("
    r"|(?<!SimMath)\.(angle|angle_to|angle_to_point|rotated|from_angle|slerp|slerpni|"
    r"signed_angle_to|cubic_interpolate_angle|get_euler|from_euler)\s*\("
    r"|\b(Basis|Quaternion|Transform2D|Transform3D)\b"
    r"|\*\*"
)


def check_determinism(root: Path) -> list[str]:
    """sim/ calls SimMath, never the C library's trigonometry, exp, log or
    pow, directly or through an engine method that does. sim_math.gd is held
    to it too: a bare `atan2(` there is the engine's, not its own."""
    problems = []
    for p in files(root, {".gd"}):
        r = rel(root, p)
        if not r.startswith("sim/"):
            continue
        for i, line in code_lines(p):
            m = SIM_LIBM.search(re.sub(r"^\s*static func \w+\(", "", line))
            if m:
                problems.append(f"{r}:{i}: {m.group(0).rstrip('(')} differs by platform; use SimMath "
                                "(docs/specs/determinism.md)")
    return problems


def check_coords(root: Path) -> list[str]:
    """Positions live in data: no Vector3 literals in sim/ or world/ code
    outside const declarations. Mark a deliberate one with `# coord-ok`."""
    problems = []
    for layer in ("sim", "world"):
        base = root / layer
        if not base.exists():
            continue
        for p in files(base, {".gd"}):
            raw = p.read_text(encoding="utf-8").splitlines()
            for i, line in code_lines(p):
                if "coord-ok" in raw[i - 1] or re.match(r"\s*const\b", line):
                    continue
                for m in VECTOR_LITERAL.finditer(line):
                    if not ZERO_VECTOR.fullmatch(m.group(0)):
                        problems.append(f"{rel(root, p)}:{i}: coordinate literal {m.group(0)} (put it in data or a const)")
    return problems


def check_writes(root: Path) -> list[str]:
    """view/ and ui/ read the sim and never write it (ARCHITECTURE.md,
    Layers). An assignment through world or _world is the obvious case;
    a call that happens to mutate is not this check."""
    problems = []
    for layer in ("view", "ui"):
        base = root / layer
        if not base.is_dir():
            continue
        for p in files(base, {".gd"}):
            for i, line in code_lines(p):
                if SIM_ASSIGN.search(line):
                    problems.append(f"{rel(root, p)}:{i}: {layer}/ assigns through world "
                                    "(ARCHITECTURE.md: the view never writes to the sim)")
    return problems


def check_autoloads(root: Path) -> list[str]:
    """Rule 3: no singleton for the player. An [autoload] in project.godot
    is one (ARCHITECTURE.md)."""
    p = root / "project.godot"
    if not p.exists():
        return []
    return [
        f"project.godot:{i}: autoload (ARCHITECTURE.md rule 3: no singletons)"
        for i, line in enumerate(p.read_text(encoding="utf-8").splitlines(), 1)
        if line.strip() == "[autoload]"
    ]


def check_control_yaw(root: Path) -> list[str]:
    """Input turns by the camera as drawn, through `FollowCamera.steer`: app/
    and ui/ never read the rig's or the overview's yaw (the rig keeps turning
    under the overview) or call `ControlFrame.to_world` themselves
    (docs/specs/camera.md, Input)."""
    problems = []
    for layer in ("app", "ui"):
        base = root / layer
        if not base.exists():
            continue
        for p in files(base, {".gd"}):
            for i, line in code_lines(p):
                m = CAMERA_YAW.search(line)
                if m:
                    problems.append(f"{rel(root, p)}:{i}: {m.group(0).rstrip('(')} is not the drawn camera; "
                                    "steer input with camera.steer() (docs/specs/camera.md, Input)")
    return problems


def check_shader_colors(root: Path) -> list[str]:
    """No shader raises a color to 1 / 2.2: Godot hands a `source_color`
    uniform over in the renderer's own space, so encoding it again washes it
    out in the web build. The one conversion a shader needs is a hand-made
    sRGB color made linear when not `OUTPUT_IS_SRGB` (AGENTS.md).

    Baked light is not a color: the web renderer adds EMISSION already
    encoded, so a shader that adds its own light encodes it. Such a line
    names `OUTPUT_IS_SRGB` and ends in `// baked light`."""
    problems = []
    for p in files(root, {".gdshader", ".gdshaderinc"}):
        for i, line in enumerate(p.read_text(encoding="utf-8").splitlines(), 1):
            code, _, note = line.partition("//")
            baked = note.strip() == "baked light" and "OUTPUT_IS_SRGB" in code
            if SRGB_ENCODE.search(code) and not baked:
                problems.append(f"{rel(root, p)}:{i}: encodes a color to sRGB; a source_color uniform already "
                                "suits the renderer (AGENTS.md, Godot 3 traps)")
    return problems


def check_emoji(root: Path) -> list[str]:
    problems = []
    for p in files(root, TEXT_SUFFIXES):
        for i, line in enumerate(p.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            if EMOJI.search(line):
                problems.append(f"{rel(root, p)}:{i}: emoji (none anywhere, AGENTS.md)")
    return problems


def check_scenes(root: Path) -> list[str]:
    """A .tscn's ext_resources exist, its ids are unique, and every node's
    parent is a node declared before it."""
    problems = []
    for p in files(root, {".tscn"}):
        text = p.read_text(encoding="utf-8")
        ids = re.findall(r'^\[(?:ext|sub)_resource [^\]]*\bid="([^"]+)"', text, re.M)
        for dup in sorted({x for x in ids if ids.count(x) > 1}):
            problems.append(f"{rel(root, p)}: duplicate resource id {dup}")
        for path in re.findall(r'^\[ext_resource [^\]]*\bpath="res://([^"]+)"', text, re.M):
            if not (root / path).exists():
                problems.append(f"{rel(root, p)}: missing resource res://{path}")
        known: set[str] = set()
        for m in re.finditer(r'^\[node name="([^"]+)"([^\]]*)\]', text, re.M):
            name, attrs = m.group(1), m.group(2)
            pm = re.search(r'parent="([^"]+)"', attrs)
            if pm is None:
                known.add(".")
                continue
            parent = pm.group(1)
            if parent not in known:
                problems.append(f"{rel(root, p)}: node {name} has unknown parent {parent}")
            known.add(name if parent == "." else f"{parent}/{name}")
    return problems


def check_map(root: Path) -> list[str]:
    r = subprocess.run(
        [sys.executable, str(root / "tools" / "gen_map.py"), "--check"], capture_output=True, text=True
    )
    return [] if r.returncode == 0 else [r.stdout.strip() or "docs/MAP.md is stale"]


# Process numbers live in docs/PROCESS.md only. Each pattern finds a number
# another doc states; it must equal the value in PROCESS.md's table row.
PROCESS_RULES = [
    ("Open pull requests at once", re.compile(r"(\d+) (?:open )?pull requests (?:open )?at once", re.I)),
    ("Pull requests per day", re.compile(r"(\d+) pull requests (?:a|per) day", re.I)),
    ("File size cap", re.compile(r"(?:cap of|cap) (\d+) lines|(\d+)[- ]line (?:file )?cap", re.I)),
    ("CI minutes per pull request", re.compile(r"(\d+) (?:CI |runner[- ])minutes (?:a|per) pull request", re.I)),
    ("awaiting Santtu's acceptance", re.compile(r"WIP limit (?:of |is )?(?:about )?(\d+)", re.I)),
]


def process_values(root: Path) -> dict[str, str]:
    out = {}
    text = (root / "docs" / "PROCESS.md").read_text(encoding="utf-8")
    for line in text.splitlines():
        if line.startswith("|") and not line.startswith("|---"):
            cells = [c.strip() for c in line.strip("|").split("|")]
            if len(cells) == 2:
                m = re.search(r"\d+", cells[1])
                if m:
                    out[cells[0]] = m.group(0)
    return out


def check_process(root: Path) -> list[str]:
    problems = []
    if not (root / "docs" / "PROCESS.md").exists():
        return problems
    values = process_values(root)
    docs = [p for p in [root / "AGENTS.md", *sorted((root / "docs").rglob("*.md"))] if p.exists()]
    for p in docs:
        r = rel(root, p)
        # PROCESS.md itself (its retro log names old numbers) and dated research notes are history
        if r == "docs/PROCESS.md" or r.startswith("docs/research/") or r.startswith("docs/reference/"):
            continue
        for i, line in enumerate(p.read_text(encoding="utf-8").splitlines(), 1):
            for key, pattern in PROCESS_RULES:
                want = next((v for k, v in values.items() if key.lower() in k.lower()), None)
                for m in pattern.finditer(line):
                    got = next(g for g in m.groups() if g)
                    if want is not None and got != want:
                        problems.append(f"{r}:{i}: says {got} for '{key}', docs/PROCESS.md says {want}")
    lintrc = root / "gdlintrc"
    cap = values.get("File size cap (lines of GDScript)")
    if lintrc.exists() and cap:
        m = re.search(r"max-file-lines:\s*(\d+)", lintrc.read_text(encoding="utf-8"))
        if m and m.group(1) != cap:
            problems.append(f"gdlintrc: max-file-lines {m.group(1)}, docs/PROCESS.md says {cap}")
    keep = next((v for k, v in values.items() if k.lower().startswith("days ci keeps")), None)
    for wf in sorted((root / ".github" / "workflows").glob("*.yml")) if keep else []:
        for i, line in enumerate(wf.read_text(encoding="utf-8").splitlines(), 1):
            m = re.search(r"retention-days:\s*(\d+)", line)
            if m and m.group(1) != keep:
                problems.append(f"{rel(root, wf)}:{i}: retention-days {m.group(1)}, docs/PROCESS.md says {keep}")
    proof = root / "tools" / "proof_comment.py"
    m = re.search(r"^KEEP_DAYS = (\d+)", proof.read_text(encoding="utf-8"), re.M) if keep and proof.exists() else None
    if m and m.group(1) != keep:
        problems.append(f"tools/proof_comment.py: KEEP_DAYS {m.group(1)}, docs/PROCESS.md says {keep}")
    fast = next((v for k, v in values.items() if k.lower().startswith("seconds for the fast test tier")), None)
    runner = root / "tools" / "run_tests.sh"
    if runner.exists():
        m = re.search(r"^FAST_BUDGET=(\d+)", runner.read_text(encoding="utf-8"), re.M)
        if not m or not fast:
            problems.append("tools/run_tests.sh: FAST_BUDGET and docs/PROCESS.md's fast test tier row must both exist")
        elif m.group(1) != fast:
            problems.append(f"tools/run_tests.sh: FAST_BUDGET {m.group(1)}, docs/PROCESS.md says {fast}")
    return problems


USES_LOCAL = re.compile(r"^\s*(?:-\s*)?uses:\s*\./(\S+)")


def check_workflows(root: Path) -> list[str]:
    """Every local action a workflow uses exists and is not git-ignored: a
    `godot/` ignore once kept .github/actions/godot out of the repo."""
    problems = []
    for wf in sorted((root / ".github" / "workflows").glob("*.yml")):
        for i, line in enumerate(wf.read_text(encoding="utf-8").splitlines(), 1):
            m = USES_LOCAL.match(line)
            if not m:
                continue
            action = m.group(1).rstrip("/") + "/action.yml"
            where = f"{rel(root, wf)}:{i}"
            if not (root / action).exists():
                problems.append(f"{where}: uses ./{m.group(1)} but {action} does not exist")
            elif subprocess.run(["git", "-C", str(root), "check-ignore", "-q", action],
                                capture_output=True).returncode == 0:
                problems.append(f"{where}: {action} is git-ignored, so CI never gets it")
    # PR 7 was retargeted onto main, which is an `edited` event, and merged
    # without the suite ever running on it.
    ci = root / ".github" / "workflows" / "ci.yml"
    if ci.exists():
        m = re.search(r"^  pull_request:\n(?:    .*\n)*?    types: \[([^\]]*)\]", ci.read_text(encoding="utf-8"), re.M)
        if not m and "pull_request:" in ci.read_text(encoding="utf-8"):
            problems.append(".github/workflows/ci.yml: no one-line `types: [...]` under pull_request; "
                            "write it that way so this check can see `edited`")
        elif m and "edited" not in [t.strip() for t in m.group(1).split(",")]:
            problems.append(".github/workflows/ci.yml: pull_request types lack `edited`, "
                            "so a pull request retargeted onto main never runs the suite")
    return problems


def check_goldens(root: Path) -> list[str]:
    """Golden replays (tests/goldens/README.md): every blessing has a reason,
    the pin is the one last blessed, and a changed pin, expectation or
    replay has a new blessing, against HEAD (an edit not yet committed) and
    the merge base with origin/main (one committed on this branch).
    tools/pr_check.py holds the same against every pull request's base."""
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import golden  # noqa: E402

    found = golden.audit_tree(root, golden.merge_base(root)) + golden.audit_tree(root, "HEAD")
    return list(dict.fromkeys(found))


def check_uids(root: Path) -> list[str]:
    """Every script has the .uid file Godot 4.7 makes for it: a script
    committed without one gets a new uid on every machine that imports it,
    and anything referring to it by uid breaks."""
    return [
        f"{rel(root, p)}: no {p.name}.uid (run godot --headless --path . --import and commit it)"
        for p in files(root, {".gd"})
        if not p.with_name(p.name + ".uid").exists()
    ]


def check_headless_mesh(root: Path) -> list[str]:
    """Tests run without a renderer, where a MultiMesh gives back the identity
    for every instance: a test that reads one passes whatever was placed."""
    return [
        f"{rel(root, p)}:{n}: get_instance_transform reads nothing without a renderer: MeshSpots.put and MeshSpots.at"
        for p in files(root, {".gd"})
        if rel(root, p).startswith("tests/")
        for n, line in code_lines(p)
        if "get_instance_transform(" in line
    ]


JOB_HEADER = re.compile(r"^  ([A-Za-z0-9_-]+):\s*(?:#.*)?$")
PRIVATE_OFF = re.compile(
    r"github\.event\.repository\.private\s*!=\s*true|!\s*github\.event\.repository\.private\b"
)
HOME_PATH = re.compile(r"(?:[A-Za-z]:[/\\]Users[/\\]|(?<![\w./])/(?:Users|home)/)([A-Za-z0-9._-]{3,})[/\\]")
HOME_OK = {"runner", "public", "default"}
STEAM_ID_RE = re.compile(
    r"steamcommunity\.com/(?:id|profiles)/\S+"
    r"|partner\.steamgames\.com/(?:apps|pub|partner)\S*\d"
    r"|\b7656119\d{10}\b"
    r"|\bSTEAM_[0-5]:[01]:\d+\b"
    r"|\[U:1:\d+\]"
    r"|(?i:\bsteam\s+account\s*(?:is|:)\s*[A-Za-z0-9_.-]+)"
)
RESIDENCE = re.compile(r"(?i)\b(?:santtu|the author|the developer|i)\s+(?:live|lives|reside|resides)\s+(?:in|at|near)\b")


def _workflow_jobs(text: str) -> dict[str, tuple[int, str, list[str]]]:
    """job_id -> (line, job-level if expression, needed job ids)."""
    jobs: dict[str, tuple[int, str, list[str]]] = {}
    in_jobs = False
    cur = ""
    cur_line = 0
    cur_if = ""
    cur_needs: list[str] = []
    in_steps = False
    in_needs_list = False

    def flush() -> None:
        if cur:
            jobs[cur] = (cur_line, cur_if, list(cur_needs))

    for i, raw in enumerate(text.splitlines(), 1):
        stripped = raw.strip()
        if not stripped or stripped.startswith("#"):
            continue
        if not raw.startswith(" "):
            if in_jobs:
                flush()
                cur = ""
            in_jobs = stripped.startswith("jobs:")
            continue
        if not in_jobs:
            continue
        m = JOB_HEADER.match(raw)
        if m:
            flush()
            cur, cur_line, cur_if, cur_needs = m.group(1), i, "", []
            in_steps = in_needs_list = False
            continue
        if not cur or in_steps:
            continue
        if re.match(r"^    steps:\s*(?:#.*)?$", raw):
            in_steps = True
            in_needs_list = False
            continue
        if in_needs_list:
            nm = re.match(r"^      -\s*([A-Za-z0-9_-]+)\s*(?:#.*)?$", raw)
            if nm:
                cur_needs.append(nm.group(1))
                continue
            in_needs_list = False
        im = re.match(r"^    if:\s*(.+?)\s*$", raw)
        if im:
            cur_if = im.group(1)
            continue
        nm_inline = re.match(r"^    needs:\s*\[([^\]]*)\]", raw)
        if nm_inline:
            cur_needs.extend(n.strip() for n in nm_inline.group(1).split(",") if n.strip())
            continue
        nm_one = re.match(r"^    needs:\s*([A-Za-z0-9_-]+)\s*(?:#.*)?$", raw)
        if nm_one:
            cur_needs.append(nm_one.group(1))
            continue
        if re.match(r"^    needs:\s*(?:#.*)?$", raw):
            in_needs_list = True
    if in_jobs:
        flush()
    return jobs


def check_private_ci(root: Path) -> list[str]:
    """Every workflow job turns itself off when the repository is private, so a
    private repo spends zero Actions minutes (docs/PROCESS.md, When it is private)."""
    problems: list[str] = []
    wf_dir = root / ".github" / "workflows"
    if not wf_dir.is_dir():
        return problems
    for wf in sorted(wf_dir.glob("*.yml")):
        jobs = _workflow_jobs(wf.read_text(encoding="utf-8"))
        guarded: set[str] = {name for name, (_, cond, _) in jobs.items() if PRIVATE_OFF.search(cond)}
        changed = True
        while changed:
            changed = False
            for name, (_, cond, needs) in jobs.items():
                if name in guarded or not needs:
                    continue
                guarded_needs = [n for n in needs if n in guarded]
                if not guarded_needs:
                    continue
                unconditional = "always()" in cond or "!cancelled()" in cond
                ties_to_guarded = any(
                    f"needs.{n}.result == 'success'" in cond
                    or f'needs.{n}.result == "success"' in cond
                    or f"needs.{n}.outputs." in cond
                    for n in guarded_needs
                )
                if not cond or not unconditional or ties_to_guarded:
                    guarded.add(name)
                    changed = True
        for name, (line, _, _) in jobs.items():
            if name not in guarded:
                problems.append(
                    f"{rel(root, wf)}:{line}: job '{name}' would run when the repository is private "
                    "(docs/PROCESS.md, When it is private)"
                )
    return problems


def check_privacy(root: Path) -> list[str]:
    """Nothing in the repository names a user's home path, where Santtu lives,
    or a Steam account (docs/PROCESS.md, When it is private; docs/LESSONS.md)."""
    problems: list[str] = []
    for p in files(root, TEXT_SUFFIXES):
        r = rel(root, p)
        for i, line in enumerate(p.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            hm = HOME_PATH.search(line)
            if hm and hm.group(1).lower() not in HOME_OK:
                problems.append(f"{r}:{i}: local home path '{hm.group(0)}' (strip personal machine paths)")
            if STEAM_ID_RE.search(line):
                problems.append(f"{r}:{i}: Steam account or profile identifier (never mention a Steam account)")
            if RESIDENCE.search(line):
                problems.append(f"{r}:{i}: personal residence statement (never say where Santtu lives)")
    return problems


CHECKS = {
    "format": check_format,
    "lint": check_lint,
    "layers": check_layers,
    "writes": check_writes,
    "autoloads": check_autoloads,
    "coords": check_coords,
    "control-yaw": check_control_yaw,
    "shader-colors": check_shader_colors,
    "headless-mesh": check_headless_mesh,
    "emoji": check_emoji,
    "scenes": check_scenes,
    "map": check_map,
    "process": check_process,
    "workflows": check_workflows,
    "private-ci": check_private_ci,
    "privacy": check_privacy,
    "goldens": check_goldens,
    "determinism": check_determinism,
    "uids": check_uids,
}


def run_one(name: str) -> list[str]:
    """A check that crashes fails as itself, so the others still report."""
    try:
        return CHECKS[name](ROOT)
    except Exception as e:  # noqa: BLE001
        return [f"{name}: crashed: {type(e).__name__}: {e}"]


def main(argv: list[str]) -> int:
    names = argv or list(CHECKS)
    failed = 0
    # format and lint wait on gdtoolkit processes, so the checks overlap;
    # results print in CHECKS order
    with ThreadPoolExecutor(max_workers=len(names)) as pool:
        results = list(pool.map(run_one, names))
    for name, problems in zip(names, results):
        print(f"{'ok  ' if not problems else 'FAIL'} {name}")
        for p in problems:
            print(f"     {p}")
        failed += bool(problems)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
