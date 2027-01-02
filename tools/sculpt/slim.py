"""Takes out of a baked model what nobody can see is missing.

    python tools/sculpt/slim.py [--set] [--limit 0.0032] [--soft 1] view/models/plaza.glb ...

Every edge that can go without moving the surface, its paint, its light or
its shading further than LIMIT goes, and what is left is put in an order that
packs well. A shape, a color and a light are all counted as distance: see
WEIGHTS. Skinned models are refused. Each run takes a little more off, so a
model is slimmed once, as it is baked: room.py, cat.py, dog.py,
human.py and traffic.py do it.

Needs numpy, scipy and meshoptimizer (pip install).
"""

from __future__ import annotations

import argparse
import ctypes
import json
import struct
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import write_glb  # noqa: E402

LIMIT = 0.0032  # m, as far as a surface may move: a pixel and a half at 1080p, 3 m from the camera
FAR = 3.0  # m from the stage: past it a pixel is wider, and so is the limit
STAGE = np.array([[-3.6, 0.0, -4.5], [3.6, 3.0, 5.5]])  # where a film's cameras go
# How far (m) a whole step of each counts as: a normal's component, the paint,
# the light and the gloss, each 0 to 1. A set's light counts as many times as
# FilmRoom.LIGHTS draws it (`soft`).
WEIGHTS = {"nor": 0.006, "col": 0.05, "uv": 0.05, "uv2": 0.05}
LIGHT = ("uv", "uv2")
BEHIND = 2  # the ring (12 m off) from which on faces turned away from the stage go too
# Steps the light and the normals are rounded to: noise nobody sees, and does not pack.
STEPS = {"uv": 1024.0, "uv2": 1024.0, "nor": 256.0}
KINDS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
TYPES = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NAMES = {"NORMAL": "nor", "COLOR_0": "col", "TEXCOORD_0": "uv", "TEXCOORD_1": "uv2"}


def read_glb(path: Path) -> dict:
    """The meshes of a model written by kit.write_glb, as it takes them."""
    raw = path.read_bytes()
    size = struct.unpack("<I", raw[12:16])[0]
    doc = json.loads(raw[20 : 20 + size])
    blob = raw[28 + size :]
    if doc.get("skins"):
        raise ValueError(f"{path.name} is skinned")

    def get(i):
        acc = doc["accessors"][i]
        view = doc["bufferViews"][acc["bufferView"]]
        kind = TYPES[acc["componentType"]]
        n = acc["count"] * KINDS[acc["type"]]
        out = np.frombuffer(blob, kind, n, view["byteOffset"]).reshape(acc["count"], -1)
        return out / 255.0 if acc.get("normalized") else out

    meshes = {}
    for mesh in doc["meshes"]:
        parts = {}
        for prim in mesh["primitives"]:
            m = {"pos": get(prim["attributes"]["POSITION"]), "idx": get(prim["indices"]).reshape(-1, 3)}
            for key, name in NAMES.items():
                if key in prim["attributes"]:
                    m[name] = get(prim["attributes"][key])
            parts[doc["materials"][prim["material"]]["name"]] = m
        meshes[mesh["name"]] = parts
    return meshes


def slim(m: dict, limit: float = LIMIT, soft: float = 1.0, keep: np.ndarray | None = None) -> dict:
    """One mesh, with fewer triangles and its vertices in the order they are drawn.
    `keep` says which vertices stay whatever the limit."""
    import meshoptimizer as mo
    from meshoptimizer._loader import lib

    # the binding (0.2.30a0) declares no types: its floats fail and its sizes crash
    many, ptr = ctypes.c_size_t, ctypes.c_void_p
    lib.meshopt_simplifyWithAttributes.restype = many
    lib.meshopt_simplifyWithAttributes.argtypes = [
        ptr, ptr, many, ptr, many, many, ptr, many, ptr, many, ptr, many,
        ctypes.c_float, ctypes.c_uint, ptr,
    ]  # fmt: skip
    lib.meshopt_optimizeVertexCache.restype = None
    lib.meshopt_optimizeVertexCache.argtypes = [ptr, ptr, many, many]

    pos = np.ascontiguousarray(m["pos"], dtype=np.float32)
    idx = np.ascontiguousarray(m["idx"], dtype=np.uint32).reshape(-1)
    names = [k for k in WEIGHTS if k in m]
    rows = np.concatenate([np.asarray(m[k], dtype=np.float32) for k in names], axis=1)
    weights = np.concatenate([np.full(m[k].shape[1], WEIGHTS[k] * (soft if k in LIGHT else 1.0), np.float32) for k in names])
    # where each shape moves a point counts as where the point is
    morphs = m.get("morphs", {})
    for moved, _turned in morphs.values():
        rows = np.concatenate([rows, np.asarray(moved, dtype=np.float32)], axis=1)
        weights = np.concatenate([weights, np.ones(3, np.float32)])
    kept = np.zeros(len(idx), np.uint32)
    n = mo.simplify_with_attributes(
        kept, idx, pos, np.ascontiguousarray(rows), weights,
        target_index_count=0, target_error=limit, options=mo.SIMPLIFY_ERROR_ABSOLUTE,
        vertex_lock=None if keep is None else np.ascontiguousarray(keep, dtype=np.uint8),
    )  # fmt: skip
    kept = kept[:n].copy()
    order = np.zeros_like(kept)
    mo.optimize_vertex_cache(order, kept, vertex_count=len(pos))
    used, first = np.unique(order, return_index=True)
    used = used[np.argsort(first)]
    renum = np.zeros(len(pos), np.uint32)
    renum[used] = np.arange(len(used))
    out = {k: a[used] for k, a in m.items() if k not in ("idx", "morphs")}
    if morphs:
        out["morphs"] = {k: (moved[used], turned[used]) for k, (moved, turned) in morphs.items()}
    for k, step in STEPS.items():
        if k in out:
            out[k] = np.round(out[k] * step) / step
    out["idx"] = renum[order].reshape(-1, 3)
    return out


def _seen(pos: np.ndarray, idx: np.ndarray, piece: np.ndarray) -> np.ndarray:
    """Which faces to keep: all but the back sides of solid things. A face is a
    back side when no corner of the stage is in front of it, and a piece is
    solid when each of its edges has two faces and its faces look outward (a
    painted sky has neither, and shows its one side whichever way it faces)."""
    a, b, c = pos[idx[:, 0]], pos[idx[:, 1]], pos[idx[:, 2]]
    out = np.cross(b - a, c - a)
    corners = np.array(np.meshgrid(*STAGE.T)).reshape(3, -1).T
    front = (np.einsum("ij,kij->ki", out, corners[:, None] - a[None]) > 0.0).any(axis=0)
    of = piece[idx[:, 0]]
    edges = np.sort(np.concatenate([idx[:, [0, 1]], idx[:, [1, 2]], idx[:, [2, 0]]]), axis=1)
    _, back, uses = np.unique(edges, axis=0, return_inverse=True, return_counts=True)
    open_edge = uses[back.reshape(-1)] != 2
    count = piece.max() + 1
    holes = np.bincount(np.tile(of, 3), weights=open_edge, minlength=count)
    middle = np.zeros((count, 3))
    n = np.bincount(piece, minlength=count)
    for axis in range(3):
        middle[:, axis] = np.bincount(piece, weights=pos[:, axis], minlength=count) / n
    volume = np.bincount(of, weights=np.einsum("ij,ij->i", out, a - middle[of]), minlength=count)
    solid = (holes == 0) & (volume > 0.0)
    return front | ~solid[of]


def by_distance(m: dict, limit: float) -> list[tuple[dict, float]]:
    """A film set in rings, each with the limit its distance allows. A piece
    (what hangs together) is all in the ring its nearest point is in, so no
    seam opens between two."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components

    pos, idx = m["pos"], m["idx"]
    n = len(pos)
    links = coo_matrix((np.ones(len(idx) * 2), (np.r_[idx[:, 0], idx[:, 1]], np.r_[idx[:, 1], idx[:, 2]])), (n, n))
    count, piece = connected_components(links, directed=False)
    away = np.linalg.norm(np.maximum(np.maximum(STAGE[0] - pos, pos - STAGE[1]), 0.0), axis=1)
    near = np.full(count, np.inf)
    np.minimum.at(near, piece, away)
    ring = np.floor(np.log2(np.maximum(near, FAR) / FAR)).astype(int)[piece]
    out = []
    for r in np.unique(ring):
        part = {k: a for k, a in m.items() if k != "idx"}
        part["idx"] = idx[ring[idx[:, 0]] == r]
        if r >= BEHIND:
            part["idx"] = part["idx"][_seen(pos, part["idx"], piece)]
        out.append((part, limit * 2.0 ** float(r)))
    return out


def slim_set(m: dict, limit: float = LIMIT, soft: float = 1.0) -> dict:
    """One mesh of a film set: the further off, the less of it."""
    parts = [slim(part, most, soft) for part, most in by_distance(m, limit)]
    start = np.cumsum([0] + [len(p["pos"]) for p in parts[:-1]])
    out = {k: np.concatenate([p[k] for p in parts]) for k in m if k != "idx"}
    out["idx"] = np.concatenate([p["idx"] + n for p, n in zip(parts, start, strict=True)])
    return out


def slimmed(meshes: dict, limit: float = LIMIT, scene: bool = False, soft: float = 1.0) -> dict:
    one = slim_set if scene else slim
    return {name: {mat: one(m, limit, soft) for mat, m in parts.items()} for name, parts in meshes.items()}


def main() -> None:
    ask = argparse.ArgumentParser(description="Slim baked models in place.")
    ask.add_argument("models", nargs="+", type=Path)
    ask.add_argument("--set", action="store_true", help="a film set: the further off, the less of it")
    ask.add_argument("--limit", type=float, default=LIMIT, help="m a surface may move")
    ask.add_argument("--soft", type=float, default=1.0, help="how strongly the set's light is drawn")
    args = ask.parse_args()
    for path in args.models:
        before = read_glb(path)
        after = slimmed(before, args.limit, args.set, args.soft)
        faces = [sum(len(m["idx"]) for p in ms.values() for m in p.values()) for ms in (before, after)]
        write_glb(path, after)
        print(f"{path.name}: {faces[0]} faces, now {faces[1]}")


if __name__ == "__main__":
    main()
