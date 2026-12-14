"""The look round (docs/PROCESS.md, Playtesting by risk; backlog T10): the
feel cards of every look change merged since the last round, played in
one sitting on main.

    python tools/play.py --look-round

A look change is a merged pull request labelled `look`. It awaits a round
until it carries `playtested` or `needs-work`: the round posts each pull
request's results on it and sets that label, as a pull request playtest
does. A partly played card leaves it waiting for the next round. Its proof
sheets are offered first, while CI still keeps them (docs/PROCESS.md, The
numbers). A failed item can open a bug labelled `missing-check`: the fix
starts with the check (AGENTS.md). Results, replays and logs stay in
out/playtest/look-round-<time>/.
"""

from __future__ import annotations

import datetime
import json
import os
import subprocess

import play

TITLE = "Look round"
BUILD = "main from source"
DONE = {"playtested", "needs-work"}
BUG_LABEL = "missing-check"


def pending(prs: list[dict]) -> list[dict]:
    """Merged look pull requests not yet played in a round, oldest first."""
    out = []
    for p in prs:
        labels = {lb["name"] for lb in p.get("labels", [])}
        if "look" in labels and not labels & DONE and p.get("mergedAt"):
            out.append(p)
    return sorted(out, key=lambda p: p["number"])


def round_items(prs: list[dict]) -> list[play.Item]:
    """Every card item of these pull requests, each marked with its source."""
    return [play.Item(it.text, it.options, source=f"PR {p['number']}") for p in prs for it in play.feel_card(p["body"])]


def of_pr(items: list[play.Item], number: int) -> list[play.Item]:
    return [it for it in items if it.source == f"PR {number}"]


def listing(prs: list[dict]) -> str:
    lines = ["Look changes awaiting a round:"]
    for p in prs:
        n = len(play.feel_card(p["body"]))
        card = f"{n} item{'s' * (n != 1)}" if n else "no feel card: not played"
        lines.append(f"  PR {p['number']}  {p['title']}  [{card}]")
    return "\n".join(lines)


def bug_title(it: play.Item) -> str:
    return f"Look round: {it.expect or it.do}"[:120]


def bug_body(it: play.Item, folder_name: str) -> str:
    return "\n".join([
        f"Found in a look round on main, from the feel card of {it.source}.",
        "",
        f"- Do: {it.do}",
        f"- Expect: {it.expect}",
        f"- Note: {it.note or '(none)'}",
        "",
        f"The replay and log are in `out/playtest/{folder_name}/` on the playtest machine. "
        "The fix starts with the check that would have caught it (AGENTS.md).",
    ]) + "\n"


# ---- everything below talks to gh, git and the game -------------------------


def merged_looks() -> list[dict]:
    return json.loads(play.gh("pr", "list", "--state", "merged", "--label", "look", "--limit", "200",
                              "--json", "number,title,body,labels,headRefOid,mergedAt"))


def fetch_sheets(prs: list[dict], folder) -> list:
    """Each pull request's proof sheets, while CI keeps them."""
    for p in prs:
        dest = folder / f"pr-{p['number']}"
        runs = json.loads(play.gh("run", "list", "--workflow", "CI", "--commit", p["headRefOid"], "--limit", "5",
                                  "--json", "databaseId"))
        for run in runs:
            play._download_sheets(str(run["databaseId"]), dest)
            if any((dest / "sheets").glob("*.jpg")):
                break
    return sorted(folder.glob("pr-*/sheets/*.jpg"))


def offer_sheets(prs: list[dict], folder) -> None:
    try:
        sheets = fetch_sheets(prs, folder)
    except (subprocess.CalledProcessError, OSError, ValueError) as e:
        print(f"Could not fetch the proof sheets: {e}")
        return
    if not sheets:
        print("No proof sheets left in CI for these (CI keeps them a few days); bash tools/capture.sh makes new ones.")
        return
    if play.yes(f"Open the {len(sheets)} before | after sheets first?", default=False):
        for sheet in sheets:
            os.startfile(sheet)  # type: ignore[attr-defined]  # Windows only, like play.py


def post_each(prs: list[dict], items: list[play.Item]) -> None:
    when = datetime.date.today().isoformat()
    for p in prs:
        mine = of_pr(items, p["number"])
        if not any(it.result for it in mine):
            continue
        text = play.results_markdown(f"{TITLE}, PR {p['number']}: {p['title']}", BUILD, mine, when)
        if play.yes(f"Post PR {p['number']}'s results on it and set its label?"):
            play.post(p["number"], mine, text)


def open_bugs(items: list[play.Item], folder_name: str) -> None:
    for it in items:
        if it.result != "fail":
            continue
        if play.yes(f"Open a bug for {it.source}: {it.expect or it.do}?"):
            url = play.gh("issue", "create", "--title", bug_title(it), "--body", bug_body(it, folder_name),
                          "--label", BUG_LABEL).strip()
            print(f"opened {url}")


def run(console: bool = False) -> int:
    prs = pending(merged_looks())
    if not prs:
        print("No look change awaits a round: every merged `look` pull request has been played.")
        return 0
    print(listing(prs))
    items = round_items(prs)
    if not items:
        print("None of them has a feel card; nothing to play.")
        return 0
    folder = play.OUT / "playtest" / f"look-round-{play.stamp()}"
    folder.mkdir(parents=True, exist_ok=True)
    offer_sheets(prs, folder / "sheets")
    subprocess.run(["git", "fetch", "-q", "origin", "main"], cwd=play.ROOT)
    tree = play.source_tree("origin/main", "src-main")
    free: list[dict] = []
    play.play_card(items, [str(play.EDITOR), "--path", str(tree)], TITLE, BUILD, folder, console, free)
    if not play.finish(items, TITLE, BUILD, folder, None, free):
        return 0
    post_each(prs, items)
    open_bugs(items, folder.name)
    return 0
