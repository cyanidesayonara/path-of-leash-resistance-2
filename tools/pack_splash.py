"""Packs boot_splash.png into 256 colors, half its size: the web build has
10 MB for everything that is ours (tests/tools/test_web_size.py). Millie's
collar keeps off the logo's own red, which tests/unit/test_boot_splash.gd
looks for. Needs Pillow and numpy.

Run: python tools/pack_splash.py [boot_splash.png], after tools/make_splash.gd"""

import sys
from pathlib import Path

RED = (189, 71, 51)  # Wordmark.LEASH
CLOSE = 6  # out of 765: what the test calls the same red
LOGO_FROM = 0.4  # of the width, where the logo's side begins


def pack(path: Path) -> tuple[int, int]:
    import numpy as np
    from PIL import Image

    before = path.stat().st_size
    whole = Image.open(path).convert("RGB").quantize(256)
    palette = np.array(whole.getpalette()).reshape(-1, 3)
    index = np.asarray(whole).copy()
    off = np.abs(palette - np.array(RED)).sum(1)
    reds = np.flatnonzero(off < CLOSE)
    other = next(i for i in np.argsort(off) if i not in reds)
    here = np.isin(index, reds)
    here[:, int(index.shape[1] * LOGO_FROM) :] = False
    index[here] = other
    out = Image.fromarray(index, "P")
    out.putpalette(whole.getpalette())
    out.save(path, optimize=True)
    return before, path.stat().st_size


if __name__ == "__main__":
    print("%d bytes, now %d" % pack(Path(sys.argv[1] if len(sys.argv) > 1 else "boot_splash.png")))
