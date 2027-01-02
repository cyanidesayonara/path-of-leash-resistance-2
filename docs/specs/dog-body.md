# The dog's body (and the cat's)

Backlog 55. Millie as Santtu's photos and clips of the real one show her,
sculpted by a script and posed by code; the other eight sculpted on the same bones;
and Tofu, who is a cat and has a body of her own. Drawing only: nothing here is read
by the sim. The photos show a home, so they are not in this repository.

## Shape

- `tools/sculpt/dog.py` sculpts each dog from her row in `DogBreeds`
  (`view/dog_breeds.gd`) into `view/models/dog_<id>.glb`. A row is a name, a frame (`size`,
  leg, girth, length, tuck, neck), a head (skull, dome, muzzle, snout, ears) and a coat
  (colors, `pattern`, `socks`, how `shaggy`). A new dog is a new row and a run of the
  script (`python tools/sculpt/dog.py <id>`, about 10 s each).
- The body is one skin from nose to toes, bent by bones (`DogBody._on_bones`), so no joint
  shows. The head has lids cut to an almond, a mouth with an inside, a jaw, a tongue, gums
  and teeth of its own.
- `DogSculpt` (`view/dog_sculpt.gd`) loads a sculpt once, grows its fur and says how far the
  hair reaches where a collar lies.
- The crowd's dogs and the carousel's are coarse forms of the same.
- **Millie**: black with silver hairs behind the shoulders and on the
  haunches; a silver crown; black round the eyes, back to the ears, down the
  sides of the muzzle and in streaks (`_mask`); a tan chin and beard; a
  white bib and toes; amber eyes under black lids; high ears folded forward;
  a red collar with a gray lining and a yellow tag. A second player's
  collar is turquoise.
- **PoLR 1's others**, in its colors and collars (decision 39): Pipa, a
  brindled galgo with a deep chest and a drawn-up belly; Duna, a rust and
  white podenco; Mochi, a chocolate French bulldog, all chest and bat ears;
  Bruna, a slate gos d'atura, the shaggiest; Tito, a sand chihuahua, 0.6 of
  Millie's size; Perla, a white ratonero in a black saddle with tan cheeks.
- **Pep and Lola**, shared with Leash Party: a corgi with a white ruff,
  belly and socks, and a curly bichon.
- **The leash ends at a ring on the collar** (`DogBody.clip_leash`), at any
  size and in any pose. The sim's clip is the same for every dog.

## The collar

`DogCollar` (`view/dog_collar.gd`): a strap with rounded edges, fitted to the oval of
her own neck, a buckle, a tag that hangs in front and a ring. `DogBack` measures how far
her trunk reaches, fur and all, and whatever part of the strap would be in there is pushed
up the neck, so it leans as a real one does. With no pull the ring hangs by the tag; with
one it runs round to the side the leash pulls from, and the drawn leash lies over her
back, never through it (`DogBody.wear_leash`). `tests/unit/test_dog_collar.gd` turns every
dog's neck every way.

## Eyes

`DogEye` (`view/dog_eye.gd`): a wet ball sunk in the sculpt's lids, mostly iris, turned
out to the sides, under a lid in her own coat with a dark lash. Lids blink, narrow, widen
and slant with the face, and the eyes get to a look before the head does.

## The face

Santtu, 2027-01-01: "We should also properly animate the dogs, give them expressions. A
mouth that can be open, panting, or closed, or baring its teeth, or whatever."

`DogFace` (`view/dog_face.gd`) has nine things that move: how far the jaw is open, panting,
the tongue out, a lick over the nose, lips drawn off the teeth (with wrinkles on the
muzzle), a smile, worried brows, a frown and the lids. The lips and brows are other
shapes of the head, kept in the sculpt (`snarl`, `smile`, `worry`, `frown` in
`tools/sculpt/dog.py`), and the whiskers move with them. `EXPRESSIONS` names 21 faces.

What picks one, the first that holds:

1. a film (`DogBody.feeling`) or whoever gives her one
2. a bark
3. what she is busy with: nose down, digging, marking
4. what gets to her (`DogBody.stirred`): teeth for a boss within 9 m or a thief within
   4.5 m, guilty at a scold, a grin at a good dog
5. how she moves: a grin at a run or in the air, teeth on the leash when she pulls against
   it, worried in deep water
6. out of breath, she pants until she has it back (up to 10 s)
7. her own character (`TEMPERS`): Millie is content and schemes a little, Pipa hopes,
   Duna is eager, Mochi is not impressed, Bruna is at work, Tito is against it, Pep smiles
   at everybody. Standing, she does something else with her face every 5 s: a yawn, a
   lick, a look.

Drawing only. Tests: `tests/unit/test_faces.gd`.

## Fur

`SkinMesh.fleece` lays up to 15 thin shells over a sculpt in the same mesh, fewer where the
hair is short, so fur costs triangles (about 187,000 on Millie) and no draw calls. Each
point knows how long its hair is and which way it is combed; `view/shaders/fur.gdshader`
bends the shells along it and cuts them into strands that thin toward the tip, dark at
the root and pale at the end, with light coming through the edge. Dark coats without pale
limbs get a subtle sRGB lift on dark fur and a grazing Fresnel rim so the dog still reads
in shade and at night while staying near black in the middle. A short coat is velvet.
Far off, where hairs are smaller than a pixel, only locks are drawn, so a coat does not
shimmer. Fur is kept out of the shadow passes: a bare skin casts for it. As a dog gets
smaller on screen her mesh drops to every other shell, then every fourth on a coarser
skin, then none.

- No hair within reach of an eye, and the collar is sized to go over the
  fur: both are tests (`tests/unit/test_character_animation.gd`).
- The web renderer takes colors as they are; the shader checks
  `OUTPUT_IS_SRGB` before converting them.

## Movement

`DogBody` (`view/dog_body.gd`) is given a speed, a leash pull, a turn and an
act each frame and blends toward the pose they ask for. Paws are placed on
the ground and the legs bent to reach them; the stride advances with the
distance drawn, so paws do not slide at any frame rate. Tail and ears follow
on springs. A stride eases in and out, and her head turns on a spring that
gathers speed and slows down (`EaseSpring`): nothing jumps. Poses: stand, trot, gallop, brace, pull, sniff, dig, mark, a
leap (`air`), low under furniture or herding (`low`), and a sit after 5 s
of nothing.

## Tofu

`CatBody` (`view/cat_body.gd`), from Santtu's photos and videos, which stay
out of the repo. Sculpted by `tools/sculpt/cat.py` into
`view/models/tofu.glb`; each furry piece says in its UVs how long its hair is
and which way it lies, and `SkinMesh.fleece` grows it.

- **Face.** A short muzzle and wide cheeks (a long wedge is a dog). Eyes sunk
  four fifths into the face, their lids cut to an almond with a dark rim
  drawn toward the ears, and pupils that point ahead even though the eyes
  turn out. A line down from the nose to a shallow w whose ends turn up.
- **Coat.** White below. Charcoal crown and ears, ginger round the eyes, a
  thin blaze that opens over the muzzle; ginger back with charcoal down the
  spine and a ragged edge; a gray smudge on each thigh; a bushy ringed tail,
  nearly black at the tip. A pink harness with black piping, and a tag.
- **Poses** (0 to 1, mixed): `wary` (ears flat, pupils wide, tail lashing),
  `wash`, `reach` (a paw at something breakable) and `asleep`: curled up, a
  second sculpt that takes over halfway, where both are low.
- Her eyes go first, then her head, then the rest of her.
- **Her mouth** (`hiss`): the skin in front of it draws back and the chin drops, with
  fangs and a tongue behind. She yawns when she wakes, and her lids are never quite all
  the way up for anybody she is not worried about.

`Tofu` (`view/tofu.gd`) puts her on one bench in each barri that has any,
the same one every time, asleep. A dog within 6 m wakes her. She watches it
for as long as it is within 9 m, turning no further than her backrest lets
her, flattens her ears under 2.2 m, hisses at whoever stays there, washes once it has gone, and goes back to
sleep. She never leaves and nothing in the sim knows her. Tests:
`tests/unit/test_ambient_life.gd`.
