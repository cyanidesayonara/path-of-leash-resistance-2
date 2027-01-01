# Settings

What a player can set, where it is kept and how it is applied. Opened
from the title (Settings) and the pause menu (Settings); Esc or Done goes
back to the screen that opened it.

## What it holds

| Key | What | Range | Default |
|---|---|---|---|
| `master` | every sound | 0-1 | 0.9 |
| `music` | the Music bus | 0-1 | 0.7 |
| `effects` | the Effects bus: the leash, the street, rain | 0-1 | 0.85 |
| `fullscreen` | full screen or a window | on/off | off |
| `vsync` | vertical sync | on/off | on |
| `render_scale` | the 3D resolution, of the window's | 0.5, 0.67, 0.75, 0.85, 1.0 | 1.0 |
| `show_hints` | the controls legend in play | on/off | on |
| `small_map` | the small map in play (`hud-wayfinding.md`) | on/off | on |
| `pause_unfocused` | a walk pauses when the window goes behind another, or a pad comes loose | on/off | on |
| `language` | what the game speaks (`languages.md`) | the system's, `en`, `ca`, `es` | the system's |

The dog's keys and pad buttons are in the same file (`controls.md`). Keys and
buttons, and Credits, open over the settings and go back to them.

A slider's 0-1 becomes decibels on a squared curve (`AudioBuses.db_of`),
silence at 0 and 0 dB at 1. A render scale between the offered ones snaps
to the nearest.

## Where it lives

`GameSettings` (`app/game_settings.gd`) in `user://settings.cfg`, apart
from the progress save (`app/save_progress.gd`), so a new save keeps the
player's settings and a settings change never touches the save's
version. A missing or broken file gives the defaults; a value of the
wrong type is skipped, one out of range clamped. `--settings=<path>`
reads another file. Drives, replays and `--shot` never read it.

## The mixer

`AudioBuses` (`view/sound/audio_buses.gd`) makes Music and Effects under
Master at boot (`app/main.gd`). The music bed plays on Music; the leash,
the street's effects, the pigeons and the rain on Effects. N's mute is
still Master's mute.

## Applying

Each change in the menu is applied at once and saved. The window mode
and vsync are set only in a real window and never in a playtest's
session (`own_options`); the render scale is the root viewport's
`scaling_3d_scale`. Opened from the pause menu, the walk stays frozen
under it (`Session.menus_freeze`).

## Tests

`tests/unit/test_settings.gd`: the file round trip, a missing or broken
file, `set_value` and the scale snap, the volume curve, the buses made
once, and the menu's signals and Esc. `tools/drives/menus.json` shows it
on the capture sheet.
