# Spec: English, Catalan and Spanish

Status: built, 2026-12-23 (backlog 64). As PoLR 1, the game speaks all three.
The translations are a first draft by nobody's mother tongue: they want a
reader who grew up with each.

## How a line is said

The game is written in English and the English line is its own key.
`data/words/*.json` holds each with its Catalan and Spanish beside it, so a
reader sees the three together: `"Play": ["Juga", "Jugar"]`, and `"="` for a
name that stays as it is. `menus` is the screens, `play` what is said on a walk,
`dogs` the cast, `goals` the walks, the bosses and the Llistes.

`Words` (`ui/words.gd`) gives them to the engine, which translates any Label,
Button or Label3D whose whole text is a line of the table. A line put together
from parts asks `Words.t` for each part. Placeholders (`%d`, `%s`, `{barri}`)
stay in the order the English has them. A word that changes with who it is
about is a line of its own: "La Gavina awake" and "El Gegant awake".

## Which language

`language` in the settings: the system's to begin with, English if the game
does not have it, or one picked in the settings menu, which changes it at once.
`--lang=ca` sets it for one run. A drive, a replay and a session a tool starts
speak English whatever the machine does.

## What stays as it is

- Places, in Catalan with their accents: walks, stations, plazas, signs. The
  metro announces the next stop in Catalan to everybody, as it does.
- The title, the dogs' names, La Llista, La Gavina and El Gegant.
- The playtest kit, which is Santtu's own.

## The voice

As in English: dry, fond, from the dog's side of the leash, and "tu". PoLR 1's
words are the ones to use: corretja and correa, el teu humà and tu humano,
ensuma and huele, planta't and plántate, fanal and farola.

## Tests

- `tests/tools/test_words.py`: every line in the code and the data is in the
  table, with both languages, its placeholders and its keys; places keep their
  accents. In the full tier the `menus` drive plays in each language and every
  screen must fit a 1280x720 window, and in `eo`, the tests' own language in
  which every line of the table comes in marks: a line without them is English
  that never went through the table.
- `tests/unit/test_words.gd`: the languages, the setting, the menu, and that
  both faces have every letter.
