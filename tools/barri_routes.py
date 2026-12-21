"""The second walk's route for a barri generator: the first walk run backwards.

The human starts where the first walk ends and walks its corners in reverse
order home to the first walk's start, so every leg is a street the first
walk already proved clear. The dog starts 2 m west of the human, as at
spawn. With `home` False the walk ends at the first walk's first corner:
where the leg home, walked backwards, would put the co-op pair's offset
into a wall.
"""


def reverse_walk(anchors: list[dict], prefix: str = "back", home: bool = True) -> list[dict]:
    by_id = {a["id"]: a for a in anchors}
    corners = []
    i = 0
    while f"route_{i}" in by_id:
        corners.append(by_id[f"route_{i}"])
        i += 1
    if len(corners) < 2:
        raise ValueError("a reversed walk needs a route of two corners or more")
    first, rest = corners[-1], corners[-2::-1] + ([by_id["spawn_human"]] if home else [])
    y = first["y"]
    out = [
        {"id": f"{prefix}_dog", "kind": "start", "label": "Start dog, the way back",
         "x": first["x"] - 2, "z": first["z"], "y": y},
        {"id": f"{prefix}_human", "kind": "start", "label": "Start human, the way back",
         "x": first["x"], "z": first["z"], "y": y},
    ]
    for n, c in enumerate(rest):
        out.append({"id": f"{prefix}_{n}", "kind": "route", "label": f"Back: {c['label']}",
                    "x": c["x"], "z": c["z"], "y": c["y"]})
    return out
