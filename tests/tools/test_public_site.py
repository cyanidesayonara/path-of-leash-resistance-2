"""tools/public_site.py: stages the public site and 3-barri demo cleanly,
and refuses any pack that leaks source scripts or non-demo barris.
Run: python -m unittest discover -s tests/tools"""

from __future__ import annotations

import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
import public_site  # noqa: E402
from test_drive_repeat import godot  # noqa: E402
from tiers import full_tier  # noqa: E402


def fake_pck(paths: list[str]) -> bytes:
    """Minimal Godot 4 (format v4) PCK header and directory listing `paths`."""
    entries = bytearray()
    entries += struct.pack("<I", len(paths))
    for p in paths:
        raw = p.encode("utf-8")
        pad = (4 - (len(raw) % 4)) % 4
        raw_padded = raw + (b"\x00" * pad)
        entries += struct.pack("<I", len(raw_padded))
        entries += raw_padded
        entries += struct.pack("<QQ16sI", 0, 0, b"\x00" * 16, 0)
    dir_off = 4 + 4 * 5 + 8 + 8 + 16 * 4
    header = struct.pack("<4sIIIIIQQ", b"GDPC", 4, 4, 7, 0, 2, dir_off, dir_off) + (b"\x00" * 64)
    return bytes(header + entries)


class PublicSiteFastTest(unittest.TestCase):
    DEMO_BASE = [
        "app/session.gdc",
        "data/missions/first_walk.json",
        "data/layouts/gracia_loop.json",
        "data/layouts/gotic.json",
        "data/layouts/barceloneta.json",
    ]

    def test_safe_dest_refuses_the_game_repo_but_allows_out_and_outside(self):
        with self.assertRaises(ValueError):
            public_site.safe_dest(ROOT, ROOT)
        with self.assertRaises(ValueError):
            public_site.safe_dest(ROOT / "site", ROOT)
        self.assertEqual(public_site.safe_dest(ROOT / "out" / "public_site", ROOT),
                         (ROOT / "out" / "public_site").resolve())

    def test_stage_static_copies_site_without_gdignore_preserves_git_and_rewrites_url(self):
        with tempfile.TemporaryDirectory() as tmp:
            dest = Path(tmp) / "demo-repo"
            (dest / ".git").mkdir(parents=True)
            (dest / ".git" / "HEAD").write_text("ref: refs/heads/main\n", encoding="utf-8")
            (dest / "CNAME").write_text("demo.example.com\n", encoding="utf-8")
            (dest / "stale.txt").write_text("gone\n", encoding="utf-8")
            public_site.stage_static(dest, site_url="https://cyanidesayonara.github.io/polr2-demo")
            self.assertEqual(public_site.audit_tree(dest), [])
            self.assertFalse((dest / ".gdignore").exists())
            self.assertFalse((dest / "stale.txt").exists())
            self.assertTrue((dest / ".git" / "HEAD").is_file())
            self.assertTrue((dest / "CNAME").is_file())
            self.assertTrue((dest / ".nojekyll").is_file())
            html = (dest / "index.html").read_text(encoding="utf-8")
            self.assertIn("https://cyanidesayonara.github.io/polr2-demo/img/raval-cat.jpg", html)
            self.assertNotIn(public_site.OLD_SITE_URL, html)

    def test_audit_tree_catches_leaked_scripts(self):
        with tempfile.TemporaryDirectory() as tmp:
            dest = Path(tmp) / "demo-repo"
            public_site.stage_static(dest)
            (dest / "leak.gd").write_text("extends Node\n", encoding="utf-8")
            problems = public_site.audit_tree(dest)
            self.assertEqual(len(problems), 1, problems)
            self.assertIn("leak.gd", problems[0])

    def test_audit_pck_passes_clean_demo_and_catches_source_or_extra_barris(self):
        clean = fake_pck(self.DEMO_BASE)
        self.assertEqual(public_site.audit_pck(clean), [])

        with_gd = fake_pck([*self.DEMO_BASE, "sim/rope_sim.gd"])
        self.assertTrue(any("raw .gd" in p for p in public_site.audit_pck(with_gd)))

        with_barri = fake_pck([*self.DEMO_BASE, "data/layouts/badalona.json"])
        self.assertTrue(any("non-demo barri" in p for p in public_site.audit_pck(with_barri)))

        with_internal = fake_pck([*self.DEMO_BASE, "docs/DECISIONS.md"])
        self.assertTrue(any("internal files" in p for p in public_site.audit_pck(with_internal)))

    def test_templates_dir_matches_godot_conventions(self):
        home = Path("/tmp/u")
        self.assertEqual(public_site.templates_dir("Linux", {}, home),
                         home / ".local" / "share" / "godot" / "export_templates" / "4.7.stable")
        self.assertEqual(public_site.templates_dir("Darwin", {}, home),
                         home / "Library" / "Application Support" / "Godot" / "export_templates" / "4.7.stable")


@full_tier
class PublicSitePackTest(unittest.TestCase):
    def test_the_exported_demo_pack_passes_the_public_audit(self):
        with tempfile.TemporaryDirectory() as tmp:
            pck = Path(tmp) / "demo.pck"
            got = subprocess.run(
                [godot(), "--headless", "--path", ".", "--export-pack", "Web (demo)", str(pck)],
                cwd=ROOT, capture_output=True, text=True, timeout=300,
            )
            self.assertTrue(pck.is_file(), got.stdout[-1500:] + got.stderr[-1500:])
            self.assertEqual(public_site.audit_pck(pck.read_bytes()), [])


if __name__ == "__main__":
    unittest.main()
