"""tools/pack_web.py: a squeezed web build holds the same bytes, and its page
unpacks them. Run: python -m unittest discover -s tests/tools"""

import gzip
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import pack_web  # noqa: E402


class PackWebTest(unittest.TestCase):
    def build(self, folder: Path, page: str) -> None:
        (folder / "index.html").write_text(page, encoding="utf-8")
        (folder / "index.wasm").write_bytes(b"\0asm" + b"engine" * 1000)
        (folder / "index.pck").write_bytes(b"GDPC" + b"game" * 1000)

    def test_the_same_bytes_in_fewer(self):
        with tempfile.TemporaryDirectory() as d:
            folder = Path(d)
            self.build(folder, f"<body>{pack_web.LOADER}</body>")
            size = pack_web.pack(folder)
            self.assertLess(size, 3000)
            self.assertFalse((folder / "index.wasm").exists())
            engine = gzip.decompress((folder / "index.wasm.gz").read_bytes())
            self.assertEqual(engine, b"\0asm" + b"engine" * 1000)
            page = (folder / "index.html").read_text(encoding="utf-8")
            # the unpacker must be there before the engine asks for a file
            self.assertLess(page.index("DecompressionStream"), page.index(pack_web.LOADER))

    def test_a_page_it_does_not_know_is_left_alone(self):
        with tempfile.TemporaryDirectory() as d:
            folder = Path(d)
            self.build(folder, "<body></body>")
            with self.assertRaises(SystemExit):
                pack_web.pack(folder)
            self.assertTrue((folder / "index.wasm").exists())


if __name__ == "__main__":
    unittest.main()
