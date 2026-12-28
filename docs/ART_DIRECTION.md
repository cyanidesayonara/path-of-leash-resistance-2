# Art direction

Draft 1, 2026-12-06. The look is a toy-town diorama of Barcelona with
PoLR 1's Trencadis palette as the accent (DECISIONS.md 7), and it must read
as polished and distinctive at first sight (DECISIONS.md 10). Every visual
change is checked against this file and the golden scene. Agents read this
before touching anything a player sees.

## The one idea

**A hand-made model of Barcelona, on a tabletop, at golden hour, with one
very real rope in it.**

Every choice serves that sentence. Games that make people say "wow" commit
to one readable idea and push every system through it: Link's Awakening's
diorama remake, Untitled Goose Game's deliberate flatness, A Short Hike's
low-res palette. An idea applied consistently reads as authored. Detail
spread evenly everywhere reads as an asset dump.

## Pillars of the look

1. **Light first.** Most of the "wow" is lighting plus one custom shader
   stack, not polygon count (Tiny Glade, Hi-Fi Rush). Warm key light, cool
   fill, tinted shadows (navy, never grey), AO in every crevice, soft bounce,
   a custom tonemap and grade. Low golden light raking down narrow streets
   is the signature shot.
2. **The rope is the hero.** It is the most saturated thing on screen.
   Chunky braided cord in the player's colour (Millie's own collar stays
   red, DECISIONS.md 30) with a woven stripe that
   scrolls along it, so movement and tension are visible. Tension shows in
   colour and thickness, a creak and a "twang" when it snaps taut. Wraps
   leave scuffs and dust puffs on poles. A fling earns a short slow-motion
   beat and a camera nudge. Outlined (stencil outline) so it reads over
   anything.
3. **Everything subtly alive.** Static frames are the biggest giveaway of
   cheap footage. Foliage sways, awnings and laundry flap, pigeons hop,
   steam rises, people idle, lights flicker, shutters roll. Every frame of
   the golden scene has at least five things moving that are not the
   player.
4. **Real reference, then exaggerate.** Film real dogs and real owners, then
   push the timing. Every action has anticipation, follow-through and
   overlap: ears, tail, tongue and collar tag on the dog; the phone hand,
   head bob and stumble on the human. Little Kitty Big City and Astro Bot
   show the way: authentic through stylization, not realism.
5. **Specific, not generic.** The deepest defence against looking AI-made is
   detail only someone who looked closely at Gràcia would know.
6. **Restraint.** Accent colours are rare and mean something: saffron,
   turquoise and magenta go on the rope, interactables, the UI and festive
   decoration. The world is warm stone, terracotta, cream and faded green,
   with navy in the shadows. Value groups keep a clear hierarchy, and
   saturation is saved for gameplay.

## Palette

| Role | Colour | Where |
|---|---|---|
| Accent 1 | saffron `#ffb020` | the rope's default, highlights, goal markers |
| Accent 2 | turquoise `#1fc9b7` | interactables, water, trencadis |
| Accent 3 | magenta `#e5487a` | danger telegraphs, festa |
| Shadow | navy `#14203d`, `#0b1430` | shadow tint, night, UI ground |
| Cream | `#fff1d6`, `#f4f1ea` | UI text, lit stone |
| World | warm stone, terracotta, ochre, sage, faded shutter green | to be sampled from reference photos into a 16-swatch world palette (task) |

Usage ratio target in a typical frame: about 80% world neutrals, 15% navy
shadow, 5% accents.

## Barcelona signatures (the hooks only this game has)

- **Panot de flor:** the four-petal pavement tile, its flower pressed into a
  flat face, never raised. It is a sidewalk's tile: squares and shared
  streets are stone or sand, and a pavement never mixes two panots
  (`docs/research/2026-12-23-paving.md`). An instant sense of place. PoLR 1 and the walk
  already draw it.
- **Trencadis:** mosaic accents on benches and fountains; a shader that
  shatters into mosaic shards on impacts and UI transitions; the UI's
  visual language.
- **Modernisme ironwork:** whiplash-curve wrought-iron balconies as
  silhouette detail.
- **Persianes:** green and wooden roll-up shutters, some opening and closing.
- **Laundry** on balcony lines, cloth-simulated.
- **Plaça life:** terrace tables, pigeons, scooters, kids, the clock tower.
- **Festa Major:** streets decorated from recycled materials as a seasonal
  overlay of the barri. Our own invented themes.
- Flags are left out; they carry political weight.

## Each barri its own place (decision 27)

Every barri is drawn from its style file (`docs/specs/barri-style.md`):
how its houses are built, its colours, facade rhythm, what stands at street level, what lies
underfoot and how worn it is. Two barris that look alike fail the art
direction even if each passes the slop list alone. Wear is part of the
look: splash dirt, streaks, gum, tags on roll shutters, laundry and plants
on balconies. Lived in, never filthy.

## The diorama metaphor

- **Tabletop edges:** the world ends at a cork or painted-wood plinth edge,
  not an invisible wall. Seen from the street camera, the barri is a model.
- **Toy materials:** painted resin and wood for buildings, flocked grass,
  plush or felt for the dog, glossy plastic for the phone, ceramic for
  tiles. Soft specular highlights and a touch of subsurface scattering sell
  "small".
- **Tilt-shift:** depth-based, with a different falloff in front of and
  behind the focus plane, never a flat screen band alone; on the zoomed-out
  overview and in cutscenes, never on a camera the dog is played from
  (DECISIONS.md 23); tunable and switchable (`docs/specs/tilt-shift.md`).
  Saturation and contrast are lifted slightly, as in tilt-shift time-lapse
  photography. Transparent objects (glass, foliage cards) are not blurred
  by depth: plan for it.
- **Characters on twos (to test):** NPC and human poses held at about 12 fps
  while the camera, physics and rope run at full rate, the stop-motion
  trick. Not on the dog, whose controls must feel instant.
- Optional: faint brushstroke or fingerprint detail maps; menus framed as a
  toy box.

## Shapes and materials

- One bevel radius scale and one texel density across every asset (numbers
  set in the style frames task).
- One master world shader with a palette-locked albedo, a shared trim and
  decal atlas, and per-material wear masks.
- Chunky proportions: doors and windows slightly oversized, kerbs rounded,
  street furniture a little fat.
- Kit assets (CC0) are never used raw: re-bevelled, re-UVed to the master
  shader, palette-remapped and lit like everything else.

## Animation

- The sim owns positions; animation follows it with IK feet.
- Hand-keyed key poses for the hero actions (pull, plant, dig in, dragged,
  whirl, flung, land, sniff, mark, shake).
- Procedural secondary motion everywhere: spring bones on ears, tail,
  collar, the human's bag and hair.
- The human's hero clips: phone walk, glance, stumble, yanked, windmill,
  sit down hard, get up embarrassed. Mixamo or generated motion is a base at
  most, finished by hand.

## UI

Themed to the world: Bricolage Grotesque and Inter from PoLR 1, trencadis
shard transitions, motion on every UI change, diegetic wherever possible
(goals written on the human's phone screen; the map as a transit map).
No default widgets.

## Readable at a distance (backlog T14)

What is meant to be read or seen is marked so (`view/readable.gd`), and a
drive's `readable` step measures it from the camera as it stands: its
height on a 1080p screen, whether it is in frame (a label's whole line,
end to end), and whether a building's collider hides it (a building the
occlusion fader has faded still counts). The floors, which `Readable.FLOORS`
holds and a test keeps equal to this table:

| Kind | What is measured | Floor (1080p px) |
|---|---|---|
| place_label | a plaza or street name's line of text on its plate, zoomed out | 18 |
| place_name | a plaza's name laid in its paving, as it lies | 18 |
| landmark | a skyline landmark, ground to top | 40 |

Where they are held (each drive names its spots): in Tibidabo's overview the
church next door; in Gracia's overview every place label; the names in the paving of three Gracia plazas
from `gracia_loop`'s plaza cameras.

## AI-generated art: judged by the result (DECISIONS.md 13)

Whatever looks best wins, made by hand, from code, from kits or with AI
tools. What matters is that nothing looks sloppy. Any asset, however it was
made, ships only if:

1. it passes the slop list below and sits next to the golden scene without
   standing out,
2. it is re-authored into our style: our bevels, texel density, master
   shader, palette and lighting, never used raw,
3. its licence allows commercial use by us (paid tiers where a free tier is
   attribution-only or non-commercial; never a licence that excludes the EU,
   such as Hunyuan3D's),
4. it is recorded in `docs/ASSETS.md` (to create with the first asset):
   source, tool, licence, and what was changed.

Where a human hand matters most to players, start from one: the characters
start from hand-drawn designs, and key art and the logo are hand-made or
heavily hand-finished. Steam's disclosure of player-facing generative AI
content is answered honestly from `docs/ASSETS.md`.

## Who makes what

- **Santtu's partner (a painter):** character design sheets for the dog and
  the human (`docs/specs/character-brief.md` says what helps), and painted
  style frames if she is willing. Credited in the game.
- **Turning designs into 3D:** a freelance character modeller and
  animator if the budget allows; otherwise image-to-3D tools on a paid
  licence as a base mesh, then hand clean-up, retopology and rigging in
  Blender. Decided when the sheets exist.
- **Build in-house, from code and Blender scripts:** the shader stack,
  lighting, buildings, street furniture, props, effects, the rope.
- **Kits and AI tools:** as raw material only, re-authored as above.

## Process: how we get to "wow"

1. **Reference board** (task): Gràcia photos (ideally Santtu's own walk),
   tilt-shift time-lapse stills, and the games above, each tagged with what
   to take from it and what to avoid.
2. **Style frames:** 3-5 images of key moments (a fling round a lamppost, a
   golden-hour plaça, a festa street, night with shop windows lit). Painted
   or paint-over renders, before production.
3. **Colour script:** a strip of thumbnails of time of day and mood per
   barri and mission, so the game reads as one arc.
4. **The golden scene:** one corner of Plaça del Sol, 30 seconds, finished
   to ship quality: dog, human, rope, ambient life, light, post, sound. It is
   the bar nothing ships below. Captured as trailer footage and shown to
   strangers. Part of M3, previewed in M2's look test.
5. **Renders every build:** fixed camera bookmarks captured automatically
   and compared side by side with the style frames and the golden scene.

## The slop list (fail any of these and it is not done)

- Assets that do not share bevels, texel density and shading.
- Default lighting: flat sky light, grey shadows, no AO, washed-out colour.
- Floaty animation without weight, anticipation or overlap.
- Default fonts or widgets.
- Mushy, over-detailed or illogical textures.
- A frame with nothing moving.
- Noise without a value hierarchy; accents used as decoration.

## Sources

Link's Awakening diorama look
(zeldadungeon.net/links-awakening-graphics-director-sheds-light-on-the-remakes-diorama-inspired-visuals/);
Untitled Goose Game, Road to the IGF (gamedeveloper.com); A Short Hike
(blog.playstation.com, 2021-08-05); Hi-Fi Rush toon rendering, GDC 2024
(gdcvault.com/play/1034330); Tiny Glade (80.lv interview); Juice It or Lose
It (gdcvault.com/play/1016789); Astro Bot (blog.playstation.com,
2024-09-09); Little Kitty Big City deep dive (gamedeveloper.com); miniature
faking (wikipedia); Steam AI disclosure clarification, January 2026
(pcgamer.com). Research brief of 2026-12-06; some talk dates and
attributions vary between sources.
