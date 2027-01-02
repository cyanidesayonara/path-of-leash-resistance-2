"""Sculpts Tofu (docs/specs/dog-body.md, Tofu) into view/models/tofu.glb.

    python tools/sculpt/cat.py

A sitting body, a curled-up one, a head with sunken eyes and lids, an ear, a
foreleg and a harness of her own. A furry piece says in its UVs how long the
hair is and which way it lies (SkinMesh.fleece grows it). Numbers shared with
view/cat_body.gd carry its names.
"""

from __future__ import annotations

import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import *  # noqa: E402,F403
from slim import slimmed  # noqa: E402

CLOSE = 0.0004  # m her surface may move to save triangles: a film sees her from 1.5 m
OUT = Path(__file__).resolve().parent.parent.parent / "view" / "models"

EYE_AT = v(0.0375, 0.006, -0.0595)
EYE_R = 0.0235
EYE_OUT = 0.3  # rad, how far the sockets turn out; the pupils turn back in
SHOULDER = v(0.036, 0.172, -0.05)
HEAD_AT = v(0.0, 0.345, -0.052)


def rgb(h):
    return np.array([int(h[i : i + 2], 16) / 255.0 for i in (1, 3, 5)])


WHITE, CREAM = rgb("#fbf6ee"), rgb("#efe5d8")
GINGER, RUST = rgb("#d99b5f"), rgb("#bd7c46")
COAL, SMOKE = rgb("#4d4745"), rgb("#7d726c")
ROSE, SKIN = rgb("#e2a39a"), rgb("#edc3b4")


def mix(a, b, t):
    return a + (b - a) * np.asarray(t)[:, None]


def noise(p, size, salt=0.0):
    """Soft blots about `size` meters across, -1 to 1."""
    q = p / size
    a = np.sin(q[:, 0] * 2.1 + 1.7 * np.sin(q[:, 1] * 1.3 + salt) + salt * 3.1)
    b = np.sin(q[:, 1] * 2.3 + 1.5 * np.sin(q[:, 2] * 1.7 + salt * 2.0) + 0.7)
    c = np.sin(q[:, 2] * 1.9 + 1.6 * np.sin(q[:, 0] * 1.5 + salt * 1.3) + salt)
    return (a + b + c) / 3.0


def ragged(p, salt=0.0):
    return 0.6 * noise(p, 0.012, salt) + 0.4 * noise(p, 0.005, salt + 5.0)


def furry(m, hair, comb):
    """Says how long the hair is at each point (m), and which way it lies."""
    way = comb(m["pos"], m["nor"])
    way = way / np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
    m["uv"] = np.stack([hair(m["pos"], m["nor"]), way[:, 1]], axis=1)
    m["uv2"] = np.stack([way[:, 0], way[:, 2]], axis=1)
    return m


def lying(x, y, z):
    return lambda p, n: np.tile(v(x, y, z), (len(p), 1))


# --- the head, from its joint ----------------------------------------------


def eye_frame(side):
    """Right, up and out of an eye, its outer corner raised."""
    return turn(0.1, -side * EYE_OUT, 0.0) @ turn(0, 0, side * 0.2)


def almond(p, side):
    """How far outside the opening of the lids, seen along the eye."""
    q = (p - EYE_AT * v(side, 1, 1)) @ eye_frame(side)
    x, y = q[:, 0] * side, q[:, 1]
    r = 0.0212
    top = np.hypot(x, y + 0.0062) - r
    low = np.hypot(x, y - 0.0085) - r
    ahead = q[:, 2] + 0.004  # only the front of it
    return np.maximum(np.maximum(top, low), ahead)


def skull(p):
    d = egg(p, (0, 0.012, 0.006), (0.084, 0.073, 0.079))
    for s in (-1, 1):
        d = melt(d, egg(p, (s * 0.044, -0.023, -0.02), (0.043, 0.037, 0.044)), 0.045)
        d = melt(d, egg(p, (s * 0.038, 0.034, -0.045), (0.028, 0.02, 0.022)), 0.03)  # brows
    d = melt(d, bone(p, (0, 0.026, -0.066), (0, -0.012, -0.084), 0.013, 0.0095), 0.03)
    for s in (-1, 1):
        d = melt(d, egg(p, (s * 0.0145, -0.0275, -0.0795), (0.0205, 0.0155, 0.0165)), 0.012)
    d = melt(d, egg(p, (0, -0.0445, -0.069), (0.019, 0.0125, 0.0145)), 0.01)
    return d


def head(p):
    d = skull(p)
    for s in (-1, 1):  # the lids, with their opening
        d = melt(d, egg(p, EYE_AT * v(s, 1, 1), (EYE_R + 0.0023,) * 3), 0.014)
    for s in (-1, 1):
        d = carve(d, almond(p, s), 0.0022)
    return d


def on_face(x, y, out=0.0, f=skull):
    """The point of the face at (x, y), `out` meters off it."""
    lo, hi = np.full(len(x), -0.13), np.full(len(x), 0.0)
    for _ in range(26):
        mid = (lo + hi) / 2
        inside = f(np.stack([x, y, mid], axis=1)) < out
        hi, lo = np.where(inside, mid, hi), np.where(inside, lo, mid)
    return np.stack([x, y, hi], axis=1)


def mouth_line():
    """A short line down from the nose, then a shallow w, ends up."""
    t = np.linspace(-1, 1, 25)
    x = t * 0.0235
    y = -0.0385 - 0.0062 * np.sin(np.pi * np.abs(t) ** 0.8) + 0.0075 * np.abs(t) ** 3
    w = on_face(x, y, 0.0002)
    down = on_face(np.zeros(6), np.linspace(-0.0235, -0.0385, 6), 0.0002)
    return w, down


def mouth(p):
    w, down = mouth_line()
    fat = 0.0005 + 0.0004 * np.cos(np.linspace(-1, 1, len(w)) * np.pi / 2)
    return np.minimum(tube(p, w, fat), tube(p, down, [0.0007] * len(down)))


GAPE = v(0, -0.0508, -0.0665)  # the middle of her mouth, wide open


def gape(p):
    """Her mouth, which waits behind the skin until Hiss draws that back."""
    return egg(p, GAPE, (0.0175, 0.0135, 0.0142))


def gape_paint(p, n):
    """Dark at the back, a tongue, and the gum along the edge."""
    q = (p - GAPE) / v(0.0175, 0.0135, 0.0142)
    col = mix(np.tile(rgb("#4a1c22"), (len(p), 1)), rgb("#2a0f14"), smooth(0.75, 0.2, np.hypot(q[:, 0], q[:, 1])))
    licks = np.hypot(q[:, 0] / 0.52, (q[:, 1] + 0.62) / 0.52)
    return mix(col, rgb("#d9808a"), smooth(1.05, 0.9, licks))


def fangs(p):
    """Two long ones above, two short ones below, and the small ones between."""
    d = np.full(len(p), 1.0)
    for x, y, fat, down in ((0.0098, 0.0062, 0.0021, -0.0098), (0.0088, -0.0092, 0.0016, 0.006), (0.0056, 0.0092, 0.0009, -0.0022), (0.0028, 0.0102, 0.0009, -0.0022), (0.0, 0.0106, 0.0009, -0.0022)):
        for s in (-1, 1):
            at_ = on_face(np.array([s * x]), np.array([GAPE[1] + y]), -0.0002, gape)[0]
            d = np.minimum(d, bone(p, at_, at_ + v(0, down, -0.0014), fat, 0.0004))
    return d


def hiss(p):
    """The skin in front of her mouth drawn back out of sight, and the chin down."""
    q = (p - v(0, -0.0455, 0)) / v(0.0165, 0.0086, 1.0)
    ahead = smooth(-0.045, -0.055, p[:, 2])
    hole = smooth(1.1, 0.85, np.hypot(q[:, 0], q[:, 1])) * ahead
    chin = np.exp(-((p[:, 0] / 0.021) ** 4)) * smooth(-0.046, -0.0535, p[:, 1]) * smooth(-0.03, -0.05, p[:, 2]) * (1 - hole)
    nose_ = np.exp(-((p[:, 0] / 0.02) ** 2)) * np.exp(-(((p[:, 1] - 0.004) / 0.008) ** 2)) * ahead
    return v(0, 0, 0.03) * hole[:, None] + v(0, -0.0165, 0.001) * chin[:, None] + v(0, 0.0035, 0) * nose_[:, None]


def nose(p):
    q = p - v(0, -0.0165, -0.0935)
    d = egg(q, (0, 0.0022, 0.002), (0.0092, 0.0045, 0.0062))
    d = melt(d, egg(q, (0, -0.0026, 0.001), (0.0038, 0.0042, 0.0052)), 0.006)
    for s in (-1, 1):
        d = carve(d, egg(q, (s * 0.0056, -0.0022, -0.0045), (0.0017, 0.0011, 0.003)), 0.001)
    return d


def rims(p, top):
    """The dark line over her eyes, or the one under them, drawn out toward
    the ears: with the lids shut only the lower is left."""
    out = None
    for s in (-1, 1):
        m = eye_frame(s)
        a = np.linspace(0, np.pi, 21) if top else np.linspace(0, -np.pi, 21)
        pts, fat = [], []
        for k in a:
            way = v(np.cos(k), np.sin(k), 0)
            lo, hi = 0.0, 0.04
            for _ in range(22):  # out to the edge of the opening
                mid = (lo + hi) / 2
                q = EYE_AT * v(s, 1, 1) + m @ (way * mid * v(s, 1, 1) + v(0, 0, -0.02))
                lo, hi = (mid, hi) if almond(q[None], s)[0] < 0 else (lo, mid)
            flat = way * lo * v(s, 1, 1)
            z = -np.sqrt(max((EYE_R + 0.001) ** 2 - lo * lo, 0.0))
            pts.append(EYE_AT * v(s, 1, 1) + m @ (flat + v(0, 0, z)))
            fat.append(0.0015 + 0.0009 * max(np.sin(k), 0.0))
        d = tube(p, pts, fat)
        corner = pts[0]
        if top:
            out = d if out is None else np.minimum(out, d)
            continue
        tail = corner + m @ v(s * 0.013, 0.006, 0.0)
        tail = on_face(tail[:1], tail[1:2], 0.0004, head)[0]
        d = np.minimum(d, bone(p, corner, tail, 0.0021, 0.0004))
        out = d if out is None else np.minimum(out, d)
    return out


def eye_near(p):
    return np.minimum(almond(p + v(0, 0, 0), 1), almond(p, -1))


def head_paint(p, n):
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    rag = ragged(p, 1.0)
    col = np.tile(WHITE, (len(p), 1))
    # the blaze: thin on the brow, open over the muzzle
    blaze = 0.0045 + 0.034 * smooth(0.02, -0.03, y) + 0.05 * smooth(-0.02, -0.045, y)
    blaze = np.where(z > 0.0, 0.004 * smooth(0.05, 0.0, z), blaze)
    cap = smooth(-0.003, 0.004, x - blaze + rag * 0.003)
    cap *= smooth(-0.036, -0.022, y + 0.35 * np.maximum(z, 0) + 0.12 * x + rag * 0.007)
    coat = mix(np.tile(GINGER, (len(p), 1)), RUST, smooth(-0.2, 0.7, noise(p, 0.02, 3.0)) * 0.55)
    # charcoal over the crown and nape, further down on her right
    lean = np.where(p[:, 0] > 0, 0.01, 0.0)
    crown = smooth(0.034, 0.05, y + lean + 0.45 * np.maximum(z, 0) + rag * 0.008)
    crown = np.maximum(crown, smooth(0.02, 0.05, z + rag * 0.01) * smooth(-0.03, 0.0, y))
    crown *= 1.0 - 0.8 * smooth(0.25, 0.6, noise(p, 0.024, 7.0))
    coat = mix(coat, mix(np.tile(COAL, (len(p), 1)), SMOKE, smooth(-0.5, 0.6, noise(p, 0.01, 2.0)) * 0.6), crown)
    col = mix(col, coat, cap)
    # soft dark round the eyes, toward the ears
    near = np.minimum(*(np.linalg.norm((p - EYE_AT * v(s, 1, 1) - v(s * 0.004, 0.002, 0)) * v(0.8, 1.1, 0.7), axis=1) for s in (-1, 1)))
    col = mix(col, RUST * 0.62, smooth(0.031, 0.021, near) * 0.7 * np.clip(cap + 0.25, 0, 1))
    return mix(col, CREAM, smooth(0.0, -1.0, n[:, 1]) * 0.6)


def head_hair(p, n):
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    eye = np.minimum(*(np.linalg.norm(p - EYE_AT * v(s, 1, 1), axis=1) for s in (-1, 1)))
    out = 0.0066 + 0.0135 * smooth(0.045, 0.08, x) * smooth(0.03, -0.02, y)
    out += 0.003 * smooth(0.0, 0.05, z)
    out *= smooth(0.028, 0.044, eye)
    snout = smooth(-0.092, -0.06, z)
    return out * np.maximum(snout, 0.0) * smooth(0.0, 0.008, np.abs(z + 0.0935) + 0.004)


def head_comb(p, n):
    s = np.sign(p[:, 0])
    return np.stack([s * 0.5 * smooth(0.02, 0.08, np.abs(p[:, 0])), -0.25 + 0.6 * smooth(0.0, 0.06, p[:, 1]), np.full(len(p), 0.9)], axis=1)


# --- an ear, from its root: her left, leaning is the game's --------------------


def cup(p):
    q = (p - v(0, 0, -0.011)) * v(1, 1, 1.5)
    return bone(q, (0, 0.002, 0), (0, 0.062, 0.006), 0.0275, 0.002)


def ear(p):
    q = p * v(1, 1, 2.1)
    d = bone(q, (0, -0.008, 0.004), (0, 0.071, 0.012), 0.036, 0.0026) / 1.5
    return carve(d, cup(p), 0.004)


def ear_paint(p, n):
    out = mix(np.tile(SMOKE, (len(p), 1)), COAL, smooth(-0.4, 0.5, noise(p, 0.012, 4.0)))
    out = mix(out, GINGER, smooth(0.1, 0.6, noise(p, 0.02, 9.0)) * 0.7)
    pink = smooth(0.0035, 0.0005, cup(p))
    return mix(out, mix(np.tile(SKIN, (len(p), 1)), ROSE, smooth(0.03, 0.0, p[:, 1])), pink)


# --- the sitting body, feet on 0 ---------------------------------------------


def thighs(p):
    d = None
    for s in (-1, 1):
        e = egg(p, (s * 0.074, 0.073, 0.022), (0.043, 0.07, 0.083), turn(0.35))
        d = e if d is None else np.minimum(d, e)
    return d


def toes(p, c, wide=0.0105, r=0.0098):
    d = None
    for k in (-1.0, 0.0, 1.0):
        e = egg(p, c + v(k * wide, 0, abs(k) * 0.005), (r, r * 0.95, r * 1.25))
        d = e if d is None else melt(d, e, 0.003)
    return d


def torso(p):
    d = egg(p, (0, 0.086, 0.058), (0.092, 0.086, 0.09))
    d = melt(d, bone(p, (0, 0.13, 0.036), (0, 0.255, -0.012), 0.08, 0.052), 0.07)
    d = melt(d, egg(p, (0, 0.205, -0.03), (0.052, 0.07, 0.042)), 0.04)
    d = melt(d, bone(p, (0, 0.27, -0.022), (0, 0.33, -0.04), 0.049, 0.043), 0.03)
    for s in (-1, 1):
        d = melt(d, egg(p, (s * 0.044, 0.18, -0.032), (0.031, 0.05, 0.036), turn(0.1)), 0.03)
    return d


def body(p):
    d = melt(torso(p), thighs(p), 0.018)
    for s in (-1, 1):
        d = melt(d, bone(p, (s * 0.082, 0.02, -0.01), (s * 0.08, 0.017, -0.075), 0.019, 0.018), 0.014)
        d = melt(d, toes(p, v(s * 0.08, 0.0125, -0.088)), 0.008)
    return np.maximum(d, -p[:, 1] - 0.001)


def coat_of(p, back, spine, salt):
    """White, ginger over the `back`, charcoal blots down the `spine`."""
    rag = ragged(p, salt)
    col = mix(np.tile(WHITE, (len(p), 1)), CREAM, smooth(-0.3, 0.6, noise(p, 0.03, salt)) * 0.5)
    fox = mix(np.tile(GINGER, (len(p), 1)), RUST, smooth(-0.3, 0.6, noise(p, 0.016, salt + 1.0)) * 0.7)
    col = mix(col, fox, smooth(-0.12, 0.1, back + rag * 0.35))
    blot = smooth(0.0, 0.2, noise(p * v(1.0, 0.75, 0.75), 0.034, salt + 2.0) + 0.75 * spine - 0.5 + rag * 0.4)
    dark = mix(np.tile(COAL, (len(p), 1)), SMOKE, smooth(-0.6, 0.5, noise(p, 0.009, salt + 4.0)) * 0.5)
    return mix(col, dark, blot * smooth(0.0, 0.25, back + rag * 0.2))


def body_paint(p, n):
    back = n[:, 2] * 0.9 + 0.25 * n[:, 1] + 1.6 * (p[:, 2] - 0.05) - 0.12
    col = coat_of(p, back, smooth(0.075, 0.0, np.abs(p[:, 0])), 1.0)
    # a gray smudge on each thigh, faintly striped
    knee = np.minimum(*(np.linalg.norm((p - v(s * 0.105, 0.075, -0.028)) * v(0.6, 1.0, 1.0), axis=1) for s in (-1, 1)))
    stripe = 0.75 + 0.25 * np.sin(p[:, 1] * 420.0 + p[:, 2] * 160.0)
    col = mix(col, SMOKE * 0.9, smooth(0.036, 0.018, knee + 0.006 * ragged(p, 6.0)) * stripe * 0.9)
    return col


NECK_WAY = v(0, 0.94, -0.34)


def along(p):
    return p @ NECK_WAY


def vest_hem(p):
    """How far outside the harness's cloth, over the skin."""
    s = along(p)
    top = s - 0.262 + 0.35 * np.maximum(-p[:, 2] - 0.02, 0.0) + 0.012 * smooth(0.0, 0.05, np.abs(p[:, 0]))
    low = 0.148 - s + 0.25 * np.maximum(-p[:, 2] - 0.03, 0.0) - 0.02 * smooth(0.02, -0.06, p[:, 2])
    d = np.maximum(top, low)
    for side in (-1, 1):
        hole = np.linalg.norm((p - v(side * 0.06, 0.158, -0.068)) * v(0.55, 0.9, 1.0), axis=1) - 0.036
        d = np.maximum(d, -hole)
    return d


def cloth(under, hem):
    return lambda p: -melt(-(np.abs(under(p) - 0.003) - 0.0032), -hem(p), 0.002)


def piping(under, hem):
    return lambda p: np.hypot(under(p) - 0.0045, hem(p)) - 0.0034


def collar(p):
    q = p - v(0, 0.302, -0.03)
    q = q @ turn(-0.34)
    lean = np.hypot(q[:, 0], q[:, 2] * 0.98)
    near = np.abs(torso(p) - 0.0035)
    return np.maximum(near - 0.003, np.abs(q[:, 1]) - 0.0075) + 0 * lean


def tag(p):
    q = (p - v(0, 0.281, -0.0905)) @ turn(-0.25)
    disc = np.maximum(np.hypot(q[:, 0], q[:, 1]) - 0.0115, np.abs(q[:, 2]) - 0.0018)
    return melt(disc, ring(q @ turn(np.pi / 2), (0, 0, -0.013), 0.0036, 0.0011), 0.002)


def body_hair(p, n):
    out = 0.0105 + 0.006 * smooth(0.0, 0.7, n[:, 2]) + 0.004 * smooth(0.27, 0.3, p[:, 1])
    out *= smooth(0.004, 0.022, p[:, 1]) * 0.75 + 0.25
    out *= smooth(-0.002, 0.004, vest_hem(p))
    return out * smooth(0.004, 0.012, np.abs(collar(p)) + 0.004) * smooth(-0.105, -0.07, np.where(p[:, 1] < 0.04, p[:, 2], 0.0))


# --- a foreleg, from its shoulder ---------------------------------------------


def foreleg(p):
    d = egg(p, (0, -0.012, 0.004), (0.026, 0.04, 0.03))
    d = melt(d, tube(p, [v(0, -0.01, 0.002), v(0, -0.085, -0.006), v(0, -0.146, -0.012)], [0.0255, 0.0205, 0.0175], 0.01), 0.015)
    d = melt(d, egg(p, (0, -0.156, -0.024), (0.0215, 0.0155, 0.026)), 0.012)
    return melt(d, toes(p, v(0, -0.1595, -0.043)), 0.006)


def leg_paint(p, n):
    return mix(np.tile(WHITE, (len(p), 1)), CREAM, smooth(-0.3, 0.6, noise(p, 0.02, 8.0)) * 0.5)


# --- asleep, curled up ---------------------------------------------------------

CURL_R = 0.088


def round_at(deg, r=CURL_R, y=0.0):
    a = np.radians(deg)
    return v(np.sin(a) * r, y, -np.cos(a) * r)


def spine_of():
    """Neck at the front left, round the back, to her rump at the right."""
    degs = np.linspace(-58, -262, 13)
    fat = np.interp(np.linspace(0, 1, 13), [0, 0.18, 0.45, 0.75, 1], [0.043, 0.057, 0.069, 0.077, 0.064])
    return [round_at(d, CURL_R, f * 0.93) for d, f in zip(degs, fat)], fat


SPINE, FAT = spine_of()


def curl_trunk(p):
    d = tube(p * v(1, 1, 1), SPINE, FAT, 0.02)
    return melt(d, egg(p, (0, 0.045, 0), (0.07, 0.045, 0.07)), 0.03)


def curl_tail(p):
    pts = [round_at(d, r, 0.026) for d, r in zip(np.linspace(88, -34, 12), np.linspace(0.118, 0.152, 12))]
    return tube(p, pts, np.linspace(0.024, 0.0165, 12), 0.006)


def curl(p):
    d = curl_trunk(p)
    d = melt(d, egg(p, round_at(72, 0.1, 0.066), (0.05, 0.058, 0.06), turn(0, 0.3)), 0.016)
    d = melt(d, bone(p, round_at(48, 0.115, 0.022), round_at(18, 0.128, 0.018), 0.02, 0.0165), 0.012)
    d = melt(d, bone(p, round_at(-62, 0.1, 0.03), round_at(-24, 0.118, 0.018), 0.024, 0.0175), 0.012)
    d = np.minimum(d, curl_tail(p))
    return np.maximum(d, -p[:, 1])


def curl_deg(p):
    return np.degrees(np.arctan2(p[:, 0], -p[:, 2]))


def curl_paint(p, n):
    out = np.stack([p[:, 0], np.zeros(len(p)), p[:, 2]], axis=1)
    out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)
    r = np.hypot(p[:, 0], p[:, 2])
    back = 0.75 * n[:, 1] + 9.0 * (r - 0.085) * smooth(0.03, 0.09, p[:, 1]) + 4.0 * (p[:, 1] - 0.085)
    col = coat_of(p, back, smooth(0.05, 0.0, np.abs(r - 0.1)) * smooth(0.06, 0.12, p[:, 1]), 3.0)
    a = curl_deg(p)
    front = (a > -60) & (a < 60)
    col = np.where((front & (curl_tail(p) > 0.004) & (p[:, 1] < 0.045))[:, None], WHITE, col)
    span = (88 - a) / 122.0
    ringed = smooth(-0.1, 0.35, np.sin(span * 26.0) + 0.3 * ragged(p, 2.0))
    brush = mix(np.tile(GINGER, (len(p), 1)), SMOKE * 0.85, ringed)
    brush = mix(brush, COAL * 0.7, smooth(0.86, 0.95, span))
    return np.where((curl_tail(p) < 0.0035)[:, None], brush, col)


def curl_hem(p):
    """The harness, asleep: a band of the ring."""
    a = curl_deg(p)
    return (np.abs((a + 104 + 360) % 360 - 0 - np.where((a + 104 + 360) % 360 > 180, 360, 0)) - 25.0) * np.pi / 180 * np.maximum(np.hypot(p[:, 0], p[:, 2]), 0.03)


def curl_comb(p, n):
    a = np.arctan2(p[:, 0], -p[:, 2])
    tail = (curl_tail(p) < 0.004)[:, None]
    way = np.stack([-np.cos(a), np.full(len(p), -0.25), -np.sin(a)], axis=1)  # neck to rump
    return np.where(tail, way * v(1, 0.3, 1), way)


def curl_hair(p, n):
    out = 0.0125 + 0.004 * smooth(0.0, 0.8, n[:, 1])
    return out * smooth(-0.002, 0.004, curl_hem(p)) * smooth(0.0, 0.012, p[:, 1])


# --- all of it -------------------------------------------------------------

BOX_H = ((-0.12, -0.085, -0.115), (0.12, 0.105, 0.11))
BOX_E = ((-0.085, -0.03, -0.1), (0.085, 0.04, -0.035))
BOX_B = ((-0.14, -0.01, -0.125), (0.14, 0.39, 0.165))
BOX_L = ((-0.045, -0.185, -0.075), (0.045, 0.045, 0.045))
BOX_C = ((-0.19, -0.008, -0.19), (0.19, 0.17, 0.19))
DOWN = lying(0, -1, 0.1)
PINK, PIPING = "#e23f8b", "#221c20"


def dyed(f, box_, step, most, color):
    c = rgb(color)
    return sculpt(f, *box_, step, most, None, lambda p, n: np.tile(c, (len(p), 1)))


def with_mouth(p):
    return np.minimum(head(p), mouth(p))


def ear_hair(p, n):
    return 0.0055 * smooth(0.003, 0.008, cup(p)) * smooth(0.074, 0.06, p[:, 1])


def leg_hair(p, n):
    return 0.0062 * smooth(-0.165, -0.13, p[:, 1])


# each on its own, so that they can be baked side by side
PIECES = {
    ("Head", "fur"): lambda: furry(sculpt(head, *BOX_H, 0.0025, 9000, with_mouth, head_paint), head_hair, head_comb),
    ("RimTop", "ink"): lambda: dyed(lambda p: rims(p, True), BOX_E, 0.0012, 1600, "#2b211f"),
    ("RimLow", "ink"): lambda: dyed(lambda p: rims(p, False), BOX_E, 0.0012, 1600, "#2b211f"),
    ("Features", "lips"): lambda: dyed(mouth, ((-0.04, -0.06, -0.105), (0.04, -0.015, -0.055)), 0.0008, 1400, "#8a564e"),
    ("Features", "nose"): lambda: dyed(nose, ((-0.016, -0.03, -0.11), (0.016, -0.006, -0.08)), 0.0009, 900, "#dd8f88"),
    ("Gape", "tongue"): lambda: sculpt(gape, GAPE - 0.022, GAPE + 0.022, 0.0012, 900, None, gape_paint),
    ("Gape", "teeth"): lambda: dyed(fangs, (GAPE - 0.026, GAPE + 0.026), 0.0007, 900, "#f6efdc"),
    ("Ear", "fur"): lambda: furry(sculpt(ear, (-0.045, -0.03, -0.04), (0.045, 0.085, 0.04), 0.0022, 1800, None, ear_paint), ear_hair, lying(0, 0.8, 0.5)),
    ("Body", "fur"): lambda: furry(sculpt(body, *BOX_B, 0.004, 9000, None, body_paint), body_hair, DOWN),
    ("Vest", "pink"): lambda: dyed(cloth(torso, vest_hem), BOX_B, 0.0022, 7000, PINK),
    ("Vest", "piping"): lambda: dyed(piping(torso, vest_hem), BOX_B, 0.0018, 5000, PIPING),
    ("Vest", "collar"): lambda: dyed(collar, BOX_B, 0.0018, 2200, "#c92f78"),
    ("Vest", "gold"): lambda: dyed(tag, ((-0.02, 0.26, -0.105), (0.02, 0.305, -0.075)), 0.001, 700, "#e3ae3c"),
    ("Foreleg", "fur"): lambda: furry(sculpt(foreleg, *BOX_L, 0.003, 3200, None, leg_paint), leg_hair, DOWN),
    ("Curl", "fur"): lambda: furry(sculpt(curl, *BOX_C, 0.004, 11000, None, curl_paint), curl_hair, curl_comb),
    ("CurlVest", "pink"): lambda: dyed(cloth(curl_trunk, curl_hem), BOX_C, 0.0025, 4000, PINK),
    ("CurlVest", "piping"): lambda: dyed(piping(curl_trunk, curl_hem), BOX_C, 0.002, 3000, PIPING),
}


def make(key):
    return PIECES[key]()


def bake():
    with Pool(3) as pool:  # the slow ones first
        made = pool.map(make, PIECES, chunksize=1)
    meshes = {}
    for (name, paint), m in zip(PIECES, made):
        meshes.setdefault(name, {})[paint] = m
    meshes = slimmed(meshes, CLOSE)
    morphed(meshes["Head"]["fur"], {"Hiss": hiss})
    write_glb(OUT / "tofu.glb", meshes)


if __name__ == "__main__":
    bake()
    print("baked tofu")
