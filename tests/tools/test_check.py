"""Each check in tools/check.py catches a planted violation and passes a
clean tree. Run: python -m unittest discover -s tests/tools"""

import io
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import check  # noqa: E402


class CheckTest(unittest.TestCase):
    def tree(self, files: dict[str, str]) -> Path:
        d = Path(tempfile.mkdtemp())
        for name, text in files.items():
            p = d / name
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(text, encoding="utf-8")
        return d

    PROCESS = (
        "| Rule | Value |\n|---|---|\n"
        "| Player-facing changes awaiting Santtu's acceptance | about 8 |\n"
        "| Open pull requests at once | 2 |\n"
        "| File size cap (lines of GDScript) | 600 |\n"
        "| Days CI keeps a pull request's build and proof | 14 |\n"
        "| Seconds for the fast test tier (run_tests.sh --fast) | 30 |\n"
    )

    def test_process_catches_the_fast_tier_budget_drifting(self):
        root = self.tree({"docs/PROCESS.md": self.PROCESS, "tools/run_tests.sh": "FAST=0\nFAST_BUDGET=45\n"})
        problems = check.check_process(root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("FAST_BUDGET 45", problems[0])
        root = self.tree({"docs/PROCESS.md": self.PROCESS, "tools/run_tests.sh": "FAST_BUDGET=30\n"})
        self.assertEqual(check.check_process(root), [])

    def test_process_catches_either_side_of_the_fast_budget_missing(self):
        root = self.tree({"docs/PROCESS.md": self.PROCESS, "tools/run_tests.sh": "BUDGET=30\n"})
        self.assertTrue(any("must both exist" in p for p in check.check_process(root)))
        no_row = self.PROCESS.replace("| Seconds for the fast test tier (run_tests.sh --fast) | 30 |\n", "")
        root = self.tree({"docs/PROCESS.md": no_row, "tools/run_tests.sh": "FAST_BUDGET=30\n"})
        self.assertTrue(any("must both exist" in p for p in check.check_process(root)))

    def test_uids_catch_a_script_without_its_uid(self):
        root = self.tree({
            "sim/a.gd": "extends RefCounted\n", "sim/a.gd.uid": "uid://abc\n",
            "tests/unit/test_b.gd": "extends RefCounted\n",
        })
        problems = check.check_uids(root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("tests/unit/test_b.gd: no test_b.gd.uid", problems[0])

    def test_headless_mesh_catches_a_test_that_reads_nothing(self):
        root = self.tree({
            "tests/unit/test_a.gd": "var a := mm.get_instance_transform(0)\n# get_instance_transform(0)\n",
            "tests/unit/test_b.gd": "var a := MeshSpots.at(mm, 0)\n",
            "view/c.gd": "var a := mm.get_instance_transform(0)\n",
        })
        problems = check.check_headless_mesh(root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("tests/unit/test_a.gd:1:", problems[0])

    def test_a_crashing_check_fails_as_itself_and_the_others_still_report(self):
        def boom(_root: Path) -> list[str]:
            raise RuntimeError("no origin/main")
        with mock.patch.dict(check.CHECKS, {"goldens": boom, "emoji": lambda _r: []}):
            out = io.StringIO()
            with redirect_stdout(out):
                code = check.main(["emoji", "goldens"])
        self.assertEqual(code, 1)
        self.assertIn("ok   emoji", out.getvalue())
        self.assertIn("goldens: crashed: RuntimeError: no origin/main", out.getvalue())

    def test_process_catches_a_workflow_keeping_builds_too_long(self):
        root = self.tree({
            "docs/PROCESS.md": self.PROCESS,
            ".github/workflows/ci.yml": "      retention-days: 14\n      retention-days: 30\n",
        })
        problems = check.check_process(root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("ci.yml:2", problems[0])

    def test_process_catches_the_proof_comment_naming_other_days(self):
        root = self.tree({
            "docs/PROCESS.md": self.PROCESS,
            "tools/proof_comment.py": "KEEP_DAYS = 30  # days\n",
        })
        problems = check.check_process(root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("KEEP_DAYS 30", problems[0])

    def test_process_catches_a_contradicting_doc(self):
        root = self.tree({
            "docs/PROCESS.md": self.PROCESS,
            "docs/ROADMAP.md": "We keep a WIP limit of 4 and 3 open pull requests at once.\n",
            "gdlintrc": "max-file-lines: 800\n",
        })
        problems = check.check_process(root)
        self.assertTrue(any("says 4" in p for p in problems), problems)
        self.assertTrue(any("says 3" in p for p in problems), problems)
        self.assertTrue(any("gdlintrc" in p for p in problems), problems)

    def test_process_passes_agreeing_docs_and_ignores_research(self):
        root = self.tree({
            "docs/PROCESS.md": self.PROCESS,
            "docs/ROADMAP.md": "A WIP limit of about 8; a hard cap of 600 lines.\n",
            "docs/research/old.md": "Back then the WIP limit was 5.\n",
            "gdlintrc": "max-file-lines: 600\n",
        })
        self.assertEqual(check.check_process(root), [])

    def test_workflows_catch_a_missing_or_ignored_local_action(self):
        import subprocess
        wf = "jobs:\n  a:\n    steps:\n      - uses: ./.github/actions/godot\n      - uses: ./.github/actions/gone\n"
        root = self.tree({
            ".github/workflows/ci.yml": wf,
            ".github/actions/godot/action.yml": "name: g\n",
            ".gitignore": "godot/\n",
        })
        subprocess.run(["git", "init", "-q", str(root)], check=True)
        problems = check.check_workflows(root)
        self.assertEqual(len(problems), 2, problems)
        self.assertTrue(any("git-ignored" in p for p in problems), problems)
        self.assertTrue(any("gone/action.yml does not exist" in p for p in problems), problems)
        (root / ".gitignore").write_text("/godot/\n", encoding="utf-8")
        self.assertEqual(len(check.check_workflows(root)), 1)

    def test_determinism_catches_the_c_librarys_maths_in_sim(self):
        bad = """var a := sin(t)
var b := v.angle_to(w)
var c := exp(-k)
var d := u.rotated(0.1)
var e := Basis()
var f := atan2(y, x)
var g := x ** 1.5
var h := u.angle_to_point(w)
var i := db_to_linear(v)
var j := linear_to_db(v)
var k := sin (t)
"""
        good = """var a := SimMath.sin(t)
var b := SimMath.angle_to(v, w)
var c := v.length()
# sin(x) in a comment
var s := "cos(x)"
var g := is_sin(t)
"""
        own = """static func atan2(y: float, x: float) -> float:
\treturn _atan(y / x)
static func angle(v: Vector2) -> float: return atan2(v.y, v.x)
static func rotated(v: Vector2, a: float) -> Vector2: return v * SimMath.cos(a)
"""
        root = self.tree({"sim/bad.gd": bad, "sim/good.gd": good, "sim/sim_math.gd": own,
                          "view/look.gd": "var a := sin(t)"})
        problems = check.check_determinism(root)
        self.assertEqual(len(problems), 12, problems)
        self.assertEqual([p for p in problems if not p.startswith("sim/bad.gd")],
                         [p for p in problems if p.startswith("sim/sim_math.gd:3:")], problems)

    def test_goldens_catch_a_pin_not_last_blessed(self):
        import json
        pin = {"platform": "Windows", "hashes": {"600": "a", "720": "b"}, "numbers": [{"whirls": 0}]}
        bless = {"date": "2026-12-08", "commit": "x", "platform": "Windows", "reason": "added", "final": "b"}
        doc = {"replay": "g.plr2", "sha256": "s", "expect": ["whirls == 0"], "pin": pin, "blessings": [bless]}
        root = self.tree({"tests/goldens/g.json": json.dumps(doc)})
        self.assertEqual(check.check_goldens(root), [])
        pin["hashes"]["720"] = "c"
        (root / "tests/goldens/g.json").write_text(json.dumps(doc), encoding="utf-8")
        problems = check.check_goldens(root)
        self.assertTrue(any("not the one last blessed" in p for p in problems), problems)

    def test_workflows_catch_a_retarget_that_runs_nothing(self):
        on = "on:\n  pull_request:\n    branches: [main]\n    types: [opened, synchronize%s]\n"
        root = self.tree({".github/workflows/ci.yml": on % ""})
        problems = check.check_workflows(root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("retargeted", problems[0])
        (root / ".github/workflows/ci.yml").write_text(on % ", edited", encoding="utf-8")
        self.assertEqual(check.check_workflows(root), [])
        block = "on:\n  pull_request:\n    types:\n      - opened\n      - edited\n"
        (root / ".github/workflows/ci.yml").write_text(block, encoding="utf-8")
        self.assertEqual(len(check.check_workflows(root)), 1, "a list it cannot read is not a pass")

    def test_layers_catch_sim_using_a_view_class(self):
        root = self.tree({
            "view/painter.gd": "class_name Painter\nextends RefCounted\n",
            "sim/rope.gd": "class_name Rope\nextends RefCounted\nvar p := Painter.new()\n",
        })
        problems = check.check_layers(root)
        self.assertTrue(any("sim/ may not use Painter" in p for p in problems), problems)

    def test_layers_catch_sim_touching_the_engine(self):
        root = self.tree({"sim/rope.gd": "extends RefCounted\nfunc f() -> void:\n\tvar x := Input.is_action_pressed(\"a\")\n"})
        self.assertTrue(any("may not use Input" in p for p in check.check_layers(root)))

    def test_layers_catch_global_rng_in_sim(self):
        root = self.tree({"sim/rope.gd": "extends RefCounted\nfunc f() -> float:\n\treturn randf()\n"})
        self.assertTrue(any("randf" in p for p in check.check_layers(root)))

    def test_writes_catch_an_assignment_into_the_sim(self):
        root = self.tree({
            "view/draw.gd": (
                "_world = world\n"
                "var x := world.dogs[0].position\n"
                "if world.dogs.size() == 1:\n"
                "\tpass\n"
                "world.dogs[0].position = Vector3.ZERO\n"
                "_world.ropes[i].rest += 1.0\n"
                "# world.x = 1\n"
                "var s := \"world.x = 1\"\n"
                "return frame.to_world(raw, y, dt)\n"
            ),
            "ui/menu.gd": "world.score = 1\n",
            "sim/rope.gd": "world.dogs[0].position = Vector3.ZERO\n",
        })
        problems = check.check_writes(root)
        self.assertEqual(len(problems), 3, problems)
        self.assertTrue(any("view/draw.gd:5" in p for p in problems), problems)
        self.assertTrue(any("view/draw.gd:6" in p for p in problems), problems)
        self.assertTrue(any("ui/menu.gd:1" in p for p in problems), problems)
        clean = self.tree({"view/draw.gd": "_world = world\nvar x := world.dogs[0].position\n"})
        self.assertEqual(check.check_writes(clean), [])

    def test_autoloads_catch_a_singleton(self):
        root = self.tree({"project.godot": "config_version=5\n\n[autoload]\nTestApi=\"*res://app/x.gd\"\n"})
        problems = check.check_autoloads(root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("project.godot:3", problems[0])
        clean = self.tree({"project.godot": "config_version=5\n\n[application]\nconfig/name=\"x\"\n"})
        self.assertEqual(check.check_autoloads(clean), [])
        noted = self.tree({"project.godot": "; not an autoload section\n"})
        self.assertEqual(check.check_autoloads(noted), [])

    def test_layers_allow_downward_use_and_ignore_comments(self):
        root = self.tree({
            "sim/rope.gd": "class_name Rope\nextends RefCounted\n# a Node in a comment is fine\n",
            "view/painter.gd": "extends Node3D\nvar r := Rope.new()\n",
        })
        self.assertEqual(check.check_layers(root), [])

    def test_coords_catch_a_literal_and_allow_consts_and_escapes(self):
        root = self.tree({"sim/a.gd": (
            "const HOME := Vector3(1, 0, 2)\n"
            "var a := Vector3(3.5, 0, 1)\n"
            "var b := Vector3(0, 0, 0)\n"
            "var c := Vector3(4, 0, 4)  # coord-ok\n"
        )})
        problems = check.check_coords(root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("a.gd:2", problems[0])

    def test_control_yaw_catches_input_turned_by_the_rig(self):
        root = self.tree({
            "app/bad.gd": ("var cam_yaw := camera.rig.yaw if camera != null else 0.0\n"
                           "var y := camera.overview.yaw\n"
                           "var m := frame.to_world(raw, y, dt)\n"),
            "ui/bad.gd": "var m := f.to_world(raw, camera.rig.yaw, dt)\n",
            "app/good.gd": ("var move := camera.steer(frame, raw, dt)\n"
                            "# not camera.rig.yaw\n"
                            "var s := \"rig.yaw\"\n"),
            "view/follow_camera.gd": "overview.toggle(rig.yaw)\nreturn frame.to_world(raw, y, dt)\n",
        })
        problems = check.check_control_yaw(root)
        self.assertEqual(len(problems), 4, problems)
        self.assertEqual(sorted(p.split(":")[0] for p in problems), ["app/bad.gd"] * 3 + ["ui/bad.gd"])

    def test_a_shader_that_encodes_a_color_again_is_caught(self):
        body = "if (OUTPUT_IS_SRGB) {\n\tcoat = pow(coat, vec3(%s));\n}\n"
        for power in ("1.0 / 2.2", "1.0/2.4", "0.4545"):
            root = self.tree({"view/shaders/a.gdshader": body % power})
            problems = check.check_shader_colors(root)
            self.assertEqual(len(problems), 1, (power, problems))
            self.assertIn("a.gdshader:2", problems[0])

    def test_a_shader_that_makes_a_color_linear_is_fine(self):
        root = self.tree({"view/shaders/a.gdshader": (
            "// not 1.0 / 2.2\nMETALLIC = 0.45;\nif (!OUTPUT_IS_SRGB) {\n\tcoat = pow(coat, vec3(2.2));\n}\n")})
        self.assertEqual(check.check_shader_colors(root), [])

    def test_only_baked_light_is_encoded_and_only_for_the_web(self):
        encode = "pow(light, vec3(1.0 / 2.2))"
        for line, bad in (
            (f"EMISSION = OUTPUT_IS_SRGB ? {encode} : light;  // baked light", 0),
            (f"EMISSION = OUTPUT_IS_SRGB ? {encode} : light;", 1),
            (f"EMISSION = {encode};  // baked light", 1),
        ):
            with self.subTest(line=line), tempfile.TemporaryDirectory() as tmp:
                root = Path(tmp)
                (root / "a.gdshader").write_text(line + "\n", encoding="utf-8")
                self.assertEqual(len(check.check_shader_colors(root)), bad)

    def test_emoji_caught(self):
        root = self.tree({"docs/a.md": "fine\nnot fine \U0001F436\n"})
        self.assertEqual(len(check.check_emoji(root)), 1)

    def test_a_nested_checkout_is_not_checked_but_the_rest_of_claude_is(self):
        # a worktree under .claude/worktrees is another checkout, often stale
        root = self.tree({
            ".claude/worktrees/old/.git": "gitdir: elsewhere\n",
            ".claude/worktrees/old/docs/a.md": "not fine \U0001F436\n",
            ".claude/skills/s.md": "not fine \U0001F436\n",
            "docs/b.md": "fine\n",
        })
        problems = check.check_emoji(root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn(".claude/skills/s.md", problems[0])

    def test_scenes_catch_missing_resource_duplicate_id_and_bad_parent(self):
        root = self.tree({"s.tscn": (
            '[gd_scene format=3]\n'
            '[ext_resource type="Script" path="res://nope.gd" id="1"]\n'
            '[ext_resource type="Script" path="res://s.tscn" id="1"]\n'
            '[node name="Root" type="Node"]\n'
            '[node name="A" type="Node" parent="."]\n'
            '[node name="B" type="Node" parent="Missing"]\n'
        )})
        problems = check.check_scenes(root)
        self.assertTrue(any("missing resource" in p for p in problems), problems)
        self.assertTrue(any("duplicate resource id" in p for p in problems), problems)
        self.assertTrue(any("unknown parent Missing" in p for p in problems), problems)
        self.assertFalse(any("node A" in p for p in problems), problems)

    def test_lint_catches_an_oversized_file(self):
        body = "extends RefCounted\n" + "".join(f"var v{i} := {i}\n" for i in range(650))
        root = self.tree({"sim/big.gd": body})
        (root / "gdlintrc").write_text((check.ROOT / "gdlintrc").read_text(encoding="utf-8"), encoding="utf-8")
        self.assertTrue(any("max-file-lines" in p for p in check.check_lint(root)))

    def test_format_catches_unformatted_code(self):
        root = self.tree({"sim/ugly.gd": "extends RefCounted\nvar   a:=1\n"})
        self.assertTrue(check.check_format(root))

    def test_private_ci_catches_any_job_that_would_run_when_private(self):
        clean = (
            "jobs:\n"
            "  scope:\n"
            "    if: ${{ github.event.repository.private != true }}\n"
            "    steps:\n      - run: echo ok\n"
            "  tests:\n"
            "    needs: [scope]\n"
            "    if: ${{ !cancelled() && needs.scope.result == 'success' }}\n"
            "    steps:\n      - run: echo ok\n"
            "  build:\n"
            "    needs: scope\n"
            "    if: ${{ needs.scope.outputs.game == 'yes' }}\n"
            "    steps:\n      - run: echo ok\n"
        )
        root = self.tree({".github/workflows/ci.yml": clean})
        self.assertEqual(check.check_private_ci(root), [])

        bad = (
            clean
            + "  leak_direct:\n    runs-on: ubuntu-latest\n    steps:\n      - run: echo bad\n"
            + "  leak_always:\n    needs: scope\n    if: ${{ always() }}\n    steps:\n      - run: echo bad\n"
        )
        (root / ".github/workflows/ci.yml").write_text(bad, encoding="utf-8")
        problems = check.check_private_ci(root)
        self.assertEqual(len(problems), 2, problems)
        self.assertTrue(any("'leak_direct'" in p for p in problems), problems)
        self.assertTrue(any("'leak_always'" in p for p in problems), problems)

    def test_privacy_catches_home_paths_steam_accounts_and_residence(self):
        clean = self.tree({
            "docs/a.md": "Steam Direct and Steam Deck are fine. Never say where Santtu lives.\n",
            "tests/t.py": r'stub = r"C:\Users\me\AppData"' + "\n",
        })
        self.assertEqual(check.check_privacy(clean), [])

        bad = self.tree({
            "docs/path.md": "Log at " + "/home/" + "someuser/repo/out.log\n",
            "docs/steam1.md": "Profile: https://steamcommunity.com/" + "id/myhandle\n",
            "docs/steam2.md": "ID is " + "7656119" + "8000000001 in config\n",
            "docs/where.md": "Note: " + "Santtu " + "lives in Aometown.\n",
        })
        problems = check.check_privacy(bad)
        self.assertEqual(len(problems), 4, problems)


if __name__ == "__main__":
    unittest.main()

