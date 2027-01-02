"""The game in Catalan and Spanish (docs/specs/languages.md): every line a
player reads is in data/words with both, each keeps the English's
placeholders, and the menus say nothing else and still fit the screen. The
last needs Godot. Run: python -m unittest discover -s tests/tools"""

import json
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_drive_repeat import ROOT, godot  # noqa: E402
from tiers import full_tier  # noqa: E402

TABLES = sorted((ROOT / "data" / "words").glob("*.json"))
HELD = re.compile(r"%\d*\.?\d*[sdf%]|\{\w+\}")
KEYS = re.compile(r"\b(?:WASD|Esc|Tab)\b|\(\w+ [EQF]\)|\b[EQFVCLHTBR]\b(?!-shirt)")
# places a line written in English is shown: code whose words are a line
SAYS = [
    (re.compile(r'Words\.t\("((?:[^"\\]|\\.)*)"\)'), ["ui", "app"]),
    (re.compile(r'_label\("((?:[^"\\]|\\.)+)", "'), ["ui"]),
    (re.compile(r'HudKit\.label\("\w+", "((?:[^"\\]|\\.)+)"'), ["ui"]),
    (re.compile(r'_(?:slider|switch)\(box, "\w+", "((?:[^"\\]|\\.)+)"\)'), ["ui"]),
    (re.compile(r'_row\(box, "((?:[^"\\]|\\.)+)"\)'), ["ui"]),
    (re.compile(r'\.text = "((?:[^"\\]|\\.)+)"'), ["ui", "view"]),
    (re.compile(r'\btext = "((?:[^"\\]|\\.)+)"'), ["view"]),
    (re.compile(r'_button\([^"\n]*"((?:[^"\\]|\\.)+)"'), ["ui"]),
    (re.compile(r'"(?:title|sub|label|breed|line|does)": "((?:[^"\\]|\\.)+)"'), ["ui", "view"]),
]
# whole functions whose every returned line is shown
RETURNS = {
    "ui/boss_banner.gd": ["gull_hint", "gegant_hint", "gat_hint", "drac_hint", "sweeper_hint"],
    "ui/results_card.gd": ["quip_for"],
    "ui/title_screen.gd": ["play_label"],
    "view/capsule_view.gd": ["callout_of"],
}
# the playtest kit is Santtu's own, in English
ENGLISH = {"feel_card_panel.gd", "playtest_card.gd", "playtest_hub.gd", "look_line.gd", "debug_overlay.gd"}

# what a player has to understand, said in Catalan
CATALAN = re.compile(
    r"\b(?:barris?|llista|xiringuitos?|rovell\w+|mirador|superilla|xamfr\w+|capicua|castell(?:s|ers?)?|trencad\w+"
    r"|colla|dimonis?|neteja|petanca|f\xe0brica|Font|Balc\xf3|T-Passeig  )\b|T-Passeig validated|LLISTA|NETEJA",
    re.IGNORECASE,
)
# British words and spellings; the game speaks American English
BRITISH = re.compile(
    r"\b(?:colour\w*|grey\w*|centre\w*|metres?|neighbour\w*|favourite\w*|behaviour\w*|trousers|whilst|bins?|rubbish"
    r"|pavements?|lorr(?:y|ies)|tyres?|kerbs?|cosy|theatre|licence|mum|moustache|(?:organ|real|recogn|apolog)is(?:e[ds]?|ing)"
    r"|(?:travel|cancel)l(?:ed|ing)|[Rr]ound (?:the|a|it|its|your|her|his|them))\b",
    re.IGNORECASE,
)
LITTLE_WORDS = re.compile(r"\b(?:el|la|els|les|de|del|dels|al|als|pel|pels|per|i|d'|l')\b", re.IGNORECASE)


def words() -> dict[str, list[str]]:
    out: dict[str, list[str]] = {}
    for path in TABLES:
        out.update(json.loads(path.read_text(encoding="utf-8")))
    return out


def said_in_code() -> dict[str, str]:
    """Each line of English shown by the code, and the file that says it."""
    out = {}
    for pattern, layers in SAYS:
        for layer in layers:
            for path in sorted((ROOT / layer).glob("*.gd")):
                if path.name in ENGLISH:
                    continue
                for text in pattern.findall(path.read_text(encoding="utf-8")):
                    out[text.replace("\\n", "\n")] = f"{layer}/{path.name}"
    for name, funcs in RETURNS.items():
        code = (ROOT / name).read_text(encoding="utf-8")
        for func in funcs:
            body = re.split(rf"func {func}\(", code)[1].split("\nfunc ")[0].split("\nstatic func ")[0]
            for text in re.findall(r'"((?:[^"\\]|\\.)+)"', body):
                out[text] = name
    return {t: at for t, at in out.items() if re.search(r"[A-Za-zÀ-ÿ]{2,}", re.sub(HELD, "", t))}


def said_in_data() -> dict[str, str]:
    out = {}
    for kind, lists in (("missions", ["goals"]), ("bosses", ["goals"]), ("chases", ["goals"]), ("llista", ["goals", "items"])):
        for path in sorted((ROOT / "data" / kind).glob("*.json")):
            doc = json.loads(path.read_text(encoding="utf-8"))
            out[doc["title"]] = path.name
            for each in lists:
                for item in doc.get(each, []):
                    for key in ("label", "hint"):
                        if item.get(key):
                            out[item[key]] = path.name
    for path in sorted((ROOT / "data" / "cutscenes").glob("*.json")):
        for cap in json.loads(path.read_text(encoding="utf-8")).get("captions", []):
            if re.search(r"\w", cap[2]) and cap[2] != "{barri}":
                out[cap[2]] = path.name
    for dog in json.loads((ROOT / "data" / "cast.json").read_text(encoding="utf-8"))["dogs"]:
        out[dog["hint"]] = out[dog["hello"]] = "cast.json"
    return out


class WordsTest(unittest.TestCase):
    def test_no_line_is_in_two_tables(self):
        seen: dict[str, str] = {}
        for path in TABLES:
            for en in json.loads(path.read_text(encoding="utf-8")):
                self.assertNotIn(en, seen, f"{path.name} and {seen.get(en)}")
                seen[en] = path.name

    def test_every_line_has_both_and_keeps_what_is_filled_in(self):
        for en, both in words().items():
            with self.subTest(line=en):
                self.assertEqual(len(both), 2)
                for text in both:
                    self.assertTrue(text.strip())
                    if text != "=":
                        self.assertEqual(HELD.findall(text), HELD.findall(en))

    def test_the_english_is_american(self):
        for en in words():
            with self.subTest(line=en):
                self.assertIsNone(BRITISH.search(en), "Santtu: American English consistently")

    def test_every_key_named_in_english_is_named_in_both(self):
        for en, both in words().items():
            want = sorted(k.split()[-1] for k in KEYS.findall(en))
            for text in both:
                if text != "=" and want:
                    for key in want:
                        with self.subTest(line=en, text=text):
                            self.assertRegex(text, rf"\b{re.escape(key.strip('()'))}\b")

    def test_spanish_opens_what_it_closes(self):
        for en, (_ca, es) in words().items():
            with self.subTest(line=en):
                if es != "=":
                    self.assertEqual(es.count("!"), es.count("¡"))
                    self.assertEqual(es.count("?"), es.count("¿"))

    def test_every_line_shown_is_in_the_table(self):
        table = words()
        shown = said_in_code()
        self.assertGreater(len(shown), 150, "the patterns still find the code's lines")
        shown.update(said_in_data())
        missing = {t: at for t, at in shown.items() if t not in table}
        self.assertEqual(missing, {})

    def test_places_keep_their_accents(self):
        bare = re.compile(r"\b(Placa|Gracia|Guell|Gotic|Familia|Montjuic|Magica|Revolucio|Arago|Gaudi)\b")
        for text, at in {**said_in_data(), **said_in_code()}.items():
            self.assertIsNone(bare.search(text), f"{at}: {text}")

    def test_nobody_has_to_know_catalan(self):
        """Catalan is for places and signs (docs/DECISIONS.md, 59)."""
        for text in words():
            self.assertIsNone(CATALAN.search(HELD.sub("", text)), f"say it in English: {text}")
        for path in sorted((ROOT / "data" / "missions").glob("*.json")):
            title = json.loads(path.read_text(encoding="utf-8"))["title"]
            self.assertIsNone(LITTLE_WORDS.search(title), f"{path.name} is called {title}")


class HudFitTest(unittest.TestCase):
    def test_all_the_hud_says_fits_its_spot_in_every_language(self):
        run = subprocess.run([godot(), "--headless", "--path", str(ROOT), "-s", "tools/hud_fit.gd"],
                             capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=120)
        self.assertEqual(run.returncode, 0, run.stdout[-3000:])
        self.assertIn(", 0 too big", run.stdout)
        self.assertNotIn("SCRIPT ERROR", run.stdout + run.stderr)


@full_tier
class WordsOnScreenTest(unittest.TestCase):
    """Plays the menus in each language. `eo` is the tests' own: every line
    of the table in marks, so one without them is still English."""

    def play(self, lang: str, drive: str) -> list[dict]:
        with tempfile.TemporaryDirectory() as tmp:
            run = subprocess.run(
                [godot(), "--headless", "--fixed-fps", "60", "--path", str(ROOT), "--",
                 f"--drive=res://tools/drives/{drive}.json", f"--lang={lang}", f"--out={tmp}", "--proof=1", "--fps=60"],
                capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=300)
            self.assertEqual(run.returncode, 0, run.stdout[-3000:])
            return self.screens(json.loads((Path(tmp) / "report.json").read_text(encoding="utf-8")))

    def screens(self, node) -> list[dict]:
        if isinstance(node, dict):
            here = [node] if "fits" in node else []
            return here + [s for v in node.values() for s in self.screens(v)]
        return [s for v in node for s in self.screens(v)] if isinstance(node, list) else []

    def test_the_menus_say_nothing_the_table_does_not(self):
        screens = self.play("eo", "menus")
        self.assertGreater(len(screens), 8)
        for screen in screens:
            self.assertEqual(screen["english"], [])

    def test_the_menus_fit_in_catalan_and_spanish(self):
        for lang in ("ca", "es"):
            for screen in self.play(lang, "menus"):
                with self.subTest(lang=lang):
                    self.assertEqual(screen["off"], [])


if __name__ == "__main__":
    unittest.main()
