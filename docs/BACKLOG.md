# Backlog

One ordered list. Take the top item you can (respect "needs"), and update
this file in the PR that finishes or finds work. Each item says what done
looks like; "Feel" lines are for Santtu.

## M0. Plan (finishing)

1. **Gràcia slice bounds.** Done: the five-plaza loop (DECISIONS.md 9).
2. **Test device.** Done: the laptop's integrated GPU at 800p as the low-end
   proxy (DECISIONS.md 14). M1's budget harness takes a `--gpu-index` so
   both GPUs are measured.
3. **Asset kit audit.** Download and inspect (licence, format, rig, style
   fit with the diorama) the Quaternius City MegaKit, the Quaternius animals
   (the dog), Kenney city kits, and a CC0 or Mixamo human. Done when
   `docs/research/` has a note with preview renders and a pick per role.

3a. **Reference board.** Gràcia photos (ideally from a walk of Santtu's own
   through the five-plaza loop), tilt-shift time-lapse stills and game
   references, each tagged with what to take and what to avoid
   (ART_DIRECTION.md, Process 1). Done when the board exists and the
   16-swatch world palette is sampled from it.
3b. **Character design sheets.** Santtu's partner, from
   `docs/specs/character-brief.md`: the dog and the human, plus painted style
   frames if she is willing. Then decide how they become 3D (a freelance
   modeller, or image-to-3D plus clean-up). Done when the sheets exist and
   the route to 3D is chosen.
3c. **Competitor watch.** Ruffed Up (co-op dogs dragging an unconscious
   walker, coming soon on Steam): play its demo and note what to avoid and
   where we differ. Done when a short note is in `docs/research/`.

3d. **Devlog.** On the portfolio site's blog: a "Building PoLR 2" series,
   first post drafted (why a sequel, what PoLR 1 taught, the plan),
   `draft: true` until Santtu approves. Done when the draft is up for review.
3e. **Weekly play budget.** Done (2026-12-11): Santtu set his play time,
   a daily figure shared across all his games, in PROCESS.md (The numbers);
   it sets how many player-facing changes start each week.

3f. **PoLR 1 content catalogue.** Done: `docs/research/2026-12-06-polr1-content-catalogue.md`, Santtu's calls in decision 19. Every boss, chase, set piece, dog, goal
   type, gag and system in PoLR 1, each with: did it work (Santtu's call
   where it is not obvious), what it becomes in 3D, and which barri it
   could live in. Plus a list of new ideas that only work in 3D. Done when
   `docs/research/` has the catalogue and Santtu has marked keep or cut on
   each entry (decision 18).

## M1. Foundations (no art, no content)

4. **Godot project skeleton.** Done (m1/foundations). Godot 4.7, Forward+, Jolt set explicitly,
   GDScript warnings as errors (untyped declarations, unsafe access,
   unused), the folder layout from ARCHITECTURE.md, an `app/` boot scene.
   Done when `godot --headless --quit` exits clean with zero warnings, and
   the engine binary path is documented in AGENTS.md.
5. **Checks.** Done (m1/foundations). gdtoolkit (gdformat, gdlint with `max-file-lines` 600), a
   layer-boundary checker (`sim/` imports no Node, Input or view),
   coordinate-literal and emoji lints, a `.tscn` linter. A Claude Code hook
   runs format and lint on every edited `.gd`. Done when each check fails on
   a planted violation in its own test.
6. **Test runner.** Done (m1/foundations); `pick_tests.py` moves to item 13. Port P1 `tools/run_tests.sh`, `godot_ci.sh` (fail on
   `SCRIPT ERROR`) and `pick_tests.py`. Done when an empty suite and one
   failing sample behave as expected.
7. **Fixed-step sim core.** Done (m1/foundations). `sim/clock` (120 Hz accumulator), per-system
   seeded RNG, named-action input per player per tick, a sim-state hash.
   Done when a headless test runs 10,000 ticks twice with the same seed and
   input and gets equal hashes.
8. **Replay.** Done (m1/foundations). Record and play back the input stream, with a file format
   and version. Done when a recorded 60 s session replays to an identical
   hash in a test, and `--replay=<file>` plays one in the window.
9. **World registry and layout loader.** Done (m1/foundations); spec in `docs/specs/layout.md`. A TownMapV2-compatible schema in
   GDScript (`docs/reference/townmap-v2/`), registry records with rope,
   body, threat and camera behaviour, and shapes `pole`, `bar`, `box`,
   `ground`. A loader builds grey-box geometry and colliders from one JSON.
   Done when a test street JSON loads and an audit confirms every registry
   solid has geometry and every piece of geometry has a record.
10. **Capsule pair.** Done (m1/foundations), with a placeholder follow camera and occlusion fade until M2's camera. Dog intent controller (ported constants) and a human
   on a fixed route, as capsules on the test street, with no rope yet. Done
   when a scenario test drives the dog by actions and asserts her position,
   and the human walks the route to its end. Feel: WASD and a pad both
   move the dog.
11. **Test API and capture.** Done (m1/foundations): `Drive` (`--drive`), `DebugOverlay`, `bash tools/capture.sh`. A `--test-api` autoload (key, tick, teleport,
   state), Movie Maker capture to a contact sheet with debug overlays, and
   the windowed budget harness (draw calls and CPU/GPU time at fixed camera
   spots). Done when one command produces a contact sheet and a budget
   report for the test street.
12. **Agent kit.** Done (m1/foundations): `docs/MAP.md` via `tools/gen_map.py`, folder notes, skills `port-mechanic` and `add-check`, strict-typing traps. Per-folder `CLAUDE.md` for `sim/`, `view/`, `world/`,
   `tools/`; `tools/gen_map` writing `docs/MAP.md`; skills for "port a
   mechanic" and "add a check"; the Godot 3 trap list grown. Done when a
   fresh session can find the rope sim from MAP.md alone.
13. **Small CI.** Written (m1/foundations): `.github/workflows/ci.yml`; first real run on the M1 pull request. `pick_tests.py` waits until the suite outgrows 10 minutes. Attribution check, lint, picks on a PR, everything weekly
   and on a tag, following P1 `docs/ci-budget.md`. Done when a PR runs in
   under 10 runner-minutes.

13b. **Playtest kit.** Done (m1/playtest-kit), decision 20. Every game PR
   gets a Windows build and a before and after proof comment from CI;
   `python tools/play.py <pr>` plays the feel card and posts the result
   with a `playtested` or `needs-work` label; `--regression` replays old
   cards. Done when a PR's proof comment shows its sheet inline and
   `play.py` plays that PR's CI build. Since 2026-12-06 the comment is
   text and the sheets an artifact `play.py` opens (PROCESS.md, What we
   ask of GitHub).

## M2. The toy (outline; detailed when M1 ends)

14. **Rope on XZ.** Done (m2/rope-xz), spec `docs/specs/rope.md`. The
   walk's leash as `RopeSim` with obstacles from the registry
   (`RopeObstacles`), a stretch cap holding the pair together, `RopeView`'s
   tube, drive `rope_wrap`. Two ropes cost about 0.5 ms a step, the
   budget; a C++ port is the route if more ropes are needed. Found on the
   way: a route through a bin (the audit now checks routes).
15. **Rope height.** Done (m2/rope-height), spec `docs/specs/rope.md`,
    Height. Gravity, the floor and kerbs from the layout's ground slabs,
    poles and boxes acting only below their tops (over a bollard, across a
    bench), the collar end, the sim's sag replacing the drawn one (the PR 3
    playtest's clumsy slack), rope points in the debug overlay, drive
    `rope_height`.
15b. **Horizontal bars and body clearance.** Done (m2/rope-bars), spec
    `docs/specs/rope.md`, Bars and bodies. Handrails as lying capsules with
    side memory in the cross-section plane `(lz, dy)`, slip-only clearance
    around dog and human bodies, cyan bar points in the debug overlay,
    drive `rope_bars`, plus audit fixes (pole top-drop side memory, per-iter
    `_on_top` reset, yawed-box and thin-pole unit tests, allocation cleanup).
16. **Tug of war and the eased yank; the leash conversation.** Done
    (m2/tug-and-yank), spec `docs/specs/tug.md`. Spring tension, plant grip
    (`PLANT_GRIP = 14`, addressing the PR 3 playtest note), pole shield and
    pulley multipliers, `round_pole_dir` magnetic-owner guard, `CALM -> WAIT
    -> WARN -> YANK -> GRACE` state machine with sine-eased reel shortening,
    tension/telegraph feedback in `RopeView` and `CapsuleView`, drive
    `tug_and_yank`.
17. **Whirl and fling.** Done (m2/whirl-and-fling), spec
    `docs/specs/whirl.md`. `WhirlSim` per pair: arms on a wrap, a hard pull
    and the dog straining, held `0.6 s` (tuned after the PR 12
    playtest found it too easy by accident), orbits in the unwinding
    direction up to `12 rad/s` with `rope.whirl = true`, launches
    35 degrees outward of the tangent at `2.5-7.0 m/s` with
    `rope.free_slip = 1.2 s`, slides to
    a damped stop into `0.9 s` cooldown, lean/color telegraphs in
    `CapsuleView` and `RopeView`, drive `whirl_and_fling`.
17b. **Leash polish.** Done (fix/whirl-tangle, PR 15), spec
    `docs/specs/leash.md`. After the PR 13 and PR 15 playtests (tangles, the
    dog reeled back to the post): the leash hand follows the leash round
    the body, the dog is the whirl's and the fling's anchor, a leash on the
    pavement slides under shoes. The leash lab (`tools/leash_lab.sh`,
    `LeashProbe`, `LeashScenario`) measures every scripted move; the
    matrix test holds the leash's four promises over the scripted
    scenarios (for the whirl: when it happens, and the human clear of
    leash, coil and post within 0.5 s of the fling's end).
18. **The camera to `docs/specs/camera.md`.** Done (m2/camera). Pure
    `CameraRig` and `ControlFrame` in `view/camera/`: `follow`, `shoulder`,
    `street`, and `side` modes on `--camera=<mode>` and debug key `C` (no
    default chosen yet), pole/whirl/fling framing with frozen yaw, 7-point
    occlusion fade, jerk-limited auto-yaw, co-op split hysteresis, the six
    automated scenario tests (`tests/scenario/test_camera_scenarios.gd`),
    and drive `camera_modes`.

## Testing foundation (decision 22: ahead of the rest of M2)

Playtesting that takes one click and automated checks strong enough that
Santtu only ever finds feel. In this order; T1-T3 first, so the playtest of
15-18 is their first real use.

T1. **Play from a pull request.** Done (tools/play-link). `python tools/play.py
    --install` registers `polr2://` for this Windows user, makes the desktop
    shortcut and offers a "Play this PR" bookmark; the bookmark on a pull
    request page, Win+R `polr2://pr/<n>` or `polr2://` (the queue) start the
    playtest. The proof comment names the link. GitHub keeps only http and
    https links clickable in comments, hence the bookmark.
T2. **The playtest inside the game.** Done (tools/playtest-in-game), spec
    `docs/specs/playtest.md`. The game walks the feel card itself
    (`PlaytestRunner`, `PlaytestHub`, `PlaytestCard`): a hub, a fresh
    session per try with the item's options, a verdict line with play.py's
    grammar (Enter passes) or pad buttons, results after every verdict.
    `play.py` asks the build first and gives an old build the terminal walk.
    `tools/playtest_keys.gd` plays a card by real key events in every test
    run. Split off: the "flag this moment" key (T2b). Known: a pad's A held
    from the hub into a new session plants the dog for a moment.
T2b. **Flag this moment.** Done (tools/flag-moment), spec
    `docs/specs/playtest.md`, Flagging a moment. In a playtest try or free
    play, M pauses and asks what happened (the pad's Back flags without a
    note) and keeps the session so far as `item-<n>-flag-<k>.plr2`,
    listed with the item's results in `verdicts.json`, play.py's results
    and its post. No rolling buffer: a replay cannot start mid-session, so
    a flag keeps the whole try and marks its last 20 s. `python
    tools/golden.py add <run> <item> --flag <k>` keeps one as a golden.
T3. **The playtest queue.** Done (tools/playtest-queue). `python
    tools/play.py` with no number (also the shortcut and a bare
    `polr2://`) lists every open pull request (CI build) and every local
    branch ahead of main with no pull request (from source, its feel card
    from a commit message), next up first; Enter plays it and the list
    comes back with what was played this sitting. 15-18 merged in PR 12
    before this landed, so its first sitting is PR 13 and whatever branches
    are waiting.
T4. **A failed item becomes a test.** Done (tools/replay-to-test), how-to in
    `tests/replays/README.md`. `python tools/replay_to_test.py <pr> <item>`
    plays a failed item's replay into today's sim and prints every pair's
    leash numbers; with `--expect "metric op number"` (or `--promises`) it
    keeps the replay, its sha256 and what it should reach in
    `tests/replays/`, and `tests/scenario/test_replays.gd` holds every case
    with the soak's invariants each tick. A `.plr2` path works too, for T2b's
    flagged moments. First cases: PR 15's two tangle items from 8968644,
    which wound the leash around the human for 20 s and 66 s on that build
    and 0 s now. A case tests the same input, not the same moment, once the
    sim changes; a free-play replay is too loose for every leash promise
    (README.md there).
T5. **One setup command.** Done (tools/doctor). `python tools/doctor.py`
    looks through the bash the tests run in: Git Bash with GNU `timeout`
    (WSL's bash named as such), the `python` that bash runs and the
    packages pinned in `tools/requirements.txt` (which CI installs too), the
    Godot 4.7 `tools/godot.sh` finds, the project imported, git and gh
    signed in. `--fix` installs the packages into that python, downloads
    Godot from the engine's release checked against its SHA512-SUMS.txt,
    and imports. Git, Git Bash and gh are installed by hand; the doctor
    says how.
T6. **Soak runs.** Done (tests/soak, PR 12), spec `docs/specs/soak.md`.
    Seeded random input on every layout with invariants each tick (no NaN,
    no rope point under its floor, no tunnelling through solids, the
    length cap, both pairs in view); short in every run, long weekly
    (ARCHITECTURE.md). Every finding of the first long soak is fixed with
    its test.
T7. **Golden replays.** Done (tests/goldens), how-to in
    `tests/goldens/README.md`. `python tools/golden.py add <pr> <item>
    --name ... --moment ...` keeps a moment's replay with its pin (the state
    hash every 600 ticks and at the end, every pair's leash numbers) and
    expectations (by default each pair's whirls, flings and yanks);
    `tests/scenario/test_goldens.gd` fails when a change moves the pin, until
    `golden.py bless <name> --reason ...` pins it again and keeps the reason
    in the golden. First four from PR 15's accepted playtest (4245e74). The
    pins hold on Windows and Linux since T8.
T8. **Determinism.** Done (sim/determinism), spec `docs/specs/determinism.md`.
    T7 found Windows and Linux playing a replay apart from tick 3, by the
    last bit of the C library's trigonometry, and centimeters and whole leash
    numbers apart within seconds. The sim now calls `SimMath` (fdlibm's
    sin, cos, atan2 and exp in + - * / and floor) for all 42 of those
    calls; `tools/check.py determinism` refuses a new one. Every replay
    measured plays to the same hash at every checkpoint on both, so CI's
    Linux run holds the goldens' Windows pins exactly on every pull request
    (the weekly check this item asked for, every time instead), and
    `tests/unit/test_sim_math.gd` pins SimMath's 44 constants to fdlibm's
    bits and a table of its outputs. Godot reads a float literal only to
    within an ulp, so the constants are exact integer-over-power-of-two
    expressions (AGENTS.md, strict-typing traps). Measured on x86-64 only;
    ARM is not. Cost-neutral: each solid's cos and sin of its yaw are
    worked out when it is set (`Solid.cos_yaw`), which bodies used to
    recompute about 160 times a step. `golden.py trim` cuts a golden after
    its moment; `whirl-off-post` is cut to 23.5 s, its free-play tail
    having drifted from five whirls to three.
T8b. **Budgets.** Done: two ropes asserted at 0.55 ms a step on the high
    target, the fastest of four identical runs, scaled on slower machines
    by a reference loop (`tests/scenario/test_rope_pair.gd`); since
    2026-12-10 asserted at 0.60 ms with 0.55 ms the target, timed in
    chunks, after it flaked on a hybrid laptop CPU. Optimized from
    about 1.0 ms to 0.53 ms with the arithmetic unchanged
    (docs/specs/rope.md, Cost). Under 0.5 ms needs the C++ port. Since
    2026-12-15 the limit grows with the reference's slowdown r as r ** 1.2:
    on the playtest laptop's E-cores the rope is slower against the
    reference than on its P-cores, and scaling by r failed every attempt.
T9. **Fast and full tiers.** Done (tools/test-tiers). `bash
    tools/run_tests.sh --fast` runs the checks, the Python tool tests and
    the GDScript tests side by side in about 16-19 s; past 30 s it warns
    (docs/PROCESS.md, `check.py process`). It leaves out the files marked
    `const TIER := "full"` (goldens, replays, soak, rope budget, whirl and
    fling, leash matrix), the Python tests marked `@full_tier` (a drive
    played twice, git repos built) and the smoke runs. The full tier runs
    before every commit, the full-tier GDScript files in a Godot process
    with its own 300 s timeout (the two together the old 600 s). A failed
    or timed-out Godot process is named by its tier. `check.py` went from 17 s to 4 s: it
    walked a stale worktree in `.claude/worktrees` (now skipped, as is any
    nested checkout), re-read each file per line in `layers`, and ran its
    checks one at a time. New check `uids`: every script has its `.uid`
    (`sim/solid_grid.gd`'s was never committed).
T9b. **The fast tier is over its budget again.** Measured 2026-12-15 on
    the i7-14700HX playtest laptop, cool and idle: the GDScript fast tier
    takes about 65 s, against 16-19 s for the whole tier at T9. The rope
    did not get slower (0.58-0.61 ms). The tests grew: nine Gràcia-era files
    take 3-9 s each (`test_first_walk` 8.6 s, `test_gracia` 6.3 s,
    `test_sound_synth` 5.6 s; `ambient_life`, `clock_tower`, `gegant`,
    `gracia_budgets`, `petanca`, `volta_de_gracia` about 3 s), and the
    run prints them as `slow` lines. Loading and building the Gràcia
    loop costs under 10 ms, so the time is in what each test plays. On
    top of that, Windows sometimes runs headless Godot on the E-cores,
    which are about 1.8 times slower (the rope budget test pinned to them:
    33 s instead of 11 s). Together that made the 135 s fast tier and a
    slow tier at 299 s against its 300 s timeout (144 s cool, on P-cores). The Godot binary is the
    same one T9 measured. To do: move those files to the full tier
    or make them cheaper, until the fast tier is back under 30 s.

19. **Grey-box plaza; cosmetic rigid props.** Done (m2/greybox-plaza),
    spec `docs/specs/layout.md`, Loose props. `data/layouts/placa_del_sol.json`:
    a grey-box Plaça del Sol about 52 x 31 m with three street mouths, the
    kerb down to Carrer de Maspons and its bollards, two rows of trees,
    lamps, benches, a kiosk, stair rails and a nine-table terrace; the
    human walks a lap of it (`--layout=res://data/layouts/placa_del_sol.json`;
    the test street stays the default). Loose props (cups and bottles on
    the tables, flower pots, boxes by the kiosk, cones on the road) are
    engine rigid bodies the sim never sees, knocked about by stand-ins for
    the dog, the human and every leash point (`PropPushers`). Drives name
    their layout and run at `--fixed-fps` and `--fps` with paced physics
    (1/60 s steps, as many as the frame's ticks need), so the new drive
    `placa_del_sol` puts the props in the same spots at any frame rate. A short soak on
    the plaza runs in the full tier; the long soak plays it too.
19b. **The leash never traps you.** Done (m2/leash-untrap), spec
    `docs/specs/rope.md`, Riding over a low snag box. Found in the PR 24
    playtest (item 2, flagged): a terrace chair held the leash through the
    gap to its table, pulled round it from both ends, and neither the dog
    nor her human could move. A determined pull with the leash caught a
    quarter turn round a chair, table or bench now lifts it over them
    (`RopeLift`); the leash matrix's `terrace_snag` sets the
    trap and frees it in under a second, where before the chair held it
    and the dog hauled her human back to it. The stretch cap no longer
    takes the dog's speed for a move too small to measure (`pull_far`:
    pulled back 1 m in four seconds of open paving, most of the 3.94 m in
    the flagged replay). The case now holds 1.5 m and 5 s where it held
    4.5 m and 15 s (its file says what is left of them); a walk back is not
    asked of the gap, which is narrower than the dog.
20. **Look test.** Built (m2/look-test), spec `docs/specs/look.md`. The
    lens is picked for zoomed-out views only (DECISIONS.md 23): V zooms
    out to the whole plaza (`Overview`) and the lens eases in; play stays
    sharp. The light, the outline and the renderer wait on play. The
    tilt-shift lens (`TiltShiftEffect`), SSAO, SSIL, SDFGI, the leash's
    stencil outline and Forward+ against Mobile, each switchable in play
    (V, L, G, O) and priced on both laptop GPUs by
    `tools/drives/look_test.json`. The lens costs
    0.5 to 0.6 ms on average on the integrated GPU at 800p, with a 95th
    percentile up to 1.4 ms (2.7 ms in the first run) against its 1.0 ms;
    SDFGI does not fit there in play;
    the lens does not draw on Mobile. Lightmaps moved to 22: Godot bakes
    them only from the editor. Santtu's playtest found the keys steering by
    play's turning yaw while zoomed out; they now steer by the camera on
    screen (`FollowCamera.steer`, `check.py control-yaw`).
20c. **M2 exit: is it still fun.** Done (2026-12-12): passed, fun enough
    to keep building on, nothing glitchy noticed; the result is in
    `docs/play/m2-toy.md`. The script:
    One command onto Plaça del Sol, feel-card prompts for that sitting, and
    a result to fill in, Fun 1-5 and why included. Done when that result is
    written: whether he still wants to keep going, what was fun, where it
    dragged, what read badly (ROADMAP.md M2, PROCESS.md Milestone checks).
    If it is not fun, its fixes go above 21.
20d. **The first temptation and the first sounds.** Done
    (m2/first-temptation, playtested on PR 35), spec `docs/specs/pigeons.md`.
    A flock of pigeons pecks on Plaça del Sol off your human's route, bursts
    when the dog charges it and lands on the spot farthest from everyone, so
    chasing it means dragging your human off their way. Grey-box sounds made
    in code: the flutter, a coo, and a thump when the leash snaps taut.
    Recorded CC0 sounds replace them in M3. Whether chasing the flock adds
    to the ten minutes is for 20c to say.
21. **Two-pair couch co-op.** Done (m2/couch-coop, playtested on PR 36 by
    Santtu alone, a hand on each side of the keyboard), spec
    `docs/specs/camera.md`, Co-op. `--players=2`: two at one keyboard
    (WASD, left Shift, Space; the arrows, right Shift, right Ctrl), or pads
    in order of connection, with a single pad going to player 2 so the
    other keeps the keys (`InputSetup.pads_for`; re-mapped when a pad comes
    or goes). The shared street camera frames both pairs; past 23.5 m apart
    the screen cuts (`SplitScreen`): each pair gets its own street rig over
    a `PairSlice`, pair 2's half drawn through a SubViewport, the cut
    perpendicular to the line between them, both halves on the shared yaw
    so nobody's controls turn. Drive `coop`. Split, the integrated GPU at
    800p runs about 18 ms a frame against 11 joined. Still to see: a
    sitting with a second person.
22. **The golden-scene preview.** Done (m2/golden-scene, playtested on PR
    37; Santtu picked the day light, DECISIONS.md 25), spec
    `docs/specs/look.md`, The light. A golden-hour light on the grey box
    (`LightPreset`: a low warm sun from the west, navy-leaning shade, haze,
    glow, AgX), K switching it with the look test's day light in play
    (`--light=golden`), and drive `golden_corner`: the terrace corner from
    three bookmarks and from play, priced on both GPUs (golden adds about
    2.3 ms of GPU on the integrated one).
22b. **The lightmap bake.** The terrace corner saved as a scene with
    unwrapped meshes (a second UV set), a `LightmapGI` baked in the editor
    (Godot bakes only from there: a click of Santtu's), loaded in place of
    the run-time grey box for that corner, and priced by `golden_corner`
    on both GPUs (`look.md`, Lightmaps are not in it). Needs: Santtu at
    the editor, and a scene file the scene linter accepts.
22c. **Surveillance cameras to compare.** Built (m2/surveillance-camera),
    spec `docs/specs/camera.md`, Surveillance; DECISIONS.md 26. Camera
    mounts round Plaça del Sol (layout anchors of kind `camera`) and
    `SurveillanceRig`: the mount that sees the pair best, swivelled and
    zoomed onto them, cutting with hysteresis and never mid-wrap; C cycles
    to it, `--camera=surveillance` starts in it. Drive `surveillance`.
    Done when Santtu has compared it with follow by playing.

## M3. Vertical slice (proposed 2026-12-12, for Santtu to reorder)

The roadmap's M3: Gràcia at full quality, with art, animation, people,
sound, two or three missions, one set piece, a free walk and co-op for two
pairs. Done when Santtu would show it to strangers, budgets hold on both
GPUs (DECISIONS.md 14) and every mechanic has a spec, scenario tests and a
feel card. Proposed order: the systems a mission is made of first, on the
grey-box plaza where they can be played at once, then the barri and the
content built from them, with art and sound alongside once the
characters' route to 3D is chosen. "Needs Santtu" marks the items an
agent cannot finish alone.

### Systems, on the plaza

23. **Leash on leash.** Done in part (docs/specs/rope.md, Leash on
    leash): two pairs' leashes touch, segment against segment in
    `RopeCross`; one catches on the other, drags it, drapes over it and
    never passes through it, each crossing remembering its side. The
    two-rope budget moved from 0.55 to 0.60 ms for it, the leashes being
    in reach of each other half the budget walk. The grip and the winding
    are 23b.
23b. **Leashes that wind.** Done (docs/specs/rope.md, Leash on leash):
    a crossing grips with a pole's stick-slip, and two dogs circling the
    centre lamp wind both leashes round it together and unwind them
    (`tests/scenario/test_leash_on_leash.gd`). Bodies stay slip-only
    (Santtu, 2026-12-12), so two dogs circling each other wrap each other
    and it slides off over a back; it does not braid the leashes. Fixed
    on the way: a contact beside a fixed end threw a point metres.
24. **Missions as data.** Done (docs/specs/missions.md): a mission is a
    JSON record in `data/missions/` checked against its layout, with
    visit, wrap, scatter and whirl goals, a finish scored in stars, and
    the phone that cracks on each yank and breaks on the third (R
    restarts at once). A text HUD, `--mission=`, replays that carry the
    mission (format 2), and the plaza's test lap played to three stars
    (`tests/scenario/test_mission_plaza.gd`, drive `mission`).
25. **Dog business.** Done (docs/specs/dog-business.md): sniff, mark
    and dig held on E, Q and F (player 2 at a shared keyboard . , /; pads
    X, Y, B), at the spots the registry gives each kind, with PoLR 1's
    times, a bladder for marks, a yank to interrupt, a prompt at the
    bottom and a pose on the capsule dog; `sniff`, `mark` and `dig` goals
    for missions (`tests/scenario/test_dog_business.gd`, drive
    `business`).
26. **The human, telegraphed.** Done (docs/specs/human-autopilot.md): PoLR 1's
    autopilot events (`HumanAutopilot`: stop, turn, selfie, dash, signal,
    once-per-walk call), each telegraphed 0.8 s ahead with a 3D callout and
    body/phone poses in `CapsuleView`; walking into a lamppost unless steered
    warns ahead then stumbles and cracks the phone; a hard fling impact falls
    and breaks the phone (`tests/unit/test_human_autopilot.gd`,
    `tests/scenario/test_human_autopilot.gd`, drive `human_autopilot`).
27. **Hazards.** Done (docs/specs/hazards.md): scooters, bikes and a delivery
    van on Carrer de Maspons and the street mouths (`HazardSim`, `HazardView`),
    fed to `CameraRig`'s hazard pull (scooter from behind on screen >= 1.5 s
    before contact); `near_miss` mission goal kind and hit soft failure
    (`tests/unit/test_hazards.gd`, `tests/scenario/test_hazards.gd`, drive
    `hazards`).
28. **People.** Done (docs/specs/people.md): twenty walkers (pedestrians and
    two dog walkers with real `RopeSim` leashes) crossing Plaça del Sol on
    routes (`CrowdSim`, `CrowdView` in two MultiMeshes); every body catches
    and slides the leash, and NPC walker leashes tangle with yours through
    `RopeCross` (`tests/unit/test_people.gd`, `tests/scenario/test_people.gd`,
    drive `people`).

### The barri

29. **The Gràcia block-out.** Done (docs/specs/gracia.md): the five-plaza loop
    (`data/layouts/gracia_loop.json`, generated by `tools/gen_gracia.py`:
    Vila, Sol, Diamant, Virreina, Revolució and narrow streets at real width,
    240 x 330 m, open south diorama front, parody businesses); passes audit,
    pigeon layout check, full loop walk and soak (`tests/unit/test_gracia.gd`,
    `tests/scenario/test_gracia_soak.gd`, drive `gracia_loop`).
30. **The barri's budgets.** Done: `GreyboxBuilder` adds `BoxOccluder3D`
    occluders on building blocks and distance visibility ranges by prop size
    (140 m large, 75 m small, 45 m loose; buildings and ground unlimited for
    overview); `tools/drives/gracia_budgets.json` measures all five plazas
    and the overview on both high and low (integrated GPU at 800p) targets
    (`tests/unit/test_gracia_budgets.gd`).
31. **Surveillance mounts for the barri.** Done: 22 `"camera"` anchors across
    all five plazas and connecting streets of `gracia_loop.json`, verified by
    a line-of-sight coverage check along every route
    (`tests/unit/test_gracia_surveillance.gd`).

### Content

32. **The first walk.** Done: `data/missions/first_walk.json`, seven lessons
    taught by doing (sniff, mark, dig, scatter pigeons, visit Plaça del Sol,
    wrap and whirl) across two plazas of `gracia_loop.json`
    (`tests/unit/test_first_walk.gd`, drive `first_walk`). Rebuilt for the
    first ten minutes (`docs/specs/first-walk.md`): one lesson at a time, the
    human waits, and two ghosts show each leash trick first. Santtu: "The
    tutorial could even give the player a little demonstration before asking
    them to do the trick." Awaiting his play.
33. **El Barri.** Done (docs/specs/el-barri.md): petanca court in Plaça de la
    Virreina (`PetancaSim`, `PetancaView`), rolling boule you can boop off
    course, `boop` mission goal kind, and `data/missions/el_barri.json`
    (`tests/unit/test_petanca.gd`, drive `el_barri`).
34. **A third mission and the free walk.** Done: `data/missions/volta_de_gracia.json`
    (full five-plaza loop with live traffic hazards, pedestrians and NPC dog
    walkers in `gracia_loop.json`), `--mission=free` Free Walk mode, and an
    in-game `M` walk switcher (`ui/mission_menu.gd`,
    `tests/unit/test_volta_de_gracia.gd`).
35. **The set piece: the Festa de Gràcia.** Done (docs/specs/festa-de-gracia.md):
    El Gegant patrolling and twirling in Plaça de la Vila (`GegantSim`,
    `GegantView`: dodge twirl, snatch dropped rosette, wrap its legs),
    overhead `garland` bars spanning Carrer de la Virtut for 3D leash snags,
    and `data/missions/festa_de_gracia.json` (`tests/unit/test_gegant.gd`,
    drive `festa_de_gracia`); correfoc and castellers later if room.

### Art, animation and sound

36. **The characters.** Procedural M3 pass done (PR #57, #62, #67): four-leg
    dog gait, ear bounce, five Barcelona dog breeds (`B` / `--dog=`), paw
    dust and sniff/mark/dig/bonk VFX, and human stride with sneakers and
    arms. The human now has a jointed body of their own
    (`docs/specs/human-body.md`), and the crowd, its dogs, the pigeons, the
    gegant and the castellers are sculpted to match. Awaiting the look
    round.
37. **The barri dressed.** Procedural M3 pass done (PR #52, #53, #58, #59,
    #60, #61, #68): authentic 5-ring Panot de flor shader, Catalan facades
    with *persianes* and warm golden-hour lit windows, Vila de Gràcia clock
    tower, distant Barcelona skyline landmarks, terrace umbrellas, garland
    pennants, Castellers human tower, and 3D plaza/street nameplates. Reference
    board (3a) waits on Santtu for further bespoke art.
38. **The golden scene.** Ambient life (12 swifts, 48 sunlit pollen motes),
    animated day-to-golden-hour sun swing (`K`), *El Diluvi* rain shower (`J`),
    Diorama Photo Mode (`P`), and sound are in. Lightmap bake (22b) still
    waits on Santtu at the editor.
39. **Sound.** Done (procedural M3 pass): spatial 3D SFX for bonks, phone
    breaks, telegraphs, dog business, petanca clinks, near-misses and goals,
    plus a looping two-layer adaptive Mediterranean music bed toggled with `N`
    (`view/sound/barri_audio.gd`, `view/sound/sound_synth.gd`,
    `tests/unit/test_sound_synth.gd`); recorded CC0 replacements optional in M4.

### The slice

40. **Show it to strangers.** In progress: live-diorama Title Screen (PR #73),
    versioned `SaveProgress` star persistence (PR #74), standalone Pause Menu
    (PR #75), and the M3 milestone check script (`docs/play/m3-slice.md`).
    Done when Santtu plays the slice end-to-end and fills in `docs/play/m3-slice.md`.

## M4. Decide & Playtest (after M3 milestone check)

41. **M4 decision: Go, rescope, or stop.** Santtu reviews `docs/play/m3-slice.md`
    and records the M4 call in `docs/DECISIONS.md`.
42. **Steam page & trailer footage.** Draft copy in `docs/play/steam-draft.md`;
    capture 30-60 s of golden-hour Gràcia gameplay and Photo Mode clips for the
    trailer and store capsules.
43. **Outside playtest.** Share the packaged Windows build of the Gràcia slice
    with 3-5 outside players (solo and couch co-op), log where they laugh and
    where they get confused, and turn any bug into a missing check.
44. **Season 1 barri pick (M5).** Overtaken: six barris were built on
    2026-12-13/14 (Barceloneta, Gotic, Eixample, Sagrada Familia, Park Guell,
    Montjuic, PRs 80-88), then frozen by decision 27 until the look holds.

## The look first (decision 27)

No new barri until two look authentic and distinct. Each item ends with a
capture sheet read side by side with the other barri and a feel card.

45. **Gracia and the Gotic, told apart.** Merged and playtested (#92):
    styles as data (`docs/specs/barri-style.md`),
    grime on facades and ground, slabs for the Gotic, real balconies, plants,
    laundry and AC units. Done when Santtu, shown one frame of each with the
    HUD hidden, names the barri, and the integrated GPU holds its budget.
46. **Street furniture and trees by style.** Merged and playtested (#93):
    lamps, benches, tree pits and leaves by style, Placa Reial's Gaudi
    lamps, the Gotic's wall lanterns, Gracia's recycling row and bike dock
    (`docs/specs/barri-style.md`, Street furniture).
47. **People that are not capsules.** Merged and playtested (#94):
    walkers with a silhouette, a gait and outfits, dogs that trot.
48. **Light and haze per barri.** Merged (#96,
    `docs/specs/barri-style.md`, Light). Style fields for the sun, ambient, haze
    and grade: the Gotic darker and cooler with a warm sliver of sun down an
    alley. Done when the pair reads differently in the same light preset.
49. **Landmarks as backdrops.** Merged (#97,
    `docs/specs/skyline.md`). Sagrada Familia, Montjuic castle and
    Tibidabo as painted or modelled silhouettes on the skyline, not
    primitives on the playfield. Done when each is approved on a sheet.
50. **The other five barris up to the bar.** Done (#98,
    `docs/specs/barri-style.md`, The seven barris): each has its own style
    file, and on 2026-12-15 Santtu named all five from one street-level
    frame each, blind, with the Gotic and Gracia as decoys (item 45's test;
    the integrated GPU half was not rerun). His words: they look different
    from each other and vaguely recognizable, and still need a lot of work
    to look like the real thing.
51. **Toward the real thing.** Distinct is met; authentic is not (decision
    27 asks for both: grimy, lived in, each with its own vibe). Each barri
    compared with reference photos of the real place, what is missing
    listed per barri, and worked down. Decision 27's freeze on new barris
    is lifted (decision 43): new ones are built beside this work (72).
    Progress: the stand-in furniture is gone (`docs/specs/barri-style.md`,
    Street furniture and The beach): kiosks, terraces, palms, bollards,
    railings and Placa Reial's fountain are modelled in every barri, and
    the Barceloneta has a beach with surf, towels and boats. Awaiting a
    look round. Found on the way: a garland placed as a barrier line (the
    volleyball net) was a bar as thick as it was tall to the sim, catching
    the leash from the sand up to 2.3 m; fixed in Barceloneta and Badalona by
    placing the bar at the net's top (`baseY = SAND_Y + 2.2, height = 0.1`),
    as Sant Adrià already did.

## The game (decisions 29-32)

Building the game itself: a barri played like a skateboarding game of
old, its flow from title to the next line, its cutscenes, Millie and the
sights. Each starts with its spec; feel and choice items carry a card.

52. **The loop.** Title, the metro map, a walk, its results, a stamp, the
    next line opened, and back to the map, as one flow that saves and
    resumes (decision 29). Much exists apart (the title screen, the pause
    menu, saved stars, the metro map); this joins them. Done when a new
    save goes from the title through Gràcia's first walk to a stamp and an
    open line, quits, and resumes there, and a drive or the monkey plays
    the whole loop in the full tier.
    Done: `docs/specs/loop.md`; the network is `data/network.json`, stamps
    are worked out from finished walks, save version 3 remembers the
    station, the title offers Continue, and `tools/loop_walk.gd` plays
    the loop in the full tier (`tests/tools/test_loop.py`).
53. **Combos.** The leash's verbs scored as tricks (decision 29): each
    wrap, whirl, fling and scattered flock worth points, chained inside a
    window into a multiplier, the chain lost when the phone cracks; new
    verbs, such as tetherball, defined by the spec. Spec first
    (`docs/specs/combos.md`), with IDEAS.md's chaos combo and PoLR 1's
    trick review (`../path-of-leash-resistance/docs/trick-review.md`) as
    prior art. A feel item. Done when the spec is merged and a drive's
    wrap-then-whirl chain scores a multiplier that a phone crack resets.
    Done: `docs/specs/combos.md`; `ComboSim` scores WRAP, WHIRL, FLING and
    SCATTER per pair, the HUD shows the chain, the results card the score,
    and `tools/drives/combo_chain.json` holds the done-when as expects.
54. **The Llista.** Each barri's goal list, 10-15 to-dos and a hidden
    list (`docs/IDEAS.md`): things to do, find and reach, met in missions
    or the free walk, its core opening the next line (decision 29). Spec
    first; Gràcia's list first. Done when Gràcia's list is data, shown in
    the game, and a bot (T13) meets every item. Done:
    `docs/specs/llista.md`; a list for each of the seven barris in
    `data/llista/` (three hidden finds each, anchors from the generators),
    watched out of the state hash and kept in save version 4, shown by L
    or the pause menu with a toast per item, and `mission_bots.gd
    --llista` meets every item but the combo. Core items join the stamp
    rule past Gràcia (decision 36); the metro map counts each barri's
    list (backlog 59).
55. **Millie.** The 3D Millie to `docs/specs/character-brief.md` (decision
    30), by the route `docs/ART_DIRECTION.md` (Who makes what) picks once
    3b's sheets exist. Done when Santtu, shown her beside PoLR 1's Millie,
    says it is her. Built from Santtu's photos of the real one
    (`docs/specs/dog-body.md`), with fur, and the other breeds and Tofu with
    her; he liked her on the sheets and she awaits the look round in play.
    Frame rate on both GPUs is still to be measured.
56. **Cutscenes in 3D.** A cutscene player: camera moves, the characters
    animated, the diorama lens, skippable (decision 30). The first is PoLR
    1's "Walkies?" intro remade: Millie fetches the leash and drags her
    human out of the door. Done when the intro plays before the first walk
    and a drive both plays it through and skips it. Done:
    `docs/specs/cutscenes.md`; a film is data (`data/cutscenes/`), played
    by `view/cutscene_player.gd` in a world of its own with the game's
    bodies and the full lens; Walkies? plays on Play from a new save, any
    key skips it, and `tools/drives/walkies.json` plays it through and
    skips it with expects. Its cues wait for item 58's sounds, and its
    Millie for item 55. Also: an arrival film (6.5 s, Millie hauls her
    human up out of the metro, the barri's name over the shot) plays on
    the first ride into each barri, kept in the save
    (`tools/drives/arrival.json`). A stamp film (5.5 s: the human's phone
    over a contactless validator, Millie rears, it beeps green) plays over
    the results card when a walk stamps a barri, and the finale (12 s, a
    golden-hour lookout over the city) when it stamps the last one
    (`tools/drives/stamp.json`, `finale.json`). Staged again with a
    sculpted human, modeled sets, glances and faces, and four films at home
    (`tools/drives/at_home.json`), awaiting the look round (card 2y).
57. **The sights as hero models.** Item 49's painted backdrops
    (`docs/specs/skyline.md`) are replaced by hero models (decision 31).
    How to model them first (Blender scripts, procedural meshes in code, a
    freelancer, reference photos and plans), as a research note; then the
    Sagrada Família and Torre Glòries, with the backdrops seen from other
    barris drawn from them. Done when Santtu passes both on a capture sheet
    beside reference photos and T14's readable check holds them from every
    barri. The research note is done
    (`docs/research/2026-12-16-hero-models.md`): procedural meshes in code,
    grown from `SkylineShapes` into a hero mesh kit of ruled surfaces, the
    backdrops as the same mesh's far LOD at each sight's real bearing (the old
    cut-outs are out of the city since 2026-12-26; `docs/specs/skyline.md` has
    the four rules for coming back),
    Torre Glòries first in a test layout until its barri can start
    (decision 27), Blender only as an escape hatch for sculpture.
    No longer blocked: the lawyer has cleared them (decision 53). Two questions for Santtu remain: his own reference photos,
    and whether the unbuilt Glory façade shows as works
    (the default) or is left out.
58. **Music.** The soundtrack system (decision 32): songs as sections and
    parts that switch with the tension and loop on the beat, street music
    as spatial sources the soundtrack ducks under, and where the audio
    files live (too big for plain git). First songs: Santtu's recordings
    from `docs/music/recording-pack.md` as they come, licensed tracks in
    the meantime, replacing item 39's synthesized music bed (its sound
    effects are another item's). Done when Gràcia
    plays a recorded song that rises into its chorus in a chase, and a
    busker in Plaça de la Virreina is heard over it as the dog walks by.
59. **The campaign filled out.** Every barri past Gràcia had one walk.
    Done when each has a second, its own goals, played by the bots to
    three stars, and the metro map says how far along each barri is.
    Done: `docs/specs/missions.md` (Second walks), six `<barri>_back`
    walks, each the first run backwards (`tools/barri_routes.py`), in the
    walks menu (now scrolling) and on the map; the map counts walks and
    Llista items per barri and in all (`docs/specs/loop.md`). Third walks
    are backlog 61. Second walks break the phone at two
    cracks (decision 37); a barri past Gràcia is stamped by its first walk
    and its Llista core (decision 36).
60. **A web build.** Decision 38 puts the first players on itch.io and
    CrazyGames, which plays in the browser. Research first, as a dated
    note: what Godot 4.7's web export asks (the Compatibility renderer in
    place of Forward+, single-threaded export for hosts without
    cross-origin isolation, Jolt on the web), what of the look survives it
    (tilt-shift, the light presets, shadows, the facade multimeshes), the
    download size and CrazyGames' requirements (their SDK, ads, size and
    load-time limits), each checked against the hosts' own documents.
    Then a web export preset, a budget drive run in a browser, and a
    Gràcia web build. Done when the Gràcia slice plays in a browser at the
    low-end budget and the note says what the look gave up.
    Progress: `docs/research/2026-12-21-web-build.md`. A single-threaded
    `Web` preset exports (11.6 MB gzipped) and reaches the title in
    headless Chromium; the crowd draws right under Compatibility; day
    light washes out there. The hosts' requirements, from PoLR 1's
    release docs, are in the note: 41.3 MB fits CrazyGames' 50 MB initial
    load. The CrazyGames build is `docs/specs/portal.md`: its own preset
    with SDK v3, gameplay start and stop, happytime and the portal's mute,
    run in Chromium against a stand-in SDK; every menu fits 1280x720.
    The sun under Compatibility is worked out from the desktop's
    (`LightPreset.web_sun`), low suns cast whole buildings' shadows, and a
    building in the way is left out, since that renderer draws nothing half
    see-through. Left there: a dithered fade in place of the cut.
    The pack is held to 20 MB by a test (decision 56). For CrazyGames
    `tools/pack_web.py` squeezes the whole build from 50.8 to 20.4 MB. Left:
    their QA Tool has yet to take a squeezed build.
    Left: saves through the SDK's Data module (Full launch), a play in a real browser at the budget, covers and videos.

61. **Third walks.** Each barri past Gràcia gains a walk through streets
    its first never takes. Done: `docs/specs/missions.md` (Third walks),
    six `<barri>_far` walks planned by `tools/plan_walk.py` (63-97% new
    ground), on the map and in the walks menu, each played by the bots to
    three stars; the layout audit clears every route for both pairs.
62. **Leash types.** From `docs/IDEAS.md`: a chain and a bungee beside the
    standard leash, each a set of rope numbers, chosen by `--leash=` and
    carried by the replay (`docs/specs/leash-types.md`). Built: the kinds,
    their looks, tests and two drives. Left: a feel play of each (is a
    chain that never yanks heavy or unfair?), their sounds, the bungee's
    fling, and how a player gets one (a Llista reward or a find).
63. **The cast.** Decision 39: nine dogs, PoLR 1's seven with Pep and Lola,
    built and named (`view/dog_breeds.gd`, `docs/specs/dog-body.md`), and awaiting the look round. Still to do, in this order:
    - One physical difference each, one at a time, as feel changes
      (`docs/specs/dog-traits.md`). Mochi's plant, Tito's ducking,
      Pipa's run-up, Duna's leap, Bruna's herding, Perla's digging,
      Millie's nose, Pep's bark and Lola's admirers are built, all nine,
      and await a feel play (`docs/play/campaign-and-polish.md`, 2d, 2f,
      2h and 2j to 2o). The bots finish every walk with every dog before
      Santtu plays it.
    - Where each dog is met is built (`docs/specs/meeting-dogs.md`), one
      or two a barri, and awaits a feel play (2p). Left: a film for a
      meeting, if the play says it wants one.
64. **In step with the series.** `SERIES.md` in `polr-series` outranks this
    game's docs. Done: your human's default look, Millie's collar and the dogs
    follow it; the title wears PoLR 1's wordmark with a big red "2"
    (`ui/wordmark.gd`); the game speaks Catalan and Spanish as well as English
    (`docs/specs/languages.md`). Left: Millie's red and black harness, which
    `SERIES.md` puts over her collar on a walk; somebody who grew up with
    Catalan, and somebody with Spanish, to read theirs; the plazas and streets
    of the six barris past Gràcia have no name signs or banners.
65. **Fewer triangles and draws.** A walk in El Barri drew 2.4 million
    triangles at 1080p, mostly shadows; it now draws 1.0 million. Fur, the crowd
    and balconies cast theirs from plainer twins, and fur thins with
    distance. Left: draw calls (about 900, of which the pair's many small
    parts are 380, each drawn again per shadow cascade), and the frame time
    on both GPUs, which no machine here can measure.
66. **The bosses.** Decision 40, spec `docs/specs/bosses.md`: La
    Gavina, the gull of Barceloneta, El Gegant, the Festa's giant, El Gat,
    the bronze cat of the Raval, and El Drac, the mosaic salamander of Park
    Güell, are built on one grammar, with their final bodies, two films each,
    sounds of their own and a place on the map (decision 42), and await a feel
    play (`docs/play/campaign-and-polish.md`, 2e, 2g, 2q, 2r, 2aj and 2ak). A
    lost fight restarts at its part. Els Lleons of Port Vell are left: they
    need their barri first.
67. **What the other games asked for.** In `polr-series`. Done: `AGENTS.md`
    points to the shared `RULES.md` (its #7) and `docs/SERIES.md` to the only
    copy (its #3). Left: load the Badalona draft and say what the format is
    missing (its #1), which waits for Gràcia (decision 5).

68. **The player's hand on the camera.** Built, awaiting Santtu. He asked on
    2026-12-16 for a more gradual wheel zoom, to see where the pigeons are, and
    a camera turned and tilted at will (`docs/specs/camera.md`, Input). Done
    when he finds the flock by zooming out and turning, and the recentre leaves
    his turn alone.
69. **A HUD drawn as one set.** Built, awaiting the look round. Santtu,
    2026-12-16: the whole HUD should look really good. The combo bar, the
    business prompt and the boss banner are drawn from one kit
    (`ui/hud_kit.gd`); the place name is a street plaque. Each has a spot of
    its own (`ui/hud_spots.gd`) and fits it in every language
    (`tools/hud_fit.gd`).
70. **The chassis, what is left.** Built, awaiting play: credits with every
    license; a pause when the window goes behind another or a pad comes loose;
    keys and pad buttons of the player's own choosing (`docs/specs/controls.md`);
    `tools/pad_walk.gd`, which walks every screen by pad alone. It found that a
    pad could press nothing on any screen, title included. Settings, saves, the
    title and the way back from each screen were done.
71. **The ground, true to the street.** Built, awaiting the look round.
    Santtu, 2026-12-16: the panot de flor is iconic and must look right, and
    ours was too thick and raised; 2026-12-23: panots do not mix and do not
    cover squares. The flower is pressed into a flat face now, measured off a
    photo of a real pavement, and every street and square is paved by name
    in its style's `places`: sidewalks in one panot, squares in stone,
    the Rambla in its waves, the seafront in granite and boards
    (`docs/research/2026-12-23-paving.md` says what is sourced and what is
    guessed). The tile is 30 cm, not the real 20: at 20 the play camera
    shows a blank street. Left: photos of the four squares of Gràcia we
    guessed.

72. **New barris.** On again (decision 48). Decision 43, each with its spec first, copying what
    PoLR 1 did there (its `systems/`, the catalogue in `docs/research/`).
    Tibidabo is built (`docs/specs/tibidabo.md`), awaiting its feel play.
    Badalona is built (`docs/specs/badalona.md`), awaiting its feel play. Santa Coloma is
    built (`docs/specs/santa-coloma.md`), awaiting the same. Sant Adrià's
    Three Chimneys are built (`docs/specs/sant-adria.md`), awaiting the same.
    Sitges and its wave are built (`docs/specs/sitges.md`), awaiting the same.
    Tarragona and its castell are built (`docs/specs/tarragona.md`), awaiting
    the same. Next: the rest of the catalogue. Each done when its three walks and Llista are
    played to the end by the bots and its feel card is written.

73. **Who holds the leash: a character editor.** Built
    (`docs/specs/your-human.md`), awaiting his look. Santtu, 2026-12-24: "We
    should probably have some kind of proper character editor/selector, not
    just a boy/girl switch like we've had so far in these PoLR games." Here
    there is not even the switch: `HumanBody.LOOKS` is one fixed look for
    each player. PoLR 1 has him or her, eight hairstyles, and palettes for
    skin, hair, shirt, trousers and shoes, picked by a switch and a "new
    look" dice. Spec first (`docs/specs/your-human.md`). To settle in it:
    parts chosen one by one with the human turning on a stage as the dogs do
    in `ui/dog_picker.gd`; body, hair, skin, clothes and headphones not tied
    to him or her; a dice; a look for each player in co-op; saved, and worn
    in the films and on the results card. The default stays the series' him
    on the first screen and in the key art (`SERIES.md`, Your human). Whether
    the other games share the list of parts is a question for `polr-series`.
    Done when every part can be picked by pad alone and every choice reads
    as head, phone and a scrolling posture from the play camera.

74. **Each barri its own buildings.** Built (`docs/specs/barri-style.md`,
    Houses), awaiting his look; what is left is the frame rate on a real GPU
    and the grey picture test. Santtu, 2026-12-24: "all the level look
    much more similar than they did in PoLR 1 ... all the buildings look
    essentially the same, just the same flat 2-3 storey boxy building.
    [...] Santa Coloma in reality looks nothing like, say, Barceloneta. And
    that's what makes it cool". He is right, and decision 27 already asks for
    it. Every building in the game is one box, 30 to 60 m long as a rule, in
    one colour, with the same 3.2 m storeys, cornice and tiled roof; a style
    changes only colours, bay width and what hangs on it. Draw a box as a row
    of houses instead, by code: plots with their own width, height, colour
    and roof, and a building type per barri. The collider stays as it is, so
    the sim and the goldens do not move. It adds code, not models, so next to
    nothing to the download; the frame rate is what to measure. Santa Coloma
    first, with a steeper hill (he: "super hilly"): brick blocks of six to
    nine storeys, stepping up it. Then the others, side by side on one sheet.
    Done when he can name each barri from a grey picture without signs.

75. **A new dog about every third level.** Built (decision 47,
    `docs/specs/meeting-dogs.md`): Bruna, Pipa and Duna wait in Santa Coloma,
    Sitges and Tarragona, so that the far barris have somebody too. Mochi
    stays on Tibidabo.

76. **Fill the empty barris.** Built (`docs/specs/park-guell.md`,
    `docs/specs/montjuic.md`, `docs/specs/sagrada-familia.md`), awaiting his
    play. Santtu, 2026-12-24: "Fill the empty barris". Three were an open field with a
    few props: Park Güell has its levels, stairs, hall and bench; Montjuïc
    its fountain, hedged gardens and castle walk; the Sagrada Família is a
    building with its streets and parks. Left: the frame rate on a real GPU.

77. **The chases.** La Neteja is built (decision 51, `docs/specs/chases.md`),
    awaiting his play. After it, in his order: the Dimoni's float at night in
    Badalona, the boars of Collserola, the mad goats. Each is a skin and a
    twist on the slide, not a copy. Done for each when any dog can win it, a
    bot that does nothing loses, and he wants another go.

78. **Collserola, and the barris after it.** Decision 50. Collserola is built
    (`docs/specs/collserola.md`), awaiting his look: trails, the reservoir,
    wild boars, a mushroom forager who has not noticed either. The Raval is
    built too (`docs/specs/raval.md`), awaiting his look: a skater who ollies a
    low leash, the white museum, palms. Poblenou and the Encants are built
    (`docs/specs/poblenou.md`), awaiting his look: a tower of chairs a leash
    holds up, a market under a mirror, a mill, a beach. Then Horta, a day
    trip; and the Fòrum. Done as item 72's are.

79. **Night, wind and weather.** Decision 52. Dawn is built, for the chase.
    The wind is built on one walk, Badalona's third (`docs/specs/weather.md`,
    `sim/wind_sim.gd`), awaiting his play: a gust carries a slack leash
    downwind, a taut one stays. Night is built (`docs/specs/look.md`),
    awaiting his look: the Raval's second walk is one, and the light key comes
    to it. Wind: gusts one can see coming,
    which push the slack leash, clothes, laundry and umbrellas, and a light
    dog; the rope's part is in the sim, so replays hold. Rain has its look
    already (`view/weather_view.gd`). Done when a gust changes what a player
    does with the leash.

80. **Streets with somebody in them.** Santtu, 2026-12-25: "Many of the levels
    look very barren." Built in every barri (`docs/specs/street-life.md`),
    awaiting his look, with less boxy houses (`barri-style.md`, House
    relief). Left: a market day, people in doorways, more of it moving.

81. **Barris about one size.** Decision 55: about 240 x 240 m each, one at a
    time. The Gòtic, the Barceloneta and Park Güell (their
    specs say how) are grown, awaiting his play. Next the
    smallest first; Tarragona with a cliff about twice
    as high inside the level. Each done when its old walks still pass, a walk
    goes through what is new, and the frame budget holds.

82. **Postcards on the metro map.** Built, in playtest (feel card 2ar): every
    barri from above with its name, photographed in the game
    (`tools/postcards.py`, `docs/specs/loop.md`). A barri that grows needs a
    new one, and a test says so.

83. **One barri made excellent: Gràcia.** Santtu, 2026-12-27, on "stop growing
    barris and make one of them better than PoLR 1 first": "go ahead", the
    camera angle included. No barri grows until he says Gràcia beats PoLR 1.
    His words on the look: "very square, very angular", the buildings and the
    shorelines "like drawn with a razor".
    - Done, awaiting his play: waterlines that bend and beaches that run on
      past the level (every beach barri), houses with round corners, round
      parapets and corner towers under glazed domes; a lower follow camera and
      a warm sun over blue shade; noon exposed for the roofs when zoomed out;
      shop names people can read.
    - Done after that, awaiting his look: each square has a floor of its own design,
      chalk drawings, the shadows of clouds (`docs/specs/barri-style.md`,
      `weather.md`), the names of squares in their paving and of streets on
      plaques (`skyline.md`), and streets that bend (`gracia.md`, Bends).
    - And: yards behind the houses, and a surprise every quarter of a minute
      (`docs/specs/street-life.md`, Surprises). With the neighbors, the food and
      the litter something happens every few seconds.
    - His word, the same day: "Looks pretty awesome now, much better than before",
      "it is fun to play". On to El Gòtic, whose lanes now bend, "not the same every
      time" (`docs/specs/gotic.md`, Its lanes), and Gràcia's with them.
    - El Raval's streets bend too (`docs/specs/raval.md`), and Badalona's street under
      the square. The Barceloneta and Poblenou are straight in life and stay so.
    - Poblenou's way back is hard on the phone: a bot cracks it twice, on the poles
      of the Rambla, on two seeds of five. Look at where those stand.
    - The camera's cost, same two spots in Gràcia, old against new (software
      rendering, so only the comparison counts): draw calls 973 and 1011 to 960
      and 942, triangles 1.70M and 1.83M to 1.96M and 1.95M (the round corners
      are in that), frame time up 19% at one spot and level at the other. To be
      measured on a graphics card.
    - Asked for on 2026-12-27: "more graffiti, more street art, more just
      overall grime and dirt on the streets to make it look more lived in", as
      the portfolio walk has. The street art and more stains are in, a dose for
      each barri. The lettering and the murals are ours: no real artist's work,
      tag or crew. So is litter as in PoLR 1, paper cups, food boxes and wrappers,
      with things for the dog to eat (a SNACK in the combo).
84. **Every walk its own day.** Santtu, 2026-12-27: the walks of one barri
    should feel different by time of day, weather, season and festival. Of 50
    walks two set a light and one a wind; a mission can already name both.
    1. Every barri has a walk or two at another hour or in the rain, and the
       metro map says so (`docs/specs/loop.md`), awaiting his look. Five
       are in autumn or winter (`docs/specs/weather.md`, Seasons). Next: coats,
       winter lights over the streets, what the stalls sell.
    2. One festival walk per barri, never its first (`"festival"` in the
       mission). Gràcia's has its streets: six, each hung on its own theme, and
       a longer walk under four of them (`docs/specs/festa-de-gracia.md`), and
       La Geganta to dance with, a band to dance to and three capgrossos to
       tease. Badalona's is La Nit de la Cremada (`docs/specs/cremada.md`):
       devils with sparks, then the Dimoni burns on the beach under fireworks.
       Next: the other barris' festivals.

    | Barri | Its festival walk |
    |---|---|
    | Gràcia | Festa Major: decorated streets, gegants (August) |
    | El Gòtic | La Mercè: gegants' parade, castells, correfoc (September) |
    | L'Eixample | Sant Jordi: roses and book stalls everywhere (April) |
    | Barceloneta | Sant Joan: bonfires and firecrackers on the beach (June) |
    | Badalona | La Cremada del Dimoni: the demon burns on the beach (May) |
    | Sitges | Carnival, or Corpus with its carpets of flowers |
    | Tarragona | Santa Tecla and its castells (September) |
    | Sagrada Família | the Christmas fair, with a caganer |
    | Montjuïc | the magic fountain with fireworks |
    | Poblenou | a night of light art |
    | Collserola | Sant Medir: riders throw sweets (March) |
    | Tibidabo | the fair at Halloween, or its first snow |
    | El Raval | its Festa Major, with a street concert (July) |
    | Sant Adrià | a music festival under the three chimneys |
    | Santa Coloma | Lunar New Year with a dragon |
    | Park Güell | none known: fog at dawn and nobody else there |

    Check each against sources before it is built (dates, and that it is this
    barri's). No real event's logo or sponsor.
85. **Borrow from the portfolio walk** (`portfolio-site`, `/walk`), compared
    side by side on 2026-12-27. It looks better at street level: the camera is
    low, so the street fills the picture; a warm sun (3.7) over a small blue
    fill (0.66) where ours was white on white; strong wall colors; shop names
    with jokes in them; flags overhead; weather that eases in, wets the ground
    and leaves a rainbow. Ours has the better people, leash comedy, breadth and
    speed. Take its light, camera height, signs and weather changes; leave its
    realism, as ours is a toy town.

86. **Swimming.** Built at Badalona (`docs/specs/swimming.md`), awaiting his play. Next:
    Barceloneta, Sitges, Tarragona and Sant Adrià each get a `swim` block, a line of floats and
    a reason to go in; their beach walks' bots too.

87. **Off the leash.** Santtu, 2026-12-27, offered Badalona's dogs' beach for "another
    off-leash area". There is none yet: PoLR 1's off-leash games (decision 19, kept: tug-of-war,
    fetch, the wave game on a dogs' beach) need a leash that comes off the hand, which no sim
    has. The place is built (`docs/specs/badalona.md`), with two dogs loose on it, and a
    second one, a green by the red bridge with an agility course (Santtu, 2026-12-27). Next: a gate
    where the human unclips her, the pair apart but both in the sim, and the wave game first.

## Make the game better (2026-12-28)

No new levels for now. About 25 all-different levels remain the plan, but first
the 16 we have must be fun, polished and glitch-free. From the review:

- **Good:** the hook (you are the dog, your human is on their phone, the leash
  is a real rope), the bosses, the real Barcelona.
- **Bad:** the walks blur together (sniff, mark, dig, scatter), too many goals
  do not use the leash, your human is barely a character, there is little
  tension, and hardly anyone has played it.

Work through these in order after the private-repo switch (88).

88. **Go private and move the public demo.** Move `site/` and the three-barri
    demo (`/play/`) to a small public repository of their own via
    `tools/public_site.py`, disable the `"main: tests must pass"` ruleset once
    CI turns itself off (`docs/PROCESS.md`, When it is private), then flip this
    repository to private and update `AGENTS.md`, `LICENSE` and `README.md`.
    Tooling and checks (`public_site.py`, `check.py private-ci`, `check.py
    privacy`) are ready; publishing and the visibility switch wait on Santtu.
89. **A signature leash trick per level.** Give every one of the 16 barris a
    leash trick of its own — like Poblenou's chair tower and El Raval's skater
    who ollies a low leash — and rebuild its walks around it. Starts with a
    one-per-level proposal for Santtu to approve before anything is built.
90. **Better goal variety.** Fewer `sniff`, `mark`, `dig` and `scatter` goals,
    and more kinds of goal, some of them easy. Borrow from PoLR 1: collecting
    the LEASH letters, finding a hidden item, and goals that use the leash.
    The barri list is called **Goals** everywhere a player reads it (plain
    English; Catalan only for spice: place names, shop fronts, signs).
    Built, awaiting play: the LEASH letters, in Gràcia, the Gòtic, Barceloneta
    and the dollhouses, and something buried to sniff out and dig up in each
    of the three barris (`docs/specs/buried-find.md`). Then four small scenes in
    the Barceloneta in place of three sniffs and a dig
    (`docs/specs/street-scenes.md`, 105): the other barris wait for his play of them.
91. **A campaign people want to finish.** Give your human a real arc: they
    react to what happens on the walk, get to know the dog across the barris,
    and slowly put the phone away.
92. **Couch co-op as a selling point.** Add goals and moments that genuinely
    need two leashes working together (not just two pairs in the same plaza).
    Built, awaiting play (`docs/specs/coop.md`): maypole, two whirls at once,
    team save, crossed leashes, a pickpocket caught between two leashes and a
    dog bailed out of a scolding, as tricks and as bonus goals in every barri;
    one row in the pause menu, or Start and A on a second pad, to join.
93. **Level-by-level polish and glitch pass.** Polish models, animations and
    graphics and fix glitches across all 16 barris, one level at a time.
    Gràcia's first look round is done (2027-01-01): trade signs in place of
    blank boards, shops that fit their corners in every barri, tags that keep
    their letters, no mirrored street names, fans on the air conditioners. In
    couch co-op the combo lines are low on the right, off what the humans say. The Gòtic's first round too: the cathedral was a bare slab on three
    sides and is finished all round, the Liceu has doors and windows, and the
    Boqueria a lit hall behind its stalls. The landmarks of the other
    barris are done (2027-01-01): what were dark holes in the Barceloneta, the
    Raval, Badalona, Sitges, the Sagrada Família and Park Güell are windows
    and doors (`world/openings.gd`), and no row of windows is cut by the eaves
    of a church or a works. The four with no landmark (Santa Coloma,
    Collserola, Tibidabo, Plaça del Sol) have had a look round: cornices no
    longer run past a round corner in any barri, and Plaça del Sol's handrails
    stand on posts. The streets and props round (2027-01-01): flower beds with
    flowers in them, hedges, stairs without black risers, murals not crossed by
    their wall's joints, no gap under the land beside Tarragona.
94. **Off-leash play in the dogs' areas.** Finish item 87 (unclipping at the
    gate, pair apart in the sim, wave game and agility in Badalona's dogs'
    areas).
95. **Five-person demo playtest.** Five people who do not know the game play
    the three-barri browser demo while Santtu watches and says nothing
    (`docs/play/five-person-demo.md`). Every bug or confusion found becomes a
    backlog item or a `missing-check`.
96. **The edge of the map.** Nothing stops anybody there: in sixteen of the
    seventeen barris a dog can walk past the last paving and on over nothing
    (from the start in the Sagrada Família, straight south; 1,588 half-meter cells lead
    out of that map, 22 out of Plaça del Sol), and Badalona's sea has no end to
    the side. Found 2027-01-01 by a flood fill from the start of every layout.
    Needs Santtu: what an edge is (a dressed barrier, a soft stop, the human
    turning round). Then the flood fill becomes the check. The dollhouses are
    done (`SolidGrid.keep_in`).

97. **Where you are and where to go, on the HUD.** Decision 60. Done 2027-01-01,
    awaiting Santtu's play: small plaques of each town's own kind on the houses,
    nothing written on the ground, the square or street you are in at the top, and a
    small map with a line to the next thing to do (`docs/specs/hud-wayfinding.md`).
    Left if he wants it: bigger or smaller, and a second map for split screen.
98. **Lived in, and full of life.** Decision 61. Done 2027-01-01: no patterns or
    chalk on the ground, one layer of wear on every paving and road, dirt along the
    walls, cigarette ends, patches, droppings. Three times the people, and
    bicycles, scooters, skaters and joggers passing, for the same frame
    (`docs/specs/street-life.md`, Passing through). Cars since 2027-01-01
    (Cars, the same file): driving in the Eixample, parked in four barris. Bills
    on walls and lampposts, and roll shutters painted and worn by barri
    (`docs/specs/barri-style.md`, Bills and Roll shutters). No cars on Travessera
    de Gràcia: its 7 m are full with the van, the bikes and the scooters, and the
    walks there are tuned round those. It would need a wider road.

99. **Whoever lives here.** Santtu, 2027-01-01: "hawkers, scammers, pickpocketers, and
    also normal people, tourists, locals, all kinds of life. People walking around in
    big groups ... shoulder to shoulder. The way Spanish people do." Done 2027-01-01:
    groups, families, old couples and tours, sellers behind what is for sale, a shell
    game, a leash the crowd steps over (`docs/specs/people.md`, Company), bodies of every
    size, and cloth, hair and skin seen close, your own human's too, whose height, build
    and head are the player's to choose (`docs/specs/your-human.md`, Sizes). Left:
    pickpockets after tourists.

100. **What is on today.** Done 2027-01-01 (`docs/specs/street-life.md`, What is on
    today; `StreetDay`): the streets fill and empty with the hour, the weather and the
    day, giants and castellers come out for a reason, and every walk has a day of its
    own. Left: which stalls are open, a market day, a street band on some corners, and
    terraces with their chairs stacked in the rain. Goes with 84.

101. **Every water to swim in.** Done 2027-01-01 (`docs/specs/swimming.md`). Santtu: "about
    the beach and the rivers and the other bodies of water, I think we should be able to go
    in the water and swim. Similarly, how it's implemented in the portfolio game." Six
    beaches, the Besòs at Santa Coloma and Collserola's reservoir. Left: walks that go for a
    swim in the other barris, and fountains a dog would jump into.
102. **The dogs to the humans' standard, and faces that act.** Done 2027-01-01
    (`docs/specs/dog-body.md`, `docs/specs/human-body.md`). Santtu: "a little bit more fuzzy
    polished and professional in that Pixar-ish way", and "A mouth that can be open, panting,
    or closed, or baring its teeth". All nine dogs and Tofu are sculpted, with teeth, a
    tongue and lips; your human has a character and remembers what happened. Left: poses
    that read as a black shape at play distance (the walk agent's review, point 9), and
    faces for the crowd that are not all the same one.
    Small and seen close only: at a snarl the short-haired dogs' muzzle shows flat patches,
    where the skin comes through the fur shells.
103. **Speech bubbles.** Done 2027-01-01 (`docs/specs/speech.md`). Santtu: "Now the speech
    text is just floating in the air."
104. **Voices.** Santtu, 2027-01-01: "could we actually give them audio, some kind of vocal
    speech? ... Make them speak in multiple languages?" Recorded ahead by an offline speech
    generator and shipped as small sound files (about 5 KB a second), hung on `Speech`.
    First a few samples in Catalan, Spanish and English for him to judge, each voice's
    license checked for use in a game that is sold. `docs/VISION.md` has voice acting out of
    scope: it is his to change.
    Not ruled out (Santtu, 2027-01-02): another agent is making voices on his PC, and he
    listens before anything goes in. Recordings under CC-BY may be used, with credits.
    Asked by the audio agent the same day (`polr-series` issues 32 and 33), not begun:
    a. Five loops of real Barcelona streets as a murmur under the bubbles, Gràcia first.
    b. Five picked effects in place of `SoundSynth`'s leash snap, bonk, bark, chime and
       flutter. Small, and on its own.
    The web pack has about 0.55 MB left of its 20, and the web files of both come to 228 KB.
105. **The walk agent's review** of `d8f665a` (2027-01-01, sent by Santtu). Checked here.
    Done: the street cries, words on top of each other and of the map, dashes in what people
    say, drives that fail on a script error, a paler dark dog and shade/night rim light,
    trouble shown by posture and face without recoloring the top, and bigger mood silhouettes
    that read from afar. Built, awaiting play: small scenes in place of sniff and mark goals
    (89, 90: 231 of 342 goals were of five kinds), in the Barceloneta first
    (`docs/specs/street-scenes.md`). Agreed and not begun, in the order proposed:
    people who hide the dog (after the walk has tried its three answers), play off the
    leash (87, 94), a note for phones on the demo's page before it loads (60). Santtu picks
    which comes first.
106. **Tops and bottoms, and American English.** Done 2027-01-02 (`docs/specs/your-human.md`).
    Santtu: "more options for tops and bottoms. Not just a hoodie and trousers." A test
    keeps British words out of every line a player reads; comments and docs still mix.

**Later, when new levels start again:** on the metro map (`data/network.json`),
Sitges and Tarragona may have to move left to make room for the airport (El
Prat), and the map may have to grow to the right for places like Girona.

## Testing by machine (decision 28)

Santtu's play time goes to feel, fun and choices; the machine plays the
rest first (`docs/PROCESS.md`, Playtesting by risk). Each item below is a
kind of finding the playtests kept making
(`docs/research/2026-12-14-automated-testing.md`). In this order.

T10. **Play levels in play.py.** Done (process/play-by-risk). The queue
     leaves out pull requests labelled `look` or whose "Play:" line says
     look or none, and counts them. `python tools/play.py --look-round`
     (`tools/look_round.py`) plays the cards of merged `look` pull requests
     not yet `playtested` or `needs-work`, on main, offers their sheets
     while CI keeps them, posts each one's results with its label, and
     offers a `missing-check` issue for each failed item.
T11. **Drive expectations.** Done (tools/drive-expect). An `expect` step
     in drives (`app/drive_expect.gd`): a dotted path into the state a
     `state` step records, and `is`, `not`, `min` or `max`, such as
     `{"do": "expect", "path": "mission.cracks.0", "is": 0}`. A failure
     prints the tick, the value and why, and the drive exits 1. Drives with
     an expect run in the full tier (`tests/tools/test_drive_expects.py`)
     and fail CI's proof. PR 89's card is now drives: `yank_keeps_phone`
     (a yank leaves the phone whole) and `human_autopilot`'s expects (a
     bonk cracks it once, a hard fall breaks it and fails the walk).
T12. **Overlay and key monkey.** Done (tools/overlay-monkey),
     spec `docs/specs/overlays.md`. `bash tools/monkey.sh` plays a seeded
     run through the real PlaytestRunner (or standalone play): key presses
     and clicks that open every overlay, against three invariants (Esc
     closes the top overlay only, a walk ends only from its own prompt, no
     camera jump). `--keys=` plays a failure's trail back. The full tier
     runs it in both modes (`tests/tools/test_monkey.py`) and plants PR
     65's and PR 69's bugs back into a scratch copy, which fail it. It
     found four more, fixed with it: menus stacked and Esc closed them in
     a fixed order, photo mode closed under the pause menu cut the camera
     later, Esc stopped pausing after a switch of walk, and C or V in
     photo mode changed the camera it hands back to. The walks
     menu, map and photo mode now show one at a time, and the pause menu
     takes every key. Gamepad buttons are not pressed yet.
T13. **Mission bots.** Done (tools/mission-bots), spec
     `docs/specs/missions.md` (Bots). `bash tools/mission_bots.sh` plays
     every mission with one bot (`tests/lib/mission_bot.gd`): by input
     only, she takes the nearest goal not met, walks her human there by
     the leash and does it, keeps them out of traffic and heels home; a
     seed above 0 bends her input. Each run reports when each goal was met
     and in how many tries (three or more is flagged FEEL), and the
     cracks. `--break` sets out to break the phone instead: whirls off a
     pole with a solid in fling reach, then lampposts walked into; on the
     plaza lap a searched fling must end in a hard fall. The full tier
     (`tests/tools/test_mission_bots.py`) plays all eleven with noise
     seed 1 to three stars, breaks every phone, and plants PR 44's 3 m/s
     hard fall back, which fails the fall run. It found two bugs, fixed in
     their own pull requests: six barris' pigeons never landed (their
     anchors said "pigeon", the sim reads "flock"), so six scatter goals
     and three stars could not be had; and a whirl in open paving broke
     the phone when the leash dragged the flung human back into their
     own pole.
T14. **Readable at a distance.** Done (tools/readable). Place labels and
     skyline landmarks are marked (`view/readable.gd`); a drive's
     `readable` step (`app/drive_readable.gd`) measures each from the
     camera as it stands, its height at 1080p, in frame (a label's whole
     line) and not behind a building, against the floors in
     `docs/ART_DIRECTION.md` (Readable at a distance), and fails the drive
     like an expect. Held in every barri's overview (two landmarks or
     more), Gracia's overview (every label), `gracia_loop`'s plaza cameras
     and `skyline`'s spots. PR 59's tiny labels and PR 60's fixed-distance
     landmarks, planted back, fail it (`tests/tools/test_readable.py`).
     Drives now draw the place labels too, so captures show them. It
     found Travessera de Gracia's label below the overview's frame (moved
     onto the promenade), and that in play the labels, 5.5-7 m up, ride
     above the follow, shoulder and street cameras' frames; only the side
     camera shows them (issue 112). Signs and clock faces are marked when
     they exist.
T15. **Colliders match the look everywhere.** Done. Every layout and every
     blocking prop kind, variant and dressed prop, in every barri style, is
     checked both ways: nothing drawn wider than its collider, and no collider
     wider than what is drawn (`LayoutAudit.collider_drawn`), an invisible wall
     (`tests/unit/test_collider_audit.gd`, `test_every_layout_audited.gd`).
T16. **The laptop runs the suite.** Built. `python tools/laptop_run.py`
     (`docs/PROCESS.md`, The laptop runs the suite): main and the owner's open
     pull requests, each head once, the full tier and the Gràcia budgets on the
     laptop's own CPU and GPU, one line on a pull request only when it fails.
     `--schedule` prints the command for an idle-time run; registering it waits
     on Santtu, and it has not run on Windows yet.
T17. **Play stats.** `python tools/play_stats.py` counts what each play
     level found, from `out/playtest/` and the look rounds, for the
     milestone check and the retro log (`docs/PROCESS.md`, Measuring it).
T18. **Two walks the bot loses.** Done: with the phone cracked once, the bot
     looks for a post in its human's way, or right beside them when it tows
     them, and steers them past it (`tests/lib/bot_traffic.gd`). Sprinting
     clear of a post they were towed at lost three other walks; at a walk it
     loses none. A pull request does not play the bots (`ci.yml`), so main went
     red unnoticed.
T19. **The proof runs out of time.** 65 drives do not fit in the job's 28 minutes
   on CI. It now plays the drives a change touches first and starts the others at
   a different one on every push (`tools/proof_order.py`), and its comment names
   the ones with no pictures. Dealing them over two jobs would show them all, for
   twice the CI time: only if the missing ones are missed.
T20. **The joint between two steps.** `Collide.floor_y` finds no floor exactly on a
   joint where two slabs miss each other by a 32-bit rounding (found 2026-12-27 on the
   Pont del Petroli's ramp, whose slabs are half a meter now and add up exactly).
   Nobody has been seen to stand there, and a tolerance of 0.05 mm changes runs in
   other barris: `tarragona_back` with seed 1 lost the phone. Do it with a change
   that moves the sim anyway, and play every walk after.
T21. **The bots lose eleven walks on main.** Done. A pull request does not play the
   bots (`ci.yml`), so main went red unnoticed in PRs 139-145. Some of it was the
   bot: it had never heard of pickpockets, bells or floors, went on pulling
   at a goal she could not reach, lapped walls as if they were posts and turned
   for the goal before her human was round the end of one. Some of it was the
   game, and is fixed: a bark at the edge of its reach sounded and scared
   nobody, a pickpocket goal's scent led to a dog, a lamppost upstairs bumped the
   people under it, a human who fell a floor walked on under the stairs, the
   roof's goals could be met from the street, a chute in the Sagrada Família
   house dropped them into a pocket behind the works fence, a leash stayed lying
   on the floor they had both dropped from and held them a meter apart, and anyone could walk
   out of a dollhouse (backlog 96 is the same thing outdoors).
   Play them after any change to the sim, the missions or the layouts:
   `python -m unittest tests.tools.test_mission_bots`.
T22. **Things to sniff without a name in Catalan and Spanish.** The prompt over the dog
   says what is there from the kind's id (`BusinessPrompt.spot_name`), and no check
   reads those: 93 of the 107 kinds have neither language, and "the bin" is British
   (found 2027-01-02). Name them in `data/words/play.json`, and have
   `tests/tools/test_words.py` ask for every kind with `business`.
