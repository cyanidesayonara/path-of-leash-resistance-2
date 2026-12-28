"""export_presets.cfg: the itch build carries no portal SDK and makes no
network call; the CrazyGames build loads SDK v3 and defines every method
app/portal_sdk.gd calls (docs/specs/portal.md).
Run: python -m unittest discover -s tests/tools"""

import configparser
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def presets() -> dict[str, dict[str, str]]:
    cfg = configparser.ConfigParser(interpolation=None, strict=False)
    cfg.optionxform = str
    cfg.read(ROOT / "export_presets.cfg", encoding="utf-8")
    out = {}
    for section in cfg.sections():
        if section.endswith(".options"):
            continue
        name = cfg[section]["name"].strip('"')
        out[name] = dict(cfg[section]) | dict(cfg[section + ".options"])
    return out


class PresetsTest(unittest.TestCase):
    def setUp(self):
        self.p = presets()

    def test_the_web_build_has_no_portal(self):
        web = self.p["Web"]
        self.assertEqual(web["html/head_include"], '""')
        self.assertEqual(web["custom_features"], '""')

    def test_every_web_build_is_single_threaded(self):
        for name in ["Web", "Web (demo)", "Web (CrazyGames)"]:
            self.assertEqual(self.p[name]["variant/thread_support"], "false", name)

    def test_no_build_carries_an_earlier_build(self):
        for name, preset in self.p.items():
            self.assertIn("build/*", preset["exclude_filter"], name)

    def test_the_crazygames_build_defines_what_portal_sdk_calls(self):
        cg = self.p["Web (CrazyGames)"]
        self.assertEqual(cg["custom_features"], '"crazygames"')
        head = cg["html/head_include"]
        self.assertIn("sdk.crazygames.com/crazygames-sdk-v3.js", head)
        sdk = (ROOT / "app" / "portal_sdk.gd").read_text(encoding="utf-8")
        helper = re.search(r'const HELPER := "([^"]+)"', sdk).group(1)
        self.assertIn(helper + "=cg", head)
        called = set(re.findall(r'_call\("(\w+)"\)', sdk))
        called |= set(re.findall(r'"(gameplay\w+)"', sdk))
        self.assertTrue({"gameplayStart", "gameplayStop", "happytime"} <= called)
        for method in called:
            self.assertIn(f"cg.{method}=", head, method)
        self.assertIn("cg.muted", head)
        self.assertIn("bodyReady().then", head, "the SDK starts once the page body exists")


if __name__ == "__main__":
    unittest.main()
