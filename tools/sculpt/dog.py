"""Sculpts the nine dogs (docs/specs/dog-body.md) into view/models/dog_<id>.glb.

    python tools/sculpt/dog.py [mutt|galgo|... ...]

Each dog is one coat from her neck to her toes on the bones `DogBody` poses, and a head
with a jaw, a nose, lids and ears of her own. Her row in view/dog_breeds.gd says how she
is built and colored: this reads it, so a dog is changed in one place. A furry piece says
in its UVs how long the hair is and which way it lies (SkinMesh.fleece grows it). Numbers
shared with view/dog_body.gd carry its names.
"""

from __future__ import annotations

import ast
import re
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cat import furry, mix, noise, rgb  # noqa: E402
from kit import *  # noqa: E402,F403
from slim import slim  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent.parent
OUT = ROOT / "view" / "models"

CLOSE = 0.0005  # m her surface may move to save triangles: a film sees her from 1.5 m
FACE = 0.00015  # m and her face, whose markings show every triangle
TRUNK_Y = 0.4
SHOULDER, HIP = v(0.078, -0.035, -0.2), v(0.082, 0.0, 0.2)
NECK_AT, HEAD_AT = v(0, 0.03, -0.24), v(0, 0.17, -0.105)
TAIL_AT = v(0, 0.085, 0.27)
PAW_Y, UPPER, LOWER, THIGH, SHANK = 0.028, 0.18, 0.172, 0.17, 0.16
HOCK = v(0, 0.115, 0.05)
EYE_AT, EYE_R, EYE_OUT, EYE_TIP = v(0.05, 0.088, -0.07), 0.0295, 0.5, 0.16
SKULL_END = -0.1  # z where the muzzle starts
TAIL_LEAN = (1.0, -0.15, -0.15)  # rad, each link at rest
COLLAR_AT, COLLAR_TILT = v(0, 0.052, -0.038), -0.62  # DogCollar.AT, TILT
TAILS = {
    "long": ((0.12, 0.11, 0.1), (0.027, 0.026, 0.022, 0.011)),
    "stub": ((0.05,), (0.032, 0.02)),
    "short": ((0.07, 0.06), (0.026, 0.02, 0.01)),
    "brush": ((0.11, 0.1, 0.09), (0.03, 0.034, 0.03, 0.014)),
    "plume": ((0.09, 0.08, 0.07), (0.03, 0.04, 0.04, 0.026)),
}


def breeds():
    """The rows of DogBreeds.BREEDS, colors as rgb."""
    text = (ROOT / "view" / "dog_breeds.gd").read_text()
    row = text[text.index("= {", text.index("const BREEDS")) + 2 : text.index("\n}\n", text.index("const BREEDS")) + 2]
    row = re.sub(r'Color\("(#\w+)"\)', r'"\1"', row)
    row = re.sub(r"Vector2\(([^)]*)\)", r"(\1)", row).replace("true", "True")
    out = ast.literal_eval(row)
    for b in out.values():
        for key, is_ in b.items():
            if isinstance(is_, str) and is_.startswith("#"):
                b[key] = rgb(is_)
    return out


def reach_of(a, b, most):
    d = b - a
    span = np.linalg.norm(d)
    return a + d * min(1.0, most * 0.998 / span)


def bend(a, b, one, two, pole):
    """DogBody.bend: where the joint between two bones goes."""
    end = reach_of(a, b, one + two)
    span = max(np.linalg.norm(end - a), abs(one - two) + 0.001)
    way = (end - a) / np.linalg.norm(end - a)
    s = (one * one - two * two + span * span) / (2 * span)
    side = pole - way * (pole @ way)
    return a + way * s + side / np.linalg.norm(side) * np.sqrt(max(one * one - s * s, 0.0))


def ragged(p, size, salt=0.0):
    return 0.6 * noise(p, size, salt) + 0.4 * noise(p, size * 0.45, salt + 5.0)


class Dog:
    def __init__(self, key):
        b = self.b = breeds()[key]
        self.key = key
        k, self.long = b["leg"], b["length"]
        self.gx, self.gy = b["girth"]
        self.tuck = b.get("tuck", 0.0)
        self.shaggy = b.get("shaggy", 0.3)
        self.thick = 1 + (self.gx - 1) * 0.7
        self.ty = TRUNK_Y * k + 0.09 * (1 - k)
        self.mid = v(0, self.ty, 0)
        far = v(1, 1, self.long)
        self.neck = self.mid + NECK_AT * far
        self.top = self.neck + HEAD_AT * b.get("neck", 1.0)
        self.legs = []
        for i in range(4):
            side, front = (-1 if i % 2 == 0 else 1), i < 2
            hip = self.mid + (SHOULDER if front else HIP) * v(side, 1, self.long)
            root = SHOULDER if front else HIP
            ankle = v(side * root[0], PAW_Y, (root[2] + (0 if front else 0.015)) * self.long)
            if front:
                knee = bend(hip, ankle, UPPER * k, LOWER * k, v(0, 0, 1))
                self.legs.append([hip, knee, reach_of(hip, ankle, (UPPER + LOWER) * k)])
            else:
                hock = ankle + HOCK * k
                knee = bend(hip, hock, THIGH * k, SHANK * k, v(0, 0, -1))
                self.legs.append([hip, knee, hock, ankle])
        spans, self.fat = TAILS[b["tail"]]
        self.tail, lean = [self.mid + TAIL_AT * far], 0.0
        for span, more in zip(spans, TAIL_LEAN):
            lean += more
            self.tail.append(self.tail[-1] + span * v(0, np.cos(lean), np.sin(lean)))

    # --- her body ---------------------------------------------------------

    def bones(self):
        out = {"trunk": at(self.mid), "neck": at(self.neck)}
        for i, leg in enumerate(self.legs):
            for j in range(len(leg) - 1):
                out[f"leg{i}_{j}"] = hang(leg[j], leg[j + 1])
            out[f"leg{i}_{len(leg) - 1}"] = at(leg[-1])
        lean = 0.0
        for j, more in enumerate(TAIL_LEAN[: len(self.tail) - 1]):
            lean += more
            m = np.eye(4)
            m[:3, :3] = turn(lean)
            m[:3, 3] = self.tail[j]
            out[f"tail{j}"] = m
        return out

    def torso(self, p):
        q = p - self.mid
        gx, gy, far, tuck = self.gx, self.gy, self.long, self.tuck
        d = egg(q, (0, -0.008 - 0.012 * tuck, -0.155 * far), (0.108 * gx, (0.132 + 0.012 * tuck) * gy, 0.165 * far))
        d = melt(d, egg(q, (0, 0.004, -0.255 * far), (0.07 * gx, 0.085 * gy, 0.072 * far)), 0.06)
        d = melt(d, egg(q, (0, 0.016 + 0.022 * tuck, 0.05 * far), (0.09 * gx, (0.1 - 0.026 * tuck) * gy, 0.21 * far)), 0.07)
        d = melt(d, egg(q, (0, 0.016, 0.195 * far), (0.092 * gx, 0.1 * gy, 0.112 * far)), 0.06)
        spine = bone(q, (0, 0.082 * gy, -0.19 * far), (0, 0.078 * gy, 0.2 * far), 0.034, 0.036)
        return melt(d, spine, 0.06)

    def throat(self, p):
        slim = 1 + (self.gx - 1) * 0.6
        q = (p - v(self.neck[0], 0, 0)) * v(1 / slim, 1, 1)
        low = self.neck + v(0, -0.012, -0.002)
        d = bone(q, low, self.top + v(0, 0.02, 0.008), 0.08, 0.068)
        return melt(d, egg(q, self.neck + v(0, -0.05, 0.0), (0.066, 0.08, 0.05)), 0.05)

    def haunch(self, p, i):
        leg, t, side = self.legs[i], self.thick, -1 if i % 2 == 0 else 1
        way = leg[1] - leg[0]
        span = np.linalg.norm(way)
        q = (p - leg[0]) @ turn(np.arctan2(-way[2], -way[1]))
        if i < 2:
            d = egg(q, (side * 0.002, -span * 0.4, 0.0), (0.043 * t, span * 0.62, 0.058 * t))
            return melt(d, bone(p, leg[0], leg[1], 0.042 * t, 0.036 * t), 0.03)
        d = egg(q, (side * -0.002, -span * 0.36, 0.012), (0.05 * t, span * 0.72, 0.082 * t))
        return melt(d, bone(p, leg[0], leg[1], 0.05 * t, 0.043 * t), 0.03)

    def shin(self, p, i):
        """All of a leg below its elbow or knee, without the paw."""
        leg, t = self.legs[i], self.thick
        if i < 2:
            mid = leg[1] + (leg[2] - leg[1]) * 0.45
            d = tube(p, [leg[1], mid, leg[2] + v(0, 0.01, 0)], [0.037 * t, 0.03 * t, 0.025 * t], 0.01)
            return melt(d, egg(p, leg[1] + v(0, 0.004, 0.018), (0.02 * t, 0.026, 0.02)), 0.02)
        calf = leg[1] + (leg[2] - leg[1]) * 0.4 + v(0, 0, 0.008)
        d = tube(p, [leg[1], calf, leg[2]], [0.043 * t, 0.034 * t, 0.0225 * t], 0.012)
        d = melt(d, egg(p, leg[2] + v(0, 0.006, 0.008), (0.018 * t, 0.024, 0.018)), 0.015)
        return melt(d, bone(p, leg[2], leg[3] + v(0, 0.01, 0), 0.0225 * t, 0.0235 * t), 0.012)

    def paw(self, p, i):
        s = 1 + (self.thick - 1) * 0.5
        a = self.legs[i][-1]
        q = (p - v(a[0], 0, a[2])) / s
        d = egg(q, (0, 0.024, -0.008), (0.032, 0.026, 0.036))
        for x, z, r in ((-0.0255, -0.03, 0.0125), (-0.0092, -0.043, 0.0138), (0.0092, -0.043, 0.0138), (0.0255, -0.03, 0.0125)):
            toe = egg(q, (x, 0.0165, z), (r, 0.0165, 0.021), turn(0, -x * 7))
            toe = melt(toe, bone(q, (x * 0.8, 0.026, z + 0.02), (x, 0.022, z), 0.0105, 0.011), 0.006)
            d = melt(d, toe, 0.0045)
        return np.maximum(d, -q[:, 1] + 0.001) * s

    def brush(self, p):
        """Her tail."""
        return tube(p, self.tail, [f * 0.86 for f in self.fat], 0.012)

    def body(self, p):
        d = melt(self.torso(p), self.throat(p), 0.055)
        for i in range(4):
            leg = melt(self.haunch(p, i), self.shin(p, i), 0.022)
            d = melt(d, melt(leg, self.paw(p, i), 0.016), 0.042 if i < 2 else 0.05)
        return melt(d, self.brush(p), 0.03)

    def on_bones(self, m):
        """Each point goes with what it is part of, and a little with what is beside it."""
        p, names = m["pos"], list(self.bones())
        near = {"trunk": self.torso(p), "neck": self.throat(p)}
        # the trunk ends where the neck starts to turn
        up = (p - self.neck) @ v(0, 0.85, -0.53)
        near["neck"] = near["neck"] + 0.05 * smooth(0.02, -0.05, up)
        near["trunk"] = near["trunk"] + 0.06 * smooth(-0.01, 0.07, up)
        for i, leg in enumerate(self.legs):
            last = len(leg) - 1
            for j in range(last):
                r = 0.036 * self.thick if j == 0 else 0.026 * self.thick
                near[f"leg{i}_{j}"] = bone(p, leg[j], leg[j + 1], r * 1.2, r)
            near[f"leg{i}_0"] = self.haunch(p, i) + 0.012 * smooth(-0.05, 0.03, p[:, 1] - leg[0][1])
            near[f"leg{i}_{last}"] = self.paw(p, i)
        for j in range(len(self.tail) - 1):
            near[f"tail{j}"] = bone(p, self.tail[j], self.tail[j + 1], self.fat[j], self.fat[j + 1])
        w = np.stack([np.exp(-np.clip(near[n], -0.05, 1.0) / 0.011) for n in names], axis=1)
        for i in range(4):  # one leg never moves another
            other = np.sign(p[:, 0]) != (-1 if i % 2 == 0 else 1)
            for n, name in enumerate(names):
                if name.startswith(f"leg{i}_"):
                    w[other & (np.abs(p[:, 0]) > 0.004), n] = 0.0
        w = w / w.sum(axis=1, keepdims=True)
        order = np.argsort(-w, axis=1)[:, :4]
        top = np.take_along_axis(w, order, axis=1)
        top[top < 0.02] = 0.0
        m["joints"], m["weights"] = order, top / top.sum(axis=1, keepdims=True)
        return m

    def low(self, p):
        """0 at her elbows and knees, 1 at the ground."""
        return np.clip(1.0 - p[:, 1] / (self.ty * 0.52), 0.0, 1.0)

    def is_tail(self, p):
        return smooth(0.02, 0.006, self.brush(p)) * smooth(-0.005, 0.02, self.torso(p))

    def body_paint(self, p, n):
        b = self.b
        kind, mark, second = b.get("pattern", ""), b["mark"], b.get("silver", b["coat"])
        q = (p - self.mid) * v(1 / self.gx, 1 / self.gy, 1 / self.long)
        rag = ragged(p, 0.022, 1.0)
        col = mix(np.tile(b["coat"], (len(p), 1)), b["shade"], smooth(0.1, -0.8, n[:, 1]))
        leg = smooth(-0.1, -0.16, q[:, 1]) * (1 - self.is_tail(p))
        limb = b.get("limb", b["coat"])
        col = mix(col, mix(np.tile(limb, (len(p), 1)), b.get("limb_shade", b["shade"]), self.low(p) * 0.5), leg)
        # a little of every coat is lighter along the top of the back
        col = col * (1.0 + 0.07 * noise(p, 0.05, 3.0)[:, None] + 0.05 * rag[:, None])
        if kind == "sable":  # dark-tipped along the back, white underneath
            col = mix(col, second, smooth(0.45, 0.95, n[:, 1] + 0.12 * rag) * 0.4 * (1 - leg))
            under = smooth(-0.02, -0.055, q[:, 1] + 0.016 * rag - 0.05 * smooth(-0.2, -0.3, q[:, 2]))
            col = mix(col, mark, under * (1 - leg))
            if self.b.get("socks", 0) > 0.3:  # a ruff, all the way round
                ruff = smooth(0.05, 0.0, np.abs(q[:, 2] + 0.24 + 0.35 * np.minimum(q[:, 1], 0.1)) - 0.035 + 0.02 * rag)
                col = mix(col, mark, ruff)
        elif kind == "tiger":
            run = p[:, 2] * 165.0 + np.abs(p[:, 0]) * 30.0 + p[:, 1] * 40.0 + 2.0 * noise(p, 0.07, 2.0)
            stripe = smooth(0.35, 0.8, np.sin(run) + 0.35 * rag)
            col = mix(col, second, stripe * smooth(-0.9, -0.3, n[:, 1]) * (1 - 0.45 * self.low(p)) * 0.85)
        elif kind == "pied":
            blot = noise(p * v(0.7, 0.8, 1.0), 0.068, 4.1) + 0.16 * rag
            white = np.maximum(smooth(0.26, 0.34, blot), smooth(-0.045, -0.06, q[:, 1] + 0.012 * rag))
            col = mix(col, second, white * (1 - leg * 0.9))
        elif kind == "saddle":  # a white dog in a dark coat that stops at her ribs
            back = smooth(0.0, 0.03, q[:, 1] + 0.02 * rag - 0.01 + 0.4 * np.maximum(-q[:, 2] - 0.16, 0))
            back *= smooth(0.27, 0.24, q[:, 2] + 0.01 * rag)
            col = mix(np.tile(b["limb"], (len(p), 1)), col, back * (1 - leg))
            spots = smooth(0.62, 0.72, noise(p, 0.03, 9.0) + 0.1 * rag) * leg
            col = mix(col, second, spots * 0.9)
        else:  # silver hairs behind the shoulders and on the haunches, not the back
            side = smooth(0.8, 0.2, n[:, 1]) * smooth(-0.95, -0.3, n[:, 1])
            where = np.maximum(smooth(0.1, 0.0, np.abs(q[:, 2] + 0.16)), smooth(0.09, 0.0, np.abs(q[:, 2] - 0.2)) * 0.8)
            col = mix(col, second, side * where * (0.5 + 0.5 * rag) * b.get("brindle", 0.0) * 0.8)
        # the white flash on her chest
        flash = np.abs(p[:, 0]) / 0.05 + np.abs(q[:, 1] + 0.03) / 0.12 + 0.18 * rag
        ahead = smooth(-0.2, -0.24, q[:, 2]) * smooth(-0.2, -0.4, n[:, 2])
        col = mix(col, mark, smooth(1.15, 0.9, flash) * ahead)
        socks = b.get("socks", 0.0)
        if socks > 0:
            col = mix(col, mark, smooth(1 - socks - 0.05, 1 - socks + 0.05, self.low(p) + 0.05 * rag) * leg)
        else:  # only her toes
            toes = np.min([np.abs(p[:, 2] - a[-1][2] + 0.045) for a in self.legs], axis=0)
            col = mix(col, mark, smooth(0.04, 0.03, toes + 0.004 * rag) * smooth(0.05, 0.035, p[:, 1]) * (0.0 if self.key == "bulldog" else 1.0))
        tail = self.is_tail(p)
        if self.b["tail"] in ("long", "brush") and self.key != "mutt":
            end = np.linalg.norm(p - self.tail[-1], axis=1)
            col = mix(col, mark, tail * smooth(0.075, 0.05, end + 0.012 * rag))
        return np.clip(col, 0, 1)

    def body_hair(self, p, n):
        s, q = self.shaggy, p - self.mid
        front = smooth(-0.05, -0.26, q[:, 2])
        out = 0.0042 + s * (0.013 + 0.019 * np.maximum(front, smooth(0.0, -0.8, n[:, 1])))
        down = self.low(p)
        leg = smooth(-0.1, -0.16, q[:, 1]) * (1 - self.is_tail(p))
        behind = smooth(0.1, 0.7, n[:, 2])
        out = out * (1 - leg) + leg * (0.0036 + s * (0.012 + 0.012 * behind))
        out = np.where(down > 0.8, out * (1 - 0.75 * smooth(0.8, 0.95, down)), out)
        tail = self.is_tail(p)
        out = out * (1 - tail) + tail * (0.0055 + s * 0.03)
        # short under the collar, and none under her feet
        up = (p - self.neck) @ v(0, 0.85, -0.53)
        here = (p - self.neck - COLLAR_AT) @ turn(COLLAR_TILT)[:, 1]
        out *= 1 - 0.7 * smooth(0.034, 0.014, np.abs(here)) * smooth(-0.02, 0.0, up)
        return out * smooth(0.001, 0.012, p[:, 1])

    def body_comb(self, p, n):
        q = p - self.mid
        leg = (smooth(-0.07, -0.16, q[:, 1]) * (1 - self.is_tail(p)))[:, None]
        chest = smooth(-0.16, -0.27, q[:, 2])[:, None]
        way = np.tile(v(0, -0.42, 0.9), (len(p), 1))
        way = way * (1 - chest) + v(0, -1.0, 0.12) * chest
        way = way * (1 - leg) + v(0, -1.0, 0.25) * leg
        tail = self.is_tail(p)[:, None]
        along = self.tail[-1] - self.tail[0]
        way = way * (1 - tail) + (along / np.linalg.norm(along) + v(0, -0.35, 0.3)) * tail
        # no two hairs quite alike
        return way + 0.16 * np.stack([noise(p, 0.03, 1.0), noise(p, 0.03, 2.0), noise(p, 0.03, 3.0)], axis=1)


class Face:
    """Her head, from its joint, as big as Millie's: DogBody scales it."""

    def __init__(self, key):
        b = self.b = breeds()[key]
        self.key = key
        self.wide, self.dome = b.get("skull", 1.0), b.get("dome", 1.0)
        self.sx, self.sy = b.get("snout", (self.wide * 0.97, 1.0))
        self.reach = b["muzzle"]
        self.tip = SKULL_END + (-0.25 - SKULL_END) * self.reach
        self.shaggy = b.get("shaggy", 0.3)
        self.r = EYE_R * b.get("eye", 1.0)
        self.eye = EYE_AT * v(1 + (self.wide - 1) * 0.6, 1, 1)
        self.flat = smooth(0.7, 0.5, self.reach)  # a pushed-in face
        self.ear_big = b.get("ear_size", 1.0)

    # --- bone and lips ------------------------------------------------------

    def frame(self, side):
        return turn(EYE_TIP * 0.5, -side * EYE_OUT, 0.0) @ turn(0, 0, side * EYE_TIP)

    def skull(self, p):
        w, h = self.wide, self.dome
        d = egg(p, (0, 0.052 + 0.012 * (h - 1), 0.008), (0.088 * w, 0.087 * h, 0.09))
        for s in (-1, 1):
            d = melt(d, egg(p, (s * 0.046 * w, 0.014, -0.03), (0.04 * w, 0.046, 0.056)), 0.045)
            d = melt(d, egg(p, (s * 0.034 * w, 0.112 * (1 + (h - 1) * 0.4), -0.062), (0.03, 0.017, 0.026)), 0.028)
        # a shallow furrow up the forehead
        return carve(d, bone(p, (0, 0.118 * h, -0.098), (0, 0.15 * h, -0.05), 0.012, 0.01), 0.03)

    def snout(self, p):
        sx, sy, tip = self.sx, self.sy, self.tip
        q = p * v(1 / sx, 1 / sy, 1)
        flat = self.flat
        d = bone(q, (0, 0.026, -0.05), (0, 0.006, tip + 0.045), 0.056, 0.042)
        d = melt(d, bone(q, (0, 0.062 - 0.01 * flat, -0.07), (0, 0.024, tip + 0.024), 0.021, 0.02), 0.03)
        for s in (-1, 1):  # the lips, fuller toward the front
            d = melt(d, bone(q, (s * 0.02, -0.006, tip + 0.04), (s * 0.034, -0.009, tip + 0.1), 0.0265, 0.02), 0.02)
        if flat > 0.5:  # jowls, and two folds over the nose
            for s in (-1, 1):
                d = melt(d, egg(q, (s * 0.034, -0.03, tip + 0.045), (0.026, 0.036, 0.036)), 0.02)
            for y, z in ((0.052, 0.012), (0.07, 0.024)):
                d = melt(d, tube(q, [v(-0.036, y - 0.016, tip + z + 0.022), v(0, y, tip + z), v(0.036, y - 0.016, tip + z + 0.022)], [0.003, 0.0085, 0.003], 0.004), 0.014)
        return d * min(sx, sy, 1.0)

    def almond(self, p, side):
        """How far outside the opening of the lids, seen along the eye."""
        q = (p - self.eye * v(side, 1, 1)) @ self.frame(side) / self.r
        x, y = q[:, 0] * side, q[:, 1]
        top = np.hypot(x * 0.94, y + 0.2) - 0.98
        low = np.hypot(x * 0.94, y - 0.3) - 0.98
        return np.maximum(np.maximum(top, low), q[:, 2] + 0.12) * self.r

    def bare(self, p):
        """The head before its eyes are opened."""
        d = melt(self.skull(p), self.snout(p), 0.05)
        for s in (-1, 1):
            d = melt(d, egg(p, self.eye * v(s, 1, 1), (self.r + 0.0028,) * 3), 0.022)
        return d

    def mouth(self, p):
        """How far above the line of her mouth: it runs back from under her nose and up
        at the corner."""
        z, back = p[:, 2] - self.tip, self.corner() - self.tip
        u = np.clip(z / back, 0, 1)
        side = np.clip(np.abs(p[:, 0]) / (0.034 * self.sx), 0, 1)
        line = -0.0245 - 0.0065 * smooth(0.0, 0.5, u) * smooth(1.0, 0.55, u) + 0.021 * smooth(0.55, 1.0, u)
        line = line + 0.005 * side * smooth(0.45, 0.0, u)  # up to either side of the nose
        return p[:, 1] - line * self.sy

    def corner(self):
        return min(self.tip + 0.135, -0.045)

    def head(self, p):
        d = self.bare(p)
        for s in (-1, 1):
            d = carve(d, self.almond(p, s), 0.0025)
        # the lips end a little under the line of the mouth; a bulldog's hang
        under = -(self.mouth(p) + 0.005 + 0.035 * self.flat)
        ahead = (p[:, 2] - self.corner()) * 0.5
        d = carve(d, -np.minimum(under, -ahead), 0.006)
        # hollow between the lips, for the jaw
        sx, sy, tip = self.sx, self.sy, self.tip
        inside = bone(p * v(0.8 / sx, 1 / sy, 1), (0, -0.034, self.corner()), (0, -0.036, tip + 0.041), 0.031, 0.0165)
        return carve(d, np.maximum(inside, p[:, 2] - self.corner()), 0.004)

    def chin(self, p):
        """Her lower jaw, as it lies closed."""
        sx, sy, tip = self.sx, self.sy, self.tip
        q = p * v(0.76 / sx, 1 / sy, 1)
        d = bone(q, (0, -0.012, self.corner() + 0.02), (0, -0.034 - 0.006 * self.flat, tip + 0.043 - 0.013 * self.flat), 0.031, 0.0185 + 0.004 * self.flat)
        d = np.maximum(d, self.mouth(p) - 0.0015)
        bowl = bone(q, (0, -0.005, self.corner()), (0, -0.022, tip + 0.05), 0.022, 0.011)
        return carve(d, bowl, 0.004)

    def tongue(self, p):
        """From the back of her jaw to just short of her teeth."""
        sx, sy, tip = self.sx, self.sy, self.tip
        q = p * v(1 / sx, 1 / sy, 1)
        a, c = v(0, -0.02, self.corner()), v(0, -0.0285, tip + 0.034)
        d = bone(q * v(0.62, 1, 1), a * v(1, 1, 1), c, 0.0085, 0.0095)
        return carve(d, bone(q, a + v(0, 0.011, 0), c + v(0, 0.0105, 0.01), 0.003, 0.003), 0.006)

    def nose(self, p):
        q = (p - v(0, 0.021 * self.sy, self.tip - 0.001)) / (1 + 0.25 * self.flat)
        d = egg(q, (0, 0.0, 0.004), (0.0245, 0.0165, 0.0155))
        d = melt(d, egg(q, (0, 0.006, 0.01), (0.021, 0.0115, 0.0145)), 0.008)
        d = melt(d, bone(q, (0, -0.008, -0.003), (0, -0.02, 0.0015), 0.007, 0.004), 0.008)
        for s in (-1, 1):  # nostrils, each with a slit to the side
            d = carve(d, egg(q, (s * 0.0098, 0.0005, -0.0125), (0.0052, 0.0046, 0.008)), 0.003)
            d = carve(d, bone(q, (s * 0.012, -0.001, -0.011), (s * 0.0225, -0.0045, -0.003), 0.0026, 0.0014), 0.002)
        return carve(d, bone(q, (0, 0.004, -0.0135), (0, -0.022, -0.006), 0.0012, 0.0012), 0.002)

    def rims(self, p, top):
        """A dark line along a lid, where the coat stops."""
        d = None
        for s in (-1, 1):
            q = (p - self.eye * v(s, 1, 1)) @ self.frame(s) / self.r
            half = q[:, 1] if top else -q[:, 1]
            e = np.hypot(self.almond(p, s), np.linalg.norm(q, axis=1) * self.r - self.r - 0.0012)
            e = np.maximum(e - (0.0024 if top else 0.0017), np.maximum(-half * self.r - 0.0005, q[:, 2] * self.r + 0.001))
            d = e if d is None else np.minimum(d, e)
        return d

    def arch(self, u, upper):
        """A point of a row of teeth, u from -1 at her left corner round the front to 1."""
        sx, sy, tip = self.sx, self.sy, self.tip
        wide = (0.0265 if upper else 0.0215) * sx
        a = u * np.pi / 2
        back = self.corner() + 0.004 - (tip + 0.014)
        x = wide * np.sign(u) * np.abs(np.sin(a)) ** 0.62
        z = tip + (0.014 if upper else 0.019) + 0.02 * self.flat + back * (1 - np.cos(a)) ** 1.25 * 0.86
        y = (-0.0205 if upper else -0.0305) * sy + 0.0125 * smooth(0.6, 1.0, abs(u)) * sy
        return v(x, y, z)

    def teeth(self, p, upper):
        """Small ones in front, a fang either side and a saw behind; the gum they stand in."""
        down = -1.0 if upper else 1.0
        d = tube(p, [self.arch(u, upper) + v(0, -down * 0.0035, 0) for u in np.linspace(-1, 1, 15)], [0.0042] * 15, 0.003)
        for s in (-1, 1):
            for u, tall, fat in ((0.05, 0.0055, 0.0023), (0.15, 0.0058, 0.0025), (0.25, 0.0062, 0.0026), (0.39, 0.0135, 0.0036), (0.53, 0.0058, 0.0031), (0.64, 0.0066, 0.0035), (0.75, 0.0076, 0.004), (0.86, 0.007, 0.0042)):
                a = self.arch(s * (u - (0.0 if upper else 0.035)), upper)
                out = v(s * 0.0012, 0, -0.0006) if u == 0.39 else v(0, 0, 0)
                d = np.minimum(d, bone(p, a, a + v(0, down * tall, 0) + out, fat, 0.0008))
        return d

    def teeth_paint(self, upper):
        sign = 1.0 if upper else -1.0

        def paint(p, n):
            gum = np.full(len(p), 1.0)
            for u in np.linspace(-1, 1, 41):
                q = p - self.arch(u, upper)
                gum = np.minimum(gum, sign * q[:, 1] + 3 * np.hypot(q[:, 0], q[:, 2]))
            return mix(np.tile(rgb("#f6efdc"), (len(p), 1)), rgb("#7d3a40"), smooth(0.0016, 0.0032, gum))

        return paint

    # --- what it can do -------------------------------------------------------

    def snarl(self, p):
        """The lips drawn up off the teeth, and the nose in wrinkles."""
        ax, z = np.abs(p[:, 0]), p[:, 2] - self.tip
        front = smooth(0.125, 0.07, z) * smooth(self.corner() + 0.012, self.corner() - 0.02, p[:, 2])
        lip = smooth(0.036, 0.002, self.mouth(p)) * front * (0.4 + 0.6 * smooth(0.004, 0.018, ax))
        ridge = np.exp(-(((ax - 0.018) / 0.014) ** 2)) * smooth(0.02, 0.035, z) * smooth(0.095, 0.07, z) * smooth(0.015, 0.03, p[:, 1])
        up = (0.0145 * (1 + 0.8 * self.flat) * lip + 0.0034 * ridge * np.sin(z * 2 * np.pi / 0.0165)) * self.sy
        return np.stack([np.sign(p[:, 0]) * 0.0045 * lip, up, 0.004 * lip], axis=1) * self.clear(p)[:, None] ** 0.3

    def smile(self, p):
        """The corners of the mouth back and up, and the cheeks with them."""
        ax = np.abs(p[:, 0])
        at_ = v(0.046 * self.sx, -0.006, self.corner() - 0.008)
        w = np.exp(-(np.sum(((np.stack([ax, p[:, 1], p[:, 2]], axis=1) - at_) / v(0.034, 0.024, 0.036)) ** 2, axis=1)))
        return np.stack([np.sign(p[:, 0]) * 0.005 * w, 0.0125 * w, 0.0075 * w], axis=1) * self.clear(p)[:, None]

    def worry(self, p):
        """The inner ends of the brows up."""
        ax = np.abs(p[:, 0])
        high = smooth(0.1, 0.118, p[:, 1]) * smooth(-0.02, -0.05, p[:, 2])
        inner = np.exp(-(((ax - 0.022) / 0.016) ** 2)) * high
        outer = np.exp(-(((ax - 0.064) / 0.016) ** 2)) * high
        return np.stack([np.zeros(len(p)), 0.0125 * inner - 0.005 * outer, -0.003 * inner], axis=1) * self.clear(p)[:, None]

    def frown(self, p):
        """The brows down and together."""
        ax = np.abs(p[:, 0])
        high = smooth(0.098, 0.116, p[:, 1]) * smooth(-0.02, -0.05, p[:, 2])
        inner = np.exp(-(((ax - 0.026) / 0.02) ** 2)) * high
        return np.stack([-np.sign(p[:, 0]) * 0.004 * inner, -0.0095 * inner, -0.0065 * inner], axis=1) * self.clear(p)[:, None] ** 0.5

    def tongue_to(self, path):
        """Her tongue laid along another curve: points from its root to its tip."""
        root, end = self.corner(), self.tip + 0.034
        path = np.asarray(path)

        def move(p):
            u = np.clip((p[:, 2] - root) / (end - root), 0, 1.08)
            at_ = u * (len(path) - 1)
            i = np.clip(at_.astype(int), 0, len(path) - 2)
            t = (at_ - i)[:, None]
            way = path[i + 1] - path[i]
            goes = path[i] + way * t
            up = np.stack([np.zeros(len(p)), -way[:, 2], way[:, 1]], axis=1)
            up /= np.maximum(np.linalg.norm(up, axis=1, keepdims=True), 1e-9)
            mid = (-0.02 - 0.0085 * u) * self.sy
            return goes + up * (p[:, 1] - mid)[:, None] * 0.55 + v(1, 0, 0) * p[:, :1] * 1.0 - p

        return move

    def tongue_moves(self):
        y, z, c = self.sy, self.tip, self.corner()
        out = [(0, -0.02 * y, c), (0, -0.019 * y, (c + z) / 2), (0, -0.0165 * y, z + 0.03), (0, -0.017 * y, z + 0.014), (0, -0.026 * y, z + 0.004), (0, -0.043 * y, z + 0.0005), (0, -0.062 * y, z + 0.002)]
        lick = [(0, -0.02 * y, c), (0, -0.018 * y, (c + z) / 2), (0, -0.018 * y, z + 0.02), (0, -0.016 * y, z - 0.008), (0, -0.002 * y, z - 0.019), (0, 0.016 * y, z - 0.0205), (0, 0.032 * y, z - 0.014)]
        return {"Out": self.tongue_to(out), "Lick": self.tongue_to(lick)}

    # --- its coat -----------------------------------------------------------

    def jawed(self, p):
        """1 inside the mouth, where there is no hair."""
        sx = self.sx
        q = p * v(1 / sx, 1 / self.sy, 1)
        return smooth(0.027, 0.023, np.abs(q[:, 0])) * smooth(self.corner() + 0.006, self.corner() - 0.004, p[:, 2])

    def paint(self, p, n):
        b, tip = self.b, self.tip
        coat, shade, mark = b["coat"], b["shade"], b["mark"]
        grey, old = b["muzzle_color"], b["grizzle"]
        silver, second = b.get("silver", grey), b.get("silver", coat)
        beard, kind = b.get("beard", grey), b.get("pattern", "")
        rag = ragged(p, 0.016, 2.0)
        ax = np.abs(p[:, 0])
        col = mix(np.tile(coat, (len(p), 1)), shade, smooth(0.0, -0.8, n[:, 1]))
        col = col * (1 + 0.05 * rag[:, None])
        if kind == "tiger":
            stripe = smooth(0.3, 0.8, np.sin(p[:, 2] * 95 + ax * 60 + 2 * noise(p, 0.04, 1.0)) + 0.3 * rag)
            col = mix(col, second, stripe * 0.6 * smooth(-0.07, -0.02, p[:, 2]))
        crown = smooth(0.1, 0.7, n[:, 1]) * smooth(0.1, 0.04, p[:, 2])
        col = mix(col, silver, crown * old * (0.7 + 0.3 * rag))
        # the pale muzzle, reaching up round the eyes
        up = np.abs(p[:, 1] - 0.03)
        face = smooth(-0.06, -0.1, p[:, 2] + up * 0.35 + 0.012 * rag)
        if self.key == "chihuahua":
            face = face * 0.8
        col = mix(col, grey, face)
        col = mix(col, beard, face * smooth(0.1, -0.6, n[:, 1]))
        if kind == "saddle":  # tan cheeks and two tan spots over the eyes
            tan = b["silver"]
            spot = smooth(0.0175, 0.012, np.hypot(ax - 0.03, p[:, 1] - 0.128))
            col = mix(col, tan, np.maximum(spot, smooth(0.035, 0.0, p[:, 1] + 0.012 * rag) * smooth(0.03, -0.02, p[:, 2])))
        if kind in ("sable", "pied", "saddle") or self.key == "galgo":
            under = smooth(-0.005, -0.03, p[:, 1] + 0.01 * rag) * smooth(0.0, 0.05, p[:, 2] - tip - 0.1)
            col = mix(col, mark, under * (0.9 if kind != "saddle" else 0.0))
        # the blaze between the eyes
        stripe = b.get("blaze", 1.0)
        if stripe > 0 and old == 0.0:
            half = 0.0125 * stripe * (1 + 0.9 * smooth(-0.09, -0.16, p[:, 2]) - 0.5 * smooth(0.11, 0.14, p[:, 1]))
            blaze = smooth(half + 0.003, half - 0.003, ax + 0.003 * rag) * smooth(0.0, 0.3, n[:, 1] - n[:, 2] * 0.8)
            col = mix(col, mark, blaze * smooth(0.02, -0.02, p[:, 2]))
        if b.get("mask") is not None:
            col = mix(col, b["mask"], self.mask(p, n))
        if self.flat > 0.5:  # a dark mask round a pushed-in muzzle
            col = mix(col, grey, smooth(-0.1, -0.12, p[:, 2] + 0.01 * rag) * 0.9)
        dark = smooth(0.0125, 0.0045, np.min([np.abs(self.almond(p, s)) for s in (-1, 1)], axis=0))
        col = mix(col, rgb("#241a18"), dark * (0.45 if self.shaggy > 0.8 else 0.6))
        lips = smooth(0.005, 0.001, np.abs(self.mouth(p))) * smooth(self.corner() + 0.012, self.corner() - 0.004, p[:, 2])
        col = mix(col, rgb("#2c1f20"), lips * 0.85)
        return np.clip(mix(col, rgb("#3c1d22"), self.jawed(p) * smooth(-0.45, -0.75, n[:, 1]) * smooth(0.012, 0.0, self.mouth(p))), 0, 1)

    def mask(self, p, n):
        """How black Millie's face is there: round the eyes and back to the ears, down the
        sides of the muzzle, and in streaks through the silver."""
        side = np.abs(p * v(1, 0, 0)) + p * v(0, 1, 1)
        streak = 0.5 + 0.5 * ragged(p * v(1, 1, 0.5), 0.012, 7.0)
        eye = smooth(0.07, 0.04, np.linalg.norm(side - v(0.056, 0.09, -0.085), axis=1))
        temple = smooth(0.045, 0.01, np.abs(p[:, 1] - 0.055)) * smooth(0.045, 0.075, side[:, 0])
        cheek = smooth(-0.1, -0.135, p[:, 2]) * smooth(0.55, 0.3, np.abs(n[:, 1] + 0.05))
        bridge = smooth(-0.12, -0.19, p[:, 2]) * smooth(0.4, 0.8, n[:, 1]) * 0.5
        solid = np.max([eye, temple * 0.8, cheek * 0.75, bridge], axis=0)
        chin = smooth(-0.35, -0.6, n[:, 1])
        return np.clip(solid * (0.75 + 0.25 * streak) + 0.3 * streak, 0, 0.94) * (1 - chin)

    def clear(self, p):
        """0 beside an eye or the nose, where no hair may be: it would grow over them."""
        open_ = np.min([self.almond(p, s) for s in (-1, 1)], axis=0)
        out = smooth(0.002, 0.016, open_)
        return out * smooth(0.001, 0.011, self.nose(p))

    def hair(self, p, n):
        s, tip, ax = self.shaggy, self.tip, np.abs(p[:, 0])
        snout = smooth(-0.075, -0.115, p[:, 2])
        jaw = snout * smooth(0.25, -0.5, n[:, 1])
        crown = smooth(0.4, 0.9, n[:, 1]) * smooth(0.09, 0.0, np.abs(p[:, 2]))
        cheek = smooth(-0.05, 0.03, p[:, 2]) * smooth(0.06, 0.0, p[:, 1])
        brow = smooth(0.02, 0.008, np.hypot(ax - 0.045, (p[:, 1] - 0.128) * 1.2)) * smooth(-0.045, -0.065, p[:, 2])
        out = 0.0038 + s * (0.011 + 0.032 * jaw + 0.012 * crown + 0.012 * cheek)
        out = out * (1 - snout * smooth(0.2, 0.7, n[:, 1]) * 0.62) + self.b.get("brow", 0.0) * 0.022 * brow
        if s < 0.5:
            out *= 1 - 0.45 * snout
        if self.key == "bichon":  # a powder puff
            out = np.where(snout < 0.5, out * 1.25, out * 0.8)
        lip = smooth(0.0, 0.006, self.mouth(p)) if s < 0.5 else 1.0
        inside = self.jawed(p) * smooth(-0.3, -0.6, n[:, 1]) * smooth(0.014, 0.004, self.mouth(p))
        return np.minimum(out, 0.05) * self.clear(p) * (1 - inside) * np.maximum(lip, 0.25)

    def comb(self, p, n):
        snout = smooth(-0.07, -0.12, p[:, 2])[:, None]
        beard = (snout[:, 0] * smooth(0.3, -0.3, n[:, 1]) * smooth(0.5, 0.9, self.shaggy))[:, None]
        out = np.stack([np.sign(p[:, 0]) * 0.35, np.full(len(p), -0.15), np.ones(len(p))], axis=1)
        out = out * (1 - snout) + np.stack([np.sign(p[:, 0]) * 0.5, np.full(len(p), -0.25), np.ones(len(p))], axis=1) * snout
        low = smooth(0.05, 0.0, p[:, 1])[:, None] * (1 - snout)
        out = out * (1 - low) + v(0, -0.9, 0.5) * low
        out = out * (1 - beard) + v(0, -1.0, -0.22) * beard
        brow = (smooth(0.024, 0.01, np.hypot(np.abs(p[:, 0]) - 0.045, p[:, 1] - 0.128)) * smooth(-0.045, -0.065, p[:, 2]))[:, None]
        if self.b.get("brow"):
            away = np.stack([np.sign(p[:, 0]) * 0.8, np.full(len(p), 0.3), np.full(len(p), -0.7)], axis=1)
            out = out * (1 - brow) + away * brow
        return out + 0.18 * np.stack([noise(p, 0.018, 1.0), noise(p, 0.018, 2.0), noise(p, 0.018, 3.0)], axis=1)

    def chin_hair(self, p, n):
        s = self.shaggy
        under = smooth(0.2, -0.5, n[:, 1])
        return (0.003 + (s * (0.008 + 0.03 * under) if s > 0.8 else s * 0.005)) * smooth(-0.001, -0.009, self.mouth(p)) * (1 - self.jawed(p) * smooth(0.0, 0.4, n[:, 1]))

    def chin_paint(self, p, n):
        col = np.tile(self.b.get("beard", self.b["muzzle_color"]), (len(p), 1)) * (1 + 0.05 * ragged(p, 0.016, 4.0)[:, None])
        if self.flat > 0.5:
            col = mix(col, self.b["coat"], smooth(0.02, 0.06, p[:, 2] - self.tip) * 0.6)
        lips = smooth(-0.0085, -0.004, self.mouth(p))
        col = mix(col, rgb("#2c1f20"), lips * 0.9)
        return np.clip(mix(col, rgb("#331a1e"), self.jawed(p) * smooth(0.1, 0.5, n[:, 1])), 0, 1)

    # --- ears, each from its own joint ------------------------------------------

    def ear(self, p):
        """A leaf of skin, cupped forward: how wide and how thick it is up its length."""
        kind = self.b["ear"]
        y = p[:, 1]
        if kind == "drop":
            u = np.clip(-(y - 0.012) / 0.15, 0, 1)
            wide = np.interp(u, [0, 0.15, 0.45, 0.75, 0.93, 1], [0.02, 0.036, 0.046, 0.04, 0.02, 0.001])
            thick, bow = np.interp(u, [0, 0.3, 1], [0.012, 0.0075, 0.005]), -2.0
            past = np.maximum(y - 0.012, -0.138 - y)
        elif kind == "fold":
            u = np.clip((y + 0.025) / 0.112, 0, 1)
            wide = np.interp(u, [0, 0.3, 0.7, 0.93, 1], [0.036, 0.05, 0.049, 0.037, 0.022])
            thick, bow = np.interp(u, [0, 0.4, 1], [0.019, 0.009, 0.0075]), 5.5
            past = np.maximum(-0.025 - y, y - 0.087)
        else:
            tall = 0.158 if kind == "up" else 0.15
            u = np.clip((y + 0.025) / (tall + 0.025), 0, 1)
            at_ = [0, 0.2, 0.45, 0.7, 0.88, 1]
            wide = np.interp(u, at_, [0.036, 0.05, 0.047, 0.032, 0.016, 0.001] if kind == "up" else [0.038, 0.05, 0.05, 0.044, 0.031, 0.002])
            thick, bow = np.interp(u, [0, 0.35, 1], [0.02, 0.0085, 0.005]), 7.0
            past = np.maximum(-0.025 - y, y - tall)
        lie = p[:, 2] + bow * p[:, 0] ** 2 - bow * 0.0011
        d = (np.sqrt((p[:, 0] / np.maximum(wide, 0.001)) ** 2 + (lie / thick) ** 2) - 1.0) * thick * 0.8
        return np.maximum(d, past)

    def flap(self, p):
        """What is past the fold, hanging forward and down."""
        s = np.clip(-p[:, 2] / 0.085, -0.2, 1.05)
        arch = 0.008 - 0.085 * np.maximum(s, 0) ** 1.7
        wide = np.interp(s, [-0.2, 0, 0.3, 0.65, 0.9, 1.0], [0.03, 0.043, 0.05, 0.036, 0.016, 0.001])
        thick = np.interp(s, [-0.2, 0.2, 1], [0.008, 0.0068, 0.0045])
        lie = (p[:, 1] - arch + 3.0 * p[:, 0] ** 2) * np.interp(s, [0, 0.5, 1], [1.0, 0.8, 0.6])
        d = (np.sqrt((p[:, 0] / np.maximum(wide, 0.001)) ** 2 + (lie / thick) ** 2) - 1.0) * thick * 0.8
        return np.maximum(d, np.maximum(p[:, 2] - 0.014, -0.085 - p[:, 2]))

    def ear_front(self, p, n):
        kind = self.b["ear"]
        return smooth(0.25, 0.6, -n[:, 2] if kind != "drop" else np.zeros(len(p)))

    def ear_paint(self, p, n):
        b = self.b
        coat = b.get("ear_color", b["coat"])
        if self.key in ("podenco", "corgi", "chihuahua", "ratonero"):
            coat = b["coat"]
        col = np.tile(coat, (len(p), 1)) * (0.94 + 0.08 * ragged(p, 0.016, 6.0)[:, None])
        if b["ear"] == "drop":
            col = mix(col, b["shade"], smooth(-0.06, -0.12, p[:, 1]) * 0.5)
        pink = b.get("ear_in", mixed(coat, rgb("#c99a8c"), 0.35))
        u = np.abs(p[:, 0]) / 0.045
        pink = pink * (0.62 + 0.38 * smooth(0.0, 0.07, p[:, 1]) * smooth(-0.1, 0.5, u))[:, None]
        return np.clip(mix(col, pink, self.ear_front(p, n) * smooth(0.95, 0.6, u)), 0, 1)

    def flap_paint(self, p, n):
        """Coat outside, which is up, and skin under."""
        b = self.b
        col = np.tile(b.get("ear_color", b["coat"]), (len(p), 1)) * (0.94 + 0.08 * ragged(p, 0.016, 6.0)[:, None])
        pink = b.get("ear_in", mixed(b["coat"], rgb("#c99a8c"), 0.35))
        return np.clip(mix(col, pink, smooth(0.0, -0.5, n[:, 1]) * smooth(1.0, 0.7, np.abs(p[:, 0]) / 0.045)), 0, 1)

    def flap_hair(self, p, n):
        return (0.003 + self.shaggy * 0.009) * (1 - 0.7 * smooth(0.0, -0.5, n[:, 1]))

    def ear_hair(self, p, n):
        s = self.shaggy
        edge = smooth(0.02, 0.042, np.abs(p[:, 0]))
        out = 0.003 + s * (0.006 + 0.008 * edge)
        if self.key in ("gos", "bichon"):
            out = out + 0.014 * s
        return out * (1 - 0.72 * self.ear_front(p, n) * smooth(0.045, 0.02, np.abs(p[:, 0])))


def mixed(a, b, t):
    return a + (b - a) * t


def flat(color):
    c = rgb(color)
    return lambda p, n: np.tile(c, (len(p), 1))


def pieces(key):
    d, f = Dog(key), Face(key)
    sx, tip = max(f.sx, f.wide, 1.0), f.tip
    top = d.tail[-1][1] + 0.04
    box_b = ((-0.19 * d.gx, 0.0, d.top[2] - 0.13), (0.19 * d.gx, max(top, d.top[1] + 0.13), d.tail[-1][2] + 0.08))
    box_h = ((-0.13 * sx, -0.1 * max(f.sy, 1), tip - 0.03), (0.13 * sx, 0.17 * f.dome, 0.13))
    box_j = ((-0.06 * sx, -0.095 * max(f.sy, 1), tip - 0.03), (0.06 * sx, 0.03, 0.03))
    e = f.eye
    box_e = ((-e[0] - 0.05, e[1] - 0.05, e[2] - 0.05), (e[0] + 0.05, e[1] + 0.05, e[2] + 0.04))
    box_n = ((-0.04, -0.02, tip - 0.035), (0.04, 0.06, tip + 0.04))
    whole = lambda p: np.minimum(np.minimum(f.head(p), f.chin(p)), f.nose(p))  # noqa: E731
    down = -0.17 if f.b["ear"] == "drop" else -0.035
    lie = (lambda p, n: np.tile(v(0, -1, 0.12), (len(p), 1))) if f.b["ear"] == "drop" else (lambda p, n: np.stack([p[:, 0] * 14, np.ones(len(p)), np.full(len(p), 0.35)], axis=1))
    out = {
        ("Body", "fur"): lambda: d.on_bones(furry(sculpt(d.body, *box_b, 0.0062, 6800, None, d.body_paint), d.body_hair, d.body_comb)),
        ("Head", "fur"): lambda: morphed(furry(sculpt(f.head, *box_h, 0.0031, 5600, whole, f.paint), f.hair, f.comb), {"Snarl": f.snarl, "Smile": f.smile, "Worry": f.worry, "Frown": f.frown}),
        ("Jaw", "fur"): lambda: furry(sculpt(f.chin, *box_j, 0.0026, 1100, whole, f.chin_paint), f.chin_hair, lambda p, n: np.tile(v(0, -1.0, -0.1 if f.shaggy > 0.8 else 0.6), (len(p), 1))),
        ("Tongue", "tongue"): lambda: morphed(sculpt(f.tongue, *box_j, 0.0018, 1100, None, flat("#e57f8c")), f.tongue_moves()),
        ("TeethTop", "teeth"): lambda: sculpt(lambda p: f.teeth(p, True), *box_j, 0.0012, 1500, None, f.teeth_paint(True)),
        ("TeethLow", "teeth"): lambda: sculpt(lambda p: f.teeth(p, False), *box_j, 0.0012, 1400, None, f.teeth_paint(False)),
        ("Nose", "nose"): lambda: sculpt(f.nose, *box_n, 0.0013, 1500, None, flat("#211c20" if key != "podenco" else "#a9685a")),
        ("RimTop", "ink"): lambda: sculpt(lambda p: f.rims(p, True), *box_e, 0.0013, 1500, None, flat("#1f1716")),
        ("RimLow", "ink"): lambda: sculpt(lambda p: f.rims(p, False), *box_e, 0.0013, 1200, None, flat("#1f1716")),
        ("Ear", "fur"): lambda: furry(sculpt(f.ear, (-0.06, down, -0.05), (0.06, 0.17, 0.05), 0.0024, 900, None, f.ear_paint), f.ear_hair, lie),
    }
    if f.b["ear"] == "fold":
        out[("Flap", "fur")] = lambda: furry(sculpt(f.flap, (-0.06, -0.1, -0.1), (0.06, 0.03, 0.03), 0.0022, 800, None, f.flap_paint), f.flap_hair, lambda p, n: np.tile(v(0, -0.5, -1), (len(p), 1)))
    return d, out


def make(job):
    key, piece = job
    m = pieces(key)[1][piece]()
    if piece[0] not in ("Body",):
        lo, hi = m["pos"].min(axis=0), m["pos"].max(axis=0)
        assert np.all(hi - lo > 0.002), (job, lo, hi)
    if piece[0] == "Body":
        # DogCollar measures her neck by the points under it
        up = (m["pos"] - Dog(key).neck - COLLAR_AT) @ turn(COLLAR_TILT)[:, 1]
        return slim(m, CLOSE, keep=(np.abs(up) < 0.03) & (m["pos"][:, 2] < 0.0))
    return slim(m, FACE if piece[0] == "Head" else CLOSE)


def bake(keys):
    jobs = [(key, piece) for key in keys for piece in pieces(key)[1]]
    with Pool(3) as pool:
        made = dict(zip(jobs, pool.map(make, jobs, chunksize=1)))
    for key in keys:
        meshes = {}
        for (who, (name, paint)), m in made.items():
            if who == key:
                meshes.setdefault(name, {})[paint] = m
        write_glb(OUT / f"dog_{key}.glb", meshes, Dog(key).bones())
        print("baked", key, (OUT / f"dog_{key}.glb").stat().st_size // 1024, "KiB")


if __name__ == "__main__":
    bake(sys.argv[1:] or list(breeds()))
