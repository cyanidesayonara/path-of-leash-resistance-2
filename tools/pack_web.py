"""Shrinks an exported web build for a portal that counts bytes, not what a
server squeezes them to on the way (docs/specs/portal.md, Size). The engine
and the game's pack are stored gzipped, and the page unpacks them as they
arrive, so what is uploaded is what is downloaded: about 50 MB become 20.
Run after the export: python tools/pack_web.py build/crazygames"""

import argparse
import gzip
import sys
from pathlib import Path

LOADER = '<script src="index.js"></script>'
SQUEEZED = ("index.wasm", "index.pck")
# The engine asks for its files with fetch and reads the answer as a stream,
# so unpacking there needs no change to it. Every browser that can run the
# engine has DecompressionStream (Chrome 80, Firefox 113, Safari 16.4).
UNPACK = """<script>
(() => {
	const plain = window.fetch.bind(window);
	window.fetch = async (what, how) => {
		const url = String(what instanceof Request ? what.url : what);
		const file = url.split(/[?#]/)[0];
		if (!/(^|\\/)index\\.(wasm|pck)$/.test(file)) return plain(what, how);
		const got = await plain(file + '.gz', how);
		if (!got.ok) return got;
		const type = file.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream';
		return new Response(got.body.pipeThrough(new DecompressionStream('gzip')), {
			headers: { 'Content-Type': type },
		});
	};
})();
</script>
"""


def pack(folder: Path) -> int:
    """Squeezes the build in place; returns the bytes in the folder after it."""
    page = folder / "index.html"
    text = page.read_text(encoding="utf-8")
    if text.count(LOADER) != 1:
        raise SystemExit(f"{page} does not load the engine as expected")
    for name in SQUEEZED:
        raw = folder / name
        (folder / f"{name}.gz").write_bytes(gzip.compress(raw.read_bytes(), 9, mtime=0))
        raw.unlink()
    page.write_text(text.replace(LOADER, UNPACK + LOADER), encoding="utf-8", newline="\n")
    return sum(f.stat().st_size for f in folder.rglob("*") if f.is_file())


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("folder", type=Path, help="an exported web build")
    size = pack(ap.parse_args().folder)
    print(f"{size / 1e6:.1f} MB in all")
    return 0


if __name__ == "__main__":
    sys.exit(main())
