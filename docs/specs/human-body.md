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
  (`HumanFace.EXPRESSIONS`, 25 of them). They blink.
- **Character** (`HumanTemper`). Santtu, 2027-01-01: "We should give them different
  expressions, moods, and that kind of stuff, to give them more character, more
  personality." There are five ways to be: sunny, calm, grumpy, nervous and dreamy. Each
  has a face at rest and what the phone brings out as they scroll: a laugh, a yawn, a
  raised brow, a whistle. What happens on a walk stays with them: a scold leaves them
  cross, a good dog smitten, a catch relieved, a broken phone sorry and then sulking until
  they get over it. Low spirits hang the shoulders and the head, so it reads from behind.
  Player one's is sunny, player two's calm. Drawing only (`tests/unit/test_faces.gd`).

- **What they wear** is drawn close (`HumanWear`, `human_wear.gdshader`, with the crowd's
  `cloth.gdshaderinc`): fleece with a ribbed hem and a pocket for both hands, jeans with
  seams and worn thighs, hair in locks. `HumanWear.rested` keeps where each point lies at
  rest in its UVs, for the bones have moved it by the time a shader sees it.
  Six tops and four bottoms (`HumanWear.TOPS`, `BOTTOMS`), each its own pieces of
  `human_body.glb` on the same bones, with bare arms and legs for the short ones and
  tights under the skirt. Only the pieces worn are kept.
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
- **Trouble shows by posture and face**, never by recoloring the top (tops
  come in many colors): every mood pushes its silhouette so it reads as a black
  shape from play distance.
- Feet are placed as the dog's paws are: the stride goes by distance.
