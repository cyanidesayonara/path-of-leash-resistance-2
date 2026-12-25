## 2026-12-20 - One UI theme, and Settings

- Every screen on one theme (`ui/ui_theme.gd`): Bricolage Grotesque and Inter (SIL OFL, `docs/ASSETS.md`), navy panels with a cream hairline and a soft shadow, saffron focus, roles as type variations, motion on every screen (`ui/ui_motion.gd`).
- The title rebuilt: the logo with a braided rope flourish over a navy scrim, a menu that leans on focus, the star card and the version.
- The mission HUD is the human's phone: the goals as a to-do list that tick with a pop, and each crack drawn across its screen.
- The results card: stars that land one by one, goals, cracks and the combo score as tiles, and the stamp as a saffron chip.
- The metro map on a paper sheet: thicker lines, station names placed where no line crosses them, stamps drawn as rubber stamps, a pulse on the chosen station, a line key.
- The walks menu as rows with a key chip, a line under each title and drawn stars; the pause menu names each item's key.
- Settings (`docs/specs/settings.md`): volumes for everything, music and effects on their own buses, full screen, vsync, 3D resolution and the controls legend, kept in `user://settings.cfg`.
- Drives can show the menus (`ui` step, `app/drive_ui.gd`); `tools/drives/menus.json` captures each screen.
