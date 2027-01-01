# The human's body

Backlog 36. `HumanBody` (`view/human_body.gd`), to
`docs/specs/character-brief.md`: an adult in a hoodie and headphones, a
phone in one hand and the leash reel in the other. Drawing only.

- **Sculpted, a cartoon.** `tools/sculpt/human.py` shapes the body, two heads,
  hands, phone, reel and shoes as distance fields and writes
  `view/models/human_*.glb`; `HumanBody` poses them on ten bones. A big round
  head on a small body, thick simple shapes, one idea each: never a puppet's
  separate parts.
- **A face that acts** (`HumanFace`): eyes that look at a place, pupils, two
  lids, brows and a drawn mouth, on channels (`lid`, `worry`, `smile`,
  `open`...) that every mood sets and a film may set by name
  (`HumanFace.EXPRESSIONS`). They blink.

- **What they wear** is drawn close (`HumanWear`, `human_wear.gdshader`, with the crowd's
  `cloth.gdshaderinc`): fleece with a ribbed hem and a pocket for both hands, jeans with
  seams and worn thighs, hair in locks. `HumanWear.rested` keeps where each point lies at
  rest in its UVs, for the bones have moved it by the time a shader sees it.
- **The reel** is a retractable leash's: a flat round case, a loop to hold, a brake, and
  a nose the cord comes out of, where the rope ends.
- **A look chosen by the player** (`docs/specs/your-human.md`), one for each,
  so couch co-op tells them apart by it as well as by the reel.
- **The rope ends at the reel's nose**, every frame, whatever the body
  is doing (a test). The arm may stretch a little to get there. The other
  hand goes where the mood puts the phone.
- **Moods**, from the autopilot, the tug and the whirl: walking and
  scrolling, stopped to text, on a call, a selfie, holding the phone up for
  signal, a glance back at the dog when she pulls, hauled over by a yank,
  windmilling through a whirl or a fling, stumbling, and sat down hard.
  About to do something, the phone comes up and its screen turns yellow.
- **Trouble tints the hoodie** halfway to the old warning colors, so the
  read from the play camera stays.
- Feet are placed as the dog's paws are: the stride goes by distance.
