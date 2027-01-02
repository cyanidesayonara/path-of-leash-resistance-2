# Assets

Every asset in the game that was not written as code here: its source,
licence, the tool that made it and what was changed (ART_DIRECTION.md, AI-
generated art; decision 32 for music). Steam's AI disclosure is answered
from this file.

## Fonts

| File | What | Source | Licence | Changed |
|---|---|---|---|---|
| `ui/fonts/BricolageGrotesque.ttf` | display face: titles, headings, buttons | Bricolage Grotesque by Mathieu Triay, google/fonts `ofl/bricolagegrotesque` (variable: opsz, wdth, wght) | SIL Open Font License 1.1 (`ui/fonts/OFL-BricolageGrotesque.txt`) | only the letters the game can show (`tools/subset_fonts.py`); weights picked with `FontVariation` |
| `ui/fonts/Inter.ttf` | body face: text, the HUD, labels | Inter by Rasmus Andersson, google/fonts `ofl/inter` (variable: opsz, wght) | SIL Open Font License 1.1 (`ui/fonts/OFL-Inter.txt`) | only the letters the game can show (`tools/subset_fonts.py`); weights picked with `FontVariation` |
| `world/fonts/BarriLetters.ttf` | the barris' names in raised letters | cut from Bricolage Grotesque above | SIL Open Font License 1.1 (`ui/fonts/OFL-BricolageGrotesque.txt`) | bold capitals, each outline in one piece (`tools/cut_letters.py`) |

The OFL allows bundling and selling with the game; the licence text ships
beside each file and the credits name both faces.

## Pictures

| File | What | Source and licence | Made with |
|---|---|---|---|
| `world/textures/street_art.webp`, `murals.webp` | 36 small pieces and ten murals for walls and shutters | ours: drawn in code by Santtu for his portfolio walk (`graffiti.ts` and `streetArt.ts` there); the letters are Bricolage Grotesque's (SIL OFL) | each drawing's canvas saved and laid out in sheets of 6 x 6 and 5 x 2 |
| `world/textures/underpass_sealife.webp`, `underpass_beach.webp` | the murals in Badalona's underpasses | ours: drawn in code by Santtu for his portfolio walk (`underpassArt.ts` there) | each drawing's canvas saved, 2048 and 1024 px wide |
| `world/textures/flags.webp` | the flags on Badalona's town hall | drawn by us: Badalona's after its picture on Wikimedia Commons, Catalonia's, Spain's with its arms made simple and the European Union's; flags are public signs | `tools/make_flags.py` |
| `world/textures/shop_signs.webp` | the shops' names | ours: `data/shop_names.json` in Bricolage Grotesque (SIL OFL) | `tools/shop_signs.py` |
| `world/textures/bills.webp` | bills on walls and lampposts | ours: drawn in code, letters in Bricolage Grotesque (SIL OFL) | `tools/bills.py` |
| `boot_splash.png` | what is on screen while the game loads: Millie in Gràcia, the leash and the series logo | ours: a photograph of the game's own models; the letters are cut from the engine's built-in face (Open Sans, SIL OFL), as the title's are | `tools/make_splash.gd` |

| `view/models/millie_portrait.png` | Millie in oils, over the sofa in the films | ours: the game's own Millie, brushed over by a filter | `tools/paint_portrait.gd` |

## Models

| File | What | Source and licence | Made with |
|---|---|---|---|
| `view/models/human_*.glb` | the human: body, two heads, hands, phone, reel, shoes | ours: shapes written as distance fields, meshed and shaded by a script | `tools/sculpt/human.py` (Blender's Python module, for thinning and baked shade) |
| `view/models/piso.glb` | the flat in the films | ours: built by a script, its light baked | `tools/sculpt/piso.py` (the same) |
| `view/models/crowd.glb` | passersby and their dogs | ours: written by a script | `tools/sculpt/crowd.py` (the same) |
| `view/models/traffic.glb` | scooter, bicycle and van | ours: written by a script, no maker's model | `tools/sculpt/traffic.py` (the same) |
| `view/models/dog_*.glb` | the nine dogs: body, head, jaw, teeth, tongue, ears | ours: shapes, coats and faces written by a script from `view/dog_breeds.gd` | `tools/sculpt/dog.py` (the same) |
| `view/models/tofu.glb` | Tofu, sitting and asleep, and her harness | ours: shapes and coat written by a script, from Santtu's own photos of her (not in the repo) | `tools/sculpt/cat.py` (the same) |
| `world/models/trees.glb` | the crowns of the plane trees | ours: shapes written by a script | `tools/sculpt/trees.py` (the same) |
| `world/models/statues.glb` | the big bronze cat of the Raval, the monkey, the Rambla's monument and the leapfrog boys of Badalona | ours: shapes written by a script, after the statues in the street, no scan or photo in it | `tools/sculpt/statues.py` (the same) |
| `view/models/plaza.glb`, `station.glb`, `lookout.glb` | the other films' sets | ours, the same way; no real place | `tools/sculpt/sets.py` (the same) |

Nothing in them is anybody else's: no downloaded model, texture or scan.
Blender's licence does not reach what it makes.

## Everything else

Drawn in code: the other meshes, shaders, the UI's stars, switches and rope
flourish (`ui/ui_shapes.gd`, `ui/ui_theme.gd`), and the synthesized
sounds (`view/sound/sound_synth.gd`). No AI-generated asset is in the
game.
