# Lessons carried in

What PoLR 1 (Godot 4.7, 2D, about 219,000 lines, 2,400 commits) and the
portfolio site's 3D walk (`portfolio-site` `/walk`, Three.js, about 27,000
lines) taught, so PoLR 2 does not relearn them. Sources: PoLR 1
`docs/polr2.md`, `AGENTS.md`, `docs/ci-budget.md`; portfolio-site
`docs/3d-walk-handover.md`.

## Architecture

- **Giant orchestrators happen by default.** PoLR 1's `main.gd` reached 13,700
  lines; the walk's `game3d.ts` 3,233. Agents spend their budget finding their
  way round them. Start split; a file over ~800 lines fails a check.
- **One world registry.** In PoLR 1, what counts as solid lived in a dozen
  lists that drifted apart (chase threats passed through 91 things). Every
  object is one record that physics, rope, routing, threats, audits and
  drawing all read.
- **Simulation apart from presentation.** The walk did it per feature
  (`*Logic.ts` beside `*.ts`) and it worked. Do it from the first commit.
- **Every position lives in layout data.** The walk's per-district offsets
  (`HILL_DX`, `RONDA_DZ`) took five migration PRs to undo. One world frame,
  anchors by name, nothing hard-coded.
- **The single pair was assumed in ~1,900 places.** Pass the dog, human and
  rope in; N pairs from day one.
- **Three generations of rope wrap bookkeeping desynced from the visual.** The
  rope is the constraint. No separate pivot/angle tracking, ever.

## The rope in 3D (proven on the walk)

- PoLR 1's verlet rope ported to metres works: 68 px = 1 m, 5 m leash, 120 Hz.
- Each segment remembers which side of a thin pole it was on, so a sprint
  cannot pull through; the lock relaxes above 1.35x stretch and in a whirl.
- One preallocated tube mesh rewritten in place: one draw call.
- It still lacked height (loops on the ground after a teleport). PoLR 2's rope
  is 3D from the start.

## Camera

- Pure, tested camera rules: recentre behind the dog only while she runs away
  from it, never in a whirl. Circling a pole went from 794 to 39 degrees of
  spin in 8 s.
- Anything between camera and dog dithers away, except the pair and the rope.
- Every movement or camera change is checked in both cameras before anything
  else.

## World and content

- **Open is not big.** Wide streets, sight lines, room round things. Compact
  map, generous walkable space (6.5 m carriageway plus 2.5-3 m footpaths).
- **Density is the fun.** Plan each square's content before its geometry.
- **One district to full quality first.** The walk's v2 built the whole map
  early and the quests never caught up.
- **Everything that looks walkable is walkable, or fenced.**
- **Real places, parody businesses.** Nothing identifies Santtu's home.
- **Everyday set pieces read well** (school trip, delivery rush, swell, boars).

## Verification

- Behaviour snapshots made big refactors safe in PoLR 1.
- A test API on the live game (`window.__walk`: key, tick, teleport) let
  agents drive and assert headlessly.
- Budgets were checked by hand and missed (some views over 770 draw calls).
  Budgets are tests over fixed camera spots per district.
- The stress harness was thrown away. Every harness is saved as a tool.
- Never tested on a phone (PoLR 2: target hardware is a mid-range Windows PC
  and a Steam Deck class device; test there).

## Process

- Santtu plays for feel and fun, never to find bugs. A bug he finds means a
  missing check; the first fix is the check.
- `docs/BACKLOG.md` with acceptance criteria per item; no handover files.
- Skills for recurring jobs, so a request is one line.
- WIP limit on player-facing changes awaiting Santtu's acceptance; every
  change has a feel card.
- CI is small (GitHub disabled PoLR 1's repo for a few hours after ~250
  runner-hours in a day): test locally, picks on a PR, everything on a tag.
- Changelog fragments, not one shared file. Commits authored by Santtu only,
  no AI trailers.
- Recorded CC0 sound effects with a credits file sounded better than all
  synthesized.
