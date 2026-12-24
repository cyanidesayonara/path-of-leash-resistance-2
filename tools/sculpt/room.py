"""Modeling and light-baking for film sets (docs/specs/cutscenes.md, Sets).

A Room collects pieces, each with a color, joins them into one mesh and has
Cycles work out how much soft light reaches every vertex: the sky through a
window, lamps, and everything that bounces. The sun's own direct light is
left to the game, which casts live shadows with it. Coordinates are the
game's (y up); Blender does not mind.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy  # noqa: E402  (first: it brings bmesh)
import bmesh  # noqa: E402, I001
from kit import sculpt, turn, v, write_glb  # noqa: E402
from slim import LIMIT, slimmed  # noqa: E402

RNG = np.random.default_rng(20261223)


def rgb(text):
    t = text.lstrip("#")
    return np.array([int(t[i : i + 2], 16) / 255 for i in (0, 2, 4)])


def linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def fill(p, nor, light, a, b):
    """A corner tucked into a wall gets no light at all, and would draw a black
    smear across its whole face: it takes the light of what it touches."""
    from scipy.spatial import cKDTree

    dark = light.max(axis=1) < 0.0045
    for _ in range(3):
        s, n = np.zeros_like(light), np.zeros(len(light))
        for i, j in ((a, b), (b, a)):
            ok = dark[i] & ~dark[j]
            np.add.at(s, i[ok], light[j[ok]])
            np.add.at(n, i[ok], 1)
        got = n > 0
        light[got] = s[got] / n[got][:, None] * 0.85
        dark &= ~got
    lit = np.flatnonzero(~dark)
    _, near = cKDTree(np.concatenate([p[lit], nor[lit] * 0.15], axis=1)).query(
        np.concatenate([p[dark], nor[dark] * 0.15], axis=1)
    )
    light[dark] = light[lit[near]] * 0.8
    return light


class Room:
    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.points, self.faces, self.colors, self.gloss = [], [], [], []
        self.count = 0
        self.lit = 0.0  # over 0: pieces added now glow this much, out in the sun
        self.tint = (1.0, 0.9, 0.72)
        self.glow = []
        self.lumps = (26, 36)  # rings and sides of a cushion
        self.limit, self.soft = LIMIT, 1.0  # slim.py's: how near it is seen, how strong its light
        self.marks = {}  # a movable piece's name -> its span of vertices
        self._open = None

    # --- collecting -------------------------------------------------------
    def add(self, points, faces, color, gloss=0.15):
        """color: "#rrggbb", or a function from points to sRGB rows."""
        points = np.asarray(points, dtype=np.float64)
        if callable(color):
            color = color(points)
        rows = np.tile(rgb(color), (len(points), 1)) if isinstance(color, str) else color
        self.points.append(points)
        self.faces.extend([[i + self.count for i in f] for f in faces])
        self.colors.append(rows)
        self.gloss.append(np.full(len(points), gloss))
        self.glow.append(np.tile(np.array(self.tint) * self.lit, (len(points), 1)))
        self.count += len(points)

    def begin(self, name):
        self._open = (name, self.count)

    def end(self):
        name, start = self._open
        self.marks[name] = (start, self.count)

    def bm(self, bm, color, gloss=0.15, move=None):
        bm.verts.ensure_lookup_table()
        pts = np.array([x.co[:] for x in bm.verts])
        faces = [[x.index for x in f.verts] for f in bm.faces]
        bm.free()
        if move is not None:
            pts = move(pts)
        self.add(pts, faces, color, gloss)

    # --- shapes -----------------------------------------------------------
    def box(self, at, size, color, bevel=0.012, rot=None, gloss=0.15, cut=0.0, seg=2):
        """A box with soft edges; `cut` splits its big faces for the light."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        size = np.asarray(size, dtype=float)
        for x in bm.verts:
            x.co = [c * s for c, s in zip(x.co, size)]
        if cut:
            for axis in range(3):
                for k in range(1, int(size[axis] / cut)):
                    no = [0, 0, 0]
                    no[axis] = 1
                    co = [0, 0, 0]
                    co[axis] = -size[axis] / 2 + k * size[axis] / int(size[axis] / cut)
                    geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
                    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=no)
        elif bevel:
            b = min(bevel, size.min() * 0.45)
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=b, segments=seg, profile=0.5, affect="EDGES")
        r = np.eye(3) if rot is None else rot
        self.bm(bm, color, gloss, lambda p: p @ r.T + np.asarray(at))

    def lathe(self, at, profile, color, sides=24, rot=None, gloss=0.2):
        """profile: [(radius, height), ...] round y."""
        pts, faces = [], []
        for r, y in profile:
            for i in range(sides):
                a = 2 * np.pi * i / sides
                pts.append((r * np.cos(a), y, r * np.sin(a)))
        for j in range(len(profile) - 1):
            for i in range(sides):
                n = (i + 1) % sides
                faces.append([j * sides + i, (j + 1) * sides + i, (j + 1) * sides + n, j * sides + n])
        r = np.eye(3) if rot is None else rot
        self.add(np.array(pts) @ r.T + np.asarray(at), faces, color, gloss)

    def tube(self, points, radius, color, sides=8, gloss=0.2):
        points = [np.asarray(p, dtype=float) for p in points]
        pts, faces = [], []
        for i, p in enumerate(points):
            d = points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]
            d = d / np.linalg.norm(d)
            side = np.cross(d, v(0, 1, 0) if abs(d[1]) < 0.9 else v(1, 0, 0))
            side /= np.linalg.norm(side)
            up = np.cross(side, d)
            r = radius[i] if hasattr(radius, "__len__") else radius
            for k in range(sides):
                a = 2 * np.pi * k / sides
                pts.append(p + r * (np.cos(a) * side + np.sin(a) * up))
        for i in range(len(points) - 1):
            for k in range(sides):
                n = (k + 1) % sides
                faces.append([i * sides + k, i * sides + n, (i + 1) * sides + n, (i + 1) * sides + k])
        faces.append(list(range(sides))[::-1])
        faces.append([(len(points) - 1) * sides + k for k in range(sides)])
        self.add(np.array(pts), faces, color, gloss)

    def cushion(self, at, half, color, rot=None, square=0.42, sag=0.0, wrinkle=0.006, seed=0):
        """A stuffed thing: a ball pushed out toward a box."""
        m, n = self.lumps
        pts, faces = [], []
        for i in range(m + 1):
            a = np.pi * i / m - np.pi / 2
            for j in range(n):
                b = 2 * np.pi * j / n
                p = np.array([np.cos(a) * np.cos(b), np.sin(a), np.cos(a) * np.sin(b)])
                p = np.sign(p) * np.abs(p) ** square
                pts.append(p)
        for i in range(m):
            for j in range(n):
                k = (j + 1) % n
                faces.append([i * n + j, (i + 1) * n + j, (i + 1) * n + k, i * n + k])
        p = np.array(pts)
        w = np.sin(p[:, 0] * 5 + seed) * np.sin(p[:, 2] * 6 + seed * 2.0) * np.cos(p[:, 1] * 4 + seed)
        p = p * (1 + wrinkle / np.min(half) * w[:, None])
        p[:, 1] -= sag * np.exp(-(p[:, 0] ** 2 + p[:, 2] ** 2) * 1.6) * (p[:, 1] > 0)
        p = p * np.asarray(half)
        r = np.eye(3) if rot is None else rot
        self.add(p @ r.T + np.asarray(at), faces, color, 0.05)

    def field(self, f, lo, hi, step, most, color, gloss=0.1, at=(0, 0, 0), rot=None):
        """A shape from the sculpting kit."""
        m = sculpt(f, lo, hi, step, most)
        r = np.eye(3) if rot is None else rot
        base = color if callable(color) else (lambda p: np.tile(rgb(color), (len(p), 1)))
        self.add(m["pos"] @ r.T + np.asarray(at), m["idx"].tolist(), base(m["pos"]), gloss)

    def leaf(self, at, along, up, size, color, droop=0.25, split=0, wide=0.42):
        """A leaf with a fold and a droop; `split` gives it a monstera's cuts."""
        along = np.asarray(along, dtype=float)
        along /= np.linalg.norm(along)
        side = np.cross(along, up)
        side /= np.linalg.norm(side)
        up = np.cross(side, along)
        n = 10
        pts, faces = [], []
        for i in range(n + 1):
            t = i / n
            w = wide * np.sin(np.pi * min(t * 0.86 + 0.1, 1.0)) ** 0.7 * (1 - t**4)
            for s in (-1.0, -0.5, 0.0, 0.5, 1.0):
                k = w * s
                if split and abs(s) == 1.0 and i % 2 == 1 and 1 < i < n - 1:
                    k *= 0.5
                p = along * t * size + side * k * size + up * (abs(k) * 0.35 - droop * t * t) * size
                pts.append(np.asarray(at) + p)
        for i in range(n):
            for s in range(4):
                a = i * 5 + s
                faces.append([a, a + 1, a + 6, a + 5])
        base = rgb(color)
        pts = np.array(pts)
        t = np.repeat(np.linspace(0.8, 1.15, n + 1), 5)
        rows = lambda p: np.clip(base * t[:, None], 0, 1)  # noqa: E731
        thick = up * 0.002
        self.add(np.concatenate([pts + thick]), faces, rows, 0.35)
        self.add(np.concatenate([pts - thick]), [f[::-1] for f in faces], rows, 0.35)

    # --- light ------------------------------------------------------------
    def bake(self, path, lights, samples, shades=(), spin=None):
        """Bakes and writes it. lights(scene, direct) sets the lamps up for
        one of two passes: what reaches a surface straight (never the sun),
        and what bounces (the sun's too). shades: boxes [at, size] the light
        may not pass but nobody sees. spin: name -> its pivot, for pieces
        that move."""
        p = np.concatenate(self.points)
        col = np.concatenate(self.colors)
        gloss = np.concatenate(self.gloss)
        me = bpy.data.meshes.new("room")
        me.from_pydata(p.tolist(), [], self.faces)
        me.validate()
        me.shade_smooth()
        ob = bpy.data.objects.new("room", me)
        bpy.context.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.normals_make_consistent(inside=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        ob.modifiers.new("w", "WEIGHTED_NORMAL").keep_sharp = True
        bpy.ops.object.modifier_apply(modifier="w")
        tint = me.color_attributes.new("tint", "FLOAT_COLOR", "POINT")
        tint.data.foreach_set("color", np.concatenate([linear(col), np.ones((len(col), 1))], axis=1).ravel())
        out = me.color_attributes.new("light", "FLOAT_COLOR", "POINT")
        mat = bpy.data.materials.new("m")
        mat.use_nodes = True
        nodes = mat.node_tree
        attr = nodes.nodes.new("ShaderNodeVertexColor")
        attr.layer_name = "tint"
        bsdf = next(n for n in nodes.nodes if n.type == "BSDF_PRINCIPLED")
        nodes.links.new(attr.outputs[0], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 0.8
        bsdf.inputs["Specular IOR Level"].default_value = 0.0
        me.materials.append(mat)
        for at, size in shades:
            bpy.ops.mesh.primitive_cube_add(size=1, location=at, scale=size)
        bpy.context.view_layer.objects.active = ob
        for o in bpy.context.scene.objects:
            o.select_set(o == ob)
        scene = bpy.context.scene
        scene.render.engine = "CYCLES"
        scene.cycles.device = "CPU"
        scene.cycles.samples = samples
        scene.cycles.max_bounces = 6
        scene.render.bake.target = "VERTEX_COLORS"
        me.color_attributes.active_color = out
        total = np.zeros((len(p), 3))
        for direct in (True, False):
            lights(scene, direct)
            pick = {"DIRECT"} if direct else {"INDIRECT"}
            bpy.ops.object.bake(type="DIFFUSE", pass_filter=pick, use_clear=True)
            got = np.zeros(len(p) * 4, dtype=np.float32)
            me.color_attributes["light"].data.foreach_get("color", got)
            total += got.reshape(-1, 4)[:, :3]
        nor = np.zeros(len(p) * 3)
        me.vertices.foreach_get("normal", nor)
        me.calc_loop_triangles()
        tri = np.array([t.vertices[:] for t in me.loop_triangles])
        self.write(path, p, nor.reshape(-1, 3), col, total, gloss, tri[:, [0, 1, 2]], spin or {})

    def write(self, path, p, nor, col, light, gloss, tri, spin):
        # the noise of a few hundred samples, evened out along the surface
        a = np.concatenate([tri[:, 0], tri[:, 1], tri[:, 2]])
        b = np.concatenate([tri[:, 1], tri[:, 2], tri[:, 0]])
        glow = np.concatenate(self.glow)
        lamps = glow.max(axis=1) > 0
        light[lamps] = glow[lamps]
        light = fill(p, nor, light, a, b)
        for _ in range(2):
            keep = np.einsum("ij,ij->i", nor[a], nor[b]) > 0.85
            s = np.zeros_like(light)
            n = np.zeros(len(light))
            for i, j in ((a[keep], b[keep]), (b[keep], a[keep])):
                np.add.at(s, i, light[j])
                np.add.at(n, i, 1)
            light = (light * 2 + s) / (n + 2)[:, None]
        meshes = {}
        taken = np.zeros(len(p), dtype=bool)
        for name, (start, stop) in self.marks.items():
            taken[start:stop] = True
        spans = {"Room": ~taken}
        for name, (start, stop) in self.marks.items():
            m = np.zeros(len(p), dtype=bool)
            m[start:stop] = True
            spans[name] = m
        for name, m in spans.items():
            t = tri[m[tri[:, 0]]]
            renum = np.full(len(p), -1)
            renum[m] = np.arange(m.sum())
            meshes[name] = {
                "room": {
                    "pos": p[m] - np.asarray(spin.get(name, (0, 0, 0))),
                    "nor": nor[m],
                    "col": col[m],
                    "uv": light[m][:, :2],
                    "uv2": np.stack([light[m][:, 2], gloss[m]], axis=1),
                    "idx": renum[t],
                }
            }
        write_glb(path, slimmed(meshes, self.limit, True, self.soft))
        print(path.name, len(p), "points", len(tri), "faces, light up to", light.max().round(2), "middling", np.median(light).round(3))


__all__ = ["RNG", "Path", "Room", "np", "rgb", "turn", "v", "bpy"]
