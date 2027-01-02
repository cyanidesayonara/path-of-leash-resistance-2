"""Sculpting in distance fields, baked to a .glb (docs/specs/human-body.md).

A shape is a function from points (n, 3) to how far outside it they are, in
meters, y up and facing -z as in the game. Shapes melt into each other, are
turned into a mesh, thinned in Blender and shaded in the hollows. Needs
numpy, scikit-image and bpy (pip install): only to bake, never to play or
test.
"""

from __future__ import annotations

import json
import struct
from pathlib import Path

import numpy as np

UP = np.array([0.0, 1.0, 0.0])


def v(*xyz):
    return np.array(xyz, dtype=np.float64)


def turn(rx=0.0, ry=0.0, rz=0.0):
    """The matrix of a turn about x, then y, then z (rad)."""
    cx, sx, cy, sy, cz, sz = (
        f(a) for a in (rx, ry, rz) for f in (np.cos, np.sin)
    )
    mx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    my = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    mz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return mz @ my @ mx


# --- shapes ----------------------------------------------------------------


def egg(p, c, r, rot=None):
    q = p - np.asarray(c)
    if rot is not None:
        q = q @ rot
    r = np.asarray(r, dtype=np.float64)
    k0 = np.linalg.norm(q / r, axis=1)
    k1 = np.linalg.norm(q / (r * r), axis=1)
    return np.where(k1 > 1e-9, k0 * (k0 - 1.0) / np.maximum(k1, 1e-9), -r.min())


def bone(p, a, b, ra, rb):
    """A rod from a to b, ra thick at one end and rb at the other."""
    a, b = np.asarray(a), np.asarray(b)
    d = b - a
    t = np.clip((p - a) @ d / max(d @ d, 1e-12), 0.0, 1.0)
    return np.linalg.norm(p - a - t[:, None] * d, axis=1) - (ra + (rb - ra) * t)


def box(p, c, half, r=0.01, rot=None):
    q = p - np.asarray(c)
    if rot is not None:
        q = q @ rot
    q = np.abs(q) - (np.asarray(half) - r)
    out = np.linalg.norm(np.maximum(q, 0.0), axis=1)
    return out + np.minimum(q.max(axis=1), 0.0) - r


def ring(p, c, big, small, rot=None, wide=1.0):
    """A hoop round y, `wide` times wider in x."""
    q = p - np.asarray(c)
    if rot is not None:
        q = q @ rot
    q = q * np.array([1.0 / wide, 1.0, 1.0])
    flat = np.hypot(q[:, 0], q[:, 2]) - big
    return np.hypot(flat, q[:, 1]) - small


def tube(p, points, radii, k=0.0):
    d = None
    for i in range(len(points) - 1):
        e = bone(p, points[i], points[i + 1], radii[i], radii[i + 1])
        d = e if d is None else (melt(d, e, k) if k else np.minimum(d, e))
    return d


def lock(p, a, b, c, fat, tip=0.004, n=7, flat=1.0):
    """A lock of hair along a curve from a, pulled by b, to c."""
    pts, rad = [], []
    for i in range(n):
        t = i / (n - 1)
        pts.append((1 - t) ** 2 * np.asarray(a) + 2 * t * (1 - t) * np.asarray(b) + t * t * np.asarray(c))
        rad.append(tip + (fat - tip) * (np.sin(np.pi * min(t * 0.72 + 0.28, 1.0)) ** 0.8) * flat)
    return tube(p, pts, rad)


def melt(a, b, k):
    """Both, run together over k meters."""
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def carve(a, b, k=0.005):
    """a with b cut out of it."""
    return -melt(-a, b, k)


def smooth(lo, hi, x):
    t = np.clip((x - lo) / (hi - lo), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


# --- meshes ----------------------------------------------------------------


def slope(f, p, e=0.0015):
    n = np.stack([f(p + e * np.eye(3)[i]) - f(p - e * np.eye(3)[i]) for i in range(3)], axis=1)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def thin(points, faces, most):
    if len(faces) <= most:
        return points, faces
    import bpy

    me = bpy.data.meshes.new("m")
    me.from_pydata(points.tolist(), [], faces.tolist())
    ob = bpy.data.objects.new("m", me)
    bpy.context.collection.objects.link(ob)
    mod = ob.modifiers.new("d", "DECIMATE")
    mod.ratio = most / len(faces)
    out = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    out.calc_loop_triangles()
    p = np.array([x.co[:] for x in out.vertices])
    t = np.array([x.vertices[:] for x in out.loop_triangles])
    bpy.data.objects.remove(ob)
    return p, t


def sculpt(f, lo, hi, step, most, all_of=None, paint=None):
    """The surface of f inside lo..hi as {pos, nor, col, idx}. all_of is what
    else shades its hollows; paint(p, n) multiplies its color."""
    from skimage.measure import marching_cubes

    axes = [np.arange(a, b + step, step) for a, b in zip(lo, hi)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), axis=-1).reshape(-1, 3)
    d = np.concatenate([f(part) for part in np.array_split(grid, max(1, len(grid) // 200000))])
    d = d.reshape([len(a) for a in axes])
    p, t, _, _ = marching_cubes(d, 0.0, spacing=(step,) * 3)
    p = p + np.asarray(lo)
    p, t = thin(p, t, most)
    for _ in range(3):  # back onto the shape itself
        p = p - slope(f, p) * np.clip(f(p), -step, step)[:, None]
    n = slope(f, p)
    # front faces are clockwise in glTF's sense of counterclockwise: check
    a, b, c = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]
    way = np.einsum("ij,ij->i", np.cross(b - a, c - a), n[t].sum(axis=1))
    t[way < 0] = t[way < 0][:, [0, 2, 1]]
    whole = all_of or f
    dark = np.zeros(len(p))
    for i, h in enumerate((0.008, 0.02, 0.045, 0.09)):
        dark += np.clip(h - whole(p + n * h), 0.0, h) / h * (0.34, 0.28, 0.22, 0.16)[i]
    shade = 1.0 - 0.62 * np.clip(dark, 0.0, 1.0) ** 1.2
    # hollows go warm, not grey
    col = np.stack([shade**0.72, shade, shade**1.06], axis=1)
    if paint is not None:
        col = col * paint(p, n)
    return {"pos": p, "nor": n, "col": np.clip(col, 0.0, 1.0), "idx": t}


def hang(a, b):
    """The game's frame of a limb hanging from a to b (DogBody.hang)."""
    up = (a - b) / np.linalg.norm(a - b)
    right = np.cross(up, v(0, 0, 1))
    right /= np.linalg.norm(right)
    m = np.eye(4)
    m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = right, up, np.cross(right, up), a
    return m


def at(p):
    m = np.eye(4)
    m[:3, 3] = p
    return m


def normals_of(pos, idx):
    """A smooth normal at each point, from the faces round it."""
    a, b, c = (pos[idx[:, k]] for k in range(3))
    face = np.cross(b - a, c - a)
    out = np.zeros_like(pos)
    for k in range(3):
        np.add.at(out, idx[:, k], face)
    return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)


def morphed(m, moves):
    """Gives sculpt m other shapes: name -> how far each of its points goes, given them."""
    was = normals_of(m["pos"], m["idx"].reshape(-1, 3))
    m["morphs"] = {}
    for name, move in moves.items():
        d = move(m["pos"])
        m["morphs"][name] = (d, normals_of(m["pos"] + d, m["idx"].reshape(-1, 3)) - was)
    return m


def write_glb(path: Path, meshes: dict, bones: dict | None = None) -> None:
    """meshes: name -> {material: sculpt}. One with "joints" and "weights" is
    skinned to `bones` (name -> rest matrix), all children of the root."""
    blob = bytearray()
    views, accs = [], []

    def put(data, kind, target=None, normalized=False, span=False):
        comp = {"float32": 5126, "uint8": 5121, "uint16": 5123, "uint32": 5125}[data.dtype.name]
        while len(blob) % 4:
            blob.append(0)
        view = {"buffer": 0, "byteOffset": len(blob), "byteLength": data.nbytes}
        if target:
            view["target"] = target
        views.append(view)
        blob.extend(data.tobytes())
        acc = {"bufferView": len(views) - 1, "componentType": comp, "count": len(data), "type": kind}
        if normalized:
            acc["normalized"] = True
        if span:
            acc["min"], acc["max"] = data.min(axis=0).tolist(), data.max(axis=0).tolist()
        accs.append(acc)
        return len(accs) - 1

    doc = {"asset": {"version": "2.0", "generator": "tools/sculpt"}, "scene": 0}
    nodes, out, mats = [], [], []
    names = list(bones or {})
    for b in names:
        nodes.append({"name": b, "matrix": np.asarray(bones[b]).T.reshape(-1).tolist()})
    for name, parts in meshes.items():
        prims, skinned = [], False
        for mat, m in parts.items():
            if mat not in mats:
                mats.append(mat)
            rgba = m["col"]
            if rgba.shape[1] == 3:
                rgba = np.concatenate([rgba, np.ones((len(rgba), 1))], axis=1)
            attr = {
                "POSITION": put(m["pos"].astype(np.float32), "VEC3", 34962, span=True),
                "NORMAL": put(m["nor"].astype(np.float32), "VEC3", 34962),
                "COLOR_0": put((rgba * 255 + 0.5).astype(np.uint8), "VEC4", 34962, True),
            }
            if "uv" in m:
                attr["TEXCOORD_0"] = put(m["uv"].astype(np.float32), "VEC2", 34962)
            if "uv2" in m:
                attr["TEXCOORD_1"] = put(m["uv2"].astype(np.float32), "VEC2", 34962)
            if "joints" in m:
                skinned = True
                attr["JOINTS_0"] = put(m["joints"].astype(np.uint8), "VEC4", 34962)
                attr["WEIGHTS_0"] = put(m["weights"].astype(np.float32), "VEC4", 34962)
            targets = []
            for moved, turned in m.get("morphs", {}).values():
                targets.append({"POSITION": put(moved.astype(np.float32), "VEC3", 34962, span=True), "NORMAL": put(turned.astype(np.float32), "VEC3", 34962)})
            small = len(m["pos"]) < 65536
            idx = m["idx"].reshape(-1).astype(np.uint16 if small else np.uint32)
            prims.append({"attributes": attr, "indices": put(idx, "SCALAR", 34963), "material": mats.index(mat)})
            if targets:
                prims[-1]["targets"] = targets
        out.append({"name": name, "primitives": prims})
        shapes = list(next(iter(parts.values())).get("morphs", {}))
        if shapes:
            out[-1]["weights"] = [0.0] * len(shapes)
            out[-1]["extras"] = {"targetNames": shapes}
        node = {"name": name, "mesh": len(out) - 1}
        if skinned:
            node["skin"] = 0
        nodes.append(node)
    if names:
        inv = np.stack([np.linalg.inv(bones[b]).T.reshape(-1) for b in names]).astype(np.float32)
        doc["skins"] = [{"joints": list(range(len(names))), "inverseBindMatrices": put(inv, "MAT4")}]
    doc["nodes"] = nodes
    doc["scenes"] = [{"nodes": list(range(len(nodes)))}]
    doc["meshes"] = out
    doc["materials"] = [{"name": m} for m in mats]
    doc["accessors"], doc["bufferViews"] = accs, views
    doc["buffers"] = [{"byteLength": len(blob)}]
    head = json.dumps(doc, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    blob += b"\0" * (-len(blob) % 4)
    size = 28 + len(head) + len(blob)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, size))
        f.write(struct.pack("<I4s", len(head), b"JSON") + head)
        f.write(struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
