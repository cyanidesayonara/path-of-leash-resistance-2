"""tools/demo_files.py: the demo build holds three barris' files and no others.
Run: python -m unittest discover -s tests/tools"""

import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import demo_files  # noqa: E402


class DemoFilesTest(unittest.TestCase):
    def setUp(self):
        self.out = demo_files.left_out()

    def test_the_preset_leaves_out_what_the_tool_says(self):
        cfg = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
        at = cfg.index(f'name="{demo_files.PRESET}"')
        found = re.search(r'exclude_filter="([^"]*)"', cfg[at:]).group(1)
        self.assertEqual(found, demo_files.exclude_filter(), "run python tools/demo_files.py --write")
        self.assertIn('custom_features="demo"', cfg[at:])

    def test_every_map_and_walk_is_in_or_out_on_purpose(self):
        keep = set(demo_files.kept_barris())
        self.assertEqual(keep, {"gracia", "gotic", "barceloneta"})
        ours = set()
        for barri in json.loads((ROOT / "data/network.json").read_text(encoding="utf-8"))["barris"]:
            if barri["station"] in keep:
                ours |= demo_files.files_of(barri)
        for folder in ("layouts", "missions", "styles", "llista", "bosses", "chases"):
            for path in (ROOT / "data" / folder).glob("*.json"):
                name = path.relative_to(ROOT).as_posix()
                if name != "data/layouts/test_street.json":
                    self.assertNotEqual(name in ours, name in self.out, f"{name}: in the demo or out of it")

    def test_the_page_puts_up_the_demo_only(self):
        pages = (ROOT / ".github/workflows/pages.yml").read_text(encoding="utf-8")
        self.assertEqual(re.findall(r'--export-release "([^"]+)"', pages), [demo_files.PRESET])

    def test_nothing_the_demo_plays_is_left_out(self):
        for name in ("data/missions/first_walk.json", "data/layouts/gracia_loop.json",
                     "data/styles/barceloneta.json", "data/bosses/la_gavina.json", "ui/postcards/gracia.webp"):
            self.assertNotIn(name, self.out)


if __name__ == "__main__":
    unittest.main()
