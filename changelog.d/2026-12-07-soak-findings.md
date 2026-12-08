## 2026-12-07 - Fixes for what the first long soak found

- Fixed: the camera lost the dog for up to 1.8 s near a bollard, bench or
  bin. The arm pulled in to 1.5 m for any solid on its line, and the only
  solids that do not fade are those short props next to the pivot. It now
  goes over a solid below the camera (`docs/specs/camera.md`, Occlusion
  step 2) and pulls in only for one it cannot clear.
- Fixed: the shared street camera lost a dog with two pairs apart along the
  view. Its zoom fitted a ground circle, which the tilt does not show whole,
  and the arm eased out after a growing zoom as if after a wall. It now zooms
  until every dog projects inside the frame, and the arm follows the zoom.
  The soak now checks two pairs with the street camera the game gives them.
- Fixed: the leash stretched to 1.2-1.3 times its reel round a pole. When the
  dog stood against the bollard her leash wrapped, the stretch cap's move for
  her went into it and was lost; what a pinned body cannot take now goes to
  the other end. Wrapped round the human's own body, the hand's direction ran
  along the wrap, so the cap and the tug slid the human round sideways; it now
  starts where the rope leaves the body (`RopeEnds`, split from `RopeSim`).
- Fixed: whirled or flung with the leash round two bollards 2 m apart, it
  stayed past its cap. The cap moved the dog up to 0.8 m a tick, past the
  rope points it aimed at, and the bollards' grip held the stretch between
  them. Each end now moves at most to its aim point, and a rope the cap could
  not bring in lets go of its grips for a step and slides. A dog the cap
  pins against a bollard stops there instead of winding the leash on round
  it, and a rope point a bollard's side push moves stays outside it.
- Fixed: a whirl that started during a yank kept the yank's shortened reel.
- Fixed: a rope point snagged on a box corner could end a step inside the box.
- Fixed: the shared street camera framed only the first pair's whirl, fling
  and pole, and looked ahead of the first dog only. Every pair now counts
  alike.
- Fixed: a drive teleport during a yank or a whirl kept the yank's short
  reel or the whirl's free rope for the rest of the run.
