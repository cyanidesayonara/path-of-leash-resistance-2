# Assets

Every asset in the game that was not written as code here: its source,
licence, the tool that made it and what was changed (ART_DIRECTION.md, AI-
generated art; decision 32 for music). Steam's AI disclosure is answered
from this file.

## Fonts

| File | What | Source | Licence | Changed |
|---|---|---|---|---|
| `ui/fonts/BricolageGrotesque.ttf` | display face: titles, headings, buttons | Bricolage Grotesque by Mathieu Triay, google/fonts `ofl/bricolagegrotesque` (variable: opsz, wdth, wght) | SIL Open Font License 1.1 (`ui/fonts/OFL-BricolageGrotesque.txt`) | nothing; weights picked with `FontVariation` |
| `ui/fonts/Inter.ttf` | body face: text, the HUD, labels | Inter by Rasmus Andersson, google/fonts `ofl/inter` (variable: opsz, wght) | SIL Open Font License 1.1 (`ui/fonts/OFL-Inter.txt`) | nothing; weights picked with `FontVariation` |

The OFL allows bundling and selling with the game; the licence text ships
beside each file and the credits name both faces.

## Pictures

| File | What | Source and licence | Made with |
|---|---|---|---|
| `boot_splash.png` | what is on screen while the game loads: Millie in Gràcia, the leash and the series logo | ours: a photograph of the game's own models; the letters are cut from the engine's built-in face (Open Sans, SIL OFL), as the title's are | `tools/make_splash.gd` |

## Everything else

Drawn in code: meshes, shaders, the UI's stars, switches and rope
flourish (`ui/ui_shapes.gd`, `ui/ui_theme.gd`), and the synthesized
sounds (`view/sound/sound_synth.gd`). No AI-generated asset is in the
game.
