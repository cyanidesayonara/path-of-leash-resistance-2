"""How the generated layouts are written: a record a line, so a change to one
reads as one, and the web download carries no indentation."""

import json


def compact(value: object, pad: str = "") -> str:
    """JSON with a record a line: a hill of steps, indented, is half spaces."""
    flat = json.dumps(value, ensure_ascii=False)
    if not isinstance(value, dict | list) or not value or "{" not in flat[1:]:
        return flat
    deep = pad + " "
    if isinstance(value, dict):
        parts = [f"{deep}{json.dumps(k, ensure_ascii=False)}: {compact(v, deep)}" for k, v in value.items()]
        return "{\n" + ",\n".join(parts) + f"\n{pad}}}"
    return "[\n" + ",\n".join(deep + compact(v, deep) for v in value) + f"\n{pad}]"
