# Spec: the CrazyGames portal build

Status: draft 1, 2026-12-21. Source: PoLR 1's portal build
(`../path-of-leash-resistance/docs/crazygames.md`, `systems/portal_sdk.gd`),
which ships to CrazyGames. Decision 38 puts the first players there and on
itch.io; the hosts' limits are in `docs/research/2026-12-21-web-build.md`.

## What it must do

1. **A separate export.** `Web (CrazyGames)` in `export_presets.cfg`, the
   `Web` preset plus the feature tag `crazygames` and the SDK v3 script in
   its head include. The `Web` (itch) and desktop builds load no SDK and
   make no network call (`tests/tools/test_export_presets.py`).
2. **The SDK starts once the page body exists.** The head include's helper,
   `window.__polr2CG`, waits for the body before `SDK.init()` (called from
   the head it threw in PoLR 1 and no event reached CrazyGames), and
   swallows every SDK error, so a missing or blocked SDK never stops the
   game.
3. **Gameplay events.** `PortalSdk.update` runs every frame and sends
   `gameplayStart` when a walk is being played and `gameplayStop` when it
   stops: pause, the Llista, settings, the map, the walks menu, photo mode,
   a film, the results card or the title. Only changes are sent. Drives and
   replays never count.
4. **Happytime** when a walk sets a new best.
5. **The portal's mute wins.** The helper keeps `muted` from
   `SDK.game.settings.muteAudio` and its change listener; `PortalSdk`
   reads it twice a second and `AudioMute.set_portal` mutes the Master
   bus beside the player's own mute (N), neither lifting the other.
6. **Fits the embed.** At 1280x720 every menu fits (`UiFit` scales a menu
   down to the window, never up), and the web builds have no Quit.

7. **Small.** CrazyGames takes 50 MB before play
   starts and does not say whether that is before or after compression. Plain,
   the build is 50.8 MB. `tools/pack_web.py` stores the engine and the pack
   gzipped and has the page unpack them as they arrive: 20.4 MB in all
   (2026-12-25). Their mobile homepage takes 20. Our own part may grow to
   20 MB before it is squeezed (decision 56), about 28 in all after.

## Not yet

- **More room, when it is needed.** The loading picture ships twice, 1.1 MB
  each: on the page and in the pack. Then barris that load once play has
  started: 250 MB in all is allowed.
- A run on a real laptop and phone: frame rate and memory. No size rule says
  anything about those, and nobody has measured them.

- Saves through the SDK's Data module (CrazyGames' Full launch asks for
  it; Basic launch does not). The save is `user://save.json`, which the
  browser keeps per site.
- Midgame ads (off in Basic launch; whether the Full launch has them is
  Santtu's).
- Covers, preview videos and the submission itself.

## Tests

- `tests/unit/test_portal_sdk.gd`: no calls off the portal; one call per
  change on it; what counts as playing.
- `tests/unit/test_audio_mute.gd`: the two mutes kept apart.
- `tests/unit/test_ui_fit.gd`: the factor, and every menu fitted.
- `tests/tools/test_export_presets.py`: the presets as above.
- By hand, 2026-12-21: the export run in headless Chromium with a
  stand-in SDK served for `sdk.crazygames.com` logged `init`,
  `gameplayStart` once the walk began, `gameplayStop` on Esc and
  `gameplayStart` on Esc again, and the helper took the portal's mute.

- `tests/tools/test_pack_web.py`: the same bytes come back out.
- By hand, 2026-12-25: the squeezed export in headless Chromium, from the
  title into the opening film, with `init` and `gameplayStart` logged.

## Exporting

    mkdir -p build/crazygames
    godot --headless --path . --export-release "Web (CrazyGames)" build/crazygames/index.html
    python tools/pack_web.py build/crazygames

Zip the folder's contents with `index.html` at the root and test it in
CrazyGames' QA Tool before submitting in the Developer Portal.

## Where it goes, and when

Santtu, 2026-12-25: polish first. The order is our own site (up), itch.io,
CrazyGames, then the Microsoft Store or Steam. He says when for each one.

- **CrazyGames** takes no new games until some time in January 2027. The
  export and its check are ready.
- **itch.io**, once he has played a version he would show a stranger:
  1. The `Web (demo)` export (decision 58), zipped with `index.html` at the root, set to play in
     the browser at 1280 x 720 with the full-screen button.
  2. A page: the title, one line, five pictures and the whirl as a GIF, the
     controls, "in development", free, no donations asked at first.
  3. Tags: dog, cozy, physics, funny, 3D, local multiplayer. The `Windows
     Desktop` export as a download beside it.
  4. A draft that only he can see first, played once from a phone and once
     from a laptop, then public.
