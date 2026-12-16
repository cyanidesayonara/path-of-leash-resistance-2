# M3 vertical slice check

Play the full Vila de Gràcia vertical slice as a stranger would: double-click
the build, play from the Title Screen through the four Gràcia walks, try Free
Walk, Photo Mode, and 2-Player Co-op, and decide whether it is something you
would show to strangers (ROADMAP.md M3, PROCESS.md Milestone checks).

## Start

Launch with no flags (or double-click the packaged Windows build):

    godot/Godot_v4.7-stable_win64_console.exe --path .

Everything is reachable from the Title Screen, the Pause Menu (`Esc` / `Tab`),
the Barcelona Metro Map (`T`), and the Controls Legend (`H`). The Walk
Switcher opens from the Pause Menu's *Switch Walk* and the Title Screen.

## Checklist

1. **Title Screen -> The First Walk:** Launch bare, click *Play*, pick
   Vila de Gràcia's *The First Walk* on the metro map, finish the seven
   lessons, and check the results card names Gràcia's stamp.
2. **El Barri & Petanca:** Open the metro map (`T`), play *El Barri*, boop a
   petanca boule in Plaça de la Virreina, and verify earned stars persist in
   `T`.
3. **La Volta de Gràcia & Festa de Gràcia:** Walk the five-plaza loop through
   live street traffic and El Gegant / overhead garlands; swing day/golden
   hour (`K`) and try rain (`J`).
4. **Photo Mode & Co-op:** Freeze a golden-hour moment with `P`, snap a shot
   with `Space`, and try a 2-player couch co-op session (`--players=2` or from
   the Title Screen).
5. **Budgets:** Confirm `bash tools/capture.sh gracia_budgets` stays green on
   both laptop GPUs.

## Result

Date: (fill in when played)

Fun 1-5, and why:

Would you show this to strangers as-is: (yes / after these fixes)

What landed best:

What dragged or read badly:

Outside player reaction (if someone else tried it):

M4 call (Go / Rescope / Stop):
